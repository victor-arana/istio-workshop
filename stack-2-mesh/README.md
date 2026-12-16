# Stack 2: Istio, gateways, addons, Bookinfo

**Run by each attendee, on their workshop VM, after stack 1.** Installs upstream Istio on your cluster with Helm using the **demo profile** (what the Istio docs' getting-started guide installs with `istioctl install --set profile=demo`), the observability addons (Prometheus, Grafana, Kiali, Jaeger) and Bookinfo, the sample application that ships with Istio. Nothing else is deployed.

## What it installs

- Helm releases at `istio_version` (default 1.32.0), all with `profile=demo`, in `istio-system`: `base`, `istiod`, `gateway` as `istio-ingress` (a public LoadBalancer with `externalTrafficPolicy: Local`, selector `istio: ingress`), and `gateway` as `istio-egress` (ClusterIP).
  - It installs with Helm rather than `istioctl install` so lab 7 (`helm upgrade istiod --reuse-values`) keeps working. The ingress is therefore `istio-ingress`, not the docs' `istio-ingressgateway`.
  - As in the demo profile, every proxy writes access logs to stdout (`kubectl -n bookinfo logs deploy/productpage-v1 -c istio-proxy`).
- The sample addons for the matching release branch (`samples/addons`): Prometheus, Grafana, Kiali and Jaeger.
- Tracing: istiod gets a `jaeger` extension provider (OTLP to `jaeger-collector.istio-system:4317`), and `manifests/tracing.yaml` (a mesh-wide Telemetry resource) samples 100% of requests.
- Bookinfo (`samples/bookinfo/platform/kube/bookinfo.yaml`) in namespace `bookinfo` (labelled `istio-injection=enabled`). It is exposed through `manifests/bookinfo-gateway.yaml`, the docs' `bookinfo-gateway.yaml` retargeted at `istio: ingress`, at `http://<gateway-ip>/productpage`.

## Prerequisites

- Stack 1 applied (its `terraform.tfstate` is read through `terraform_remote_state`).
- `kubectl` pointing at your cluster: `eval "$(tofu -chdir=../stack-1-cluster output -raw get_credentials)"`. The `kubectl apply` steps use that kubeconfig, and the Helm and Kubernetes providers use the credentials from stack 1's state.

## Use

```bash
cd ~/istio-workshop/stack-2-mesh
tofu init
tofu apply
```

## Inputs

| Variable | Default | Notes |
| --- | --- | --- |
| `istio_version` | `1.32.0` | Exported as `TF_VAR_istio_version`. Must match `istioctl`, the docs and the sample manifests |
| `istio_profile` | `demo` | Helm chart profile for istiod and the gateways |
| `install_egress_gateway` | `true` | Install `istio-egress` |

## After apply

```bash
tofu output bookinfo_url          # open it in your browser (or curl it from the VM)
for i in $(seq 1 100); do curl -s -o /dev/null "$(tofu output -raw bookinfo_url)"; done   # traffic for the dashboards
tofu output dashboards
```

Dashboards run on the VM; tunnel the port from your computer, for example Kiali:

```bash
istioctl dashboard kiali --browser=false            # on the VM: http://localhost:20001
ssh -L 20001:localhost:20001 workshop@<vm-ip>       # on your computer, then open http://localhost:20001
```

Grafana is on 3000, Prometheus on 9090 and Jaeger on 16686. To tunnel them all at once: `ssh -L 20001:localhost:20001 -L 3000:localhost:3000 -L 9090:localhost:9090 -L 16686:localhost:16686 workshop@<vm-ip>`.

## Reset

Destroying and re-applying this stack returns the mesh and Bookinfo to a clean state without recreating the cluster:

```bash
tofu destroy && tofu apply
```
