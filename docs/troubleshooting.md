# Troubleshooting

## CloudStack simulator never goes healthy

The simulator needs 2–4 min on the first boot to seed its embedded MySQL and start Tomcat. `make cloudstack` waits up to 6 minutes for `/client/` and another 3 for the API.

Check what it's doing:

```bash
docker compose logs -f cloudstack
```

Common causes:
- **Not enough RAM.** Docker Desktop default is often 4 GB; raise to ≥ 6 GB.
- **Port 8080 already in use.** Either stop the other process or set `CLOUDSTACK_HOST_PORT=8081` in `.env`.
- **Image pull failed.** `docker pull apache/cloudstack-simulator:4.19.1.0` manually to see the real error.

If the container is up but healthcheck fails, exec in and curl from inside:

```bash
docker exec -it cloudstack-simulator curl -v http://localhost:5050/client/
```

## Zone deployment (`make seed`) fails

The seed script runs marvin's `deployDataCenter.py` inside the container. Failure modes:

- **`No such file or directory: tools/marvin/marvin/deployDataCenter.py`** — the image you pinned doesn't ship marvin at that path. Inspect with `docker exec -it cloudstack-simulator find / -name deployDataCenter.py 2>/dev/null` and adjust `scripts/20-cloudstack-seed.sh`.
- **API rejects the call** — mgmt server isn't fully up yet. Re-run `make seed`; it's idempotent.
- **Wrong config file** — set `CLOUDSTACK_ZONE_CONFIG=basic.cfg` (or another option from <https://github.com/apache/cloudstack/tree/main/setup/dev>) in `.env`.

## k3d cluster creation hangs

```bash
k3d cluster delete rancher-upstream
docker network prune -f
make k3d
```

Docker Desktop on Windows occasionally leaves stale networks behind after a sleep/wake cycle; the prune fixes it.

## Rancher pod stuck in `CrashLoopBackOff` / `Init`

```bash
kubectl --context k3d-rancher-upstream -n cattle-system describe pod -l app=rancher
kubectl --context k3d-rancher-upstream -n cattle-system logs -l app=rancher --tail=200
```

Most common cause: cert-manager wasn't ready when Rancher tried to read its TLS secret. Re-run:

```bash
kubectl -n cert-manager rollout status deploy/cert-manager-webhook
make rancher
```

## Browser shows `ERR_CERT_AUTHORITY_INVALID` for rancher.localhost

Expected — we use a self-signed cert for dev. Click through the warning, or trust the CA from the `tls-rancher-ingress` secret:

```bash
kubectl -n cattle-system get secret tls-rancher-ingress -o jsonpath='{.data.ca\.crt}' | base64 -d > rancher-ca.crt
# then import rancher-ca.crt into your OS / browser trust store
```

## `rancher.localhost` doesn't resolve

Add the hosts entry (see [getting-started.md](getting-started.md#2-add-the-hosts-entry)). Or change `RANCHER_HOSTNAME` in `.env` to something already in DNS.

## "Permission denied" running scripts on Windows

Use **Git Bash** or **WSL 2**. PowerShell will not run `.sh` files. If you cloned via Windows Git, the execute bit may be missing:

```bash
chmod +x scripts/*.sh
```

## Wiring Rancher to CloudStack

Not done by this scaffold. If you want Rancher to provision nodes into the simulator:

1. Enable Rancher's CloudStack node driver: **Cluster Management → Drivers → Node Drivers → CloudStack → Activate**.
2. Create credentials pointing at `http://host.docker.internal:8080/client/api` with the admin API key/secret from CloudStack (User profile → API keys).
3. Note: the simulator's network/template/serviceOffering IDs differ per zone config — generate them via the API after seeding before creating a node template.

## Clean slate

```bash
make purge
docker volume prune -f
k3d cluster delete --all
```
