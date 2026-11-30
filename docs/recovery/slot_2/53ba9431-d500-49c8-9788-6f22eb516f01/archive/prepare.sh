set -eu
repo=$PWD
E=$(realpath "$E")
naga=$(realpath "$NAGA_TGZ")
out=$repo/build/perspective-webgpu
sample=$repo/scaffolding/examples/shader_vertex_color
mkdir -p "$out/site"
(cd "$E" && sha256sum --strict --quiet -c MANIFEST.sha256)
echo "ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c  $naga" | sha256sum -c -
tar xzf "$naga" -C "$out"
export TOWER_NATIVE_BUILD=$out/native
bash playground/scripts/build-native.sh
npm ci --prefix playground
tc=$repo/build/native/towerc
cd "$out"
for jobs in 1 4; do
  for stage in vertex fragment; do
    entry=perspective; native=perspective_vertex
    if [ "$stage" = fragment ]; then entry=pixel; native=smooth_fragment; fi
    "$tc" "$sample/smooth_$stage.tower" --jobs "$jobs" --target webgpu-spirv \
      --shader-stage "$stage" --entry "$entry" -o "$stage-$jobs.spv"
    cmp "$stage-$jobs.spv" "$E/jobs-$jobs/$native.spv"
  done
done
for stage in vertex fragment; do
  node package/bin/naga.mjs "$stage-1.spv" "site/$stage.wgsl"
done
for source in "$sample/webgpu/fixture.tower" "$E/replay.tower"; do
  name=$(basename "$source" .tower)
  "$tc" "$source" --jobs 1 --library --foundation "$repo/scaffolding/foundation.tower" -o "$name.o"
  "$tc" --jobs 1 --link-executable "$name.o" "$TOWER_NATIVE_BUILD/guest-host-library.o" -o "$name"
done
./fixture
cp perspective_positions.bin site/positions.bin
cp perspective_values.bin site/colors.bin
cp "$sample/webgpu/page.mjs" "$sample/../shader_fragment/webgpu/presentation.mjs" site/
sed -e 's/<canvas width/<canvas data-varying="perspective" width/' \
    -e 's/Two flat-colored triangles/Perspective-interpolated triangle/' \
    -e 's/Bound vertex colors/Perspective vertex value/g' \
    -e 's/id="swapped">Swapped/id="edited">Edited/' "$sample/webgpu/index.html" >site/index.html
python3 -m http.server 28179 --bind 127.0.0.1 --directory site
