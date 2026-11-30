#!/usr/bin/env bash
set -eu
bin=$1
logs=$2
# Save both output streams and the actual exit for accepted and rejected cases.
check() {
    local label=$1 want=$2 result
    shift 2
    if "$@" >"$logs/$label.log" 2>&1; then result=0; else result=$?; fi
    echo "exit=$result" >>"$logs/$label.log"
    if [ "$result" != "$want" ]; then cat "$logs/$label.log"; return 1; fi
}
check select-unavailable 1 "$bin" 99
check malformed-index 2 "$bin" invalid
check layer-unavailable 1 env VK_LAYER_PATH=/tmp/tower12/empty "$bin" 0
check software-accepted 0 env VK_ICD_FILENAMES=/tmp/tower12/lvp.json "$bin" 0
