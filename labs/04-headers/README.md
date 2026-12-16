# Lab 4: headers (15 min)

Stack 2 exposes Bookinfo with the VirtualService `bookinfo` in namespace `bookinfo` (from `stack-2-mesh/manifests/bookinfo-gateway.yaml`). Edit it (`kubectl -n bookinfo edit virtualservice bookinfo`, or copy the file and apply your version) to:

1. Add response headers `strict-transport-security: max-age=31536000; includeSubDomains` and `x-content-type-options: nosniff`.
2. Remove the response header `x-envoy-upstream-service-time`.
3. Set request header `x-workshop-name: <your name>` and remove request header `x-debug` on the way to `productpage`.

Test:

```bash
curl -s -o /dev/null -D - -H 'x-debug: 1' http://$GW_IP/productpage
```

`productpage` doesn't echo request headers, so check step 3 in the gateway's route configuration:

```bash
istioctl proxy-config routes deploy/istio-ingress -n istio-system -o json | grep -B2 -A8 x-workshop-name
```

Checkpoint: responses carry the two security headers and no `x-envoy-upstream-service-time`, and the gateway's route shows `x-workshop-name` added and `x-debug` removed.

Restore the original route when you're done (optional): `kubectl -n bookinfo apply -f ~/istio-workshop/stack-2-mesh/manifests/bookinfo-gateway.yaml`.
