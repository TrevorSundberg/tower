# Host 12 · confirmed OSD texture upload

Assignment aea4af39-d255-46e1-bbfc-60a23127eaa7. Local Linux x86-64
implementation and tests are ready for review. The producer contract
arrived after the calibration receipt at 78aae2215. Both receipts are
preserved. The confirmed source, C header, build/test commands and handoff
are specific to the new-image transaction in Draw's osd_create.

| Input | Pin |
| --- | --- |
| Local Tower source | 7170d3b57a5767e7ea33b29bffec3eec99ee343f |
| Source tree | b63cca0ec0f9820611f9a8b202c5805023a8fba5 |
| Bundle prerequisite | aa520bf5c1a479bfe34fdf341a647558487701c9 |
| Named bundle ref | refs/tags/evidence/aea4af39-d255-46e1-bbfc-60a23127eaa7-confirmed |
| Production entry implementation | 2dfb3fd47 |
| Draw source contract, supplied by Draw | 752f55c1280a1c737eedeaa46285af2a199aa37d, draw.c 7b6ee8f42bbde29790364d3de73a5d75216cbf1d, osd_create 5339–5357, image_layer_barrier 2079–2096 |
| Draw pack, digest supplied by Draw | assets/osd/textures.bin, 0b5ef89a0be71e8429e6fca5d84a59d36779dc2b0e6510afb87a51bacd8db3a9, producer tools/bake-osd.mjs 78–85 |

## C ABI and recording

Include osd_texture_upload_record.h. The C call passes the original
VkCommandBuffer, VkBuffer, VkImage, positive actual layer and mip counts,
explicit region count and const VkBufferImageCopy pointer. The recorder
borrows the region array through return. The compiled code constructs
the stack descriptors, performs each per-layer initial barrier, performs
one copy, and then performs each per-layer final barrier. It returns void.
The precise fields, preconditions and ownership are in
osd_texture_upload_record_v1.md. Draw retains begin, submission, image,
allocation, host staging and resource retirement.

| Linkable artifact in bin/ | Bytes | SHA-256 |
| --- | ---: | --- |
| osd_texture_upload_record.o | 1528 | b2cd884a14b66be6454083455e7e89eb18df5b4af79eae9dc6c2a722d3118d95 |
| libtower_osd_upload.so | 13616 | 5c4ac7f51247f0ec6555bcfa25f13eade719f1e930b2b24e6c9adf0115431815 |

tower_vk_osd_texture_upload_record_v1 is the single DSO export. The C
consumer object imports that entry. The recorder object imports only
vkCmdCopyBufferToImage and vkCmdPipelineBarrier2. The packet includes maps
and symbols. The trace probe defines native Vulkan observation functions
and a test wrapper around the caller. The production entry always comes
from the linked Tower object/DSO.

## Reproduce

On host 12 with its existing SDK, extract the packet into a new directory,
then run the commands below. replay.sh creates an isolated main, verifies
and unbundles the source on the local prerequisite, checks tree and
toolchain, rebuilds artifacts with one Tower job and runs each check.

```bash
sha256sum --quiet -c SHA256SUMS
LOCAL_TOWER=/tmp/buffer-upload-02f6d984/src REPLAY="$(mktemp -d)" bash replay.sh
```

build.sh contains every compiler and linker command. It builds independent
raw C, C linked to the DSO, and C linked directly to the Tower object.
exercise.sh captures the CPU observations, GPU mappings, actual ELF loader
bindings, GPU identity and timings. negative.sh exercises three invalid
CPU-only command sequences and a valid wrong-layer sampled read on the GPU.
trace.sh compares the live caller's expected handle values, list pointer,
regions, scopes and ordered calls byte for byte with the probe forwarding
to the real loader. counted.sh checks the shared raster builder on the
existing counted reference. buffer.sh checks frozen buffer, finish and
async transactions. replay.log records the commands and clean result.

| Check | Observed |
| --- | --- |
| All five reconstructed texture shapes | Raw C, external DSO and direct object exited 0. 5 copies, 16 SDK-checked regions, 14 initial and 14 final barriers. |
| Hardware selection | NVIDIA GeForce RTX 3090, UUID cd3d9791fe794e0b3ec29fc16b74d31c, ICD libGLX_nvidia.so.0, 565.57.01, Vulkan 1.3.289, queue family/index 0/0, synchronization2 enabled |
| Small sampled output | 16 transactions, 64 sampled subresources, 7552 bytes per lane. Raw, external, direct and independent Tower stream match 1b819c4909e728c225a3363b92a0e7afb7fc7ba5f6e2f90650e36f67b7551b3e. |
| Bitmap-size sampled output | 2 transactions, 4 sampled subresources, 909600 bytes. Raw, external and independent stream match f4e06a5b4201d5e1e916108494a1da63e4579a0df7a39053d293c9a014783cfa. |
| Live owner and loader traces | 13184 bytes each per short lane, cmp exit 0. Uninstrumented runs separately resolve the two Vulkan symbols in libvulkan.so.1. |
| Device validation | Zero Khronos synchronization-validation warnings/errors in the positive hardware runs |
| Negative controls | Clearing the 64-bit sampled-access bit, repeating layer zero or truncating the copy count each returned 3 in CPU capture. Sampling layer zero in place of layer one returned 1 with expected 53, actual 0, at offset 240. |
| Existing contracts | Frozen buffer recorder object/DSO, 64 × 73-byte and 2 × 64 MiB checked uploads, signed finish results and raw/external pending-fence controls passed. Both fences signaled after host release. The counted control reproduced its GPU words and pixels. |

Tests use synthetic tightly packed R8_UNORM and R8G8B8A8_SRGB staging.
The small input is 7×5 with two layers and two mips, 82 / 328 bytes
per new texture for R8 / sRGB. The large input is 256×352 sRGB with
one layer and two mips, 450560 bytes. Payloads vary by trial, row,
column, layer and mip. The samplerless fragment shader uses texelFetch
in SHADER_READ_ONLY_OPTIMAL and writes to a separate RGBA8_UNORM color
attachment. It exercises the specified fragment stage and sampled access,
including sRGB-to-linear conversion. The observation commands transition
only that output attachment and add transfer-to-host synchronization.
Each subresource checks both 4-byte outer guards and every 8-byte row
padding area. Each transaction starts with a fresh image and retains
resources through retirement. Raw and external use independent logical
devices in separate processes on the same physical GPU and ICD.

## Performance and instrumentation

Five alternating warm-file, fresh-process checked timings per lane/shape.
EPYC 7282, CPU affinity 0–31, cgroup quota 15.36 cores. The recorder is
serial on the caller's primary, allocates no heap and starts no workers.
The Vulkan validation layer is enabled. Process time covers setup, upload
and retirement, sampling, readback, verification and capture. The separate
record timer covers only the C or C-to-Tower recording call.

| Median | Small raw | Small external | Bitmap raw | Bitmap external |
| --- | ---: | ---: | ---: | ---: |
| Mean record per transaction, µs | 57.31 | 58.03 | 86.46 | 93.75 |
| First / second record, µs (small R8) | 150.83 / 52.52 | 156.85 / 52.61 | 134.71 / 37.83 | 149.24 / 38.25 |
| Process wall / CPU, ms | 323.99 / 322.70 | 328.80 / 328.05 | 324.27 / 323.91 | 328.01 / 328.08 |
| Process peak RSS, KiB | 94604 | 94572 | 95536 | 95536 |

To reproduce instrumentation, set EVIDENCE to the absolute extracted
directory and export OUT as the absolute replay build directory. Run from
the replay source root.

```bash
bash "$EVIDENCE/sanitize.sh" address
bash "$EVIDENCE/diagnose.sh"
bash "$EVIDENCE/sanitize.sh" thread
```

The address suite returned 1. Both ASan/UBSan C plus address-instrumented
Tower CPU captures and both address-only GPU runs passed with the exact
guarded bytes. Full leak detection with sync validation returned 1 in
each GPU lane, 8322 bytes in 28 allocations. The same builds with only
the sync validation feature omitted passed leak detection. Allocation
ownership remains unresolved. The thread suite returned 1. All four
TSan processes exited 139 at the container personality check before main.
The packet retains link maps, instrumented production-function IR and
individual process exits. Source-level Tower UBSan, driver instrumentation
and a completed thread sanitizer run remain unavailable.

The Draw source and pack identity were provided by its owner. The hardware
runs did not use the production pack or execute inside Draw. Applying this
entry to Draw's full device profile, file validation, application shaders
and resource management remains the Draw integration check.
