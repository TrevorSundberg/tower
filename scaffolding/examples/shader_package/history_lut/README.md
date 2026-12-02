# Checked history presentation

`present.tower` loads the current pixel from a read-only 2D RGBA16Float
view. Its imported scalar function in `logc.tower` maps each linear RGB
component to a texel-centered coordinate using the corresponding dimension
of the bound 3D view. The fragment samples at LOD zero with the bound sampler
and returns alpha one. The host chooses the attachment format and filter.
The same LogC function compiles separately to CPU Wasm. Its finite-input
qualification covers the three captured colors below.

| History RGB, depth | Nearest sRGB on RTX 4070 Ti | Linear sRGB on RTX 4070 Ti |
| --- | --- | --- |
| 0.34765625, 0.380126953125, 0.48046875, 0 | 135 135 156 | 141 147 162 |
| 0.25, 0.5, 0.75, 2.5 | 121 158 196 | 126 166 190 |
| 0.1502685546875, 0.2166748046875, 0.320556640625, 8156 | 92 112 133 | 85 106 132 |

All alpha bytes are 255. Each parity holds a distinct 3×1 RGBA16Float
image with these pixels in a different order. Both backends copy the source
images back after their last fragment read. The Vulkan fixture uploads the
LUT once, completes its transfer, keeps both history views live through all
draws and waits for each batch fence before mapping or releasing storage.
The WebGPU fixture uses one caller device and queue, one LUT upload and two
history views. It awaits queue completion and maps the target after each draw.
The PR 81 fixture separately exercises a producer that writes these bindings,
caller-owned lifetimes, parity advancement and resize.

## Build and check

Use the repository's Linux x64 bootstrap and LLVM 19 environment, Vulkan SDK
with SPIRV-Tools and SPIRV-Cross, jq, Node and the hardware-capable Chromium
from the grading fixture. The input archives are the assignment receipts
for PR 79 and PR 81. Set `PR79` and `PR81` to their extracted paths.
The PR 81 packet supplies the exact Draw LUT and compact presentation WGSL.
The two constant-coordinate SPIR-V controls come from PR 79. Set `SDK`,
`CC`, `CHROMIUM` and the physical Vulkan ICD for the local installation.

```bash
set -euo pipefail
f="$PWD/scaffolding/examples/shader_package/history_lut"
out="$PWD/build/history_lut"
mkdir -p "$out/site"
(cd "$PR79" && sha256sum --quiet -c SHA256SUMS)
(cd "$PR81" && sha256sum --quiet -c SHA256SUMS)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc"
bash "$f/build.sh" "$out/site"
bash "$f/check_products.sh" "$out/site"
make -C "$out/site" -f "$f/Makefile" CC="$CC" SDK="$SDK" SYSROOT="${TOWER_SYSROOT:-/}"
cd "$out/site"
cp "$PR79"/products/{grade,edited}.spv{,.manifest} .
cp "$PR81/site/lut.bin" .
cp "$PR81/proof/shipping-present.wgsl" control.wgsl
cp "$f/webgpu.mjs" .
node "$f/inputs.mjs"
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation bash "$f/native.sh" > native.log 2>&1
if grep -E 'VUID-|Validation Error' native.log; then exit 1; fi
python3 -m http.server 19482 --bind 127.0.0.1 > http.log 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
node "$f/../grading/browser_check.mjs" http://127.0.0.1:19482/ "$out/webgpu.json"
node "$f/compare.mjs" "$out/webgpu.json"
```

The packet also includes the tested Chrome DevTools Protocol launcher.
SPIRV-Cross checks the actual descriptor types and slots of the stock and
relocated entries. The edit removes the texel-center remap from the
imported helper. Restoration must reproduce both original artifacts and
receipts. Vulkan submits the restored binary and both retained controls on
the same logical device. WebGPU submits the original Draw program with a
zeroed frame uniform and its remap-omission control alongside the generated
modules. Both backends capture RGBA32Float and sRGB independently. Production
shader bodies contain no diagnostic stores. See the project journal for
ideal filtering differences, sanitizer coverage and cost.
