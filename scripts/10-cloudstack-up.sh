#!/usr/bin/env bash
# Bring up the CloudStack simulator and wait until the management server is healthy.
source "$(dirname "$0")/lib.sh"

info "Starting CloudStack simulator (image: ${CLOUDSTACK_IMAGE}:${CLOUDSTACK_TAG})"
(cd "$REPO_ROOT" && docker compose up -d)

# The image takes 2–3 minutes to boot Tomcat + MySQL + mgmt server on a laptop.
check_health() {
  curl -fsS "http://localhost:${CLOUDSTACK_HOST_PORT}/client/" >/dev/null
}
wait_for "CloudStack UI on http://localhost:${CLOUDSTACK_HOST_PORT}/client/" 360 5 check_health

# Verify the API is also up (the UI can serve before the API is fully ready).
check_api() {
  curl -fsS "http://localhost:${CLOUDSTACK_HOST_PORT}/client/api?command=listCapabilities&response=json" \
    | jq -e '.listcapabilitiesresponse.capability' >/dev/null
}
wait_for "CloudStack API listCapabilities" 180 5 check_api

ok "CloudStack simulator is up at http://localhost:${CLOUDSTACK_HOST_PORT}/client/  (admin/password)"
