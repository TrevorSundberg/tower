#!/usr/bin/env bash
# Preserve the original command line through the standalone Tower entry.
set -euo pipefail
case_dir=scaffolding/benchmarks/intgine/standalone
out=${1:?Pass a fresh output directory}
exec bash "$case_dir/check.sh" "$out" --package
