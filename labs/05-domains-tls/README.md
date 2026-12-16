# Lab 5: a second domain with HTTPS, then mutual TLS (30 min)

This is the Istio docs' *Secure gateways* task. Bookinfo answers plain HTTP on any host (`http://$GW_IP/productpage`). Now publish it as `https://bookinfo.example.net` with its own Gateway, a certificate the gateway serves, and later a client certificate it requires.

Make a test CA, a server certificate for `bookinfo.example.net` and a client certificate (all fake, 30 days):

```bash
~/istio-workshop/labs/05-domains-tls/make-certs.sh     # writes ~/bookinfo-certs
ls ~/bookinfo-certs
```

## Part A: HTTPS (TLS terminated at the gateway)

1. Store the server certificate where the gateway can read it, in `istio-system`:
   ```bash
   kubectl -n istio-system create secret tls bookinfo-credential \
     --key ~/bookinfo-certs/bookinfo.example.net.key --cert ~/bookinfo-certs/bookinfo.example.net.crt
   ```
2. Create a Gateway `bookinfo-https` in `istio-system` for `bookinfo.example.net` on port 443, `protocol: HTTPS`, `tls.mode: SIMPLE`, `credentialName: bookinfo-credential`.
3. Create a VirtualService in `bookinfo` for `bookinfo.example.net`, bound to `istio-system/bookinfo-https`, that sends everything to `productpage:9080`.
4. Test without DNS: `--resolve` points the name at the gateway, and `--cacert` trusts your test CA:
   ```bash
   curl -s --resolve bookinfo.example.net:443:$GW_IP --cacert ~/bookinfo-certs/example.net.crt \
     https://bookinfo.example.net/productpage | grep -o "<title>.*</title>"
   openssl s_client -connect $GW_IP:443 -servername bookinfo.example.net </dev/null 2>/dev/null | openssl x509 -noout -subject -issuer
   ```
5. Add a port 80 server to the same Gateway for `bookinfo.example.net` with `tls.httpsRedirect: true`. Then `curl -sI -H 'Host: bookinfo.example.net' http://$GW_IP/productpage` returns `301` to `https://`, while `http://$GW_IP/productpage` (any other host) still works.

## Part B: mutual TLS (the gateway requires a client certificate)

1. Replace the secret with one that also holds the CA that must sign client certificates:
   ```bash
   kubectl -n istio-system delete secret bookinfo-credential
   kubectl -n istio-system create secret generic bookinfo-credential \
     --from-file=tls.key=$HOME/bookinfo-certs/bookinfo.example.net.key \
     --from-file=tls.crt=$HOME/bookinfo-certs/bookinfo.example.net.crt \
     --from-file=ca.crt=$HOME/bookinfo-certs/example.net.crt
   ```
2. Change the 443 server's `tls.mode` to `MUTUAL`.
3. The curl from Part A now fails during the handshake. Add the client certificate and it works:
   ```bash
   curl -s --resolve bookinfo.example.net:443:$GW_IP --cacert ~/bookinfo-certs/example.net.crt \
     --cert ~/bookinfo-certs/client.example.net.crt --key ~/bookinfo-certs/client.example.net.key \
     https://bookinfo.example.net/productpage | grep -o "<title>.*</title>"
   ```

Checkpoint: `https://bookinfo.example.net` serves your certificate (issuer `example.net`), plain HTTP to that host redirects, and with `MUTUAL` only requests carrying the client certificate succeed.
