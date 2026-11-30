#!/usr/bin/env bash
set -euo pipefail
d=$PWD/build/qualification; root=$PWD/scaffolding
"$PWD/bootstrap/linux-x64/towerc" "$root/examples/vulkan_generated_draw/check_frames.tower" --bedrock "$root/bedrock.tower" --foundation "$root/foundation.tower" --library --jobs 1 --emit llvm-optimized -o "$d/native/check.ll"
llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj "$d/native/check.ll" -o "$d/native/check.o"
cc -Wl,--gc-sections "$d"/native/{check,runtime}.o -lm -o "$d/native/check"
cd "$d/native/generated_draw"
for arch in arm64 x86_64; do
    zip="$d/evidence/prior-native/$arch.zip"
    reports="$d/evidence/prior-native/$arch-replay"
    mkdir "$reports"
    # Zip extraction is transport only. The ordinary Tower checker reads each native stream.
    python3 -c 'import zipfile,sys; print("\n".join(n for n in zipfile.ZipFile(sys.argv[1]).namelist() if n.startswith("report/") and n.endswith("/frames.bin") and "debugger/" not in n))' "$zip" >"$reports/entries"
    while IFS= read -r member; do
        path=${member%/frames.bin}
        name=${path##*/}
        python3 -c 'import zipfile,sys; sys.stdout.buffer.write(zipfile.ZipFile(sys.argv[1]).read(sys.argv[2]))' "$zip" "$member" >"$d/input.frames"
        status=0; "$d/native/check" "$d/input.frames" >"$reports/$name.stdout" || status=$?
        echo "$name $status $(wc -c <"$d/input.frames")" >>"$reports/results"
        expected=0
        if [[ $arch == x86_64 && $name != *-trace-split-fence && $name != *-staging-split-quiet-tag ]]; then expected=1; fi
        test "$status" = "$expected"
    done <"$reports/entries"
    test "$(wc -l <"$reports/results")" = 15
done
rm "$d/input.frames"
