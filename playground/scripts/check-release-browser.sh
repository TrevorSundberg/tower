#!/usr/bin/env bash
# Both Linux scheduling modes run this frozen browser command on the packaged site.
set -euo pipefail
cd "$(dirname "$0")/.."
export TOWER_REQUIRE_BACKENDS=1
export PATH="${TOWER_EDITOR_NODE_BIN:-/opt/node-v22.23.5-linux-x64/bin}:$PATH"
exec node scripts/check-browser.mjs --set full "$@"
