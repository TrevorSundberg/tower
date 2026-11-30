# Host 12 · native tight color region builder

Job 1ef1efe6-95c6-47f5-90ef-68af5b35e6d5. Tested implementation and build-source revision
36c01243c5b975a7b352eee7f30304e289eb05d6, tree
8eb1d3f220c5bdc67159e7766bad17e8ec22f238. Documentation and bundle tip a6123328915031e5c66ee94743afd3e2611aea76. The bundle advertises
refs/tags/evidence/1ef1efe6-95c6-47f5-90ef-68af5b35e6d5-draw-fields with the
sole prerequisite 75476dcd1013af214d518084c5883c41f0bc815b. The
previous oracle stage (b6e69d6f5) and original recorder evidence
(aea4af39-d255-46e1-bbfc-60a23127eaa7) remain separate receipts.

Draw confirmed osd_create:5380–5398 at 3b0c80e4d0e4352ac50498cdec0723ddc0fc6d5b
and reported the texture block unchanged from 41d8b9ba and 752f55c1.
The file record gives the payload length, with offsets derived tightly
from zero per texture. Draw normalizes raw layers and validates headers,
formats and file spans. Its shared_upload path supplies explicit offsets
and coordinates. The Tower builder is independent of both the parser
and shared_upload. Draw source and the original assets were not accessed.

## Link contract and inputs

```c
uint32_t tower_vk_build_tight_color_regions_v1(VkBufferImageCopy *out,
    uint32_t capacity, uint32_t width, uint32_t height, uint32_t actual_layers,
    uint32_t mip_count, uint32_t bytes_per_texel, VkDeviceSize available_bytes);
```

Include tight_color_regions.h. The result is an unsigned record count.
Zero is a preflight refusal with every byte of the destination preserved.
The caller lends capacity writable native record slots through return.
The builder stores zero-based, layer-major / mip-minor COLOR records at
index layer*mip_count+mip. Each has one layer, zero imageOffset,
zero bufferRowLength/bufferImageHeight and extent (width>>mip,height>>mip,1).
The byte offset advances by extent.width × extent.height × bytes_per_texel
after each record. No allocations, Vulkan calls or persistent state.
Spare bytes and slots are valid. Null, zero inputs, shifted-zero extents,
invalid shifts, overflowing counts or byte ranges, and insufficient
space refuse. The checked ABI has a u64 offset at byte 0 and twelve
32-bit fields at bytes 8–55, including the signed x/y/z image offsets.
The SDK asserts the record size and reads every field independently.

The independently linked C caller references both the builder and the
released void seven-argument recorder. It forwards the original array to
the recorder. The recorder still forwards the pointer unchanged to Vulkan
and borrows the region list through return. The fixture owns eight slots,
each texture's staging allocation, image and view, submission and completion.

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| tight.o | 1472 | 4e278070fd315787d14a113329cec6fc38b3fe5a8aaba891b2de2d4e909c9722 |
| libtower_tight_regions.so | 13248 | a7ea5ea33c463ad997f98c60e8712927056271a58e25994a64665cd5e1e79f0e |
| regions.o (original recorder) | 1528 | b2cd884a14b66be6454083455e7e89eb18df5b4af79eae9dc6c2a722d3118d95 |
| libtower_osd_upload.so (original recorder) | 13616 | 5c4ac7f51247f0ec6555bcfa25f13eade719f1e930b2b24e6c9adf0115431815 |

Standalone build in the Tower tree on host 12:

```bash
source /tmp/tower12/env
v=scaffolding/library/graphics/vulkan
out=$(mktemp -d)
bootstrap/linux-x64/towerc "$v/tight_color_regions.tower" --library --jobs 1 -o "$out/tight.o"
x86_64-linux-gnu-ld -shared --hash-style=both -z defs "$out/tight.o" -soname libtower_tight_regions.so -o "$out/libtower_tight_regions.so"
llvm-nm-19 "$out/tight.o"
```

Link tight.o directly or use -ltower_tight_regions with its directory in
the link and runtime paths. The object exports only the named entry
and has zero undefined symbols. bin/ contains the objects, DSOs, C
import table and executable link maps. Projects that also record commands
link the existing recorder and Vulkan loader as usual.

## CPU and device checks

Raw C and Tower returned matching native arrays for counts 6/2/2/4/2.
The separately materialized 896 SDK bytes and the linked builder bytes
have SHA-256 afffaf85ebb9fa1d5a84d583eded1c95a4d797435778fa7c9a3ce21e65f3eb93.
A sixth 7×5, 2-layer, 2-mip shape gives four more records with offsets
0, 140, 164, 304. bytes/ contains the complete 1120-byte streams.

The C test control checks fields and guard preservation. The linked
builder refused fonts capacity 5, bitmap length 450559, null, all zero
argument cases, count wrap, truncated dimensions, shift 32, overflowing
subresource, mip-chain and layer ranges. Positive boundaries included
32 mips, large offsets, exactly UINT64_MAX bytes and non-format-specific
texel sizes. An eight-slot destination with a spare payload byte preserved
every unused slot. Mutated offset, layer order and row length each exited
3. Original command counts, handles and list identity passed in raw C,
external shared and directly linked recorder lanes.

On the discrete NVIDIA GeForce RTX 3090, UUID cd3d9791fe794e0b3ec29fc16b74d31c,
driver 565.57.01, Vulkan 1.3.289, queue family/index 0/0, all five
synthetic payloads were uploaded, with 5 unfenced same-queue retirements
before staging release. All source views/images survived 16 fragment
reads. In both old and final caller runs, 4408 owner and loader descriptor
bytes matched in-process. Both 6048-byte lifetime event streams passed
the handle and ordering verifier. Exchanging the first idle and unmap
events failed with exit 3. All 103158144 guarded sampled bytes matched
the prior independent row-stream oracle. SHA-256 is
140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b.
Synchronization validation reported zero warnings/errors. hardware/new.bin.gz
contains the final sampled bytes. first/ holds the matched old control
and first checked implementation measurements. traces/ and clean/ show
the final linked caller and its clean replay. Prior oracle files supplied
the verified pixel reference; Draw's Wine trace remains a separate receipt.

## Timings and instrumentation

EPYC 7282, affinity 0–31, 15.36-core quota, warm files, one caller, one
queue. Each path has three fresh device processes. The old and initial
checked caller ran interleaved; the final optimization reused the old
samples on the same hardware. Median old/final wall time 2285.89/2078.63
ms, CPU 2285.63/2079.96 ms and peak RSS 115832/116060 KiB. Each timing
passed the complete byte and device checks. These whole-process timings
include setup, drawing, synchronization validation, waits and readback.

The CPU-only benchmark alternated lanes, taking two batches per process,
three processes each. Each batch checked returned counts and all output
bytes against the old packer in caller storage. For the five shapes one
batch made 1000000 calls. The second-batch median was 15.03 ns/call old
and 19.40 ns/call final. For 25000 calls constructing 1024-record arrays,
the corresponding medians were 5339.54 and 5365.03 ns. The first
implementation took 26.65 ns/call on the second inventory batch. The
final implementation widens two u32 products to u64 and computes its
whole-layer texel budget with one division. Each builder is serial
and allocation-free. The journal records first batches, wall/CPU and
process RSS for both sizes.

The instrumented final CPU capture passed LLVM ASan on Tower plus C
ASan/UBSan and leak checks. The address-only GPU inventory passed with
identical pixels. Full GPU LSan with sync validation reported 4187 bytes
in 15 allocations (exit 1), matching the old receipt. Repeating with
only the sync feature disabled passed full leak checking and pixel
comparison. Attribution remains unresolved. Both TSan launches exited
139 at the container personality check before main. Tower source-level
UBSan and driver instrumentation were unavailable. limitations/ contains
actual exits, instrumented bodies, link maps and logs. Failed intermediate
checks include unsupported array copy syntax, a reserved benchmark name,
and the first single-division object's undefined tower_trap reference.

## Reproduction on host 12

From the extracted archive:

```bash
sha256sum --quiet -c SHA256SUMS
export PRIOR=/tmp/osd-aea4af39/retained-packet
export LOCAL_TOWER=/tmp/osd-aea4af39/retained-clean/src
export REPLAY=$(mktemp -d)
bash replay.sh
```

The clean replay verified the named bundle on its base, checked the
bootstrap and host-tool hashes, built with the complete C link commands
in build.sh, compared all four artifacts, ran the three CPU link lanes
and negative controls, compared native descriptor bytes, and repeated
the final GPU trace/byte comparison. It exited 0 at a clean tree.
The source checkout /tmp/osd-aea4af39/src was locally rebased against
its retained base. No remote publication or control-host work was performed.

To repeat the profiles and sanitizer diagnostics after replay:

```bash
packet=$PWD
export OUT="$REPLAY/build" RESULTS=$(mktemp -d) BASE_BUILD=$(mktemp -d)
(cd "$LOCAL_TOWER" && OUT="$BASE_BUILD" bash "$PRIOR/build.sh")
cd "$REPLAY/src"
bash "$packet/cpu-checks.sh"
bash "$packet/hardware.sh"
bash "$packet/trace.sh"
bash "$packet/bench.sh"
bash "$packet/sanitize.sh" address
bash "$packet/diagnose.sh"
bash "$packet/sanitize.sh" thread
```

The address wrapper and thread wrapper each returned 1 from their
recorded failing lanes. diagnose.sh returned 0. Integration into the
actual Draw application and tests on other driver/ABI targets remain
with their owners.

## Draw’s independent CPU receipt

Draw reports 20/20 CPU cases at 3b0c80e4 using its verbatim texture loop
and read_exact, with the canonical 27,541,680-byte file. Its independent
per-field check covered 6/2/2/4/2 regions. Draw reports the source-block
SHA-256 c4074cad66dad564a41d31430fc7ea89513959ffc7e4bc6ae99e46623b30c0b5
and the textual field-trace SHA-256
f1e549d9291d7604185e267952e5a0f203c714711a6db4d0567c8e44d4da6dee.
Draw's file reader rejects raw bitmap layers 1 and accepts nonzero ignored
words and changed texel contents. Draw also tested diagnostics and copy
counts for malformed fields, truncation and trailing data.

Host 12 checked all 208 field values per lane against literal rows from the
confirmed contract. draw-fields/{sdk,tower}.fields are the numeric values
decoded from the saved 36c01243c SDK and builder captures. Rows are ordered
fonts, bitmap, inverted, firmware, images. Columns are bufferOffset,
bufferRowLength, bufferImageHeight, aspectMask, mipLevel, baseArrayLayer,
layerCount, imageOffset.x/y/z and imageExtent.width/height/depth.
Draw provided the text hash and receipt. Its actual textual trace was
unavailable here. The two numerical checks therefore establish agreement
with the confirmed fields independently of Draw's text encoding. The
external builder's zero-before-write refusal is evidenced by the earlier
guard tests, separately from Draw's file-gate diagnostics.

The receipt revision changes two documentation files. build-source.txt
and build-source-tree.txt identify the original compiled and GPU-tested
source. prior/implementation-replay.log records that full clean replay.
To repeat the receipt verification on a clean tree, run from this packet:

```bash
LOCAL_TOWER=/tmp/osd-aea4af39/retained-clean/src REPLAY=$(mktemp -d) bash draw-fields/replay-receipt.sh
```

This command verified the bundle, tree, implementation diff and retained
binary hashes before comparing the saved scalar values. It exited zero.
