#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
mkdir -p "$R/row-fixture"; cd "$R/row-fixture"
(cd "$E/oracle"; sha256sum -c fixture-source.sha256)
"$P/towerc" "$E/oracle/guards.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu --bedrock "$P/window_source/bedrock.tower" --foundation "$P/window_source/foundation.tower" --emit llvm-optimized -o guards.ll
llc -relocation-model=pic -function-sections -data-sections -filetype=obj guards.ll -o guards.o
clang-19 -Wl,--gc-sections guards.o -o guards
./guards
