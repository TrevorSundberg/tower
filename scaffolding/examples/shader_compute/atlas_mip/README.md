# Dual-plane array mip

The editable Tower kernel samples four row-major texels from each of two array textures. Direct alpha weights both RGB results and ambient alpha. A positive sum selects the weighted mean. Zero selects the plain mean. Direct alpha is the sum divided by four. Both target entries call the same `reduce_taps` in `reduction.tower`.

| Resource | Vulkan | WebGPU |
| --- | --- | --- |
| Direct and ambient sampled 2D arrays | Set 0 bindings 25, 26. Bind both mips and read the u32 at push byte 120. | Group 0 bindings 900, 932. Bind a single previous-mip view and load LOD zero. |
| Direct and ambient writable RGBA16F arrays | Set 1 bindings 4, 6 | Group 1 bindings 4, 6 |
| Read-only tree state | Set 0 binding 24 | Group 0 binding 24 |

Declare the sampled pair as `SampledFloat2DArray*` and the writable pair as `WriteRgba16Float2DArray*`. In order, the entry takes three global coordinates, the two inputs, the two outputs and its annotated block pointers. Use `image_binding`, `second_image_binding`, `storage_image_binding` and `second_storage_image_binding` on the kernel. In the selected function the declared image parameter determines which resource each operation uses. `array_load_lod` takes an explicit integer level. `array_half_extent` accepts literal X, Y and layer-count axes 0, 1 and 2. The Vulkan example uses a 128-byte push range. Each workgroup is 8×8×1.

The bounded state covers the ordinary Draw fields through the end of its 128-entry table. Draw revision `dadbdcda` supplies enable at byte 8460, entry index at 8456 and a numeric f32 layer at `8832 + 256 * entry`. The receiver binds 41,408 bytes. Entries 13 and 127 contain fractional layers to distinguish conversion to i32 from loading raw f32 bits. Each array component in `tree.entries[entry].layer` uses its Foundation offset and element stride. Dispatch Z=0 writes the selected layer. Other Z invocations, disabled state, an invalid entry or layer, and XY outside either destination return before either store. Draw owns the production renderer and its compact binding projection. [Scoring words and provenance](../../../../docs/temporal-opcode-research-journal.md#tree-card-atlas-mip-interface-requested-by-draw)

## Receiver

Use the pinned Linux x64 development SDK and the LLVM 19.1.7 and Vulkan SDK environment described for the array mip example. `TOWERC` names the installed executable. `SDK/bin` supplies spirv-as, spirv-val and spirv-dis. With the extracted SDK, set `f="$kit/share/tower/examples/shader_compute/atlas_mip"`. Set `ATLAS_BROWSER_CHECK` to Tower's `scaffolding/examples/shader_package/grading/browser_check.mjs` in a checkout with the locked Playground Playwright dependencies. Supply a physical Vulkan ICD, the corresponding loader and a Chromium with hardware WebGPU support. The optional `CHROMIUM` variable selects its executable. [Linux build environment](../../../../docs/bootstrap-distribution.md)

```bash
set -euo pipefail
export TOWERC="$kit/towerc" VULKAN_LOADER="$loader"
unset TOWER_SHADER_RESOURCES
(cd "$kit" && sha256sum --strict -c SHA256SUMS)
bash "$f/build.sh" "$out/modules" vulkan
bash "$f/build.sh" "$out/modules" webgpu
bash "$f/check.sh" "$out/controls"
bash "$f/device.sh" "$out/controls/stock" "$out/stock-device"
ATLAS_EDIT=1 bash "$f/device.sh" "$out/controls/edit" "$out/edited-device"
bash "$f/device.sh" "$out/controls/restored" "$out/restored-device"
```

The [receiver project](receiver_project.tower) builds the Linux x64 oracle and Vulkan
receiver. From a checkout, use `device.sh` with that checkout's compiler or a
compatible installed compiler. The project selects the foundation alongside the
example tree. An explicit `TOWER_SHADER_RESOURCES` selects a different resource
root. A detached receiver built by the project uses the compiler's installed
resources when its source tree has no foundation. A new SDK that ships this
project needs its Tower imports as well as the receiver's imports. The compiler
can emit both lists with `--depfile`.

To build the executables independently, set `TOWER_PROJECT_DIR` to the atlas
directory and `ATLAS_RECEIVER_OUT` to a new output directory. Compile and run
the project in the same Linux environment used for the device check.

```bash
"$TOWERC" "$TOWER_PROJECT_DIR/receiver_project.tower" -o receiver-project
./receiver-project
```

The resulting directory contains `oracle`, `vulkan` and `vulkan.d`.
The optional third argument `native` to `device.sh` runs the four native
comparisons alone. Jenkins uses it with Chromium's SwiftShader ICD. Omit the
argument for the physical Vulkan and WebGPU comparison above.

Each native receiver verifies the selected module's manifest hash, retains the buffers, images, descriptors and pipeline until the submitted fence signals, and maps both complete destinations. WebGPU awaits queue completion and maps each readback. The comparison removes row padding. The 9×7 and 10×8 outputs have three layers and 3,432 total bytes. The larger output's last column and row expose an out-of-bounds write for the smaller destination. The four cases select mip 1/layer 1, mip 0/layer 2, disabled, and a layer beyond the bound views.

On physical RTX 4060 Ti, driver 620.73.04, native Vulkan and Chromium 159.0.8154.6 WebGPU/Vulkan both produced the following SHA-256 over the two complete packed outputs in direct, ambient order.

| Case | Stock and restored | Direct alpha scale edited to one half |
| --- | --- | --- |
| 0 | `8371207960b69bbee20bd792d4c7c300f947a88488f5917934a45a9276d2e055` | `8e7dde3f4553bcce60aac7358e74f126611563d23fb0ec116f285b0b9e96dd67` |
| 1 | `48db5e8d3c1b1a5a3f67073ee57b8a7c9a1ff6eece6dcca3919cbae7c5b95c63` | `44941ae05905f87e144e8e7400a7952c5059fc3c3b31966d419fcd48f85003ee` |
| 2 and 3 | `9752ff8e4cb61412ff036d3bb25bf466cd354ec55680db1c88239775f8acc7c1` | `9752ff8e4cb61412ff036d3bb25bf466cd354ec55680db1c88239775f8acc7c1` |

The first two footprints in each selected layer reproduce Draw's weighted and zero-weight controls. Vulkan writes `4600 0000 0000 3600` then `4680 0000 0000 0000` on direct, and `4000 0000 0000 3800` then `4400 0000 0000 3900` on ambient. Disabled and guard texels retain `3c00 4000 4200 4400`. The browser matched the same complete bytes.

## Signed ambient alpha

Draw's first enabled WebGPU prewarm at `7793c395` supplied a signed sample at mip 3, pixel (11, 18). Its four ambient alpha values in TL, TR, BL, BR order are −1.099609375, −1.0751953125, −2.57421875 and −2.0859375. The matching direct weights are 0.0625, 0.5, 0.625 and 0.875. The weighted sum is −4.0404052734375 and the weights sum to 2.0625. The shared Tower reduction gives ambient alpha −1.958984375, binary32 `bffac000` and binary16 `bfd6`. Direct output alpha is 0.515625.

Draw reported stored binary16 `bfd5` (−1.9580078125) on all four stock RTX 5070 Ti routes with driver 595.91.07. The difference at this pixel is exactly 1/1024. Draw retains the full chains for application scoring. The [CPU regression](reduction_test.tower) calls the same `reduce_taps` that both shader entries import. Run it with `bootstrap/linux-x64/towerc --test scaffolding/examples/shader_compute/atlas_mip/reduction_test.tower --foundation scaffolding/foundation.tower --test-details`.

The [Linux x64 SDK](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-atlas-mip-8f16abe5-linux-x64.tar.gz)
pins compiler source `8f16abe557c8da3f16dd14fac8ba249ccf21d192`. The archive
SHA-256 is `2bafc70bcbcd12c4038d047d4dfc4740197d464f07ee0447b0b989ab2165dc38`.
The installed SDK includes the compiler, runtime and grammar resources, editable shader,
scalar oracle and native receiver import dependencies. The [device evidence](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/atlas_mip_92937f00.tar.gz)
contains the modules, manifests, device checks, controls and measurements.
