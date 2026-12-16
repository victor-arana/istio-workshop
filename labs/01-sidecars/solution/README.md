1. The sidecar is `istio-proxy`. Pods in `outside` (and `istio-system`'s own gateways, which *are* Envoy) have no injected sidecar: only namespaces labelled `istio-injection=enabled` get one.
2. `bookinfo/curl` → `productpage` is mutual TLS: both ends have a sidecar, and Istio's auto mTLS upgrades the connection. `outside/curl` sends plain text. The default PeerAuthentication mode is `PERMISSIVE`, so the server-side sidecar accepts both.
3. `details` and `reviews` (and `reviews` calls `ratings`).

If Bookinfo pods show 1/1, the label came after the pods: `kubectl -n bookinfo rollout restart deploy`.
