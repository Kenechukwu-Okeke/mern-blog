#!/usr/bin/env bash
# Random local-only secrets for Docker Compose. Vault replaces these in the cluster.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -e secrets ] && { echo "secrets/ already exists; delete it to regenerate" >&2; exit 1; }
mkdir -m 700 secrets
rand() { head -c 32 /dev/urandom | base64 | tr -d '/+=\n' | head -c 32; }
mongo_password=$(rand)
printf '%s' "$mongo_password" > secrets/mongo_root_password
printf 'mongodb://root:%s@mongo:27017/blog?authSource=admin' "$mongo_password" > secrets/mongo_uri
rand > secrets/jwt_secret
printf 'admin@example.com' > secrets/admin_email
rand > secrets/admin_password
# The directory is private; the files must be readable by the non-root container users.
chmod 644 secrets/*
echo "Created secrets/ (ignored by git)"
