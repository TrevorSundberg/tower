#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
w=$PWD
export PATH="$w/sdk/usr/bin:/usr/lib/llvm-19/bin:$PATH"
cd proof
mkdir -p controls
cd controls
cat > temporal.tower <<'TOWER'
import tower;
import library.temporal_history;
import library.testing;
TOWER
sed -n '/^fn interleaved(/,$p' "$w/source/scaffolding/tests/temporal_foreign/variable_reads.tower" >> temporal.tower
cat >> temporal.tower <<'TOWER'
internal_reads();
print(42);
TOWER
"$w/174f09b8/linux-x64/towerc" temporal.tower --depfile temporal.d -o "$w/proof/controls/temporal"
./temporal > temporal.out
diff -u <(echo 42) temporal.out
rg -q '/174f09b8/linux-x64/share/tower/library/temporal_history.tower' temporal.d
cmp "$w/174f09b8/linux-x64/share/tower/library/temporal_history.tower" "$w/pages/library/temporal_history.tower"
cp "$w/source/scaffolding/examples/shader_vertex_color/vertex.tower" vertex.tower
tc=$w/source/bootstrap/linux-x64/towerc
cp -a "$w/materialized/." "$w/edit-project/"
mkdir -p "$w/edit-project/tools"
cp "$w/source/scaffolding/tools/tool_file_identity_linux.tower" "$w/edit-project/tools/"
ln -sfn "$w/native/share" share
ninja -C "$w/native" -t commands towerc | tail -1 > "$w/link-native.sh"
for variant in baseline edited; do
 if [[ $variant == edited ]]; then
  sed -i 's/%color Location 1/%color Location 2/' "$w/edit-project/backend/spirv_compute.tower"
  diff -u "$w/materialized/backend/spirv_compute.tower" "$w/edit-project/backend/spirv_compute.tower" > edit.patch || test "$?" = 1
 fi
 (cd "$w/edit-project"; "$tc" compiler/units/driver_linux_x64.tower --library --jobs 1 --target x86_64-pc-linux-gnu --bedrock "$PWD/bedrock.tower" --foundation "$PWD/foundation.tower" -o "$w/proof/controls/$variant.o" --depfile "$w/proof/controls/$variant.d")
 rg -q '/edit-project/backend/spirv_compute.tower' "$variant.d"
 sed -e "s@ tower-driver.o @ $w/proof/controls/$variant.o @" -e "s@ -o towerc @ -o $w/proof/controls/$variant-towerc @" "$w/link-native.sh" > "$variant-link.sh"
 (cd "$w/native"; bash "$w/proof/controls/$variant-link.sh")
done
for profile in vulkan1.1 webgpu-spirv; do
 for variant in baseline edited dated combined; do
  driver="$PWD/$variant-towerc"
  [[ $variant != dated ]] || driver="$w/6626191d/linux-x64/towerc"
  [[ $variant != combined ]] || driver="$w/native/towerc"
  name="$variant-$profile"
  "$driver" vertex.tower --target "$profile" --shader-stage vertex --entry vertex --jobs 1 -o "$name.spv"
  spirv-val --target-env vulkan1.1 "$name.spv"
  spirv-dis --raw-id "$name.spv" -o "$name.spvasm"
  if [[ $variant != edited ]]; then cmp "$name.spv" "$w/intake/retained/vertex.spv"; fi
 done
 sed 's/ Location 2$/ Location 1/' "edited-$profile.spvasm" | cmp - "baseline-$profile.spvasm"
 test "$(rg -c ' Location 2$' "edited-$profile.spvasm")" = 1
done
sed 's/position.w = 4/position.w = 3/' vertex.tower > changed_vertex.tower
"$w/6626191d/linux-x64/towerc" changed_vertex.tower --target vulkan1.1 --shader-stage vertex --entry vertex -o changed.spv
spirv-val --target-env vulkan1.1 changed.spv
spirv-dis --raw-id changed.spv -o changed.spvasm
test "$(sha256sum < changed.spv)" != "$(sha256sum < dated-vulkan1.1.spv)"
sha256sum *.tower *.spv *.o
