# Labs

Run every lab on your workshop VM, against the cluster you create in lab 0. New shells run `labs/env.sh` automatically: it shows the prompt `[sandbox <name>]` and checks the cluster name.

Every lab uses **Bookinfo**, the sample application that ships with Istio, which stack 2 deploys into the `bookinfo` namespace:

```text
                 ┌──────────► details (v1)
istio-ingress ──► productpage (v1)
                 └──────────► reviews ─┬─ v1  (no stars)
                                       ├─ v2  (black stars) ──┐
                                       └─ v3  (red stars)  ───┴──► ratings (v1)
```

| Lab | Folder | Topic | Tag |
| --- | --- | --- | --- |
| 0 | `00-setup` | Cluster, mesh and Bookinfo | |
| 1 | `01-sidecars` | Sidecars, and a client inside and outside the mesh | |
| 2 | `02-virtualservices` | Request routing between the `reviews` versions | |
| 3 | `03-authorization` | Authorization at the gateway and between services | `[cloud]` |
| 4 | `04-headers` | Header manipulation on the Bookinfo route | |
| 5 | `05-domains-tls` | A second domain with HTTPS, then mutual TLS at the gateway | |
| 6 | `06-egress-mtls` | ServiceEntry, TLS origination, strict mTLS | |
| 7 | `07-lock-egress` | `REGISTRY_ONLY` egress | |
| 8 | `08-telemetry` | Access logs, metrics, dashboards and traces | |

Each folder holds a `README.md` with the tasks, starter YAML where useful, and a `solution/` folder with the finished YAML. Run `istioctl analyze -A` after each lab.

`env.sh` sets:

- `GW_IP`: the ingress gateway's public IP. Bookinfo is at `http://$GW_IP/productpage`.
- `MY_IP`: this VM's public IP, which is fixed, for lab 3.
- `ISTIO_SAMPLES`: the URL of Istio's `samples/` folder for the installed release, for example `kubectl apply -f $ISTIO_SAMPLES/curl/curl.yaml`.

Run `source ~/istio-workshop/labs/env.sh` again if the gateway IP was not ready yet.

**Reset Bookinfo** at any point without recreating the cluster: `tofu -chdir=~/istio-workshop/stack-2-mesh destroy && tofu -chdir=~/istio-workshop/stack-2-mesh apply`.
