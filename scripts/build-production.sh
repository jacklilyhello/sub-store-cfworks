#!/usr/bin/env bash
set -euo pipefail
# Build official pinned source without passing the deployment credential to subprocesses.
env -u CLOUDFLARE_API_TOKEN -u CF_API_TOKEN -u CLOUDFLARE_API_KEY bash scripts/prepare.sh
env -u CLOUDFLARE_API_TOKEN -u CF_API_TOKEN -u CLOUDFLARE_API_KEY npm install --no-package-lock
env -u CLOUDFLARE_API_TOKEN -u CF_API_TOKEN -u CLOUDFLARE_API_KEY npm run build -- --strict
env -u CLOUDFLARE_API_TOKEN -u CF_API_TOKEN -u CLOUDFLARE_API_KEY node scripts/smoke-production.mjs
node scripts/configure-production.mjs
