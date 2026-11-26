# ZTP Must-Gather

Custom OpenShift must-gather image for troubleshooting ZTP (Zero Touch Provisioning) spoke cluster deployment issues.

## What it collects

| Category | Resources |
|---|---|
| **Cluster** | ClusterVersion, Infrastructure, Nodes, ClusterOperators, Proxy |
| **RHACM/MCE** | MultiClusterHub, MultiClusterEngine, ManagedClusters, ClusterDeployments, AgentClusterInstalls, InfraEnvs, Agents, ClusterImageSets, AgentServiceConfig, Provisioning, ClusterManagementAddOns, ManagedClusterAddOns |
| **Hive** | SelectorSyncSets, SyncSets, HiveConfigs |
| **Metal3/BMO** | BareMetalHosts, PreprovisioningImages, HostFirmwareSettings, HostFirmwareComponents, FirmwareSchemas, BMCEventSubscriptions |
| **GitOps/ArgoCD** | ArgoCD instances, Applications, ApplicationSets, GitOpsClusters, Placements, PlacementRules, PlacementDecisions, ManagedClusterSetBindings, ManagedClusterSets |
| **ZTP Policies** | Policies, PolicyGenTemplates, ClusterGroupUpgrades (TALM), ConfigurationPolicies, SiteConfigs, ClusterInstances |
| **Spoke Clusters** | Per-cluster: ClusterDeployment, AgentClusterInstall, InfraEnv, Agents, BMH, NMStateConfigs, KlusterletAddonConfigs, ManagedCluster, Policies |
| **Operators** | Subscriptions, CSVs, InstallPlans, CatalogSources |
| **CRDs** | Relevant CRD definitions for all collected resource types |

For each namespace: pods (with current and previous logs, last 5000 lines, including init containers), configmaps, secrets (redacted), services, endpoints, routes, deployments, statefulsets, daemonsets, replicasets, jobs, cronjobs, and events.

### Namespaces collected

| Namespace | Content |
|---|---|
| `open-cluster-management` | ACM operator and controllers |
| `open-cluster-management-hub` | ACM hub controllers |
| `multicluster-engine` | MCE operator and controllers |
| `hive` | Hive controllers (ClusterSync, ClusterDeployment reconciliation) |
| `openshift-machine-api` | Metal3, Ironic, BMO pods and logs |
| `openshift-gitops` | ArgoCD server, application controller |
| `assisted-installer` | Assisted service (discovery, installation) |
| `ztp-*` | Auto-discovered ZTP namespaces (ztp-install, ztp-vdu, ztp-vdu2-*) |
| BMH pool namespaces | Auto-discovered from BareMetalHost locations (e.g., dell-xr8620t-pool) |
| Spoke cluster namespaces | Auto-discovered from ManagedClusters |

## Build

The image targets `linux/amd64` by default (what OpenShift hubs run), even when built on an arm64 Mac.

```bash
# linux/amd64 (default)
make build IMAGE_REPO=quay.io/bzhai/ztp-must-gather
make push IMAGE_REPO=quay.io/bzhai/ztp-must-gather

# linux/arm64 (e.g. to run natively on an Apple Silicon Mac); tagged <tag>-arm64
make build-arm64 IMAGE_REPO=quay.io/bzhai/ztp-must-gather
make push-arm64 IMAGE_REPO=quay.io/bzhai/ztp-must-gather

# any other platform
make build PLATFORM=linux/ppc64le
```

## Usage

```bash
# Collect all spoke clusters
oc adm must-gather --image=quay.io/bzhai/ztp-must-gather:latest

# Save to a specific directory
oc adm must-gather --image=quay.io/bzhai/ztp-must-gather:latest \
  --dest-dir=/tmp/ztp-must-gather

# Collect only specific spoke clusters
oc adm must-gather --image=quay.io/bzhai/ztp-must-gather:latest \
  -- /usr/bin/gather --spoke-clusters=sno1,sno2
```

By default, all spoke clusters (auto-discovered from ManagedClusters or ClusterDeployments) are collected. Use `--spoke-clusters` to limit collection to specific clusters (comma-separated). Names must be valid Kubernetes names; others are ignored with a warning.

### Options

| Flag | Description |
|---|---|
| `--spoke-clusters=a,b` | Only collect the named spoke clusters |
| `--redfish` | Also query each spoke BMH's BMC via Redfish (read-only GETs, see below) |
| `--include-secrets` | Include Secret values in plaintext. **Off by default**: values are replaced with `REDACTED` |

```bash
oc adm must-gather --image=quay.io/bzhai/ztp-must-gather:latest \
  -- /usr/bin/gather --spoke-clusters=sno1 --redfish
```

### Secrets

By default every namespace's secrets are written to `secrets-redacted.json` with all values replaced by `REDACTED` (names, types and keys are kept). This needs `jq` in the image; without it only a `secrets.txt` listing is written. Pass `--include-secrets` to get full `secrets.yaml` files, and treat the output as sensitive.

### Redfish collection (`--redfish`)

For each BareMetalHost in the selected spoke namespaces, the script reads `spec.bmc.address` and the BMC credentials secret and issues GET requests to the BMC. It requires the must-gather pod to be able to reach the BMC network and needs `jq`. Unreachable BMCs, non-Redfish BMCs (`ipmi://`, etc.) and missing credentials are skipped with a log message; failed requests are recorded in `redfish-errors.log`. TLS verification follows the BMH's `disableCertificateVerification`. Credentials are passed to curl via stdin and are never written to the output.

**Vendor neutrality.** No vendor-specific paths are hard-coded. Resources are located by following `@odata.id` links from the service root, system, manager and chassis, so BMCs that lay things out differently (Dell iDRAC, HPE iLO, ZT/Supermicro, sushy-tools, KubeVirt-Redfish) are all handled the same way:

- If the system path in the BMH address is wrong, the system is discovered from the `Systems` collection.
- If Basic auth is rejected (401/403), the script falls back to a Redfish session token and logs the session out afterwards.
- VirtualMedia is taken from the Manager and/or the System, whichever advertises it; `<manager>/VirtualMedia` and `<system>/VirtualMedia` are tried only if neither does.
- NICs are collected from both the System (`EthernetInterfaces`) and the Chassis (`NetworkAdapters`, `PCIeDevices`), since some BMCs expose them only in one place. Dell's OEM `DellNIC` is added when the system manufacturer is Dell.
- Log entries: the most recent 200 per log service (`RF_LOG_ENTRIES` to change). Handles BMCs that cap page size and return `nextLink` (Dell, newest-first), that list oldest-first (HPE, so the tail is requested with `$skip`), and that reject `$top` (retried without it).

Anything a BMC doesn't implement is simply absent from the output. Collected per host under `spoke-clusters/<cluster>/redfish/<bmh>/`:

| Path | Content |
|---|---|
| `service-root.json`, `system.json` | Service root, ComputerSystem (power state, health, boot, BIOS version) |
| `bios.json`, `bios-settings.json` | BIOS attributes and pending BIOS settings |
| `secure-boot.json` | Secure Boot state |
| `ethernet-interfaces/`, `storage/` | System NIC and storage controller state |
| `chassis/` | Chassis, plus `<n>-network-adapters/`, `<n>-pcie-devices/`, `<n>-thermal`, `<n>-power`, `<n>-dell-nic/` |
| `manager.json` | BMC manager |
| `virtualmedia-manager/`, `virtualmedia-system/` | Virtual media (is the ISO still mounted?) |
| `manager-logservices/`, `system-logservices/` | Log services and the latest 200 entries (SEL, Lifecycle log, IML/IEL, etc.) |
| `firmware-inventory/`, `software-inventory/` | Firmware and software versions (first 100 components each) |
| `redfish-errors.log` | Failed requests (404s for unimplemented resources are normal) |

## Output structure

```
must-gather/
├── cluster-scoped/          # ClusterVersion, Nodes, ClusterOperators
├── acm-mce/                 # RHACM/MCE cluster-scoped CRs
├── hive/                    # Hive CRs
├── metal3/                  # Metal3/BMO CRs (all namespaces)
├── gitops/                  # ArgoCD, Applications, Placements
├── ztp-policies/            # Policies, TALM CGUs
├── assisted-service/        # AgentServiceConfig
├── spoke-clusters/          # Per-spoke-cluster CRs
│   └── <cluster-name>/
│       ├── clusterdeployment.yaml
│       ├── agentclusterinstall.yaml
│       ├── infraenv.yaml
│       ├── agents.yaml
│       ├── baremetalhosts.yaml
│       ├── nmstateconfigs.yaml
│       ├── klusterletaddonconfigs.yaml
│       ├── managedcluster.yaml
│       ├── policies.yaml
│       └── redfish/<bmh>/   # only with --redfish
├── crds/                    # Relevant CRD definitions
└── namespaces/              # Per-namespace resources
    ├── open-cluster-management/
    ├── open-cluster-management-hub/
    ├── multicluster-engine/
    ├── hive/
    ├── openshift-machine-api/
    ├── openshift-gitops/
    ├── assisted-installer/
    ├── ztp-*/
    ├── <bmh-pool-ns>/
    └── <spoke-cluster-ns>/
        ├── pods.yaml
        ├── pod-logs/
        │   ├── <pod>_<container>.log
        │   └── <pod>_<container>_previous.log
        ├── configmaps.yaml
        ├── secrets-redacted.json
        ├── services.yaml
        ├── endpoints.yaml
        ├── deployments.yaml
        ├── statefulsets.yaml
        ├── daemonsets.yaml
        ├── replicasets.yaml
        ├── jobs.yaml
        ├── cronjobs.yaml
        ├── routes.yaml
        ├── events.txt
        └── all-resources.txt
```
