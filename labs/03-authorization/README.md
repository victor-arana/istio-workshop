# Lab 3: authorization, at the gateway and between services (35 min) [cloud]

## Part A: the edge (policies on `istio-ingress`)

1. Apply `deny-all.yaml`. An ALLOW policy with no rules allows nothing at the gateway, so every request now returns HTTP 403 (`RBAC: access denied`):
   ```bash
   curl -s -o /dev/null -w '%{http_code}\n' http://$GW_IP/productpage
   ```
2. Open the **web pages** (`/productpage`, `/static/*`, `/login`, `/logout`) by **IP range**: only requests from this VM (`$MY_IP`, a fixed public IP). Use `remoteIpBlocks` (reads `X-Forwarded-For`) or `ipBlocks` (peer address)? The gateway keeps the client IP (`externalTrafficPolicy: Local`); try both and see which works. `envsubst` fills `$MY_IP`.
3. Open the **JSON API** (`/api/v1/products*`) by **header value**: only requests with `x-workshop-token: made-up-token-123`, from anywhere.
   ```bash
   curl -s -o /dev/null -w '%{http_code}\n' http://$GW_IP/api/v1/products                                          # 403
   curl -s -o /dev/null -w '%{http_code}\n' -H 'x-workshop-token: made-up-token-123' http://$GW_IP/api/v1/products  # 200
   ```

Hint: the policy's `to.operation.paths` selects the path, and accepts a `*` suffix.

Note: the page now opens from the VM but not from your laptop's browser (unless you tunnel). Try `curl -H 'X-Forwarded-For: 198.51.100.7' ...` to see how `remoteIpBlocks` reacts to a spoofed header, and discuss why the gateway's trusted-proxy setting (`numTrustedProxies`) matters.

## Part B: inside the mesh (policies in `bookinfo`)

This is the Istio docs' *HTTP traffic* authorization task, using workload identities (service accounts) instead of IPs.

1. Apply an `allow-nothing` policy to the whole `bookinfo` namespace (an AuthorizationPolicy with an empty `spec`). The page from the VM now returns 403 again: the gateway lets you through, but `productpage` doesn't.
2. Allow `GET` to `productpage` only from the ingress gateway's identity, `cluster.local/ns/istio-system/sa/istio-ingress`. The page loads, but shows *"Error fetching product details"* and *"reviews unavailable"*.
3. Allow `GET` to `details` and `reviews` only from `productpage`'s identity (`cluster.local/ns/bookinfo/sa/bookinfo-productpage`). Reviews load, with *"Ratings service is currently unavailable"*.
4. Allow `GET` to `ratings` only from `reviews` (`.../sa/bookinfo-reviews`).
5. The in-mesh client from lab 1 has its own identity (`sa/curl`). Show it can no longer call `productpage` directly:
   ```bash
   kubectl -n bookinfo exec deploy/curl -- curl -s productpage:9080/productpage     # RBAC: access denied
   ```

Checkpoint: from the VM the full page renders (details, reviews and stars), `bookinfo/curl` gets 403, and the API returns 200 only with the token.

## Clean up

Later labs assume open access, so remove both parts:

```bash
kubectl -n bookinfo delete authorizationpolicy --all
kubectl -n istio-system delete authorizationpolicy --all
```
