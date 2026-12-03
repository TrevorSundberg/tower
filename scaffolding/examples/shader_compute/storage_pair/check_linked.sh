#!/usr/bin/env bash
# Replay the sealed b176663d streams from the resident applications.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
sources=$(realpath "$here/../../..")
ref=$(realpath -e "${1:?usage: check_linked.sh SEALED_DEVICE_REPLAY NEW_DIRECTORY}")
out=$(realpath -m "${2:?supply a new results directory}")
: "${TOWERC:?absolute path to the development compiler}" "${SDK:?SPIRV-Tools prefix}"
(cd "$ref" && sha256sum --strict -c <(grep -E '  (original/(expected|input)\.bin|edit/expected\.bin|structured\.(spv|wgsl)(\.manifest)?)$' "$here/receipt.sha256"))
mkdir "$out"
mkdir "$out"/{build,empty,src}
cp "$here"/*.tower "$out/src/"
build=(make -C "$out/build" -f "$here/Makefile" "example=$out/src/" "sources=$sources")
cd "$out/empty"
run() {
    local phase=$1 expected=$2 result="$out/$1"
    mkdir "$result"
    "${build[@]}"
    "${build[@]}" -q
    cp "$out/build/particle"{,.wasm,.o,.d,.o.d,.wasm.d} "$result/"
    # Linux x64 VkShaderModuleCreateInfo.codeSize and pCode at the Vulkan ABI.
    gdb -nx -q -batch -return-child-result -ex 'set print thread-events off' \
        -ex 'break vkCreateShaderModule@plt' -ex run \
        -ex 'set $size = *(unsigned long*)($rsi + 24)' -ex 'set $data = *(char**)($rsi + 32)' \
        -ex 'printf "provider bytes %lu at %p\n", $size, $data' \
        -ex "dump binary memory $result/submitted.spv \$data \$data+\$size" -ex continue \
        --args "$result/particle" "$ref/original/input.bin" "$result/vulkan.bin" "$result/cpu.bin" \
        >"$result/vulkan.log" 2>&1
    grep -Fx 'fence signaled' "$result/vulkan.log"
    grep -Fx 'validation_warnings_errors=0' "$result/vulkan.log"
    cmp "$expected" "$result/vulkan.bin"
    cmp "$expected" "$result/cpu.bin"
    objcopy --dump-section ".tower.spirv=$result/section.spv" "$result/particle" /dev/null
    cmp "$result/submitted.spv" "$result/section.spv"
    "$SDK/bin/spirv-val" --target-env vulkan1.1 "$result/submitted.spv"
    node "$here/webgpu.mjs" "$result/particle.wasm" "$ref/original/input.bin" "$expected" \
        "$result/webgpu.bin" | tee "$result/webgpu.log"
    cmp "$result/webgpu.bin" "$result/vulkan.bin"
    if [[ $phase != edited ]]; then
        cmp "$result/submitted.spv" "$ref/structured.spv"
        cmp "$result/webgpu.bin.wgsl" "$ref/structured.wgsl"
    fi
    test -z "$(ls -A)"
    (cd "$result" && sha256sum particle particle.wasm submitted.spv webgpu.bin.wgsl *.bin >SHA256SUMS)
}
run stock "$ref/original/expected.bin"
for dep in particle.o.d particle.wasm.d; do grep -Fq "$out/src/record.tower" "$out/build/$dep"; done
sed -i 's/dispatch\[pass\]\.x = 1024;/dispatch[pass].x = 1025;/' "$out/src/record.tower"
run edited "$ref/edit/expected.bin"
for file in cpu.bin submitted.spv webgpu.bin.wgsl; do
    if cmp -s "$out/stock/$file" "$out/edited/$file"; then echo "edit did not change $file" >&2; exit 1; fi
done
# This is a valid CPU function. Its two storage descriptors collide during GPU selection.
sed -i 's/second_group: 1, second_binding: 2/second_group: 0, second_binding: 1/' "$out/src/record.tower"
for app in particle particle.wasm; do
    if "${build[@]}" "$app" >"$out/rejected-$app.log" 2>&1; then echo "accepted colliding bindings for $app" >&2; exit 1; fi
    grep -F 'duplicate storage descriptor coordinates' "$out/rejected-$app.log"
done
for file in particle{,.wasm,.o,.d,.o.d,.wasm.d}; do cmp "$out/build/$file" "$out/edited/$file"; done
cp "$here/record.tower" "$out/src/"
run restored "$ref/original/expected.bin"
for file in particle particle.wasm; do cmp "$out/stock/$file" "$out/restored/$file"; done
