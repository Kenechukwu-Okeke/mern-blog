#!/usr/bin/env bash
# DAST against a running test stack: passive baseline, then an authenticated API scan.
# Fails on any Medium or High alert. Run only against an environment you own.
set -euo pipefail
cd "$(dirname "$0")/../.."
IMAGE=ghcr.io/zaproxy/zaproxy:stable@sha256:fe2488fefce791fb4cb8588a19b0a3b055f50c66fb6fb729e0f91e3a2c9d88d8
TARGET=http://localhost:8080
mkdir -p reports/zap && chmod 777 reports/zap
cp security/zap/openapi.yaml reports/zap/openapi.yaml

token=$(jq -n --rawfile e secrets/admin_email --rawfile p secrets/admin_password '{email:$e,password:$p}' |
  curl -fsS -H 'Content-Type: application/json' -d @- "$TARGET/api/users/login" | jq -er .token)
export ZAP_AUTH_HEADER_VALUE="Bearer $token"

run() { docker run --rm --network host -v "$PWD/reports/zap:/zap/wrk:rw" "$@"; }
# -I: warnings do not set the exit code; the gate below decides.
run "$IMAGE" zap-baseline.py -t "$TARGET" -I -J baseline.json -r baseline.html
run -e ZAP_AUTH_HEADER_VALUE "$IMAGE" zap-api-scan.py -t openapi.yaml -f openapi -I -J api.json -r api.html

failed=0
for r in baseline api; do
  echo "== $r"
  jq -r '.site[].alerts[] | "\(.riskdesc) | \(.name)"' "reports/zap/$r.json"
  # Accepted risks stop counting once their expiry date passes.
  n=$(jq --slurpfile ok security/zap/accepted.json --arg today "$(date +%F)" \
    '($ok[0] | map(select(.expires >= $today) | .name)) as $accepted
     | [.site[].alerts[] | select((.riskcode|tonumber) >= 2 and (.name | IN($accepted[]) | not))] | length' "reports/zap/$r.json")
  [ "$n" -eq 0 ] || failed=1
done
[ "$failed" -eq 0 ] || { echo "DAST gate failed: Medium or High alerts found" >&2; exit 1; }
echo "DAST gate passed"
