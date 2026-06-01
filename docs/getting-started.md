# Getting started

## 1. Install prerequisites

See the table in [../README.md](../README.md#prerequisites). On Windows, run all commands from **Git Bash** or a **WSL 2** shell — the scripts are bash.

## 2. Add the hosts entry

Rancher's ingress is matched by hostname. Add this line to your hosts file:

```
127.0.0.1 rancher.localhost
```

- macOS / Linux: `/etc/hosts`
- Windows: `C:\Windows\System32\drivers\etc\hosts` (edit as Administrator)

## 3. Clone and configure

```bash
git clone https://github.com/<you>/cloudstack-rancher-dev.git
cd cloudstack-rancher-dev
cp .env.example .env
```

The defaults work; edit `.env` only if you need different ports or versions.

## 4. Bring everything up

```bash
make up
```

What happens, step by step:

1. **preflight** — checks docker/k3d/kubectl/helm/jq are installed and Docker is running.
2. **cloudstack** — `docker compose up -d` boots the simulator and waits ~3 min for `/client/` and the API to respond.
3. **seed** — runs `deployDataCenter.py` inside the simulator container with `setup/dev/advanced.cfg`, creating a simulated zone/pod/cluster/host. Idempotent (skips if a zone already exists).
4. **k3d** — creates the `rancher-upstream` k3d cluster (1 server + 2 agents, traefik disabled) and points kubectl at it.
5. **rancher** — Helm-installs `ingress-nginx`, `cert-manager`, then `rancher` itself with a self-signed cert covering `rancher.localhost`.
6. **info** — prints URLs and credentials.

## 5. Sanity checks

```bash
# CloudStack: list zones via the API
curl -s "http://localhost:8080/client/api?command=listZones&response=json" | jq '.listzonesresponse'

# Rancher: ingress is reachable (cert is self-signed, so -k)
curl -ks https://rancher.localhost/ping
# → pong

# Kubernetes
kubectl --context k3d-rancher-upstream get pods -A
```

Open the UIs:

- CloudStack: <http://localhost:8080/client/> (admin / password)
- Rancher: <https://rancher.localhost> (admin / value from `RANCHER_BOOTSTRAP_PASSWORD`)

## 6. Tearing down

```bash
make down      # keeps the CloudStack MySQL volume (faster next start)
make purge     # also deletes the volume — fresh state next time
```
