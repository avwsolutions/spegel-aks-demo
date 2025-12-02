# Spegel AKS Demo material

This demo material helps to get started with Spegel on Azure Kubernetes Services (**AKS**). Spegel is a solution for creating a cluster-aware managed OCI registry mirror, which is local in the cluster. Under the hood Spegel makes use of Containerd and speeds up container pulls and minimize downtime by implementing a with a stateless peer-to-peer (**P2P**) mirror for efficient image distribution across multiple nodes.

See below the deployment architecture:
<img src="https://github.com/avwsolutions/spegel-aks-demo/blob/main/images/spegel-architecture.jpg?raw=true" alt="Deployment Overview">

# AKS Setup

## Prerequisites

Generate a `SSH_KEY` to assign to the AKS Cluster.

```
spegel-aks-demo/tools/gen_sshkey.sh
```

Create your personal `.env` file and assign the paramaters:
- SSH_KEY - Just generate public key, starting with `ssh-rsa ...`.
- RESOURCE_GROUP - Your *resourceGroup* to deploy and create the AKS Cluster.
- CLUSTER_NAME = You *clusterName* which is assigned during the Bicep deploment.

You can start with the boilerplate template.

```
cp tools/.env-template .env
```

## Deploy AKS Cluster

Review the [Bicep Params](./aks/aks.bicepparam) and start the `create_cluster.sh` script.

```
az login
aks/create_cluster.sh
```

## Deploy Kube-Prometheus Stack

here we just deploy a vanilla setup, which is just for the demo. This will include Prometheus and Grafana to enable Observability.

```
helm upgrade prometheus oci://ghcr.io/prometheus-community/charts/kube-prom
etheus-stack
```

# Spegel Setup

This is the code that is used during the setup of Spegel. Here we mainly ae depending on `Helm`.

## Install Spegel using defaults

```
helm upgrade --create-namespace --namespace spegel --install spegel oci://ghcr.io/spegel-org/helm-charts/spegel
```

## Verify deployment

```
kubectl get all -n spegel
```

## Troubleshoot using pod logs
```
kubectl logs ds/spegel -n spegel
```
You may want to increase the `LOG_LEVEL` to [ DEBUG, ERROR, WARN or INFO]

```
helm upgrade --create-namespace --namespace spegel --install spegel oci://ghcr.io/spegel-org/helm-charts/spegel --set spegel.logLevel=DEBUG

kubectl logs ds/spegel -n spegel
```
## Test functionality

For reference see `Getting-started` and [Spegel.Dev](https://spegel.dev)

```
UPSTREAM_POD_NAME=$(kubectl --namespace spegel -l app.kubernetes.io/name=spegel get pods -o custom-columns=:metadata.name --no-headers | shuf -n 1)
UPSTREAM_NODE_NAME=$(kubectl --namespace spegel get pod ${UPSTREAM_POD_NAME} -o jsonpath="{.spec.nodeName}")
kubectl --namespace default run upstream --image=ubuntu:25.04 --restart=Never --overrides="{\"spec\":{\"nodeName\":\"${UPSTREAM_NODE_NAME}\",\"containers\":[{\"name\":\"ubuntu\",\"image\":\"ubuntu:25.04\",\"imagePullPolicy\":\"Always\",\"command\":[\"true\"]}]}}"
MIRROR_POD_NAME=$(kubectl --namespace spegel -l app.kubernetes.io/name=spegel get pods -o custom-columns=:metadata.name --no-headers | grep -v "^${UPSTREAM_POD_NAME}$" | shuf -n 1)
MIRROR_NODE_NAME=$(kubectl --namespace spegel get pod ${MIRROR_POD_NAME} -o jsonpath="{.spec.nodeName}")
kubectl --namespace default run mirror --image=ubuntu:25.04 --restart=Never --overrides="{\"spec\":{\"nodeName\":\"${MIRROR_NODE_NAME}\",\"containers\":[{\"name\":\"ubuntu\",\"image\":\"ubuntu:25.04\",\"imagePullPolicy\":\"Always\",\"command\":[\"true\"]}]}}"
kubectl --namespace default delete pod upstream mirror
```

Now let's open the `debug web page`. For this we are going to create a `port-forward`.

```
MIRROR_POD_NAME=$(kubectl --namespace spegel -l app.kubernetes.io/name=spegel get pods -o custom-columns=:metadata.name --no-headers | grep -v "^${UPSTREAM_POD_NAME}$" | shuf -n 1)
kubectl --namespace spegel port-forward ${MIRROR_POD_NAME} 9090
```

## Test sample workload

Here we deploy a sample workload which we run another scenario to test Spegel. This sample workload deploys `Opensearch`.

```
kubectl apply -f tools/sample_workload.yaml
```

Keep observing the `stats` at the `debug web page`. After scaling the deployment to three replicas you will see the `opensearch` images appear.

```
kubectl scale deploy/opensearch --replicas 3
```

## Enable Service Monitor

Learn that *ServiceMonitor* object and other customizations easily can be configured using the [values file](./spegel/values.yaml).

Let's adhoc enable both `ServiceMonitor` and `GrafanaDashboard` integration. Take notice they have dependencies on other Operations like `Kube-Prometheus Stack` and `Grafana-Operator`.

```
helm upgrade --create-namespace --namespace spegel --install spegel oci://ghcr.io/spegel-org/helm-charts/spegel --set serviceMonitor.enabled=true --set serviceMonitor.labels.release=prometheus --set grafanaDashboard.enabled=true
```

The reference Grafana Dashboard is imported using [Grafana Dashboard](./spegel/grafana-dashboard.json).

# Cleanup images

Some scenarios you want to get rid of stale or corrupted images, for this an **AKS** feature exists, which we can easily enable using the Azure CLI.

## Enable Image Erase.SH
```
tools/enableImagecleaner.sh
```

## Remove images

Images can how be deleted using the just enabled *Operator*.  Created a sample [remove_image](./tools/remove_image.yaml) that removes the *opensearch* images. After running this you will see that they are also removed from Spegel.

```
kubectl apply -f tools/remove_image.yaml
```

# Conclusion
Given its straightforward implementation and community support it's a great tool to improve the image provisioning proces and extend OCI registry capabilities. With growth and development around OCI registries Spegel has good potential for the future. 
Below a snapshot of the **CNCF** registration.

Open the [CNCF Landscape](https://landscape.cncf.io/?item=provisioning--container-registry--spegel) for the current figures.


<img src="https://github.com/avwsolutions/spegel-aks-demo/blob/main/images/spegel-cncf.png?raw=true" alt="CNCF Cloud Native Landscape">
