#!/bin/sh
# Probe the Manager at whatever address flamenco-manager.yaml says it listens on.
CONFIG=/data/flamenco-manager.yaml
listen=$(sed -n 's/^listen:[[:space:]]*//p' "$CONFIG" 2>/dev/null | tr -d '"'"'" | tr -d '[:space:]')
[ -n "$listen" ] || listen="${FLAMENCO_LISTEN:-:8080}"
host=${listen%:*}
port=${listen##*:}
case "$host" in
  ""|"0.0.0.0"|"[::]"|"::") host=127.0.0.1 ;;
esac
exec curl -fsS -o /dev/null --max-time 4 "http://${host}:${port}/api/v3/version"
