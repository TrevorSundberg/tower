#!/bin/bash
set -euo pipefail
r=$(realpath "$1"); p="$r/game/Tower shaders"; s="$p/window_source"; sys=/usr/lib/x86_64-linux-gnu
export PATH="/usr/lib/llvm-19/bin:$PATH" LD_LIBRARY_PATH="$r/sys/usr/lib/x86_64-linux-gnu"
for f in Scrt1.o libatomic.so.1 libc.so.6; do ln -sf "$sys/$f" "$LD_LIBRARY_PATH/$f"; done
mkdir -p "$r/tmp"; export TMPDIR="$r/tmp"
SYSROOT="$r/sys" "$p/check_vsync"
(cd "$r/83/oracle"; sha256sum -c fixture-source.sha256)
for f in readback_oracle readback_rows; do git -C "$r/source" show "6d84c61a:scaffolding/library/graphics/vulkan/$f.tower" | cmp - "$r/83/oracle/$f.tower"; done
cd "$r/build"
for f in "$r/evidence/castle_rgb.tower" "$r/83/oracle/guards.tower"; do
 base=$(basename "$f" .tower)
 "$p/towerc" "$f" --library --jobs 1 --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" --target x86_64-unknown-linux-gnu --emit llvm-optimized -o "$base.ll"
 llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$base.ll" -o "$base.o"
 gcc -Wl,--gc-sections "$base.o" runtime.o -o "$base"
done
./guards
