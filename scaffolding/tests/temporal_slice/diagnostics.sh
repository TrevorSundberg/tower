#!/usr/bin/env bash
# Use the same diagnostic literal and ordinary compiler as the decimal sweep.
set -euo pipefail
if [[ ${1:-} != --compiler || $# != 5 ]]; then
    echo 'Usage: diagnostics.sh --compiler BUILD TOWER NEW_DIRECTORY COUNT' >&2
    exit 2
fi
t=$(realpath -e -- "$(dirname "$0")")
exec bash "$t/sweep.sh" "$2" "$3" "$4" decimal "$5" "$t/diagnostic_guest.tower" 55296 20000
