set -euxo pipefail
w=$PWD
s=$w/source/scaffolding
tc=$w/source/build/native/towerc
export PATH="$w/deps/usr/bin:$(llvm-config-19 --bindir):$PATH"
compute=$s/examples/shader_compute
frag=$s/examples/shader_fragment
mkdir -p "$w/evidence/shaders"
cd "$w/evidence/shaders"
sha256sum "$w"/deps/spirv-tools*.deb "$(command -v spirv-as)" "$(command -v spirv-val)" "$(command -v spirv-dis)"
echo "ba58866237b6c7b281eb7c71fe07dd05291c9c051c02e805782c80f444eba90b  $(command -v spirv-as)" | sha256sum -c -
spirv-as --version
(cd "$compute/webgpu" && sha256sum -c SHA256SUMS)
(cd "$frag/webgpu" && sha256sum -c SHA256SUMS)
for target in vulkan1.1 webgpu-spirv; do
 for stage in compute vertex fragment; do
  case $stage in
   compute) src=$compute/transforms.tower; entry=mix_word; ref=$compute/webgpu/mix_word.spv; model=GLCompute ;;
   vertex) src=$frag/webgpu/shaders/triangle.tower; entry=vertex; ref=$frag/webgpu/shaders/triangle.spv; model=Vertex ;;
   fragment) src=$frag/webgpu/shaders/draw_color.tower; entry=pixel; ref=$frag/webgpu/shaders/draw_color.spv; model=Fragment ;;
  esac
  out=$target-$stage.spv
  "$tc" "$src" --jobs 1 --target "$target" --shader-stage "$stage" --entry "$entry" -o "$out"
  spirv-val --target-env vulkan1.1 "$out"
  spirv-dis "$out" -o "$out.asm"
  rg "OpEntryPoint $model " "$out.asm"
  if [[ $target == vulkan1.1 ]]; then
    case $stage in compute) ref=$w/retained/kit/mix.spv ;; vertex) ref=$w/retained/kit/triangle.spv ;; fragment) ref=$w/retained/kit/color_regions_push.spv ;; esac
  fi
  cmp "$out" "$ref"
 done
done
cmp vulkan1.1-compute.spv webgpu-spirv-compute.spv
cmp vulkan1.1-vertex.spv webgpu-spirv-vertex.spv
rg 'OpVariable .* PushConstant' vulkan1.1-fragment.spv.asm
rg 'OpVariable .* Uniform$' webgpu-spirv-fragment.spv.asm
rg 'DescriptorSet 0' webgpu-spirv-fragment.spv.asm
rg 'Binding 0' webgpu-spirv-fragment.spv.asm
for check in "$compute/check_driver" "$frag/check_fragment_xy"; do
 name=${check##*/}
 "$tc" "$check.tower" --library --jobs 1 --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" -o "$name.o"
 "$tc" --link-executable "$name.o" "$w/build/guest-host-library.o" -o "$name"
done
./check_driver "$tc" "$compute/transforms.tower" "$(command -v spirv-val)"
for target in vulkan1.1 webgpu-spirv; do
 ./check_fragment_xy "$tc" "$frag/color_regions_push.tower" "$frag/fragment_signatures.tower" 1 "$frag/fragment_control_rejections.tower" "$frag/fragment_missing_return.tower" "$target"
done
