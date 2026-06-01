#!/usr/bin/env bash
# Create the k3d cluster that will host Rancher (this is Rancher's "upstream" cluster).
source "$(dirname "$0")/lib.sh"

cluster="${K3D_CLUSTER_NAME}"
cfg="${REPO_ROOT}/k3d/cluster.yaml"

if k3d cluster list -o json | jq -e --arg n "$cluster" '.[] | select(.name==$n)' >/dev/null 2>&1; then
  ok "k3d cluster '${cluster}' already exists — skipping create."
else
  info "Creating k3d cluster '${cluster}' from k3d/cluster.yaml"
  k3d cluster create --config "$cfg"
fi

# Make sure kubectl is pointed at the new cluster.
kubectl config use-context "k3d-${cluster}" >/dev/null

# Wait for nodes to be Ready.
wait_for "k3d nodes Ready" 120 3 \
  bash -c "kubectl get nodes --no-headers | awk '{print \$2}' | grep -qE '^Ready$' && \
           ! kubectl get nodes --no-headers | awk '{print \$2}' | grep -vE '^Ready$'"

ok "k3d cluster '${cluster}' is up. Context: k3d-${cluster}"
kubectl get nodes
