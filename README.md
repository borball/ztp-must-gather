# ZTP Must-Gather

Custom OpenShift must-gather image for troubleshooting ZTP (Zero Touch Provisioning) spoke cluster deployment issues.

## What it collects

| Category | Resources |
|---|---|
| **Cluster** | ClusterVersion, Infrastructure, Nodes, ClusterOperators |
| **RHACM/MCE** | MultiClusterHub, MultiClusterEngine, ManagedClusters, ClusterDeployments, AgentClusterInstalls, InfraEnvs, Agents, ClusterImageSets, AgentServiceConfig, Provisioning, ManagedClusterAddOns |
| **Metal3/BMO** | BareMetalHosts, PreprovisioningImages, HostFirmwareSettings, FirmwareSchemas, BMCEventSubscriptions |
| **GitOps/ArgoCD** | ArgoCD instances, Applications, ApplicationSets, GitOpsClusters, Placements, PlacementDecisions, ManagedClusterSets |
| **ZTP Policies** | Policies, PolicyGenTemplates, ClusterGroupUpgrades (TALM), ConfigurationPolicies |
| **Spoke Clusters** | Per-cluster: ClusterDeployment, AgentClusterInstall, InfraEnv, Agents, BMH, NMStateConfigs, KlusterletAddonConfigs, Policies |
| **CRDs** | Relevant CRD definitions for all collected resource types |

For each namespace: pods (with current and previous logs), configmaps, secrets, services, deployments, statefulsets, daemonsets, replicasets, jobs, cronjobs, and events.

### Namespaces collected

- `open-cluster-management`
- `open-cluster-management-hub`
- `multicluster-engine`
- `openshift-machine-api`
- `openshift-metal3`
- `openshift-gitops`
- `assisted-installer`
- `ztp-install`, `ztp-vdu`
- Each spoke cluster namespace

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
  -- SPOKE_CLUSTERS=sno1,sno2 /usr/bin/gather
```

By default, all spoke clusters (auto-discovered from ManagedClusters or ClusterDeployments) are collected. Set `SPOKE_CLUSTERS` to limit collection to specific clusters.

## Output structure

```
must-gather/
├── cluster-scoped/          # ClusterVersion, Nodes, ClusterOperators
├── acm-mce/                 # RHACM/MCE cluster-scoped CRs
├── metal3/                  # Metal3/BMO CRs
├── gitops/                  # ArgoCD, Applications, Placements
├── ztp-policies/            # Policies, TALM CGUs
├── assisted-service/        # AgentServiceConfig
├── spoke-clusters/          # Per-spoke-cluster CRs
│   └── <cluster-name>/
├── crds/                    # Relevant CRD definitions
└── namespaces/              # Per-namespace resources
    ├── open-cluster-management/
    ├── open-cluster-management-hub/
    ├── multicluster-engine/
    ├── openshift-machine-api/
    ├── openshift-metal3/
    ├── openshift-gitops/
    └── <spoke-cluster-ns>/
        ├── pods.yaml
        ├── pod-logs/
        │   ├── <pod>_<container>.log
        │   └── <pod>_<container>_previous.log
        ├── configmaps.yaml
        ├── secrets.yaml
        ├── services.yaml
        ├── deployments.yaml
        ├── events.txt
        └── all-resources.txt
```
