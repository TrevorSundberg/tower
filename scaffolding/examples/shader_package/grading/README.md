# Filtered 3D fragment sample

The fragment selector returns a bound Tower function with two pixel coordinates,
a filterable 3D float image, a separate sampler and a four-channel linear color
output. `sample_level_zero` takes three normalized f32 coordinates. The sampler
controls address and filter modes. Image and sampler require distinct group/slot
pairs. The fixture uses 0/298 and 0/806. Its second function changes the pair to
0/17 and 0/3 and changes all three coordinates. Each package receipt declares
both resources. The host chooses the attachment format.

The qualified targets are Linux x86-64 Vulkan and browser WebGPU WGSL on Linux.
Other hosts, shader formats, mip selection and general shader function calls
remain outside this fixture. The device harness owns its resources through
submission, completion and readback. The app supplies the LUT at runtime.

## Reproduce

From the repository root, use the Linux LLVM 19 build environment, a Vulkan SDK
with SPIRV-Tools, hardware supporting 3D filtered RGBA16Float and renderable
RGBA32Float and RGBA8 sRGB, and Node with the playground's Playwright install.
Set `SDK` to the SDK prefix, `CC` to Clang and `CHROMIUM` to the hardware-capable
Chromium executable. The tested Chromium was 159.0.8154.6.

```bash
set -euo pipefail
out="$PWD/build/grading"
fixture="$PWD/scaffolding/examples/shader_package/grading"
mkdir -p "$out/site"
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc"
bash "$fixture/build.sh" "$out/site"
make -C "$out/site" -f "$fixture/Makefile" TOWERC="$TOWERC" SDK="$SDK" CC="$CC" SYSROOT="${TOWER_SYSROOT:-/}"

cd "$out/site"
pack=8724b6961548b826b33271abcccef167592ac0de95482bb3668d96bb0853565a
curl -fsSL "https://trevorsundberg.github.io/draw/packs/$pack.bin.gz" -o "$out/pack.gz"
printf '%s  %s\n' "$pack" "$out/pack.gz" | sha256sum -c -
gzip -dc "$out/pack.gz" > "$out/pack.bin"
printf '%s  %s\n' 8e517efded29f093eaf54c2664963444adcc874633c00ffd5c0e1f0ec3783575 "$out/pack.bin" | sha256sum -c -
dd if="$out/pack.bin" of=lut.bin bs=8192 skip=24 count=32 status=none
node "$fixture/reference.mjs"
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation bash "$fixture/native.sh" ./vulkan_check
cp "$fixture/webgpu.mjs" .
python3 -m http.server 19482 --bind 127.0.0.1 > "$out/http.log" 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
node "$fixture/browser_check.mjs" http://127.0.0.1:19482/ "$out/webgpu.json"
node "$fixture/compare.mjs" "$out/webgpu.json"
```

The build validates each SPIR-V module against Vulkan 1.1 and checks rejection
of a wrong stage, colliding bindings, a lookalike sampler and a missing image.
The native check requires the selected shader digests from their package receipts.
It uploads one 32³ mip with 256-byte rows and 8192-byte slices. Both device checks
draw a fullscreen triangle twice per sampler, once into RGBA32Float and once
into RGBA8 sRGB. Vulkan waits on a fence and WebGPU awaits queue completion
before mapping. The independent CPU reference checks the uploaded LUT digest and
constructs an additional alpha-only edit with alternating half values 0.25/0.75.

| Sample | Linear sRGB bytes | Nearest sRGB bytes |
| --- | --- | --- |
| First effect | 141 147 162 255 | 135 135 156 255 |
| Edited binding and coordinates | 126 166 190 255 | 121 158 196 255 |
| Alternating alpha at the first point | 141 147 162 91 | 135 135 156 64 |

The comparison prints each ideal and actual linear tuple, checks nearest exactly,
compares every attachment byte between devices, and checks sRGB and linear alpha
conversion against the CPU oracle. The measured scene linear sample was
(0.26708984375, 0.291015625, 0.362548828125, 1) on both paths.
The project journal records the ideal floats, driver identity and sanitizer limits.
