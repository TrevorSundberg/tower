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
jobs=${TOWER_BUILD_JOBS:-4}
[[ $jobs =~ ^[1-9][0-9]{0,8}$ ]] || { echo 'TOWER_BUILD_JOBS must be a positive integer' >&2; exit 2; }

prepare_graphics() (
    # GNU Make puts inherited variable overrides after " -- ".
    inherited=" ${MAKEFLAGS:-} "
    options=${inherited%% -- *}
    export MAKEFLAGS="${options} -j1${inherited#"$options"}"
    flags=(--jobs 1 --foundation scaffolding/foundation.tower --bedrock scaffolding/bedrock.tower --target x86_64-pc-windows-msvc)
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
    # Match target_pack.tower for the two distributed runtime objects' COFF timestamps.
    clang_flags=(--target=x86_64-pc-windows-msvc -O2 -ffreestanding -fno-builtin -mllvm -disable-loop-idiom-all
                 -mno-incremental-linker-compatible)
    "$bin/clang" "${clang_flags[@]}" -fno-stack-protector -c "$out/runtime.ll" -o "$out/runtime.obj"
    "$tc" scaffolding/tests/d3d12/clear.tower "${flags[@]}" --emit object -o "$out/d3d12_clear.obj"
    "$bin/clang" "${clang_flags[@]}" -c bootstrap/linux-x64/share/tower/runtime-windows-x64.ll -o "$out/d3d12_runtime.obj"
    bash scaffolding/tests/d3d12/prepare_indirect.sh "$out"
    bash scaffolding/tests/d3d12/prepare_direct.sh "$out"
    mkdir "$out/vertex"
    make -C "$out/vertex" -f "$repo/scaffolding/tests/d3d12/vertex.mk"

    sdk=$stage/word-shader-sdk
    mkdir "$sdk"
    (
        pin=f2213da1fc99dc8778c8823078e16ba97c7f80f86a1d4520ab1adf4b462bc48c
        cache=${XDG_CACHE_HOME:-$HOME/.cache}/tower/dxc
        mkdir -p "$cache"
        exec 8<"$cache"
        flock -x 8
        archive=$cache/$pin.tar.gz
        if [[ -f $archive ]]; then
            cp -- "$archive" "$sdk/dxc.tar.gz"
        else
            for attempt in 1 2; do
                curl -fLsS --retry 3 https://github.com/microsoft/DirectXShaderCompiler/releases/download/v1.8.2505.1/linux_dxc_2025_07_14.x86_64.tar.gz -o "$sdk/dxc.tar.gz" && break
                status=$?
                if (( status != 56 || attempt == 2 )); then exit "$status"; fi
                echo 'DXC download failed with curl exit 56. Retrying once.' >&2
            done
        fi
        (cd "$sdk" && echo "$pin  dxc.tar.gz" | sha256sum --check)
        if [[ ! -f $archive ]]; then
            pending=$(mktemp "$cache/.download.XXXXXXXX")
            trap 'rm -f -- "$pending"' EXIT
            cp -- "$sdk/dxc.tar.gz" "$pending"
            mv -T -- "$pending" "$archive"
        fi
    )
    tar -xf "$sdk/dxc.tar.gz" -C "$sdk"
    chmod +x "$sdk/bin/dxv"
    for tool in spirv-as spirv-val spirv-cross; do ln -s "$(command -v "$tool")" "$sdk/bin/$tool"; done
    bash scaffolding/tests/d3d12/prepare_words.sh "$out/words" "$sdk"
    mkdir "$out/dxil" "$out/perspective"
    "$tc" scaffolding/tests/d3d12/count_dispatch.tower "${flags[@]}" --emit object \
        --depfile "$out/dxil/count_dispatch.obj.d" -o "$out/dxil/count_dispatch.obj"
    "$tc" scaffolding/tests/d3d12/count_sample.tower "${flags[@]}" --emit object --library \
        --depfile "$out/dxil/count_sample.obj.d" -o "$out/dxil/count_sample.obj"
)

run_c_driver() {
    local status log
    "$native/tower-driver-tests" --c-backend "$repo/playground/scripts/c-backend-compiler.sh" "$repo/scaffolding" \
        "$bin/clang" "$gcc" "$bin/clang++" "$gxx" "$@" || {
        status=$?
        for log in 'driver stdout.txt' 'driver stderr.txt'; do
            if [[ -s $log ]]; then cat "$log" >&2; fi
        done
        return "$status"
    }
}

gcc=$(command -v gcc)
gxx=$(command -v g++)
work=$stage/c-backend
mkdir "$work"
if (( jobs == 1 )); then
    (cd "$work" && run_c_driver)
    prepare_graphics
    mv -- "$work/"*.c "$work/expected.json" "$out"
else
    # Make owns one slot per complete case or graphics preparation. On a recipe
    # failure it stops admission and waits for every outstanding recipe.
    "$native/tower-driver-tests" --list-c-cases >"$work/cases.list"
    mapfile -t cases <"$work/cases.list"
    declare -A seen=()
    (( ${#cases[@]} )) || { echo 'Empty C case selection' >&2; exit 1; }
    for name in "${cases[@]}"; do
        [[ $name =~ ^[a-z][a-z0-9_]*$ && ! -v 'seen[$name]' ]] || {
            echo "Invalid or duplicate C case '$name'" >&2; exit 1;
        }
        seen[$name]=1
        mkdir "$work/$name"
    done
    export stage repo native bin out work gcc gxx
    export -f prepare_graphics run_c_driver
    status=0
    graphics_flags=${MAKEFLAGS:-} graphics_level=${MAKELEVEL:-0} MAKEFLAGS= MFLAGS= MAKELEVEL=0 make -rR -j"$jobs" -f - graphics "${cases[@]/#/case-}" <<'MAKE' || status=$?
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
.PHONY: graphics FORCE
FORCE:
graphics:
	@trap 'echo $$? > "$$stage/graphics.status"' EXIT; export MAKEFLAGS="$$graphics_flags" MAKELEVEL="$$graphics_level"; unset MFLAGS; prepare_graphics > "$$stage/graphics.log" 2>&1
case-%: FORCE
	@cd "$$work/$*"; trap 'echo $$? > status' EXIT; run_c_driver '$*' > result.log 2>&1
MAKE
    if (( status )); then
        c_status=0
        for name in "${cases[@]}"; do
            if [[ -f $work/$name/status ]] && read -r rc <"$work/$name/status" && (( rc )); then
                echo "C backend case $name exited $rc" >&2
                cat "$work/$name/result.log" >&2
                if (( c_status == 0 )); then c_status=$rc; fi
            fi
        done
        if [[ -f $stage/graphics.log ]]; then cat "$stage/graphics.log" >&2; fi
        if [[ -f $stage/graphics.status ]] && read -r rc <"$stage/graphics.status" && (( rc )); then
            echo "Windows graphics checks exited $rc" >&2
            status=$rc
        fi
        if (( c_status )); then status=$c_status; fi
        exit "$status"
    fi

    # Keep the driver's JSON escaping and visit rows in registration order.
    echo '[' >"$out/expected.json"
    separator=
    checks=0
    for name in "${cases[@]}"; do
        dir=$work/$name
        count=$(tail -n 1 "$dir/result.log")
        [[ $count =~ ^[1-9][0-9]*$ ]] || { echo "Missing C comparison count for $name" >&2; exit 1; }
        checks=$(( checks + count ))
        sed '$d' "$dir/result.log"
        mapfile -t rows <"$dir/expected.json"
        [[ ${#rows[@]} == 4 && ${rows[0]} == '[' && ${rows[3]} == ']' &&
           ${rows[1]} == "{\"name\":\"${name}_raw\",\"file\":\"${name}_raw.c\","*'},' &&
           ${rows[2]} == "{\"name\":\"${name}_optimized\",\"file\":\"${name}_optimized.c\","*'}' ]] || {
            echo "Incomplete or misordered C expectations for $name" >&2; exit 1;
        }
        printf '%s%s\n%s' "$separator" "${rows[1]}" "${rows[2]}" >>"$out/expected.json"
        separator=$',\n'
        mv -- "$dir/${name}_raw.c" "$dir/${name}_optimized.c" "$out"
    done
    printf '\n]\n' >>"$out/expected.json"
    echo "$checks"
    cat "$stage/graphics.log"
fi
perspective=(make -C "$out/perspective" -f "$repo/scaffolding/tests/d3d12/perspective.mk")
"${perspective[@]}" -j"$(( jobs > 1 ? 2 : 1 ))" stock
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
