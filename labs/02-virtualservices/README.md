# Lab 2: request routing (30 min)

This is the Istio docs' *Request routing* task. `reviews` has three versions behind one Service, so by default each page load hits a random one: no stars (v1), black stars (v2) or red stars (v3). Open `http://$GW_IP/productpage` and reload a few times.

Count the versions from the VM with this helper:

```bash
rv() { for i in $(seq ${1:-20}); do
  p=$(curl -s ${COOKIE:+-b $COOKIE} "http://$GW_IP/productpage")
  case "$p" in *'color="black"'*) echo v2;; *'color="red"'*) echo v3;; *) echo v1;; esac
done | sort | uniq -c; }
rv
```

First look at what stack 2 created for the ingress:

```bash
kubectl -n bookinfo get gateway,virtualservice
istioctl proxy-config routes deploy/istio-ingress -n istio-system
```

Then (answers in `solution/`):

1. Complete `destination-rule.yaml`: subsets `v1`, `v2` and `v3` of `reviews`, by the pods' `version` label. Apply it.
2. Write a VirtualService for `reviews` that sends everything to `v1`. `rv` shows 20 × v1.
3. Add a rule: requests with header `end-user: jason` go to `v2`. `productpage` sets that header when you are signed in. Sign in as `jason` (any password) in the browser, or with curl:
   ```bash
   COOKIE=/tmp/jason.jar; curl -s -c $COOKIE -o /dev/null -d 'username=jason&passwd=x' http://$GW_IP/login
   rv            # all v2
   unset COOKIE; rv
   ```
4. Shift everyone else 50/50 between `v1` and `v3` with weights. `rv 40` shows roughly half and half, and `jason` still sees v2.

Checkpoint: signed out, about half the pages show red stars and half none; signed in as `jason`, every page shows black stars.
Check with `istioctl analyze -n bookinfo` and `istioctl proxy-config routes deploy/productpage-v1 -n bookinfo --name 9080 -o json | grep -A3 weight`.

Leave the last VirtualService in place: lab 8 shows the split in Kiali and Prometheus.
