#!/usr/bin/env bash
# Lab 5: a test CA, a server certificate for bookinfo.example.net, and a client certificate.
# Fake names, 30 days. Usage: make-certs.sh [dir]   (default ~/bookinfo-certs)
set -euo pipefail
D="${1:-$HOME/bookinfo-certs}"
mkdir -p "$D" && cd "$D"

openssl req -x509 -sha256 -nodes -days 30 -newkey rsa:2048 \
  -subj '/O=example Inc./CN=example.net' -keyout example.net.key -out example.net.crt

openssl req -newkey rsa:2048 -nodes -subj '/CN=bookinfo.example.net/O=bookinfo' \
  -keyout bookinfo.example.net.key -out bookinfo.example.net.csr
printf 'subjectAltName=DNS:bookinfo.example.net\n' > server.ext
openssl x509 -req -sha256 -days 30 -CA example.net.crt -CAkey example.net.key -set_serial 1 \
  -in bookinfo.example.net.csr -out bookinfo.example.net.crt -extfile server.ext

openssl req -newkey rsa:2048 -nodes -subj '/CN=client.example.net/O=client' \
  -keyout client.example.net.key -out client.example.net.csr
openssl x509 -req -sha256 -days 30 -CA example.net.crt -CAkey example.net.key -set_serial 2 \
  -in client.example.net.csr -out client.example.net.crt

rm -f ./*.csr server.ext
echo "Certificates in $D:"; ls "$D"
