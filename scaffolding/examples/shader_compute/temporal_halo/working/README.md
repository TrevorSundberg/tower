# Working color in the checked halo profile

The [stage](neighborhood.tower) takes raw scene RGB and effective depth in the alpha channel of a single sampled image. Its output is Y, signed Co, signed Cg and the original effective depth. It uses the parent example's two nonoverlapping views with equal, nonzero extent, 8×8×1 dispatch, 100-texel workgroup allocation, and completion/readback contract. A stage can also assign an explicitly prepared depth to `src.a`.

```tower
var src: f32_4;
plane_load_zero(source, pixel % width, pixel / width, &src);
working.encode(&src);
tile.texels[lane] = src;
```

The shared [working-color function](working_color.tower) snapshots all three inputs, updates the RGB fields in order and preserves depth. Its luminance helper evaluates `(r * 0.25 + g * 0.5) + b * 0.25`. Both targets lower each checked binary operation in source order. The Vulkan arithmetic has `NoContraction`. WGSL retains individual f32 operations. Floating-point results on other devices require their own comparison. The reduction also calls the [published nested address helper](../halo_address.tower) by module alias. Defined, directly bound scalar functions may take f32 or u32 arguments, declare initialized scalar locals, call another supported helper and end each branch in a scalar return. A directly bound void helper can borrow complete function-local float vectors, read and write their fields and call scalar helpers. Resource operations, recursion and loops in these helpers receive diagnostics. The full island needs additional resources and graph stages.

## Reproduce the checks

On Linux x86-64 use LLVM 19.1.7, SPIRV-Tools in `$SDK/bin` and an offline Naga CLI on PATH. The verification used `naga-wasi-cli@0.1.0` on Node. From the repository root:

```bash
set -euo pipefail
out=$(mktemp -d)
h=$PWD/scaffolding/examples/shader_compute/temporal_halo
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc" TOWER_SHADER_RESOURCES="$out/compiler/share/tower"
export SDK=${VULKAN_SDK:-/usr}
bash "$h/check.sh" "$out/stock"
bash "$h/working/check.sh" "$out/matrix"
```

The [stock command](../build.sh) selects the imported function with `--symbol selected --shader-stage compute --shader-asset neighborhood --workgroup-size 8x8x1`. Every accepted output goes through the stock Linux Vulkan or wasm32 WebIDL driver. The script runs `spirv-val --target-env vulkan1.1`, `spirv-dis` and offline WGSL validation. It also checks each original scale expression, recursion and unproven integer divisors. The prior module and manifest survive each refusal. The parent test covers conditional barriers, bypasses, loops and changes to workgroup capacity.

To run just the three captured-input variations, install the repository's Playwright dependency, set `CHROMIUM` to its headless executable and `VK_DRIVER_FILES` to the SwiftShader ICD JSON. Set `TOWER_LLVM_ROOT` and `TOWER_SYSROOT` if LLVM or the Linux target SDK are outside their default locations. Run `bash "$h/working/software.sh" "$out/matrix"`. The packet writer reads the [four captured rows](../draw_working_color.bin). Both transports compare all 256 bytes, including the source and two guard layers, after queue completion. The host expected values come from the recorded Draw comparisons. The sole adjustment to captured color is slot 99 Cg, from GPU `bf00de89` to host `bf00de88`. All four depth words stay exact.

| Input | Check on the result | Vulkan and WebGPU readback SHA-256 |
| --- | --- | --- |
| Four captured rows | Three working-color channels and untouched depth | `bbe1fabd5e5869394a548996ac63c064826a2d78b8ffb686d5ac43e4ed23dfc3` |
| Edit the Co numerator | Only Co changes sign | `0ad8917d4265d4a9ff18c1ace51d99953d66934c65308a9213b2979cce795944` |
| Edit the imported row helper | Row two repeats row one, including its depth | `02ea6f47eb74c92b98a8d600b6ca4af767f1dfad542481f985101b2f64af40da` |

Vulkan selected SwiftShader Device (Subzero), CPU, vendor 6880, device 49374, driver ID 10, version 20971520. All three submissions signaled their fence. Chromium 159.0.8154.6 selected the Google SwiftShader fallback adapter, device 0xc0de. Each queue completed and mapped its readback. Physical-device execution of these new modules and integration of Draw's private temporal entry remain open.

## Use the published development pin

The [Linux x86-64 development kit](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-halo-working-c3327e2c-linux-x64.tar.gz) contains the compiler built from Tower main `c3327e2c947ad52ad0aec8014fe188e7ce4ef36a`, its installed resources, both target modules and manifests for all three variants, disassemblies, input and expected packets, source checksums and the software execution receipts. Its SHA-256 is `e895cfaeb58ed31bb1e0bf07dda315d9bf89a05eb99bc8dcb9a206a1f2548bf0`. From the repository root in the LLVM environment described above:

```bash
set -euo pipefail
pin=distributions/tower-halo-working-c3327e2c-linux-x64.tar.gz
echo "e895cfaeb58ed31bb1e0bf07dda315d9bf89a05eb99bc8dcb9a206a1f2548bf0  $pin" | sha256sum -c
kit=$(mktemp -d)
tar -xzf "$pin" -C "$kit"
(cd "$kit" && sha256sum --strict --quiet -c SHA256SUMS)
export TOWERC="$kit/towerc" TOWER_SHADER_RESOURCES="$kit/share/tower"
out=$(mktemp -d)
bash "$kit/example/build.sh" "$out" "$kit/example/working/select.tower"
(cd "$out" && naga neighborhood.wgsl)
for ext in wgsl spv wgsl.manifest spv.manifest spvasm; do
    cmp "$out/neighborhood.$ext" "$kit/products/working/neighborhood.$ext"
done
```
