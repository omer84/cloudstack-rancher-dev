#!/usr/bin/env bash
# Tear down everything: Rancher / cert-manager / ingress / k3d cluster / CloudStack.
source "$(dirname "$0")/lib.sh"

info "Tearing down dev environment"

# k3d cluster (also removes Rancher, cert-manager, ingress-nginx with it).
if k3d cluster list -o json 2>/dev/null | jq -e --arg n "${K3D_CLUSTER_NAME}" '.[] | select(.name==$n)' >/dev/null 2>&1; then
  info "Deleting k3d cluster '${K3D_CLUSTER_NAME}'"
  k3d cluster delete "${K3D_CLUSTER_NAME}" || warn "k3d delete returned non-zero"
else
  log "k3d cluster '${K3D_CLUSTER_NAME}' not present"
fi

# CloudStack via compose (also removes the named volume by default? no — keep volume unless --volumes).
info "Stopping CloudStack simulator"
(cd "$REPO_ROOT" && docker compose down) || warn "compose down returned non-zero"

if [[ "${1:-}" == "--purge" ]]; then
  warn "--purge: removing CloudStack MySQL volume too"
  (cd "$REPO_ROOT" && docker compose down -v) || true
  rm -f "${REPO_ROOT}/rancher/bootstrap-password.txt"
fi

ok "Teardown complete"
