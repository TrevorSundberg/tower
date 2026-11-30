#!/bin/bash
# Run at the source root with the extracted packet in build/evidence.
set -euo pipefail
export PATH="$(llvm-config-19 --bindir):$PATH"
root=$PWD
for variant in reference control; do
  work=$PWD/build/oracle-replay/$variant
  mkdir -p "$work"
  src=$PWD/scaffolding/examples/shader_vertex_color/webgpu/fixture.tower
  if test "$variant" = control; then src=$PWD/build/evidence/inputs/incomplete-oracle.tower; fi
  bootstrap/linux-x64/towerc "$src" --library --jobs 1 --emit llvm-optimized -o "$work/fixture.ll"
  llc -relocation-model=pic -filetype=obj "$work/fixture.ll" -o "$work/fixture.o"
  clang -Wl,--gc-sections "$work/fixture.o" build/final-tools/guest-host-library.o -latomic -o "$work/fixture"
  (cd "$work" && ./fixture)
done
cmp build/oracle-replay/reference/original.rgba build/evidence/reference/original.rgba
cmp build/oracle-replay/reference/swapped.rgba build/evidence/reference/swapped.rgba
cat build/oracle-replay/control/{original,swapped}.rgba | cmp - build/evidence/reference/native-incomplete.rgba
for f in colors.bin positions.bin; do cmp "build/oracle-replay/reference/$f" "scaffolding/examples/shader_vertex_color/webgpu/$f"; done
