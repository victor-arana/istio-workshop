# Lab 1: sidecars, inside and outside the mesh (15 min)

Stack 2 (lab 0) deployed Bookinfo into `bookinfo`, a namespace labelled `istio-injection=enabled`. Look at what injection did.

```bash
kubectl get ns bookinfo --show-labels
kubectl -n bookinfo get pods                 # READY should be 2/2
kubectl -n bookinfo get pod -l app=productpage -o jsonpath='{.items[0].spec.containers[*].name}'; echo
istioctl proxy-status                        # every Bookinfo pod, plus the gateways
istioctl proxy-config clusters deploy/productpage-v1 -n bookinfo | grep bookinfo
```

Now add a client, Istio's `curl` sample, twice: once inside the mesh and once in a namespace without injection.

```bash
kubectl -n bookinfo apply -f $ISTIO_SAMPLES/curl/curl.yaml
kubectl create namespace outside
kubectl -n outside apply -f $ISTIO_SAMPLES/curl/curl.yaml
kubectl -n bookinfo get pod -l app=curl      # 2/2
kubectl -n outside get pod -l app=curl       # 1/1: no sidecar
```

Call `productpage` from both:

```bash
kubectl -n bookinfo exec deploy/curl -- curl -s productpage:9080/productpage | grep -o "<title>.*</title>"
kubectl -n outside  exec deploy/curl -- curl -s productpage.bookinfo:9080/productpage | grep -o "<title>.*</title>"
```

Questions:
1. Which container is the sidecar? Which pods have none, and why?
2. Both calls work. One is mutual TLS and one is plain text: which is which, and why does the server accept both? (Lab 6 changes that.)
3. Which services does `productpage` call? Look at the clusters list, then confirm with the diagram in `labs/README.md`.

Keep both `curl` pods: later labs use them.

Checkpoint: Bookinfo pods and `bookinfo/curl` show 2/2, `outside/curl` shows 1/1, and both clients get the Bookinfo page.
