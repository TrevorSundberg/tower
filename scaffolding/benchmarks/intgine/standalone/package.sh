#!/usr/bin/env bash
# Package the same managed host with both x64 native libraries.
set -euo pipefail
case_dir=scaffolding/benchmarks/intgine/standalone
out=${1:?Pass a fresh output directory}
mkdir "$out"
out=$(cd "$out" && pwd)
mkdir "$out/app"
bash "$case_dir/check.sh" "$out/check"
managed="$out/check/build/bin/Standalone/release"
cp "$managed"/Standalone.{dll,deps.json,runtimeconfig.json} "$out/check/libintgine_fixture.so" "$out/app/"
cp "$case_dir/README.md" "$out/check/17.in" "$out/check/corrected.in" "$out/app/"

"${TOWERC:-bootstrap/linux-x64/towerc}" "$case_dir/scene_abi.tower" --library --emit object \
    --target x86_64-pc-windows-msvc --cc "${CLANG:-clang-19}" -o "$out/scene.obj"
"${LLD_LINK:-lld-link-19}" /dll /noentry /nodefaultlib /noimplib /machine:x64 /Brepro \
    /export:intgine_fixture_v1_words /export:intgine_fixture_v1_init /export:intgine_fixture_v1_tick \
    "/out:$out/app/intgine_fixture.dll" "$out/scene.obj"
"${LLVM_READOBJ:-llvm-readobj-19}" --coff-imports --coff-exports "$out/app/intgine_fixture.dll" > "$out/pe.txt"
if grep -q '^Import {' "$out/pe.txt"; then
    echo 'Unexpected dependency in standalone Windows DLL' >&2
    cat "$out/pe.txt" >&2
    exit 1
fi
sed -n 's/^  Name: //p' "$out/pe.txt" | LC_ALL=C sort > "$out/exports.txt"
printf '%s\n' intgine_fixture_v1_init intgine_fixture_v1_tick intgine_fixture_v1_words | cmp - "$out/exports.txt"
(
    cd "$out/app"
    for input in 17 corrected; do
        "${DOTNET:-dotnet}" Standalone.dll native-check < "$input.in" > "$out/$input.bin"
        cmp "$out/$input.bin" "$out/check/$input.out"
    done
    sha256sum -- * > "$out/files.sha256"
)
(cd "$out" && sha256sum 17.bin corrected.bin > outputs.sha256)
cp "$out"/{files,outputs}.sha256 "$out/app/"
