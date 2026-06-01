#!/usr/bin/env bash
# Print URLs, credentials and the kubectl context after `make up`.
source "$(dirname "$0")/lib.sh"

cat <<EOF

$(printf "%b" "${C_BOLD}=========================================================${C_RESET}")
  Dev environment is ready
$(printf "%b" "${C_BOLD}=========================================================${C_RESET}")

  CloudStack Simulator
    URL      : http://localhost:${CLOUDSTACK_HOST_PORT}/client/
    Username : admin
    Password : password
    API base : http://localhost:${CLOUDSTACK_HOST_PORT}/client/api

  Rancher (on k3d)
    URL      : https://${RANCHER_HOSTNAME}
    Bootstrap: ${RANCHER_BOOTSTRAP_PASSWORD}
    (cert is self-signed — your browser will warn the first time)

  kubectl
    Context  : k3d-${K3D_CLUSTER_NAME}
    Cluster  : kubectl --context k3d-${K3D_CLUSTER_NAME} get nodes

  Teardown : make down
  Status   : make status
  Logs     : make logs

EOF
