#!/usr/bin/env bash
# Verify the local machine has everything we need before starting.
source "$(dirname "$0")/lib.sh"

info "Preflight checks"

require_cmd docker
require_cmd k3d
require_cmd kubectl
require_cmd helm
require_cmd curl
require_cmd jq

# Docker daemon reachable?
docker info >/dev/null 2>&1 || die "Docker daemon is not reachable. Start Docker Desktop / dockerd and retry."

# Compose v2 available?
docker compose version >/dev/null 2>&1 || die "Docker Compose v2 plugin missing. Install Docker Desktop ≥ 4.x or the compose plugin."

# Helm version
helm_major="$(helm version --short | sed -E 's/^v?([0-9]+).*/\1/')"
[[ "$helm_major" -ge 3 ]] || die "Helm v3+ required."

# k3d version
k3d_ver="$(k3d version | awk '/k3d version/ {print $3}' | sed 's/^v//')"
log "k3d $k3d_ver, helm $(helm version --short), docker $(docker version -f '{{.Client.Version}}')"

# Free RAM heuristic — recommend ≥ 6 GB total available.
if command -v free >/dev/null 2>&1; then
  ram_gb="$(free -g | awk '/^Mem:/ {print $2}')"
  if (( ram_gb < 6 )); then
    warn "Only ${ram_gb} GB RAM detected. CloudStack + Rancher + k3d wants ≥ 6 GB."
  fi
fi

# rancher.localhost in /etc/hosts? (or whatever the user set RANCHER_HOSTNAME to)
if ! getent hosts "${RANCHER_HOSTNAME}" >/dev/null 2>&1 && \
   ! grep -qE "[[:space:]]${RANCHER_HOSTNAME}([[:space:]]|$)" /etc/hosts 2>/dev/null; then
  warn "'${RANCHER_HOSTNAME}' does not resolve. Add this line to /etc/hosts (or C:\\Windows\\System32\\drivers\\etc\\hosts):"
  printf "    127.0.0.1 %s\n" "${RANCHER_HOSTNAME}"
fi

ok "Preflight passed"
