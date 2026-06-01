#!/usr/bin/env bash
# Install ingress-nginx, cert-manager, and Rancher into the k3d cluster.
source "$(dirname "$0")/lib.sh"

ctx="k3d-${K3D_CLUSTER_NAME}"
kubectl config use-context "$ctx" >/dev/null

# ---- Helm repos --------------------------------------------------------------
info "Adding Helm repos"
helm repo add jetstack       https://charts.jetstack.io                  >/dev/null 2>&1 || true
helm repo add rancher-stable "${RANCHER_REPO}"                            >/dev/null 2>&1 || true
helm repo add ingress-nginx  https://kubernetes.github.io/ingress-nginx   >/dev/null 2>&1 || true
helm repo update >/dev/null

# ---- ingress-nginx -----------------------------------------------------------
info "Installing ingress-nginx"
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  --namespace ingress-nginx --create-namespace \
  --set controller.service.type=ClusterIP \
  --set controller.hostPort.enabled=true \
  --set controller.hostPort.ports.http=80 \
  --set controller.hostPort.ports.https=443 \
  --set controller.kind=DaemonSet \
  --wait --timeout 5m

# ---- cert-manager ------------------------------------------------------------
info "Installing cert-manager ${CERT_MANAGER_VERSION}"
helm upgrade --install cert-manager jetstack/cert-manager \
  --namespace cert-manager --create-namespace \
  --version "${CERT_MANAGER_VERSION}" \
  --set crds.enabled=true \
  --wait --timeout 5m

# ---- Self-signed TLS for rancher.localhost ----------------------------------
# Create a CA-style self-signed issuer, then a cert in cattle-system that
# Rancher's Ingress will consume (ingress.tls.source=secret).
kubectl create namespace cattle-system >/dev/null 2>&1 || true

info "Creating self-signed issuer + Rancher TLS cert"
kubectl apply -f - <<EOF
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: selfsigned-issuer
spec:
  selfSigned: {}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: tls-rancher-ingress
  namespace: cattle-system
spec:
  secretName: tls-rancher-ingress
  duration: 8760h
  renewBefore: 360h
  commonName: ${RANCHER_HOSTNAME}
  dnsNames:
    - ${RANCHER_HOSTNAME}
  issuerRef:
    name: selfsigned-issuer
    kind: ClusterIssuer
EOF

# Wait for the cert secret to materialize.
wait_for "TLS secret cattle-system/tls-rancher-ingress" 120 3 \
  kubectl -n cattle-system get secret tls-rancher-ingress

# ---- Rancher -----------------------------------------------------------------
info "Installing Rancher ${RANCHER_CHART_VERSION} (hostname=${RANCHER_HOSTNAME})"
helm upgrade --install rancher rancher-stable/rancher \
  --namespace cattle-system \
  --version "${RANCHER_CHART_VERSION}" \
  --values "${REPO_ROOT}/rancher/values.yaml" \
  --set hostname="${RANCHER_HOSTNAME}" \
  --set bootstrapPassword="${RANCHER_BOOTSTRAP_PASSWORD}" \
  --wait --timeout 15m

# Persist the bootstrap password to a local file (gitignored) for the dev.
echo "${RANCHER_BOOTSTRAP_PASSWORD}" > "${REPO_ROOT}/rancher/bootstrap-password.txt"
chmod 600 "${REPO_ROOT}/rancher/bootstrap-password.txt" 2>/dev/null || true

# Wait for the Rancher Deployment to roll out.
kubectl -n cattle-system rollout status deploy/rancher --timeout=10m

ok "Rancher is up at https://${RANCHER_HOSTNAME}"
