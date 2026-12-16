# Lab 7: lock egress down (25 min)

Egress is open by default (`ALLOW_ANY`): the sidecar sends unknown destinations through `PassthroughCluster`. Bookinfo itself only calls services inside the mesh, so it is a good candidate for a closed outbound policy.

1. From the in-mesh client, call `http://example.com` (registered in lab 6), `https://example.com` and `https://www.example.org` (no ServiceEntry for either):
   ```bash
   for u in http://example.com https://example.com https://www.example.org; do
     kubectl -n bookinfo exec deploy/curl -- curl -s -o /dev/null -w "%{http_code} $u\n" "$u"
   done
   ```
2. Read `kubectl -n bookinfo logs deploy/curl -c istio-proxy --tail=6`. The hosts and ports you have no ServiceEntry for show `PassthroughCluster`.
3. Switch the mesh to `REGISTRY_ONLY`:
   ```bash
   helm upgrade istiod istio/istiod -n istio-system --version 1.32.0 --reuse-values \
     --set meshConfig.outboundTrafficPolicy.mode=REGISTRY_ONLY
   kubectl -n bookinfo rollout restart deploy/curl
   ```
   (`helm repo add istio https://istio-release.storage.googleapis.com/charts` first if needed.)
4. Repeat the calls: `http://example.com` works, the other two fail (`000`/`502`), and the log shows `BlackHoleCluster`. `https://example.com` fails too: the ServiceEntry only lists port 80.
5. Reload `http://$GW_IP/productpage` a few times: Bookinfo keeps working, because everything it calls is in the registry.

Run `scripts/restore-egress.sh` to go back to `ALLOW_ANY`.

Checkpoint: before the switch, unknown hosts go through `PassthroughCluster`; afterwards only registered hosts and ports work, and Bookinfo is unaffected.
