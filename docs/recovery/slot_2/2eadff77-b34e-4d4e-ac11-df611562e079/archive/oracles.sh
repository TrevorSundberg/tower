#!/bin/bash
set -euxo pipefail
source .lsan/out/env.sh
src=$w/release/scaffolding
sc=$src/examples/shader_vertex_color
mkdir -p "$w/oracle"
cd "$w/oracle"
sed -e 's/FrameWidth: i32 = 64/FrameWidth: i32 = 192/' -e 's/FrameHeight: i32 = 32/FrameHeight: i32 = 96/' "$sc/webgpu/fixture.tower" > "$sc/webgpu/resized_fixture.tower"
"$tc" "$sc/webgpu/resized_fixture.tower" --foundation "$src/foundation.tower" --library --emit llvm-optimized -o flat.ll
llc -relocation-model=pic -filetype=obj flat.ll -o flat.o
cc -Wl,--gc-sections flat.o "$root/input/window/runtime.o" -o flat
./flat
for state in original swapped; do
 { printf 'P7\nWIDTH 192\nHEIGHT 96\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n'; cat "$state.rgba"; } | pamchannel 0 1 2 | pamtopnm -assume > "$state.ppm"
done
sed -e 's/var edited = resized ||/var edited = resized ||/' -e '/var edited = /a\    if strcmp(argv[1], "resized_original") == 0 { resized = true; edited = false; }' -e 's/if !edited \&\& strcmp/if !edited \&\& !resized \&\& strcmp/' "$sc/window_pixels.tower" > "$sc/resized_pixels.tower"
"$tc" "$sc/resized_pixels.tower" --foundation "$src/foundation.tower" --library --emit llvm-optimized -o perspective.ll
llc -relocation-model=pic -function-sections -data-sections -filetype=obj perspective.ll -o perspective.o
cc -Wl,--gc-sections perspective.o "$root/input/window/runtime.o" -o perspective
