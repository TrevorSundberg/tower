set -euxo pipefail
export LC_ALL=C
q=$PWD
s=$q/source/scaffolding
tc=$q/source/build/native/towerc
e=$q/evidence
export PATH="$q/deps/usr/bin:$(llvm-config-19 --bindir):$PATH"
echo "c5c3deb70243b74856dfd29907409de556db280551c621fe8e6831b12d59a828  $tc" | sha256sum -c -
cmp "$tc" prior/evidence/compiler/towerc
cmp "$tc" build/towerc
test "$(id -u)" -ne 0
# The checked-in CTest registration builds insertion with the bootstrap. Build its
# native guest directly with the selected merged compiler for this qualification.
"$tc" "$s/tests/temporal_insert.tower" --library --jobs 1 -o "$e/insert.o"
"$tc" --link-executable "$e/insert.o" "$q/build/guest-host-library.o" -o "$q/build/tower-temporal-insert-tests"
selector='^tower-temporal-(file-watch(-compile)?|insert|file-frame-(ordinary|framed|link|repair))$'
ctest --test-dir build --show-only=json-v1 -R "$selector" > "$e/ctest.json"
test "$(jq '.tests | length' "$e/ctest.json")" = 7
ctest --test-dir build -R "$selector" --no-tests=error -V | tee "$e/ctest.log"
TEMPORAL_FILE="$q/build/temporal-file-frame/image" "$q/build/temporal-file-frame/checks" > "$e/guest.stdout"
cmp "$e/guest.stdout" prior/evidence/file-expected.txt
sha256sum "$e/guest.stdout"
test "$(wc -l < "$e/guest.stdout")" = 13
echo "ba58866237b6c7b281eb7c71fe07dd05291c9c051c02e805782c80f444eba90b  $(command -v spirv-as)" | sha256sum -c -
sha256sum deps/*.deb deps/usr/bin/spirv-{as,val,dis}
spirv-val --version
shader="$s/examples/shader_fragment/webgpu/shaders/draw_color"
for target in vulkan1.1 webgpu-spirv; do
  out="$e/$target-fragment.spv"
  "$tc" "$shader.tower" --jobs 1 --target "$target" --shader-stage fragment --entry pixel -o "$out"
  spirv-val --target-env vulkan1.1 "$out"
  cmp "$out" "$q/prior/evidence/shaders/$target-fragment.spv"
  spirv-dis "$out" -o "$out.asm"
  rg 'OpEntryPoint Fragment ' "$out.asm"
  sha256sum "$out"
done
cmp "$e/webgpu-spirv-fragment.spv" "$shader.spv"
rg 'OpVariable .* PushConstant' "$e/vulkan1.1-fragment.spv.asm"
rg 'OpVariable .* Uniform$|DescriptorSet 0|Binding 0' "$e/webgpu-spirv-fragment.spv.asm"
