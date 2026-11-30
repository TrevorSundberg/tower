# OSD region inventory oracle on host 12

Job 1ef1efe6-95c6-47f5-90ef-68af5b35e6d5. Base Tower 75476dcd1013af214d518084c5883c41f0bc815b.
Source change 155f00b1b6e936f05d220830553f0d490150931f. Journal and bundle tip
b6e69d6f50bff8bdb917d6a55234a5cdcd1dcaea. The bundle advertises
refs/tags/evidence/1ef1efe6-95c6-47f5-90ef-68af5b35e6d5-oracle and requires only the base.
Local main in /tmp/osd-aea4af39/src contains the commits. The separate
/home/agent/projects/tower checkout has an existing dirty file and seven local
commits. Its initial pull refused that dirty tree. The retained checkout has
no remote or tracking branch. Final pull/rebase against the local retained
base completed. This is a local review handoff.

## Known inputs and native ABI

The Draw team identified draw.c at 752f55c1280a1c737eedeaa46285af2a199aa37d,
blob 7b6ee8f42bbde29790364d3de73a5d75216cbf1d. Host 12 used the retained
receipt in scaffolding/library/graphics/vulkan/osd_texture_upload_record_v1.md.
The private function pack_regions in osd_upload_checks/pack.tower consumes a
Shape and assumes enough output slots; it derives offsets from synthetic
tightly packed texels. readback_abi.tower provides the shared VkBufferImageCopy
definition. The missing production operation is constructing a caller-owned
list from the actual inputs available to Draw.

Include osd_texture_upload_record.h for the released recording function.

```c
void tower_vk_osd_texture_upload_record_v1(VkCommandBuffer cmd, VkBuffer staging,
    VkImage image, uint32_t layers, uint32_t mips, uint32_t count,
    const VkBufferImageCopy *regions);
```

This symbol returns void. The caller passes the actual positive layer and mip
counts and lends the list through return. The same list address and count
reach the single native copy command between the original barriers. The
caller owns recording lifetime, submission, completion and release. Byte-exact
retained link artifacts and nm are included in baseline/ and recorder.nm.
The object is 1528 bytes, SHA-256
b2cd884a14b66be6454083455e7e89eb18df5b4af79eae9dc6c2a722d3118d95.

On the tested little-endian Linux x86-64 SDK ABI a record occupies 56 bytes,
with VkDeviceSize at offset 0 and twelve consecutive 32-bit fields at offsets
8 through 52. They are rowLength, imageHeight, aspectMask, mipLevel,
baseArrayLayer, layerCount, imageOffset.x/y/z and imageExtent.width/height/depth.
The SDK declaration gives the three image offsets signed type. Tight strides
are 0/0. Subresource is COLOR/mip/layer/1, image offset is 0/0/0, depth 1.
Widths and heights are positive for all tested mips. The C control has a
compile-time check that the sum of field widths covers the SDK record.
The byte comparison includes both record-sized guards. Fixture-only C
status is int 1 for success, 0 for a count/capacity refusal before stores.

| Texture | Width × height | Actual layers × mips | Explicit byte offsets relative to staging start |
| --- | --- | --- | --- |
| Fonts | 2048×2048 | 6×1 | 0, 4194304, 8388608, 12582912, 16777216, 20971520 |
| Bitmap and inverted, each | 256×352 | 1×2 | 0, 360448 |
| Firmware | 256×352 | 4×1 | 0, 360448, 720896, 1081344 |
| Images | 64×64 | 2×1 | 0, 16384 |
| Synthetic order control | 7×5 | 2×2 | 0, 140, 164, 304 |

The two single-layer inputs exercise Draw's normalization from raw zero.
The font's 56-byte elements begin at file byte zero in test/bytes/sdk.bin,
bitmap at 336, inverted at 448, firmware at 560, images at 784, and the
mixed-axis example at 896. test/bytes/tower.bin is identical. The first
896 bytes have SHA-256 afffaf85ebb9fa1d5a84d583eded1c95a4d797435778fa7c9a3ce21e65f3eb93.

## Validation and reproduction

The prior evidence archive aea4af39-d255-46e1-bbfc-60a23127eaa7.tar.gz has
SHA-256 c95cefbb2ed5e2c7d63a9ec329017845cf75dbfc709e38949514092abacb3461.
Its extracted replay scripts, toolchain receipts, SPIR-V, sampled bytes and
hardware trace were reused after SHA256SUMS verification. From this packet:

```bash
sha256sum --quiet -c SHA256SUMS
export PRIOR=/tmp/osd-aea4af39/retained-packet
export LOCAL_TOWER=/tmp/osd-aea4af39/retained-clean/src
export REPLAY=$(mktemp -d)
bash replay.sh
export OUT="$REPLAY/build" RESULTS="$REPLAY/results"
packet=$PWD
cd "$REPLAY/src"
bash "$packet/save-regions.sh"
bash "$packet/profile.sh"
bash "$packet/cpu-sanitize.sh" thread
```

replay.sh validates the bundle and checked-in bootstrap, invokes the retained
build.sh with --library --jobs 1, LLVM 19 O2, C11 -O2 and native link flags,
then runs cpu-checks.sh and cpu-sanitize.sh address. Commands and linker
arguments are expanded in replay.log. It exited 0 in an initially empty local
replay directory. The three command lanes exercised raw Vulkan C, the Tower
recorder DSO from an external C object, and the directly linked recorder object.
Each matched all 16 native production records, 28 production barriers and the
original pointer/handles; the mixed fixture added four records and four barriers.
The exact-capacity native constructor and the original Tower synthetic packer
produced identical fields and bytes. The one-short native constructor preserved
its entire initial destination. The one-short result applies to the test-only C
control; the private Tower packer has no capacity argument. Offset, layer order
and row-stride mutations exited 3 at the byte comparison. The order mutation
first failed at the mixed fixture. The first failed Tower compile (missing
explicit void pointer conversions) is preserved as oracle-build.log.

For the pre-change device replay, run in the local base tree:

```bash
source "$PRIOR/host.env"
export OUT=$(mktemp -d)
bash "$PRIOR/build.sh"
export RETAINED_OSD=1 CAPTURE_IMAGE_BYTES=1 OSD_VERTEX_SPV="$PRIOR/triangle.vert.spv"
"$OUT/measure" "$OUT/device-external" >"$OUT/device.log" 3>"$OUT/device.time" 4>"$OUT/pixels.bin"
cmp "$OUT/pixels.bin" <(gzip -dc "$PRIOR/inventory/pixels/external.bin.gz")
```

Host 12 selected the discrete RTX 3090, cd3d9791fe794e0b3ec29fc16b74d31c,
NVIDIA 565.57.01, Vulkan 1.3.289, family/index 0/0 with synchronization2.
The base linked caller replay exited 0, released staging five times, retired
the sixteen sampled reads and reported zero validation warnings/errors.
All 103158144 guarded bytes matched the retained oracle-backed reference,
SHA-256 140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b.
Wall/CPU 2307.66/2308.32 ms, peak RSS 116084 KiB (one sample). baseline/
contains *prior* observed lifetime and descriptor traces, 6048/4408 bytes.
The retained same-process owner/loader traces compare equal. The CPU oracle
change does not change the Tower GPU owner. Before/after builds at the same
source path produced identical device.o. As an additional check, a byte
comparison of device.o across checkout paths failed (byte 41). Normalizing
only the absolute source path made the LLVM IR identical. The released recorder
object and DSO match across all builds, including clean replay.

CPU profiling alternated three warm-file fresh processes per version on the
EPYC 7282, affinity 0–31, 15.36-core quota, one caller. Each repeats the same
five shapes 20000 times, with the complete 5520000 bytes of output compared.
Median test wall/CPU/RSS went from 86.35 ms / 86.09 ms / 2068 KiB to 94.06
ms / 93.80 ms / 1824 KiB. The added cost includes a second live array, native
materialization, byte comparison and guards. This measures test overhead.
The CPU ASan/LSan run completed with Tower LLVM instrumentation and C
ASan/UBSan. TSan exited 139 at the personality check before main. Source-level
Tower UBSan and the GPU driver were outside instrumentation. The retained
GPU sanitizer limitations, including unresolved validation-enabled leaks,
are documented in the prior manifest.

## Outstanding dependency

The retained Draw receipt identifies the finished descriptors. It does not
establish whether osd_create consumes explicit packed offsets, their units
and origin, how record count and payload length are supplied, how the region
loop deals with unusual dimensions/ranges, or the application's failure policy.
These details were requested from the manager. The public bulk signature and
status, production Tower builder, C header, consumer and new on-device caller
comparison await that answer. No file-format, implicit mip clamp or replacement
of caller offsets is inferred from the contiguous synthetic fixtures.
