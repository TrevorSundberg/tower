#!/usr/bin/env bash
# Run at Tower repository root. Keep this shell boundary limited to tool transport.
set -euxo pipefail
compiler=bootstrap/linux-x64/towerc
runtime=bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll
src=scaffolding/library/graphics/vulkan/readback_fixture.tower
sdk=${TOWER_SDK_ROOT:-/}
lib="$sdk/usr/lib/x86_64-linux-gnu"
out=${READBACK_BUILD:-$(mktemp -d)}
mkdir -p "$out"
(cd bootstrap/linux-x64 && sha256sum --check --status SHA256SUMS)
"$compiler" "$src" --library --jobs 1 -o "$out/fixture.o"
opt-19 -passes=internalize,globaldce \
  -internalize-public-api-list=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_trap \
  "$runtime" -o "$out/runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$out/runtime.bc" -o "$out/runtime.o"
"$compiler" --link-executable "$out/fixture.o" --link "$out/runtime.o" \
  --link "$lib/libvulkan.so.1" --link "$lib/libatomic.so.1" \
  --sysroot "$sdk" -o "$out/readback_fixture"
"$out/readback_fixture" "${1:-0}"
