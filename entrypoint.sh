#!/bin/sh
set -e

CONFIG=/data/flamenco-manager.yaml

# Write a starter config on first run so the manager skips the setup wizard.
# After that, edit /data/flamenco-manager.yaml directly (or via the web UI);
# it is never overwritten.
if [ ! -f "$CONFIG" ]; then
  echo "[entrypoint] No config found, writing $CONFIG"
  cat > "$CONFIG" <<YAML
_meta:
  version: 3
manager_name: "${FLAMENCO_MANAGER_NAME}"
database: flamenco-manager.sqlite
listen: "${FLAMENCO_LISTEN}"
autodiscoverable: ${FLAMENCO_AUTODISCOVERABLE}
local_manager_storage_path: /data/flamenco-manager-storage
shared_storage_path: "${FLAMENCO_SHARED_STORAGE}"
shaman:
  enabled: ${FLAMENCO_SHAMAN_ENABLED}
task_timeout: 10m0s
worker_timeout: 1m0s
blocklist_threshold: 3
task_fail_after_softfail_count: 3
variables:
  blender:
    values:
      - platform: linux
        value: "${FLAMENCO_BLENDER_LINUX}"
      - platform: windows
        value: "${FLAMENCO_BLENDER_WINDOWS}"
      - platform: darwin
        value: "${FLAMENCO_BLENDER_DARWIN}"
  blenderArgs:
    values:
      - platform: all
        value: -b -y
YAML
fi

# Flamenco resolves a *relative* local_manager_storage_path next to the
# executable (/opt/flamenco), not the working dir. Pin it to the /data volume,
# fixing configs written by older versions of this image.
sed -i -E 's#^(local_manager_storage_path:)[[:space:]]*"?(\./)?flamenco-manager-storage"?[[:space:]]*$#\1 /data/flamenco-manager-storage#' "$CONFIG"

mkdir -p /data/flamenco-manager-storage

# Drop privileges to PUID:PGID (TrueNAS "apps" user is 568:568)
if [ "$(id -u)" = "0" ]; then
  chown -R "${PUID}:${PGID}" /data
  exec gosu "${PUID}:${PGID}" "$@"
fi
exec "$@"
