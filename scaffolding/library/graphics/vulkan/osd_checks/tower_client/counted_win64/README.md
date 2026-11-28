# Run five Vulkan SDK imports in the Win64 counted fixture

The application runs a compute, vertex and fragment shader from the repository
and records two indexed indirect count passes. Its Win64 entry reads the actual
process arguments, calls the fixture and returns its exit code through the CRT.
The build uses the ordinary Linux-hosted Tower compiler for source, target
selection and the Windows runtime. `--linker lld-link` selects LLVM 19 LLD to
write the final PE. [Application entry](application.tower)

From the root of the exported SDK source tree on x86-64 Linux, install the packaged
compiler's LLVM 19.1.7 tools, including Clang, LLD, opt, llc, llvm-readobj and llvm-dlltool, plus
MinGW-w64 x64. To reproduce the pinned SPIR-V, put glslangValidator 12.0.0
and spirv-val 2023.1 on PATH. The checked Debian packages were
`glslang-tools=12.0.0-2` and `spirv-tools=2023.1-2`. With glslang 15.2.0,
the compute and vertex hashes differ and the build stops at the checksum check.
Set the three absolute SDK paths
below for your installation. The host 11 packet includes the checked x64
Vulkan loader import library and its Khronos definition. [Windows SDK paths](../../../graphics_dll_windows.md#build-and-run-the-external-c-consumer)

```bash
set -euo pipefail
root=$PWD
v=$root/scaffolding/library/graphics/vulkan
export PATH=/usr/lib/llvm-19/bin:$PATH
export MINGW_SYSROOT=/usr/x86_64-w64-mingw32
export MINGW_GCC_LIB=/usr/lib/gcc/x86_64-w64-mingw32/12-posix
export VULKAN_IMPORT_LIB="$VULKAN_SDK/Lib/vulkan-1.lib"
out=$(mktemp -d)/win64
"$v/osd_checks/tower_client/counted_win64/build.sh" "$out"
cd "$out"
# Linux host with the packaged Khronos layer on its library search path.
layers=$(mktemp -d)
mkdir -p "$layers/vulkan/implicit_layer.d" "$layers/empty"
sed '/"type": "GLOBAL",/a\        "disable_environment": { "TOWER_DISABLE_VALIDATION_FIXTURE": "1" },' \
    "$VK_LAYER_PATH/VkLayer_khronos_validation.json" > "$layers/vulkan/implicit_layer.d/VkLayer_khronos_validation.json"
unset VK_INSTANCE_LAYERS VK_LOADER_LAYERS_ENABLE TOWER_DISABLE_VALIDATION_FIXTURE
export XDG_DATA_HOME="$layers" VK_LAYER_PATH="$layers/empty" VK_LOADER_DEBUG=layer
export VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT
wine64 ./counted.exe counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv --external-layer
status=0
wine64 ./counted.exe draw14 --external-layer >strict.log 2>strict.loader || status=$?
test "$status" = 1
sed 's/\r$//' strict.log | grep -Fx -e 'strict Draw profile refused: device API below Vulkan 1.4' \
    -e 'strict Draw predicate requires original feature inventory; unsupported by this control'
grep -F 'Insert instance layer "VK_LAYER_KHRONOS_validation"' strict.loader
```

Select the host ICD and set the initial `VK_LAYER_PATH` to the directory
containing the packaged explicit manifest. Confirm Khronos **instance** layer
insertion in the host loader log for both commands. The counted raster run
also inserts a device layer. The guest installs a debug messenger. On a guest with its own Khronos
validation layer and validation-features extension, omit `--external-layer` to
request them explicitly. That mode exited 1 with `VK_ERROR_LAYER_NOT_PRESENT`
on host 11. The Quadro run used Wine 8.0 and host validation.

Both SDK executables accept `draw14` with zero shader paths and one optional
trailing `--external-layer`. The strict check selects the physical device,
then exits 1 with `strict Draw profile refused: device API below Vulkan 1.4`
or `strict Draw predicate requires original feature inventory; unsupported by this control`.
Check the diagnostic and instance-layer insertion together. Exit 1 alone
also covers instance creation failure. Neither strict refusal creates a
device. In `counted-core13`, supply all three shader paths before the
switch. A repeated switch or one in a shader slot exits 2 before instance
creation. The raw
counted fixture has its own [command line](../../../counted_draw.md#reproduce-on-linux-x86-64).

The implicit manifest above can be disabled with
`TOWER_DISABLE_VALIDATION_FIXTURE=1`. Confirm its absence from the instance
chain in that control. Zero callbacks alone cannot confirm layer activation.
In a separate control, restore the explicit manifest search path, remove the
temporary XDG override and set `VK_LOADER_LAYERS_ENABLE=VK_LAYER_KHRONOS_validation`.
On native slot 12 the loader emitted two force-enable warnings during
instance creation. The chained callback counted both. The counted raster
process exited 1 even after a signaled fence
and matching bytes.

For `counted-core13`, expected exit 0 includes a signaled fence, zero warning/error callbacks, counts
0 and 1 and identical 20-byte records with fields (3, 1, 0, 0, 0). All four
RGBA8 pixels in the first capture are `112233ff`. All four in the second are
`4080bfff`. The row gaps and outer guards retain `a5`. Compare all 112 bytes.
The accepted hash is `a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.

Both executables import the fixture directly from the exported tree. The
fixture reads exactly the pinned shader length, rejects trailing bytes and
checks the digest before calling the selected shader operation. The raw
fixture selects the direct Vulkan functions. The SDK entry selects
`shader_client` and `counted_client`, which use the same handle types as the
renderer. The pipeline owner releases its modules after pipeline creation.
The recorder uses the procedure resolved on the live device. [Build script](build.sh)

Win64 supplies the shared `CountedCalls` table with those two SDK operations
and three typed functions from `command_submission.tower`. The owner lends
its command slot and submit descriptor to the DLL. It keeps the submitted
queue, fence and resources live through completion or recovery. The Linux
SDK entry continues to supply its five imported operations to the same
capture and recording code.

## Public source-to-COFF and SDK link

The earlier MSVC-target probe linked the shader and counted-draw imports
with the built-in PE linker. For the whole application it rejects the GNU target profile.
With the MSVC triple and short imports for the loader and CRT, the remaining
diagnostic on the untouched MinGW atomic library is
`Link failed: unsupported COFF/PE profile: fadd_4_.o`. This member implements
the validation callback's atomic increment. The tested ordinary driver recipe
above uses LLD and the distributed GNU libraries.

`build.sh` also emits `caller.exe`. For that PE, Tower compiles
`sdk_fixture.tower` with `--library --emit object` and LLVM GNU-flavor
`ld.lld` links the MinGW CRT entry to its exported `main(argc, argv)`.
Use the same Wine command above with `caller.exe`. Inspect `counted.d`
for the ordinary executable dependencies, `caller.d` for the Tower object
inputs and `caller.map` for the CRT link.

Both PEs import queue submit, shader creation, counted recording, command
begin and end-for-submit from the same `tower_graphics.dll` at hints 1–5. The
application imports shader destruction from `vulkan-1.dll`. The SDK DLL
imports shader creation, command reset/begin/end and queue submission from
that loader.
[Host 11 device evidence](../../../../../../../docs/temporal-opcode-research-journal.md#win64-counted-command-callbacks-on-slot-11)

## Reproduce the two-import control

Export the current SDK tree twice. Build the five-import application from the
first export. In the second, replace the single `command_submission` import in
`sdk_fixture.tower` with the three imports below and build in a fresh output
directory. This links the command functions into the control PE. Both
applications use the same primary command acquisition code, five-field callback
table, DLL, import library and three shader binaries.

```tower
import library.graphics.vulkan.command_begin;
import library.graphics.vulkan.command_end;
import library.graphics.vulkan.frame_submit;
```

The [physical-device selection review](../../../../../../../docs/temporal-opcode-research-journal.md#borrowing-the-selected-vulkan-physical-device-on-slot-12)
lists the four cross-linked PEs at `9aaf350e`. To reproduce the preceding
[validation-instance binaries](../../../../../../../docs/temporal-opcode-research-journal.md#slot-12-vulkan-validation-instance-and-debug-messenger-ownership),
use `aaf4a6c8`. All four passed the guarded readback with `--external-layer`
on the Quadro RTX 6000 under Wine 8. The explicit guest layer request
returned `VK_ERROR_LAYER_NOT_PRESENT` (−6) before any proc lookup.
[Win64 validation-instance device results](../../../../../../../docs/temporal-opcode-research-journal.md#win64-validation-instance-and-messenger-ownership-on-the-quadro-rtx-6000)

For the preceding four PEs, use `4fa39da7` and its
[attachment setup qualification](../../../../../../../docs/temporal-opcode-research-journal.md#beginning-the-two-readback-rendering-passes-on-slot-12).
All four PEs passed the first-use and reuse attachment checks and both draw
refusal cases under Wine 8 on the Quadro RTX 6000.
[Win64 attachment device results](../../../../../../../docs/temporal-opcode-research-journal.md#win64-rendering-attachment-setup-on-the-quadro-rtx-6000)

At `28165019`, the [stored color copy review](../../../../../../../docs/temporal-opcode-research-journal.md#rendering-review-of-the-stored-color-copy)
records the preceding four PE hashes. All four ran under Wine 8 on the
Quadro RTX 6000. Both the mapped staging data and the guarded caller output
matched, and either refused draw exited before submission.
[Win64 stored-copy device results](../../../../../../../docs/temporal-opcode-research-journal.md#win64-stored-color-copy-on-the-quadro-rtx-6000)

Use `39f5205b` for the preceding
[image owner review](../../../../../../../docs/temporal-opcode-research-journal.md#rendering-review-of-the-shared-readback-image)
and its [Win64 device results](../../../../../../../docs/temporal-opcode-research-journal.md#win64-shared-readback-image-on-the-quadro-rtx-6000).
All four image-owner PEs passed the guarded capture, construction refusal
and queue-recovery checks on the Quadro RTX 6000 under Wine 8.
Use `e108476f` to reproduce the
[fence review](../../../../../../../docs/temporal-opcode-research-journal.md#sdk-review-of-unsignaled-readback-fences).
Slot 11 ran those four fence-constructor PEs under Wine 8 on the Quadro
RTX 6000. The trace follows fence creation after command recording, through
either rejection and cleanup or a successful wait before readback.
[Win64 fence device results](../../../../../../../docs/temporal-opcode-research-journal.md#win64-fence-constructor-on-the-counted-application-slot-11)

To reproduce the preceding
[primary command review](../../../../../../../docs/temporal-opcode-research-journal.md#sdk-review-of-command-pool-and-primary-acquisition),
apply the same two-export recipe at `cca2a0db`. Slot 11 reproduced those four
PEs at `161ec5fe` and checked pool ownership, failure cleanup and the guarded
readback on the Quadro RTX 6000 under Wine 8.
[Win64 primary command device results](../../../../../../../docs/temporal-opcode-research-journal.md#win64-counted-primary-command-acquisition-and-retirement-on-slot-11)

For the earlier buffer ownership comparison, export `9c61c1c3` for two imports and `a2d79120` for five.
The [buffer ownership review](../../../../../../../docs/temporal-opcode-research-journal.md#sdk-review-of-vulkan-buffer-acquisition-and-retirement)
identifies those binaries.
Host 11 rebuilt the same five-import callers from `a4369920` and both
`9c61c1c3` controls, checked the guarded captures and traced each buffer
from acquisition through retirement on the Quadro RTX 6000.
[Win64 buffer device results](../../../../../../../docs/temporal-opcode-research-journal.md#win64-counted-buffer-acquisition-and-retirement-on-slot-11)

For the shared staging visibility comparison, export `53c0d291` for two
imports and `49a7e06f` for five. Host 11 reproduced the four PE hashes,
ran both pairs on the Quadro RTX 6000 and matched all 112 guarded bytes.
The journal records command rejections, signed queue recovery paths, staging
flags, rejected mapping and sanitizer results for these revisions.
[Host 11 qualification on shared staging](../../../../../../../docs/temporal-opcode-research-journal.md#host-11-qualification-of-the-five-win64-imports-on-shared-staging)

The earlier hardware comparison on `b1db999a` and `e81e4c25` used the
previous staging map implementation. The control at
`c74de3f0840248a679c4b8d4efa5244566392b67` uses `counted_completion.tower`.
[Earlier command comparison](../../../../../../../docs/temporal-opcode-research-journal.md#win64-counted-caller-on-the-shared-completion-sdk)
