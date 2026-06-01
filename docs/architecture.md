# Architecture

```
┌──────────────────────────────── developer laptop ───────────────────────────────┐
│                                                                                 │
│  ┌────────────────────────────┐         ┌──────────────────────────────────┐    │
│  │  Docker Compose            │         │  k3d cluster: rancher-upstream   │    │
│  │  ┌──────────────────────┐  │         │                                  │    │
│  │  │ apache/cloudstack-   │  │         │  ┌────────────┐ ┌─────────────┐  │    │
│  │  │ simulator            │  │         │  │ k3s server │ │ k3s agents  │  │    │
│  │  │ ─ Tomcat + mgmt svr  │  │         │  └────────────┘ └─────────────┘  │    │
│  │  │ ─ MySQL              │  │         │                                  │    │
│  │  │ ─ simulated hypervsr │  │         │  ingress-nginx (DaemonSet, hostPort 80/443)
│  │  │ ─ marvin tools       │  │         │  cert-manager (self-signed CA)   │    │
│  │  │   :5050 (internal)   │  │         │  rancher (cattle-system)         │    │
│  │  └──────────┬───────────┘  │         │           ↑                      │    │
│  │             │              │         └───────────┼──────────────────────┘    │
│  └─────────────┼──────────────┘                     │                           │
│                │ host:8080                          │ host:443                  │
│                ▼                                    ▼                           │
│    http://localhost:8080/client/        https://rancher.localhost               │
│                                                                                 │
└─────────────────────────────────────────────────────────────────────────────────┘
```

## Component roles

### CloudStack Simulator
- All-in-one image from <https://github.com/apache/cloudstack/tree/main/tools/docker> (the `Dockerfile`, published as `apache/cloudstack-simulator`).
- Runs the **management server**, **MySQL**, and a **simulated hypervisor** — no real KVM/VMware needed.
- The seed script (`scripts/20-cloudstack-seed.sh`) calls `tools/marvin/marvin/deployDataCenter.py` inside the container with `setup/dev/advanced.cfg` to populate a simulated zone → pod → cluster → host.
- The CloudStack API is exposed at `http://localhost:8080/client/api`. Credentials: `admin` / `password`.

### k3d "rancher-upstream" cluster
- A local k3s-in-Docker cluster. In Rancher terminology this is the **upstream** (or **local**) cluster — the one where Rancher itself runs and manages its own state.
- 1 server + 2 agents by default (`K3D_SERVERS` / `K3D_AGENTS`).
- The bundled traefik is disabled (`--disable=traefik`) so ingress-nginx owns ports 80/443.
- Ports 80 and 443 on the k3d loadbalancer node are mapped to the host so `https://rancher.localhost` works from your browser.

### ingress-nginx
- Installed via the Helm chart as a **DaemonSet** with `hostPort` 80/443. This is the simplest model in k3d — no MetalLB required.

### cert-manager
- Installed from the jetstack Helm chart with CRDs.
- A `ClusterIssuer` named `selfsigned-issuer` plus a `Certificate` named `tls-rancher-ingress` in `cattle-system` produce the TLS secret that Rancher's Ingress consumes (`ingress.tls.source=secret`).

### Rancher
- Installed from `releases.rancher.com/server-charts/stable`.
- `hostname=rancher.localhost`, single replica, PSP disabled (gone in newer k8s).
- The bootstrap password is passed via `--set bootstrapPassword=...` from `.env`.

## Why split CloudStack and Rancher?

This scaffold intentionally keeps them **side-by-side, not integrated**. The "upstream cluster" requirement was that **k3d hosts Rancher itself**, which it does. Wiring Rancher's CloudStack node driver into the simulator is possible but adds heavy moving parts; if you want that later it's a follow-up — see [troubleshooting.md](troubleshooting.md#wiring-rancher-to-cloudstack).

## Lifecycle

| Phase     | Owner                      | Idempotent? |
| --------- | -------------------------- | ----------- |
| preflight | `00-preflight.sh`          | yes         |
| cloudstack| `docker compose up -d`     | yes         |
| seed      | `20-cloudstack-seed.sh`    | yes — skips if a zone already exists |
| k3d       | `30-k3d-up.sh`             | yes — skips if cluster already exists |
| rancher   | Helm `upgrade --install`   | yes         |
| teardown  | `99-teardown.sh`           | yes         |
