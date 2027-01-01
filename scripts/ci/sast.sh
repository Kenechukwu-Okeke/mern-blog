#!/usr/bin/env bash
# SAST gate: any ERROR or WARNING finding fails.
set -euo pipefail
cd "${1:-$(dirname "$0")/../..}"
mkdir -p reports
semgrep scan --metrics=off --error --severity ERROR --severity WARNING \
  --config security/semgrep/rules.yml \
  --config p/javascript --config p/nodejs --config p/expressjs --config p/react \
  --config p/dockerfile --config p/docker-compose --config p/github-actions \
  --exclude docs --exclude dist --exclude reports \
  --json-output=reports/semgrep.json --sarif-output=reports/semgrep.sarif
