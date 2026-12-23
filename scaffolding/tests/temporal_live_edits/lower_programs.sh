#!/usr/bin/env bash
# CTest supplies a private build directory. Tower owns the corpus and checks.
set -euo pipefail
runner=("$1" "$2" "$2/tests/temporal_entry_guest.tower")
"$3" "$2/tests/temporal_live_edits/project.tower" -o ./live-edit-project
TOWERC="$3" CC="$4" ./live-edit-project
"${runner[@]}" native program
