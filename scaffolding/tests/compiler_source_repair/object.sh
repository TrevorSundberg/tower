#!/usr/bin/env bash
# Native process/file transport for the checked compiler's actual presentation unit.
set -euo pipefail
c=$(realpath "${1:?ordinary compiler}")
b=$(realpath "${2:?experimental link directory}")
out=$(realpath "${3:?empty output directory}")
t=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$t/../../.." && pwd)
llvm=${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}
mkdir "$out/project" "$out/inputs"
# Keep the measured source corpus and the native compiler revision independent.
if [[ $# -ge 4 ]]; then
    cp -R "$4/." "$out/project/"
else
    git -C "$repo" archive a43e103c09f1683e29d082ab0c433bba5be61c28 scaffolding |
        tar -xf - --strip-components=1 -C "$out/project"
fi
root="$out/project/compiler/units/browser_presentation.tower"
lib="$out/project/host/llvm_worker_shader.tower"
inputs="$out/inputs"
cp "$root" "$inputs/entry"
cp "$lib" "$inputs/base"
sed '1s/import /import\t/' "$inputs/base" > "$inputs/space"
sed '0,/ShaderProfile.WebGPU/s//ShaderProfile.Vulkan/' "$inputs/space" > "$inputs/profile"
before='return emit_bound_word_shader(program, selected, result, stage, ShaderProfile.WebGPU, offset, options, *local, indexed, null);'
after='return "first-edit checked emitter probe";'
# Preserve the source extent for one control, and keep the exact short edit
# separately. The emitted code may observe source positions.
awk -v before="$before" -v after="$after" 'i=index($0,before) { print substr($0,1,i-1) after substr($0,i+length(before)); next } { print }' "$inputs/base" > "$inputs/short"
awk -v before="$before" -v after="$after" 'i=index($0,before) { printf "%s%-*s%s\n",substr($0,1,i-1),length(before),after,substr($0,i+length(before)); next } { print }' "$inputs/space" > "$inputs/padded"
test "$(wc -c < "$inputs/short")" -lt "$(wc -c < "$inputs/base")"
test "$(wc -c < "$inputs/padded")" = "$(wc -c < "$inputs/base")"
export SOURCE_SCAN="$t/source_scan.tower" IMPORT_SCAN="$t/import_scan.tower" LITERAL_SCAN="$t/literal_scan.tower" SOURCE_RESOURCES="$b/share/tower"
export NAME_SCAN="$t/name_scan.tower" ENUM_SCAN="$t/enum_scan.tower"
export TRACE_IR_CALLER=llvm_worker_emit_shader
opts=(--library --target wasm32-unknown-unknown --foundation "$out/project/foundation.tower")
saves=(base base space profile padded space base)
different() {
    local rc=0
    cmp -s "$1" "$2" || rc=$?
    [[ $rc == 1 ]] || { echo "Expected distinct artifacts: $1 $2" >&2; return 1; }
}
for width in 1 4; do
    dir="$out/jobs-$width"
    mkdir "$dir"
    args=(); outputs=()
    for i in "${!saves[@]}"; do
        cp "$inputs/${saves[i]}" "$lib"
        "$c" "$root" --jobs "$width" "${opts[@]}" --emit object -o "$dir/fresh.o" --depfile "$dir/fresh.d" 2>"$dir/$i.err"
        mv "$dir/fresh.o" "$dir/$i.cold"; mv "$dir/fresh.d" "$dir/$i.d"
        args+=("$inputs/entry" "$inputs/${saves[i]}" "$dir/$i.frame" ok)
        outputs+=("$dir/$i.frame")
        cmp "$dir/0.d" "$dir/$i.d"
        if [[ $width == 4 ]]; then cmp "$dir/$i.cold" "$out/jobs-1/$i.cold"; fi
    done
    "$b/compiler-source-session" frame "$width" object "$root" "$lib" "${args[@]}" -- "${opts[@]}" >"$dir/trace" 2>"$dir/frame.err"
    "$b/checks" object-coverage "$dir/trace" "${outputs[@]}"
    cat "$dir/"[0-6].err > "$dir/cold.err"; cmp "$dir/cold.err" "$dir/frame.err"
    for i in "${!saves[@]}"; do cmp "$dir/$i.cold" "$dir/$i.frame"; done
    for i in 1 2 5 6; do cmp "$dir/0.frame" "$dir/$i.frame"; done
    different "$dir/2.frame" "$dir/3.frame"; different "$dir/3.frame" "$dir/4.frame"; different "$dir/0.frame" "$dir/4.frame"
    "$llvm/bin/llvm-nm" --defined-only "$dir/0.frame" > "$dir/symbols"
    rg -q ' T llvm_worker_emit_shader$' "$dir/symbols"
    foundation=()
    for i in "${!saves[@]}"; do
        cp "$inputs/${saves[i]}" "$lib"
        "$c" "$root" --jobs "$width" "${opts[@]}" --emit foundation -o "$dir/$i.foundation" 2>"$dir/$i.foundation.err"
        foundation+=("$inputs/entry" "$inputs/${saves[i]}" "$dir/$i.retained-foundation" ok)
    done
    "$b/compiler-source-session" frame "$width" foundation "$root" "$lib" "${foundation[@]}" -- "${opts[@]}" --emit foundation \
        >"$dir/foundation.trace" 2>"$dir/foundation.err"
    cat "$dir/"[0-6].foundation.err >"$dir/cold-foundation.err"
    cmp "$dir/cold-foundation.err" "$dir/foundation.err"
    for i in "${!saves[@]}"; do
        cmp "$dir/$i.foundation" "$dir/$i.retained-foundation"
        if [[ $width == 4 ]]; then cmp "$dir/$i.foundation" "$out/jobs-1/$i.foundation"; fi
    done
    cp "$inputs/short" "$lib"
    "$c" "$root" --jobs "$width" "${opts[@]}" --emit object -o "$dir/short.cold" 2>"$dir/short.err"
    different "$dir/0.frame" "$dir/short.cold"
    rc=0
    "$b/compiler-source-session" frame "$width" object "$root" "$lib" \
        "$inputs/entry" "$inputs/base" "$dir/initial.frame" ok \
        "$inputs/entry" "$inputs/short" "$dir/short.frame" ok -- "${opts[@]}" >"$dir/short.trace" 2>"$dir/short-client.err" || rc=$?
    cmp "$dir/0.cold" "$dir/initial.frame"
    if [[ $rc == 0 ]]; then
        cmp "$dir/short.cold" "$dir/short.frame"; cmp "$dir/short.err" "$dir/short-client.err"
    else
        test "$rc" = 134
        test ! -e "$dir/short.frame"
        rg -Fq 'Temporal repair requires a new control path' "$dir/short-client.err"
        rg -q "source_refusal request=.*/import_scan.tower guard=[1-9][0-9]* producer=[1-9][0-9]* before=(0 proposed=1|1 proposed=0) input_bytes=$(wc -c < "$inputs/short")$" "$dir/short.trace"
    fi
    echo "$rc" > "$dir/short.status"
done
