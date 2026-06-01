#!/usr/bin/env bash
# Deploy a simulated zone into CloudStack using marvin's deployDataCenter.py.
# Idempotent: skips if at least one zone already exists.
source "$(dirname "$0")/lib.sh"

container="${CLOUDSTACK_CONTAINER_NAME}"
zone_cfg="${CLOUDSTACK_ZONE_CONFIG:-advanced.cfg}"

info "Seeding simulated zone using ${zone_cfg}"

# Already seeded? listZones returns count > 0.
existing="$(curl -fsS "http://localhost:${CLOUDSTACK_HOST_PORT}/client/api?command=listZones&response=json" \
  | jq -r '.listzonesresponse.count // 0')"
if [[ "$existing" -gt 0 ]]; then
  ok "Found ${existing} zone(s) already deployed — skipping seed."
  exit 0
fi

# The simulator image ships marvin and the dev configs at:
#   /root/tools/marvin/marvin/deployDataCenter.py
#   /root/setup/dev/${zone_cfg}
docker exec -i "$container" bash -c "
  set -e
  cd /root
  python tools/marvin/marvin/deployDataCenter.py -i setup/dev/${zone_cfg}
" || die "Zone deployment failed. Check 'docker logs ${container}' and 'docs/troubleshooting.md'."

ok "Simulated zone deployed (${zone_cfg})"
