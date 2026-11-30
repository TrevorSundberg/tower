#!/usr/bin/env bash
set -euo pipefail
d=$PWD/build/probe; root=$PWD/scaffolding
"$PWD/bootstrap/linux-x64/towerc" "$root/examples/vulkan_generated_draw/check_frames.tower" --bedrock "$root/bedrock.tower" --foundation "$root/foundation.tower" --library --jobs 1 --emit llvm-optimized -o "$d/native/check.ll"
llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj "$d/native/check.ll" -o "$d/native/check.o"
cc -Wl,--gc-sections "$d"/native/{check,runtime}.o -lm -o "$d/native/check"
mkdir "$d/evidence/intel-replay"
cd "$d/native/generated_draw"
for run in {0..7}; do
    python3 -c 'import sys,zipfile;z=zipfile.ZipFile(sys.argv[1]);m=next(n for n in z.namelist() if n.startswith("report/"+sys.argv[2]+"-") and n.endswith("/frames.bin"));sys.stdout.buffer.write(z.read(m))' "$d/intel.zip" "$run" >"$d/input.frames"
    status=0
    "$d/native/check" "$d/input.frames" >"$d/evidence/intel-replay/$run.stdout" || status=$?
    echo "$status" >"$d/evidence/intel-replay/$run.exit"
    wc -c <"$d/input.frames" >>"$d/evidence/intel-replay/sizes"
    sha256sum "$d/input.frames" >>"$d/evidence/intel-replay/digests"
    if [[ $run == 6 ]]; then test "$status" = 0; else test "$status" = 1; fi
done
rm "$d/input.frames"
