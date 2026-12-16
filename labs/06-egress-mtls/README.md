# Lab 6: ServiceEntry, TLS origination and strict mTLS (30 min)

The in-mesh client from lab 1 makes the calls: `kubectl -n bookinfo exec deploy/curl -- curl -s ...`. Access logs are on (demo profile), so you can see where each request went:

```bash
kubectl -n bookinfo logs deploy/curl -c istio-proxy --tail=3
```

## Part A: an external host

1. Call `http://example.com` from `curl`. It works, but the log shows `PassthroughCluster`: the mesh knows nothing about this host.
2. Register `example.com` (HTTP/80) with a ServiceEntry (`MESH_EXTERNAL`, `DNS`) in `bookinfo`. Call it again: the log now shows `outbound|80||example.com`, and `istioctl proxy-config clusters deploy/curl -n bookinfo | grep example.com` lists it.
3. **TLS origination** (the docs' *Egress TLS origination* task): keep the application on plain `http://example.com`, but have the sidecar open HTTPS to the real server. Add `targetPort: 443` to the ServiceEntry port, and a DestinationRule for `example.com` with `tls.mode: SIMPLE` and `sni: example.com`. Call it again: the log's upstream address now ends in `:443`.

## Part B: strict mutual TLS

In lab 1 both `bookinfo/curl` (with a sidecar) and `outside/curl` (without) could call `productpage`, because the default mode is `PERMISSIVE`.

1. Apply a PeerAuthentication for namespace `bookinfo` with `mtls.mode: STRICT`.
2. Call `productpage` from both clients again:
   ```bash
   kubectl -n bookinfo exec deploy/curl -- curl -s -o /dev/null -w '%{http_code}\n' productpage:9080/productpage
   kubectl -n outside  exec deploy/curl -- curl -s -o /dev/null -w '%{http_code}\n' productpage.bookinfo:9080/productpage
   ```
   The client outside the mesh is now refused (`000`, connection reset), the one inside still gets `200`, and the page through the gateway still works.

Checkpoint: `example.com` goes through `outbound|80||example.com` to port 443, and with `STRICT` only clients with a sidecar can reach Bookinfo.
