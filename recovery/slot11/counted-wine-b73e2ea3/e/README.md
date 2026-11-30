# Slot 11 Windows x64 counted raster handoff

Assignment b73e2ea3-4b84-40b7-9469-6293e810088b. Parent
d779b775ddf6434b976e6214670507446a707f13, tip
ea6ce0274d2de4166d526e2460f56868581b6937. The incremental source.bundle
advertises HEAD and requires that parent. The loader reference was pinned
to 88821d95b29ecf1fd4d757e64572bf90d7fa060f. refs and refs-final agree.
The active gate and scalar-float handoffs on this host preceded this run.
The source worktree is detached. Branch and PR publication remain with rendering.

The AMD64 PE and Linux ELF both ran the counted-core13 path with the same
external shaders on the selected Quadro RTX 6000, NVIDIA 615.71.10.
wine-host.log and linux.log include limits, UUID, memory flags, the single
completed submit/fence and the full readback. The 112 bytes in wine-host.raw,
linux.raw and parent.raw matched expected.raw. make-oracle.sh reconstructs
the independent little-endian records and guarded rows. The parent and
successor Linux stdout matched exactly. The normal GPU commands exited 0.
Windows-native driver execution and the strict Draw 1.4 gate are open.

Wine 8 refused the explicit guest layer request (wine-required-final,
VkResult -6, exit 1). wine-layer-debug.err gives Wine's reason. The opt-in
--external-layer run used the host Khronos layer. wine-bindings.err traces
both Wine DLLs, the NVIDIA ICD and the instance/device layer insertion.
Two loader configuration warnings announce the forced layer. The counted
warning/error callback received zero messages on the production recording.
The six actual READ_AFTER_WRITE callback messages in verify-sync-on.log,
the zero in verify-sync-off.log, and the zero with the layer disabled in
verify-sync-absent.log test the evidence chain. Each diagnostic stopped
after command recording, before submission, and exited 1. The external
mode's success message certifies the pixels and producer; layer insertion
and active synchronization checks require the separate receipts.

The Linux and Wine missing, wrong, swapped, short and long runs all exited
1 before submission. linux-read-error exercised the stream error indicator.
v1.log covers the Linux CPU pitch/span/source rejections, marker and GPU
clear. This authorized Tower reader does not supply original Draw shaders
or the compiler manager's original CPU fixture at the named main revision.
The rendering branch's readback_oracle.tower matches its published hash.

## Replay

On the same Debian x64 hardware and driver, use an empty private directory
D and unpack the archive there. The archive contains e/. Use an existing
authorized Tower reader to place the advertised prerequisite in D/src,
fetch e/source.bundle HEAD there and check out FETCH_HEAD detached.
For local verification use git bundle verify and git bundle list-heads.
For the recorded independent replay a fresh repository fetched the pinned
base to depth one before applying the bundle. clean-replay.sh expects that
detached replay checkout at D/replay. Set TOWER_TEST_DISPLAY to an unused
private display if :119 is occupied. Paths in the original raw command logs
are the actual slot 11 paths.

```bash
export D="$PWD"
(cd e && sha256sum -c --status MANIFEST.sha256)
mkdir -p b sdk downloads
bash e/sdk.sh
bash e/setup-host.sh
bash e/assets.sh
bash e/build.sh counted pe 1
bash e/build.sh linux linux 1
bash e/run.sh linux-recheck ./linux counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv
bash e/run.sh wine-recheck env VK_LOADER_DEBUG=layer \
    VK_LOADER_LAYERS_ENABLE=VK_LAYER_KHRONOS_validation \
    VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT \
    wine64 ./counted.exe counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv --external-layer
bash e/sync-control.sh
bash e/validation-controls.sh
bash e/test.sh
```

The private SDK came from the checked Debian package list. lib and lib64
point to the worker's glibc directories. The bootstrap and both runtimes
come from the checkout. The initial parent native link lacked those glibc
paths, then passed on retry. The original packaged-Foundation import failed
in counted_device. All three direct callers now use the parent-relative
source import. The packaged and explicit source Foundation candidate PE
objects compared equal. bin/parent-pe.exe is a compile/link diagnostic with
the old, mismatched seek/tell declarations and a dynamic atomic import. It
was never used to qualify rendering. bin/loader-reference.exe is the known
88821d95 probe. bin/control.exe is the intentionally defective recording
used exclusively for validation controls.

pe-imports.txt, counted.map, coff-undefined.txt, pe-link-inputs.sha256,
loader-inputs.sha256 and source-inputs.sha256 identify the PE, import
library, static atomic fetch-add, CRT, driver and shader inputs. inspect.sh
tests the required DLL symbols. shaders.sha256 checks the same pinned bytes
on both targets. replay.log shows an independent build from the recovered
HEAD, byte equality for the ELF/PE, both runtime objects, both application
objects and the import library, and byte-identical runtime stdout on each
platform. Source changes and the detailed host, allocation and timing
record are in counted_draw.md and the project journal at the bundle tip.

Address-only ASan passed the Linux hardware entry. Unfiltered LSan reported
4075 bytes in 14 allocations on both parent and successor. Keeping the
loader first, then layer and ICD resident produced valid pixels and 4023
bytes in 12 allocations, with validation-layer allocation stacks. The
preload attempt with the layer first refused instance creation. The original
leak's full attribution remains open. TSan failed startup (139) when the
container denied ADDR_NO_RANDOMIZE. The packet retains these failures.
Tower source UBSan, instrumented Windows execution and driver internals
were untested. Timings are whole processes, with three source-warm
samples at compiler jobs 1 and 4 and checked output on every timed run.
