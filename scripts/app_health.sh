#!/usr/bin/env bash
set -euo pipefail

URL="${1:-http://127.0.0.1:4499/}"
HTTP_CODE="$(curl --silent --show-error --output /dev/null \
  --write-out '%{http_code}' --connect-timeout 5 --max-time 10 "$URL" 2>/dev/null || true)"

if [[ "$HTTP_CODE" =~ ^2[0-9][0-9]$ ]]; then
  echo "UP: $URL returned HTTP $HTTP_CODE"
  exit 0
else
  echo "DOWN: $URL returned HTTP ${HTTP_CODE:-000}"
  exit 1
fi
