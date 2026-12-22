# Local cluster (kind)

- `kind-config.yaml`: 1 control-plane + 2 workers; host ports 80/443 map to the control-plane node.
- `traefik-values.yaml`: Helm values for Traefik, bound to those ports.

Prerequisites (Ubuntu on WSL2): Docker Engine, `kind`, `kubectl`, `helm` (see scripts/install-tools-wsl.sh).
Host port 80 must be free.

The app is served at http://app.localtest.me (the `localtest.me` domain resolves to 127.0.0.1,
so no hosts-file edit is needed).

Once everything works, pin the Traefik chart version in `scripts/kind-up.sh`
(`helm search repo traefik/traefik`).
