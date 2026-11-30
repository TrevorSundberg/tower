# Host 12 · all five Draw OSD texture shapes and staging lifetimes

Job aea4af39-d255-46e1-bbfc-60a23127eaa7. The local evidence adds a
full-size raw Vulkan C versus external C-to-Tower comparison. Each
texture owns a new staging allocation. Both runs retain every source
image and view through verification of all five sampled results.

| Tower input | Revision |
| --- | --- |
| Local source on isolated main | 75476dcd1013af214d518084c5883c41f0bc815b |
| Tree | 4a0c5548fb717efbaa10268aa42661caf2fc7809 |
| Bundle prerequisite | aa520bf5c1a479bfe34fdf341a647558487701c9 |
| Named bundle ref | refs/tags/evidence/aea4af39-d255-46e1-bbfc-60a23127eaa7-retained |
| Recorder | 2dfb3fd47, tower_vk_osd_texture_upload_record_v1 |
| Prior confirmed receipt | 7170d3b57, checksums under prior/ |
| Full inventory fixture, explicit labels and observer | 84bb5e08e, 461c8c608, 3a8890d14, cffa0525c |

## Draw's independent raw application receipt

Draw reports runtime d1060797, manager 41d8b9ba, Wine Win64, RTX 3060,
NVIDIA 595.99.02. Draw parsed first.log, reported SHA-256
144f9c66cba64f08ceadf793d701a3315e5ca7556358f606fd54ed35f7bff383.
Its trace contained 5 copies, 16 regions, 28 exact transitions with the
actual handles, masks and ranges, and five same-queue unfenced retirements
before staging unmap/destroy/free. All five images survived. The original
process exited 1 with reported Wine loader diagnostics. This receipt has
no per-texel readback or new provider. Host 12 received this account from
Draw and did not access or independently hash first.log.

Draw separately confirmed the source contract at
752f55c1280a1c737eedeaa46285af2a199aa37d, draw.c blob
7b6ee8f42bbde29790364d3de73a5d75216cbf1d, and reported the digest of
assets/osd/textures.bin in osd_texture_upload_record_v1.md.

## Tower's independent on-device comparison

Linux x86-64 selected discrete NVIDIA GeForce RTX 3090,
UUID cd3d9791fe794e0b3ec29fc16b74d31c, NVIDIA 565.57.01,
Vulkan 1.3.289, graphics family/index 0/0 with synchronization2.
Each raw/external process used its own logical device on this same
physical adapter and ICD. The DSO and object matched the prior receipt
byte for byte.

| Link artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| bin/osd_texture_upload_record.o | 1528 | b2cd884a14b66be6454083455e7e89eb18df5b4af79eae9dc6c2a722d3118d95 |
| bin/libtower_osd_upload.so | 13616 | 5c4ac7f51247f0ec6555bcfa25f13eade719f1e930b2b24e6c9adf0115431815 |

The recorder takes the borrowed primary, staging buffer, image, actual
layer and mip counts, region count and VkBufferImageCopy array. It issues
ascending per-layer initial barriers, one complete copy, then ascending
per-layer final barriers for FRAGMENT_SHADER / SHADER_SAMPLED_READ. The
source, header and exact native link commands are in
osd_texture_upload_record_v1.md. The raw control uses the Vulkan SDK's
native C structures and symbols. The external C object references the
Tower DSO. See build.sh, bin/ and inventory/ for link maps and checks.

| Texture | Base extent, layers × mips | Synthetic staging bytes | Guarded sampled bytes |
| --- | --- | ---: | ---: |
| Fonts, R8_UNORM | 2048×2048, 6×1 | 25165824 | 100761648 |
| Bitmap, R8G8B8A8_SRGB | 256×352, 1×2 | 450560 | 454800 |
| Inverted, R8G8B8A8_SRGB | 256×352, 1×2 | 450560 | 454800 |
| Firmware, R8G8B8A8_SRGB | 256×352, 4×1 | 1441792 | 1453088 |
| Images, R8G8B8A8_SRGB | 64×64, 2×1 | 32768 | 33808 |
| Total | 5 textures, 16 subresources | 27541504 | 103158144 |

Both raw C and external Tower exited 0 with zero synchronization-validation
warnings/errors. The native recording capture checks every mask, layout,
region, subresource and pointer identity. The full-size hardware trace
then matched the owner's 4408 expected bytes against the descriptors
forwarded to the loader. A separate 6048-byte trace (189 events) checks
that each successful end/submit/idle uses the same queue and primary,
the submit has one primary, no semaphore waits/signals and a null fence,
then the matching staging allocation is unmapped, its buffer destroyed
and its memory freed. After the fifth release, source views are bound
for a total of 16 fragment draws. All five sets of source view, image
and memory handles are released only after the last read retires.
An offline mutation interchanging the first successful idle and unmap
failed the verifier with exit 3. The complete traces are under
inventory/trace/.

Both GPU paths and the independent row-stream oracle matched all
25759744 sampled texels, row padding and outer guards. The synthetic
input labels each row, layer, mip, texture index and 256-texel block.
Rendering uses texelFetch in the final shader-read-only layout. A
separate attachment and host barrier provide observation. The actual
Draw pack, Draw shaders and Wine application were not used here.

The full 103158144-byte capture has SHA-256
140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b
in each lane. inventory/pixels/ stores both captures losslessly compressed.

## Replay and measurements

Extract the packet and run the following on host 12 with its pinned SDK.

```bash
sha256sum --quiet -c SHA256SUMS
LOCAL_TOWER=/tmp/buffer-upload-02f6d984/src REPLAY="$(mktemp -d)" bash replay.sh
```

The clean local replay verifies the source bundle on its sole prerequisite,
rebuilds and compares both link artifacts, then runs the CPU inventory,
small and bitmap-sized hardware fixtures, negatives, descriptor tracing,
counted raster, prior buffer/finish and pending-fence checks. inventory.sh
and inventory_trace.sh add the full hardware and lifetime comparisons.
The command log and real exit are retained-replay.log and retained-replay.exit.
The earlier packet's logs and recorded limitations remain as historical
evidence identified by prior/confirmed-manifest.md.

Three alternating fresh processes per lane ran on the EPYC 7282, warm
files, affinity 0–31, cgroup quota 15.36 cores, one caller, one queue.
Each case checked the same full output. Median wall/CPU were
2260.88/2261.04 ms raw and 2237.70/2238.50 ms external. Peak process
RSS medians were 116032/115824 KiB. Mean recording time per image had
medians of 88.64/87.78 µs raw/external. Process totals include device
creation, validation, all uploads, sampled draws, waits and the 98 MiB
checked capture. These are host 12 measurements only.

Run the following from the replay source root with EVIDENCE set to the
packet and OUT exported to the replay build path to reproduce the
inventory-specific sanitizer evidence.

```bash
bash "$EVIDENCE/inventory_sanitize.sh" address
bash "$EVIDENCE/inventory_diagnose.sh"
bash "$EVIDENCE/inventory_sanitize.sh" thread
```

Both CPU address checks and address-only GPU runs passed. Full leak
checks with sync validation exited 1 with 4187 bytes in 15 allocations
for each GPU lane. Repeating with only that feature omitted returned 0
and matched every output byte. Allocation ownership remains unresolved.
Both TSan CPU and both TSan GPU attempts exited 139 at the container
personality check before main. The address/thread wrapper commands each
returned 1 and the diagnostic command returned 0. The instrumented
retained owner and recorder IR, maps, logs and exits are under
inventory/sanitizers/. Source-level Tower UBSan and instrumented driver
coverage were unavailable. Draw application integration remains with Draw.
