set -eu
repo=$PWD
packet=$(realpath "$PACKET")
naga=$(realpath "$NAGA_TGZ")
out=$repo/build/vertex-webgpu
mkdir -p "$out/site" "$out/reference"
(cd "$packet" && sha256sum --strict --quiet -c SHA256SUMS)
echo "56690aa25adfe4622579870a0fedb8b76e8b31cfb9e684d98425ec75f1c56712  $packet/source.bundle" | sha256sum -c -
git bundle verify "$packet/source.bundle"
git fetch "$packet/source.bundle" refs/heads/rendering/bound-vertex-color
test "$(git rev-parse FETCH_HEAD)" = 6626191de7581b4c3d597277fca314b1741093d3
shaders=scaffolding/examples
git show "FETCH_HEAD:$shaders/shader_vertex_color/vertex.tower" > "$out/vertex.tower"
git show "FETCH_HEAD:$shaders/shader_indirect/shaders/flat_fragment.tower" > "$out/fragment.tower"
sample=$repo/$shaders/shader_vertex_color/webgpu
tc=$packet/build/native/towerc
echo "dc2335809c49ed3be5ed802c8966bdf8b7dc1145db824003c2b411492ad3a60a  $tc" | sha256sum -c -
echo "ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c  $naga" | sha256sum -c -
tar xzf "$naga" -C "$out"
export PATH="$(llvm-config-19 --bindir):$PATH"
cd "$out/reference"
"$tc" ../vertex.tower --jobs 1 --target webgpu-spirv --shader-stage vertex --entry vertex -o vertex.spv
"$tc" ../fragment.tower --jobs 1 --target webgpu-spirv --shader-stage fragment --entry pixel -o fragment.spv
for stage in vertex fragment; do
  spirv-val --target-env vulkan1.1 "$stage.spv"
  node ../package/bin/naga.mjs "$stage.spv" "$stage.wgsl"
done
cmp vertex.spv "$packet/build/receipt/vertex-webgpu-spirv-1.spv"
cmp fragment.spv "$packet/build/receipt/after/flat_fragment-webgpu-spirv-1.spv"
cmp vertex.wgsl "$packet/build/receipt/vertex.wgsl"
echo "0be5d9c729285b53554d9ec0ac960e803fca1bf0780ae34aa04fe3dd50c18c7c  fragment.wgsl" | sha256sum -c -
"$tc" "$sample/fixture.tower" --library --jobs 1 --emit llvm-optimized -o fixture.ll
llc -relocation-model=pic -filetype=obj fixture.ll -o fixture.o
clang -Wl,--gc-sections,--dependency-file=fixture.d fixture.o "$packet/build/frozen/runtime.o" -latomic -o fixture
./fixture
cmp original.rgba "$packet/build/receipt/frame-0.rgba"
cmp swapped.rgba "$packet/build/receipt/frame-1.rgba"
cp "$packet/controls/capture.rgba" native-incomplete.rgba
cp positions.bin colors.bin vertex.wgsl fragment.wgsl "$sample/index.html" "$sample/page.mjs" "$out/site/"
cp "$repo/$shaders/shader_fragment/webgpu/presentation.mjs" "$out/site/"
