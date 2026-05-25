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
| **ZTP Policies** | Policies, PolicyGenTemplates, ClusterGroupUpgrades (TALM), ConfigurationPolicies |
| **Spoke Clusters** | Per-cluster: ClusterDeployment, AgentClusterInstall, InfraEnv, Agents, BMH, NMStateConfigs, KlusterletAddonConfigs, ManagedCluster, Policies |
| **CRDs** | Relevant CRD definitions for all collected resource types |

For each namespace: pods (with current and previous logs, last 5000 lines, including init containers), configmaps, secrets, services, endpoints, routes, deployments, statefulsets, daemonsets, replicasets, jobs, cronjobs, and events.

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

```bash
make build IMAGE_REPO=quay.io/bzhai/ztp-must-gather

make push IMAGE_REPO=quay.io/bzhai/ztp-must-gather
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

By default, all spoke clusters (auto-discovered from ManagedClusters or ClusterDeployments) are collected. Use `--spoke-clusters` to limit collection to specific clusters (comma-separated).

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
│       └── policies.yaml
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
        ├── secrets.yaml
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
