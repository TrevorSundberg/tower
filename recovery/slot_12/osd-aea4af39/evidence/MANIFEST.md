# Host 12 rendering handoff

Job aea4af39-d255-46e1-bbfc-60a23127eaa7. The copy ABI calibration and
offline replay are complete. The production osd_create recorder is blocked
on Draw's source handoff. The earlier finish handoff in prior/ identifies a
buffer-to-image copy and transitions. It does not give the exact texture
upload source pin/blob, signature, format, descriptor values,
subresource/copy regions or post-upload consumer. The prior buffer pin
41d8b9badce3e6520d43b798c44cbb7e19b6d57c supplies only the reviewed
buffer-upload contract. The public OSD entry remains unallocated.

| Git input | Revision |
| --- | --- |
| Reviewed upload base / only bundle prerequisite | aa520bf5c1a479bfe34fdf341a647558487701c9 |
| Blocking finish dependency in that base | 44f2cdf6d29e20f00b8d0ead7c1bfec721c46933 |
| Native SDK declaration + audit | 43c422e4e |
| Private C and Tower checks | aa86815b21cf5a07ef421b6fc288b0a006ea1235 |
| Verified main of local isolated checkout | 78aae221500f55101f402718c64a989cb5c43439 |
| Bundle ref | refs/tags/evidence/aea4af39-d255-46e1-bbfc-60a23127eaa7 |

Read HEAD, tree.txt, commits.txt and bundle-verify.log for exact identity.
The Vulkan declaration reuses VkBufferImageCopy, handle, extent, signed
offset and subresource types. The library has an opaque sync2 image
barrier and a defined legacy barrier. Neither establishes Draw's API
choice. The integration must obtain both image transitions, every scope
and layout, counts, pointers, queue-family indices, subresource ranges,
per-region offsets/pitches and the downstream sampler or other consumer.
Draw retains ownership of allocation, staging, mapping, primary, image,
submission and retirement. This packet uses only worker-local objects,
the pinned SDK and the existing GPU slot.

## Verified preparation

control.c independently builds Vulkan SDK descriptors when compiled raw.
In external mode it resolves fixture_tower_copy in a separately linked
Tower DSO which builds its own region array. The capture executable
interposes the sole vkCmdCopyBufferToImage for inspection while each
pointer is live. It checks both region records, handles and layout. It
also tests high 64-bit offsets without allocating them. The deliberate
second-region row-pitch error exits 3. The device executables use the
real loader. results/*-bindings.txt and icd-*.txt show the raw caller
or Tower DSO resolving the command in libvulkan.so.1 and the NVIDIA ICD
entry points. Both runs selected the same physical device and ICD in
independent processes, each owning its VkDevice and primary.

The calibration image is a fixture-selected 5×3 RGBA8_UNORM optimal
device-local image, flags 1. Coherent staging and readback both have flags
6. Staging holds row 1, row 2 and finally row 0. The first region starts
at 60 and writes row 0. The second starts at 4 with a seven-texel pitch
and writes rows 1 and 2. Every byte varies with component, texel, row and
trial. The output mapping has four outer guard bytes at each end and
twelve padding bytes in each 32-byte row. All 104 bytes in each trial
match a separate linear Tower byte oracle. The fixture runs on one
graphics queue and reuses the same image, staging, primary and readback
after blocking finish. Each trial retires an upload and a separate
readback. Its pre-copy image transition, transfer-source transition and
transfer-to-host visibility are fixture commands. It exercises transfer
reads only. Sampled-rendering visibility and production image lifetime
remain open.

| Observed check | Result |
| --- | --- |
| CPU raw and external, both region descriptors | offsets 4 and 4294967308, exit 0 both |
| Hardware raw and external | 32 images each, 0 validation warnings/errors |
| 3328 guarded bytes, raw, external and oracle | SHA-256 0904793d9a79db33349d798f1009120b710896f7e593d87249a933731df34c71 |
| Device, driver, queue | GeForce RTX 3090, cd3d9791fe794e0b3ec29fc16b74d31c, NVIDIA 565.57.01, Vulkan 1.3.289, 0/0 |
| Prior local packet clean replay | exit 0, original 73-byte and 64 MiB captures and finish reference reproduced |
| New bundle clean replay | exit 0, identical fixture object/DSO, bytes, prior buffer object/DSO, signed finish outcomes, pending-fence boundary in raw and external lanes |
| Prior async boundary | VK_NOT_READY before release, subject and binary consumer fences both completed after release |
| CPU capture with ASan + C UBSan | raw 0, external 0 |
| GPU capture with ASan + C UBSan, leak detection disabled | raw 0, external 0, bytes matched |
| GPU capture with full leak checks and sync validation | raw 1, external 1, 3432 bytes in 7 unsymbolized allocations each |
| Same leak checks without the sync validation feature | raw 0, external 0, bytes matched |
| TSan | four exits 139 at container personality check before main |

The leak-check difference is diagnostic. The allocation call sites lack
symbols. Link maps and finite instrumented Tower function bodies are under
sanitizers/. Source-level Tower UBSan and GPU-driver instrumentation were
unavailable. The recorder makes no allocator or worker calls. Ordinary
device tests used Khronos synchronization validation. No Draw frame ran.

## Profile

Five alternating checked processes per lane on EPYC 7282, affinity 0–31,
CPU quota 15.36 cores, one calling thread, one queue and one device per
process, warm files. Output was checked against all captured bytes.
Medians from results/*.time and results/*-[1-5].log are below. Record
calls include the layer. Process times include device creation, both
finishes, verification and binary capture. No cross-device or parallel
speedup measurement applies to a single caller-owned recording operation.

| Measurement | Raw C | External C / Tower |
| --- | ---: | ---: |
| First / second host recording call, µs | 60.15 / 11.39 | 67.20 / 11.49 |
| Per-call mean over 32, median across processes, µs | 11.02 | 11.38 |
| Process wall / CPU, ms | 313.62 / 312.12 | 311.73 / 309.90 |
| Peak process RSS, KiB | 91232 | 91256 |

## Replay

From the extracted archive, using the worker's reviewed local source and
the pinned SDK in host.env, run the commands below. A fresh directory
is required so replay cannot overwrite existing work.

```bash
sha256sum --quiet -c SHA256SUMS
LOCAL_TOWER=/tmp/buffer-upload-02f6d984/src REPLAY="$(mktemp -d)" bash replay.sh
```

build.sh uses bootstrap/linux-x64/towerc with one job, LLVM 19 and the
Vulkan headers pinned in toolchain.sha256. exercise.sh, negative.sh and
buffer.sh run from the reconstructed checkout. Each command, output and
exit is recorded in clean-replay.log and clean/. Prior signed finish
failure paths keep ownership on the caller. A failed async fence check
fails the replay.

For sanitizer reproduction set OUT to the absolute clean replay build
directory and run from its src directory with the evidence scripts:

```bash
bash "$EVIDENCE/sanitize.sh" address
bash "$EVIDENCE/diagnose.sh"
bash "$EVIDENCE/sanitize.sh" thread
```

The address and thread scripts return nonzero when a lane fails. Both
aggregate runs exited 1 here. The packet keeps the original failing import,
missing Foundation root and oracle-narrowing logs alongside the corrected
clean replay. The named bundle contains only commits after the reviewed
upload base. The archive carries a copy of this bundle for offline replay.
