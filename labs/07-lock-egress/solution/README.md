Access logs are on for every proxy (stack 2 uses the demo profile, `meshConfig.accessLogFile=/dev/stdout`), so there is nothing to enable.

To allow `https://example.com` under `REGISTRY_ONLY`, add a port to the ServiceEntry from lab 6, for example `{number: 443, name: https, protocol: TLS}`.

The ServiceEntries are in `../../06-egress-mtls/solution/`. Locking down: see the helm command in the lab README. Undo: `scripts/restore-egress.sh`.
