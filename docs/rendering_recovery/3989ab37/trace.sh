#!/bin/bash
set -euo pipefail
parent=$(pwd -P)
cd "evidence/$1"
LD_LIBRARY_PATH=$parent/book/usr/lib/x86_64-linux-gnu "$parent/book/usr/bin/gfxrecon-convert" window.gfxr >conversion.log 2>&1
extents=$(awk -F= '/^swapchain_width=/{w=$2}/^swapchain_height=/{print "["w","$2"]"}' window.log | jq -sc '.')
jq -es --argjson extents "$extents" -f ../trace.jq window.jsonl >trace-summary.json
