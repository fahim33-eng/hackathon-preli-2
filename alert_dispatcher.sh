#!/usr/bin/env bash

set -euo pipefail

PROM_URL="${PROM_URL:-http://localhost:9090}"
LOG_FILE="${LOG_FILE:-./alert-dispatch.log}"
INTERVAL="${INTERVAL:-15}"
RUN_ONCE=0

usage() {
  cat <<EOF
Usage: $0 [--once]

Poll the Prometheus alerts API and append active alerts to a local log file.

Environment variables:
  PROM_URL   Base URL for Prometheus (default: http://localhost:9090)
  LOG_FILE   Destination log file (default: ./alert-dispatch.log)
  INTERVAL   Polling interval in seconds (default: 15)
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --once)
      RUN_ONCE=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage
      exit 1
      ;;
  esac
done

poll_once() {
  local timestamp
  timestamp="$(date --iso-8601=seconds)"
  local response
  if ! response="$(curl -sf "${PROM_URL}/api/v1/alerts")"; then
    echo "${timestamp} | ERROR | Failed to reach Prometheus at ${PROM_URL}" >> "${LOG_FILE}"
    return
  fi

  if [[ -z "${response}" ]]; then
    echo "${timestamp} | ERROR | Empty response from Prometheus alerts endpoint at ${PROM_URL}" >> "${LOG_FILE}"
    return
  fi

  printf '%s' "${response}" | python3 - "$timestamp" "$PROM_URL" "$LOG_FILE" <<'PY'
import json
import sys
from pathlib import Path

timestamp, prom_url, log_file = sys.argv[1:]
try:
    payload = json.load(sys.stdin)
except json.JSONDecodeError as exc:
    Path(log_file).open("a").write(
        f"{timestamp} | ERROR | Failed to decode JSON from {prom_url}: {exc}\n"
    )
    sys.exit(0)

status = payload.get("status")
if status != "success":
    Path(log_file).open("a").write(f"{timestamp} | ERROR | Unexpected status from {prom_url}: {status}\n")
    sys.exit(0)

alerts = payload.get("data", {}).get("alerts", [])
if not alerts:
    Path(log_file).open("a").write(f"{timestamp} | INFO | No active alerts\n")
    sys.exit(0)

with Path(log_file).open("a") as fh:
    for alert in alerts:
        labels = alert.get("labels", {})
        annotations = alert.get("annotations", {})
        name = labels.get("alertname", "unknown")
        severity = labels.get("severity", "n/a")
        summary = annotations.get("summary", "")
        description = annotations.get("description", "")
        state = alert.get("state", "unknown")
        starts_at = alert.get("startsAt", "n/a")
        fh.write(
            f"{timestamp} | ALERT | {name} | severity={severity} | state={state} | starts_at={starts_at} | "
            f"summary={summary} | description={description}\n"
        )
PY
}

while true; do
  poll_once
  if [[ "${RUN_ONCE}" -eq 1 ]]; then
    break
  fi
  sleep "${INTERVAL}"
done

