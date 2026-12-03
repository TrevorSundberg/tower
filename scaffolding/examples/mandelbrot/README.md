# Split Mandelbrot

Open **Mandelbrot** in the Playground and choose **Execute**. The left 160 columns come from a compute dispatch. The right 161 come from a CPU upload. Both paths call `pixel_word`, which calls the unchanged `mandelbrot_pixel` in [fractal.tower](fractal.tower). Each half samples its own pixel centers and uses the larger of the horizontal and vertical fit steps for both axes. On an odd width the right pane gets the extra column.

The surface is linear RGBA8 UNORM. Each color channel is rounded to the nearest byte at the format boundary. Both buffers have 256-byte-aligned rows (768 bytes per row at the stock extent). The GPU computes one row per workgroup. The CPU writes its pixels directly into upload memory. Two buffer-to-texture copies place the visible columns into disjoint rectangles of a single target. The normal web application submits once and never maps a GPU buffer. The native fixture captures the combined image after its fence signals.

`request_view` takes the current width, height and shared-kernel revision. Duplicate requests coalesce. A request that returns to the displayed inputs cancels pending work. A zero extent suppresses both paths. The catalog command supplies one explicit step at 321 × 128. A persistent display owner keeps the `SplitView` across notifications and passes its submission ticket to `frame_completed` when the queue completes. The catalog does not continuously poll the canvas.

## Run on Linux

Start at the repository root. These commands require the documented LLVM 19 development environment, a Vulkan loader, a validation layer, and the Vulkan SDK's `spirv-as` and `spirv-val`. `TOWER_LLVM_ROOT` names the LLVM root, `TOWER_SYSROOT` the Linux sysroot, and `VULKAN_SDK` the directory containing `bin/spirv-as`. The native libraries below are for Debian x86-64.

```bash
set -euo pipefail
out=$(mktemp -d)
p=scaffolding/examples/mandelbrot
bash playground/scripts/build_linux_x64.sh "$out/compiler"
tc="$out/compiler/towerc"
common=(--foundation scaffolding/foundation.tower --jobs 1)
gpu=(--providers scaffolding/library/graphics/providers/catalog.tower)
host=(--target x86_64-pc-linux-gnu --cc "$TOWER_LLVM_ROOT/bin/clang" --sysroot "$TOWER_SYSROOT")
"$tc" --test "$p/fractal_test.tower" "${common[@]}" --test-details
"$tc" --test "$p/layout_test.tower" "${common[@]}" --test-details
stage=("$p/kernel.tower" --emit shader --shader-stage compute --entry render_pane
       --shader-asset pane --indexed-storage 0:1)
"$tc" "${stage[@]}" "${common[@]}" "${gpu[@]}" --target wasm32-unknown-unknown --webidl -o "$out/pane.wgsl"
"$tc" "${stage[@]}" "${common[@]}" "${gpu[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$VULKAN_SDK" -o "$out/pane.spv"
"$VULKAN_SDK/bin/spirv-val" --target-env vulkan1.1 "$out/pane.spv"
lib="$TOWER_SYSROOT/usr/lib/x86_64-linux-gnu"
"$tc" "$p/vulkan.tower" "${common[@]}" "${gpu[@]}" "${host[@]}" --api vulkan --shader-tools "$VULKAN_SDK" \
  --link "$lib/libvulkan.so.1" --link "$lib/libatomic.so.1" --depfile "$out/vulkan.d" -o "$out/vulkan"
"$tc" "$p/check_image.tower" "${common[@]}" "${host[@]}" -o "$out/check_image"
MANDELBROT_OUTPUT="$out/vulkan.rgba" "$out/vulkan"
MANDELBROT_OUTPUT="$out/vulkan.rgba" "$out/check_image"
"$tc" "$p/linked.tower" "${common[@]}" "${gpu[@]}" --target wasm32-unknown-unknown --webidl -o "$out/browser.wasm"
```

The layout tests exercise short capacity, padding and guard words, zero extent, an odd pane, duplicate requests and revision changes. The coordinate fixture checks known interior and exterior samples and square complex-plane pixels. The image checker requires exact CPU pixels, alpha, bounded interiors and early escapes. For a GPU escape at step 32 or later it allows a difference of one in each RGB byte. On host 11 the 321 × 128 Chromium and Vulkan captures agreed exactly. The only differences from the CPU oracle were at (120, 33) and (120, 94), both at step 58. Both returned packed RGBA `ffe7c4e0` against `ffe8c5e0`. The physical adapter was an NVIDIA GeForce RTX 4060 Ti, driver 620.73.04.

## Edit and replay

The ordinary catalog project exposes all nine source files. Change `0.25 + 0.75 * t` to `0.75 + 0.25 * t` in `fractal.tower`, execute, then undo and execute. This rebuilds the selected shader and the CPU application's import. Check both panes after the edit, then compare the restored frame with the original.

The retained compute qualification uses [live_test_app.tower](live_test_app.tower) as the entry with `kernel.tower`, `layout.tower`, `dispatch.tower`, `pixels.tower` and `fractal.tower` in the same project. Use the existing `webidl-live-indexed-compute-v1` profile. Keep one script service open. Run the stock kernel, replace its `pixel_word(x, y,` call with `pixel_word(pane.width - 1 - x, y,`, then restore. Its three accepted revisions must each return 140 mapped bytes and pass the 7 × 5 CPU comparison. Replace the callee with an unresolved name. The rejected edit must keep revision 3 available for another Execute. The test application alone reads the shader result back for comparison.

The shader profile supports direct checked helpers over scalar u32, bool, f32 and contiguous two-, three- and four-lane f32 records. The SPIR-V profile uses native vectors. WGSL uses function-local fixed arrays so the lowered Tower field addresses remain representable. The emitter follows the checked nested branches, loop and early return. A helper can borrow one whole function-local argument. Recursive calls and unsupported address or arithmetic operations report compilation errors. [Capture procedure and measurements](../../../docs/temporal-opcode-research-journal.md#host-11-split-mandelbrot-on-vulkan-and-webgpu)
