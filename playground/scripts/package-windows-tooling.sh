#!/usr/bin/env bash
# Build the inputs for the MSVC and D3D12 checks on the Linux release executor.
set -euo pipefail
[[ $# == 1 ]] || { echo 'Usage: package-windows-tooling.sh NEW_STAGE' >&2; exit 2; }
stage=$(realpath -m "$1")
mkdir "$stage"
cd "$(dirname "$0")/../.."
repo=$PWD
revision=$(git rev-parse --verify HEAD)
native=${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}
bin=$("${LLVM_CONFIG:-llvm-config-19}" --bindir)
export PATH="$bin:$PATH" TOWER_SHADER_COMPILER="$native/towerc"
out=$stage/cases
mkdir "$out"
(
    cd "$out"
    "$native/tower-driver-tests" --c-backend "$native/towerc" "$repo/scaffolding" \
        "$bin/clang" "$(command -v gcc)" "$bin/clang++" "$(command -v g++)"
)
flags=(--foundation scaffolding/foundation.tower --bedrock scaffolding/bedrock.tower --target x86_64-pc-windows-msvc)
tc=bootstrap/linux-x64/towerc
"$tc" scaffolding/tests/driver_windows_unit.tower "${flags[@]}" --library -o "$out/driver.obj"
"$tc" scaffolding/tests/driver_standalone.tower "${flags[@]}" --library -o "$out/standalone.obj"
"$tc" scaffolding/library/bytes.tower "${flags[@]}" --library -o "$out/bytes.obj"
"$tc" scaffolding/tests/guest_windows_library.tower "${flags[@]}" --library --emit llvm -o "$out/runtime_unbound.ll"
"$native/runtime_bind" "$out/runtime_unbound.ll" "$out/runtime.ll" \
    guest_runtime_allocate tower_allocate guest_runtime_reallocate tower_reallocate guest_runtime_deallocate tower_deallocate \
    guest_runtime_float_binary tower_strict_float_binary guest_runtime_float_convert tower_strict_float_convert \
    guest_runtime_float_from_integer tower_strict_float_from_integer guest_runtime_float_to_integer tower_strict_float_to_integer \
    guest_runtime_float_print tower_strict_float_print --declare guest_runtime_output tower_print guest_runtime_print tower_print \
    guest_runtime_trap tower_trap guest_runtime_copy memcpy guest_runtime_move memmove guest_runtime_fill memset --exports private
clang_flags=(--target=x86_64-pc-windows-msvc -O2 -ffreestanding -fno-builtin -mllvm -disable-loop-idiom-all)
"$bin/clang" "${clang_flags[@]}" -fno-stack-protector -c "$out/runtime.ll" -o "$out/runtime.obj"
"$tc" scaffolding/tests/d3d12/clear.tower "${flags[@]}" --emit object --jobs 1 -o "$out/d3d12_clear.obj"
"$bin/clang" "${clang_flags[@]}" -c bootstrap/linux-x64/share/tower/runtime-windows-x64.ll -o "$out/d3d12_runtime.obj"
bash scaffolding/tests/d3d12/prepare_indirect.sh "$out"
bash scaffolding/tests/d3d12/prepare_direct.sh "$out"
mkdir "$out/vertex"
make -C "$out/vertex" -f "$repo/scaffolding/tests/d3d12/vertex.mk"

sdk=$stage/word-shader-sdk
mkdir "$sdk"
curl -fLsS --retry 3 https://github.com/microsoft/DirectXShaderCompiler/releases/download/v1.8.2505.1/linux_dxc_2025_07_14.x86_64.tar.gz -o "$sdk/dxc.tar.gz"
(cd "$sdk" && echo 'f2213da1fc99dc8778c8823078e16ba97c7f80f86a1d4520ab1adf4b462bc48c  dxc.tar.gz' | sha256sum --check)
tar -xf "$sdk/dxc.tar.gz" -C "$sdk"
chmod +x "$sdk/bin/dxv"
for tool in spirv-as spirv-val spirv-cross; do ln -s "$(command -v "$tool")" "$sdk/bin/$tool"; done
bash scaffolding/tests/d3d12/prepare_words.sh "$out/words" "$sdk"
mkdir "$out/dxil" "$out/perspective"
"$tc" scaffolding/tests/d3d12/count_dispatch.tower "${flags[@]}" --jobs 1 --emit object \
    --depfile "$out/dxil/count_dispatch.obj.d" -o "$out/dxil/count_dispatch.obj"
"$tc" scaffolding/tests/d3d12/count_sample.tower "${flags[@]}" --jobs 1 --emit object --library \
    --depfile "$out/dxil/count_sample.obj.d" -o "$out/dxil/count_sample.obj"
perspective=(make -C "$out/perspective" -f "$repo/scaffolding/tests/d3d12/perspective.mk")
"${perspective[@]}" -j2 stock
"${perspective[@]}" -q -W "$repo/bootstrap/linux-x64/share/tower/runtime-windows-x64.ll" \
    perspective.obj perspective_provider.obj perspective_window.obj window_provider.obj perspective_desktop.obj

# Match the original upload selection. Leave host binaries and intermediate IR behind.
cd "$out"
shopt -s nullglob globstar
files=(*.obj *.c *.hlsl instance_vertex.spv *.reflect.json oracles/*.rgba oracles/*.bin guests/*.tower expected.json
       words/**/*.tower words/**/*.obj words/**/*.dxil words/**/*.manifest words/**/reflection.txt dxil/*.obj
       vertex/*.obj vertex/*.hlsl vertex/*.spv vertex/*.tower vertex/oracles/*.rgba
       perspective/*.obj perspective/**/*.spv perspective/**/*.hlsl)
if [[ -f cases.csv ]]; then files+=(cases.csv); fi
printf '%s\n' "$revision" > source-revision
sha256sum source-revision "${files[@]}" > SHA256SUMS
mkdir "$stage/handoff"
archive=windows-tooling-inputs-$revision.tar.gz
tar --sort=name --mtime=@0 --owner=0 --group=0 -czf "$stage/handoff/$archive" source-revision SHA256SUMS "${files[@]}"
(cd "$stage/handoff" && sha256sum "$archive" > "$archive.sha256")
