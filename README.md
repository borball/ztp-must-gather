# ZTP Must-Gather

Custom OpenShift must-gather image for troubleshooting ZTP (Zero Touch Provisioning) spoke cluster deployment issues.

## What it collects

| Category | Resources |
|---|---|
| **Cluster** | ClusterVersion, Infrastructure, Nodes, ClusterOperators |
| **RHACM/MCE** | MultiClusterHub, MultiClusterEngine, ManagedClusters, ClusterDeployments, AgentClusterInstalls, InfraEnvs, Agents, ClusterImageSets, AgentServiceConfig |
| **Metal3** | BareMetalHosts, PreprovisioningImages, HostFirmwareSettings, Provisioning |
| **GitOps** | ArgoCD instances, Applications, ApplicationSets, GitOpsClusters, Placements |
| **ZTP Policies** | Policies, PolicyGenTemplates, ClusterGroupUpgrades (TALM), ConfigurationPolicies |
| **Spoke Clusters** | Per-cluster namespace resources: ClusterDeployment, AgentClusterInstall, InfraEnv, Agents, BMH, NMStateConfigs, Policies |
| **Namespaces** | open-cluster-management, multicluster-engine, openshift-machine-api, openshift-metal3, openshift-gitops, assisted-installer, ztp-install/common/group/site, each spoke cluster NS |

For each namespace: pods (with logs), configmaps, secrets, services, deployments, statefulsets, events, and more.

## Build

```bash
# Build the image
make build

# Or specify a custom registry
make build IMAGE_REGISTRY=quay.io IMAGE_REPO=quay.io/myuser/ztp-must-gather

# Push to registry
make push
```

## Usage

```bash
# Run must-gather using oc adm
oc adm must-gather --image=quay.io/<user>/ztp-must-gather:latest

# Run with a specific output directory
oc adm must-gather --image=quay.io/<user>/ztp-must-gather:latest --dest-dir=/tmp/ztp-must-gather

# Collect only specific spoke clusters (comma or space separated)
oc adm must-gather --image=quay.io/<user>/ztp-must-gather:latest -- SPOKE_CLUSTERS=sno1,sno2 /usr/bin/gather

# Collect a single spoke cluster
oc adm must-gather --image=quay.io/<user>/ztp-must-gather:latest -- SPOKE_CLUSTERS=sno1 /usr/bin/gather
```

By default, all spoke clusters (discovered from ManagedClusters) are collected. Set `SPOKE_CLUSTERS` to limit collection to specific clusters.

## Output structure

```
must-gather/
├── cluster-scoped/          # ClusterVersion, Nodes, ClusterOperators
├── acm-mce/                 # RHACM/MCE cluster-scoped resources
├── metal3/                  # Metal3/BMO resources
├── gitops/                  # ArgoCD, Applications, ApplicationSets
├── ztp-policies/            # Policies, TALM CGUs
├── spoke-clusters/          # Per-spoke-cluster resources
│   └── <cluster-name>/
├── assisted-service/        # Assisted-service resources
├── crds/                    # Relevant CRD definitions
└── namespaces/              # Per-namespace pod logs, events, manifests
    ├── open-cluster-management/
    ├── multicluster-engine/
    ├── openshift-gitops/
    ├── openshift-machine-api/
    └── <spoke-cluster-ns>/
```
