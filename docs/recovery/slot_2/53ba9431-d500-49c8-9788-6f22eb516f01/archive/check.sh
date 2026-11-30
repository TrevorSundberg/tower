out=$PWD/build/perspective-webgpu
node scaffolding/examples/shader_fragment/webgpu_check.mjs http://127.0.0.1:28179/ \
  "$out/captures" "$out/site" --perspective "$out/replay"
cmp "$out/captures/full/readback.rgba" "$E/device/perspective.rgba"
