# Lab 8: observability (25 min)

Stack 2 installed Prometheus, Grafana, Kiali and Jaeger, and turned on access logs and 100% trace sampling. Generate steady traffic in a second shell and leave it running:

```bash
while true; do curl -s -o /dev/null http://$GW_IP/productpage; sleep 0.5; done
```

## Part A: access logs

1. Read `productpage`'s proxy log: `kubectl -n bookinfo logs deploy/productpage-v1 -c istio-proxy --tail=5`. Find the response code, the duration and the upstream cluster. The outbound lines to `reviews` name a subset (`outbound|9080|v1|reviews...`) because of lab 2.
2. Turn access logging **off** for `productpage` only, with a Telemetry resource (`selector: {matchLabels: {app: productpage}}`, `accessLogging` with `disabled: true`). Confirm no new lines appear there while `details` still logs (`deploy/details-v1`).
3. Delete the Telemetry resource and confirm the lines come back.

## Part B: metrics, dashboards and traces

Start a dashboard on the VM, then tunnel its port from your computer (`ssh -L <port>:localhost:<port> workshop@<vm-ip>`):

| Dashboard | On the VM | Then open |
| --- | --- | --- |
| Kiali | `istioctl dashboard kiali --browser=false` | http://localhost:20001 |
| Prometheus | `istioctl dashboard prometheus --browser=false` | http://localhost:9090 |
| Grafana | `istioctl dashboard grafana --browser=false` | http://localhost:3000 |
| Jaeger | `istioctl dashboard jaeger --browser=false` | http://localhost:16686 |

1. **Kiali:** open *Traffic Graph*, namespace `bookinfo`, *Versioned app graph*, and turn on *Traffic Distribution* and *Security*. You should see the 50/50 split between `reviews` v1 and v3 from lab 2, `ratings` called only by v3 (and v2 when `jason` is signed in), and padlocks from lab 6's strict mTLS.
2. **Prometheus:** run `sum(rate(istio_requests_total{destination_service_name="reviews",reporter="destination"}[1m])) by (destination_version)`. The rates match the weights.
3. **Grafana:** open *Dashboards → istio → Istio Service Dashboard*, service `productpage.bookinfo.svc.cluster.local`: request volume, success rate and latency.
4. **Jaeger:** service `productpage.bookinfo`, *Find Traces*, open one. The spans show `productpage` calling `details` and `reviews`, and `reviews` calling `ratings`, with the time each took.

Checkpoint: logging can be switched off per workload, and the reviews split from lab 2 shows up in Kiali, Prometheus and Jaeger.
