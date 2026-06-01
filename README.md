# cloudstack-rancher-dev

A one-command local development environment that combines:

- **Apache CloudStack Simulator** — the upstream all-in-one image (`apache/cloudstack-simulator`) that simulates a hypervisor so you can develop against the CloudStack API without real infrastructure.
- **Rancher on k3d** — a [k3d](https://k3d.io) cluster acts as Rancher's **upstream** (a.k.a. "local") cluster. Rancher runs there, fronted by ingress-nginx with a cert-manager-issued self-signed cert.

Both stacks are independent — a developer can use either or both. Bring everything up with `make up`, tear it down with `make down`.

---

## Prerequisites

| Tool             | Min version | Install                                                                  |
| ---------------- | ----------- | ------------------------------------------------------------------------ |
| Docker + Compose | 24 / v2     | [Docker Desktop](https://docs.docker.com/desktop/)                       |
| k3d              | 5.6         | <https://k3d.io/#installation>                                           |
| kubectl          | 1.28        | <https://kubernetes.io/docs/tasks/tools/>                                |
| helm             | 3.12        | <https://helm.sh/docs/intro/install/>                                    |
| jq               | 1.6         | `brew install jq` / `apt install jq` / `choco install jq`                |
| Bash             | 4+          | Native on macOS/Linux. On Windows use **Git Bash** or **WSL 2**.         |

**Resources:** ≥ 6 GB free RAM, 4 CPUs, 20 GB free disk.

**Hosts file:** add `127.0.0.1 rancher.localhost` to `/etc/hosts`
(or `C:\Windows\System32\drivers\etc\hosts` on Windows). The preflight script reminds you if it's missing.

---

## Quick start

```bash
git clone https://github.com/<you>/cloudstack-rancher-dev.git
cd cloudstack-rancher-dev
cp .env.example .env          # optional; defaults are sensible
make up                       # ~5–8 min first time
```

After `make up` finishes you'll see something like:

```
  CloudStack Simulator   http://localhost:8080/client/    admin / password
  Rancher (on k3d)       https://rancher.localhost        admin / admin12345
  kubectl context        k3d-rancher-upstream
```

---

## Common commands

```bash
make up         # full stack up
make down       # tear down (keeps CloudStack DB volume)
make purge      # full teardown + delete CloudStack DB volume
make restart    # down then up
make status     # docker compose ps + k3d clusters + pods
make logs       # tail CloudStack logs
make help       # show all targets
```

You can also run individual stages, e.g. `make k3d` if CloudStack is already running.

---

## What's in the repo

```
cloudstack-rancher-dev/
├── docker-compose.yml          # CloudStack simulator
├── k3d/cluster.yaml            # k3d cluster definition (Rancher's upstream)
├── rancher/values.yaml         # Helm values for Rancher
├── scripts/                    # numbered, idempotent bash steps
│   ├── 00-preflight.sh
│   ├── 10-cloudstack-up.sh
│   ├── 20-cloudstack-seed.sh
│   ├── 30-k3d-up.sh
│   ├── 40-rancher-install.sh
│   ├── 50-info.sh
│   ├── 99-teardown.sh
│   └── lib.sh
├── docs/
│   ├── getting-started.md
│   ├── architecture.md
│   └── troubleshooting.md
├── .github/workflows/smoke.yml # CI: bring up, smoke-test, tear down
├── .env.example
├── Makefile
└── README.md
```

---

## Customizing

Most knobs live in `.env` (copied from `.env.example`):

- `CLOUDSTACK_TAG` — pin a different simulator image tag.
- `CLOUDSTACK_ZONE_CONFIG` — swap `advanced.cfg` for `basic.cfg` or one of the other simulator configs at <https://github.com/apache/cloudstack/tree/main/setup/dev>.
- `RANCHER_CHART_VERSION` — pin a different Rancher minor.
- `K3D_AGENTS` — change the agent count for the upstream cluster.

For deeper changes (k3d ports, Rancher resource limits) edit `k3d/cluster.yaml` and `rancher/values.yaml`.

---

## Docs

- [docs/getting-started.md](docs/getting-started.md) — first-time setup & sanity checks
- [docs/architecture.md](docs/architecture.md) — how the pieces fit together
- [docs/troubleshooting.md](docs/troubleshooting.md) — common failures & fixes

---

## License

This scaffold is released under the Apache License 2.0 (matching CloudStack upstream). The Apache CloudStack and Rancher images carry their own upstream licenses.
