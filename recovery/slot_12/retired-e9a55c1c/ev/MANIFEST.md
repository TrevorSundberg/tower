# Retired Vulkan images in the Linux shared library

Slot 12 job `e9a55c1c-b6be-4c00-ad4d-7786b0cebbe9`. Review commit
`f5836de37ed168cb481271da9a5b724cc4f59bd0`, tree
`5a89e951578edfbbab18c9f9b6869cd0b601f81e`. The bounded Git bundle
requires `6e94f10f8aeafb1a72b7dd1a1c798221b2496d40`, the published
fifteen-entry Linux package. Its SHA-256 is
`6d484f2f9a7281a005f8e70fc6599114221fdcd01d4fd1acbc45d415e2a92a99`.
The registered reader fetched the retirement provider at requested commit
`6aa610c90736056cf0bd2f0fd7937ff81c4a1b7a`. The implementation,
SDK header and two recording files match code commit 5dea5876. The fifth
file is the published contract. See source-comparison and provider.blobs.
At handoff the provider ref had advanced to de7e792d. This result uses the
assigned 6aa610c9 files. The packaging base was still the published tip.

## Results

| Check | Observed |
| --- | --- |
| Published object and standalone shared recording clients | Exit 0 each. All three published object/DSO/COFF digests matched. |
| Full production rebuild and independent relink | Byte-identical 15,576-byte DSO, SHA-256 `2d924e642e1820a8651015802bf56c332215178db373709ee80a5f5d91be76bf`. Sixteen exports. SONAME libtower_graphics.so. DT_NEEDED libvulkan.so.1 only. |
| SDK recording owner | cpu/raw.rows and cpu/linked.rows match all eight subsets. The right side of each bar is the empty trace on the cleared second call. One and four pthread owner runs passed. |
| Mutation and old DSO | Image before view fails both recording fixtures at mask 3, exit 4. Linking against fifteen exits 1. Eager loading with fifteen exits 127 at the new symbol. |
| Existing clients | Three SDK recorders, planner, fifteen-linked serial and threaded memory recorders and external C/device client exited 0 against sixteen. compat/resolved contains all fifteen original names. The fifteen-linked GPU executable also passed against the old and new libraries. |
| Five-image hardware path | Physical device 0, discrete RTX 3090, PCI 0000:81:00.0, 10de:2204. UUID cd3d9791fe794e0b3ec29fc16b74d31c, API 1.3.289, driver 565.57.01. NVIDIA ICD, family/queue 0/0, sync2, Khronos 1.3.239 synchronization validation, zero warnings/errors. |
| Pixels and lifetime | Raw and linked checked all sixteen reads and 103,158,144 bytes. Both captures match SHA-256 `140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b`. All five owned views, images and allocations matched the creation/binding events and retired once. All 21 submit/idle pairs precede final release. |
| Original guarded RGBA8 | CPU controls from 3dd5f11f on the a580e70a lineage passed. The selected RTX returned two matching pitch-12 rows under a signaled fence. The tight active-byte SHA-256 is f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88. |
| ASan, fatal SDK UBSan, LSan and TSan on CPU | Both four-owner routes passed. CPU TSan had one raw and seven linked restricted-personality starts, each 139, before success. |
| ASan on device | Sync-validation runs with leaks disabled passed both arms. Leak detection on the same setup returned 1 in both arms, 4,187 bytes / 15 allocations. Pixels and the lifetime stream still matched. Core validation with leak detection on linked returned 0. Attribution remains open. |
| TSan on device | Raw had twelve restricted-personality starts (139), linked had five. Each then returned 66 after a nested sanitizer SEGV. Neither arm reached verified hardware coverage under TSan. |
| Restored bundle | A clean reader checkout applied the bundle over its sole prerequisite. The final smoke replay passed both GPU routes, all prior SDK bindings, CPU and mutation checks and the separate 2×2 oracle. |

The test C owner carries all bookkeeping. The recorder verifies the complete
charge and peak inside each callback including free, then checks the remaining
bytes/count and both peak counters after each return. The full 64-byte owner
must be cleared. The real-device fixture used five valid owned triples. Its
source images each have a single dependent view. CPU subset permutations
exercise call policy. Extra mip views, shared allocations, swapchain images,
borrowed aliases, device loss and Draw application use have separate ownership
or execution requirements. The archived allocations' fixture observation at
bind stays outside the retirement API.

The reviewed GPU source is the same archived b68b1835 fixture and earlier
construction patches in both arms. The retirement fixture patch adds ten
markers to the previously verified 189-event stream. Each begin/return pair
encloses exactly one view destroy, one image destroy and one memory free. The
lifetime verifier checks the sampled binding, command/queue completion and
the exclusive triplet. The view verifier checks every destruction against the
creating device and null allocator. Earlier failure and target/staging cleanup
use the previous code. Draw's 9fc0c9be ownership contract is identified in
image_retirement_v1.md. This worker used Tower sources only.

## Evidence

* `release/` retains the production DSO, header, object, separately compiled
  C callers, both OSD executables, CPU fixtures and published standalone
  checks. `tested-binaries.sha256`, `inputs-release.sha256`, `client.sha256`,
  `release.sha256`, maps, disassemblies and ELF listings identify tested files.
* `gpu-linked-trace/bindings` resolves the linked C executable to the new
  DSO, and its three Vulkan imports through liblife.so to libvulkan.so.1.
  `linked-caller.dis` identifies the external C relocation. Every GPU
  directory contains the creating device, actual execution log, handle events,
  capture digest, pixel and lifetime checks, timing and exit. The trace
  directories retain gzip-compressed captures and decoded event words.
* `device.log`, `cpu.log`, `compat.log`, `instrument.log` and
  `san-*.log` give expanded commands. Every sanitizer attempt has its own
  application log and exit. The sanitizer matrix returned 1 on the recorded
  GPU findings. `address/entry.ll` shows the scalar-only helper with no ASan
  memory access. `thread/entry.ll` shows TSan entry and exit hooks. The maps
  and recorder hook lists show coverage at the pthread and C owner boundary.
* `host.txt`, `gpu.csv` and the previous packet's checksummed SDK inputs
  describe the host. Timing files give wall ns, user/system µs and max RSS KiB.
  Three warm-file paired processes per arm on the EPYC 7282 / RTX 3090
  measured raw GPU wall 2.285, 2.335, 2.074 s and linked 2.330, 2.293,
  2.048 s. The journal gives corresponding one- and four-owner CPU samples.
  These are end-to-end fixture timings.
* `inputs/` includes the verified original fifteen-entry packet with its
  full previous LSan/TSan records and guarded fixtures. It also contains the
  checksummed Debian LLD 19 package used for the standalone contract check.
  `first-iteration.tar.gz` retains the initial implementation measurements,
  diagnostics and real process exits. The successful final trace run added
  per-mask CPU rows and trace-optional GPU markers.
* `clean-path-mismatch.log` records a first clean comparison that failed on
  the archived GPU owner object's symbol table. The Tower LLVM symbols name
  the absolute source directory. The clean optimized IR matched after
  substituting only the build root. `compare_client.sh` rewrites only the
  path-qualified local symbol names in comparison copies and checks every
  remaining byte of the owner object and both executables. The untouched
  executables are the ones run. The production DSO, retirement object, C
  callers and CPU binaries matched directly. The clean original hashes,
  maps, captures and exits are in `clean-replay-results.tar.gz`.

## Reproduce on slot 12

Set PACKET to the absolute path of this unpacked directory. The
checksummed fifteen-entry packet uses the existing slot's pinned
/tmp/tower12/sysroot toolchain, ICD, validation layer and runtime paths.
Use a new checkout and work directory.

```bash
set -eu
(cd "$PACKET" && sha256sum --quiet -c SHA256SUMS)
id=e9a55c1c-b6be-4c00-ad4d-7786b0cebbe9
base=6e94f10f8aeafb1a72b7dd1a1c798221b2496d40
git init -q -b main review-src
git -C review-src fetch --no-tags "$TOWER_READER" refs/heads/rendering/linux-vulkan-library-b8b88b52
git -C review-src merge --ff-only "$base"
git -C review-src bundle verify "$PACKET/$id.bundle"
git -C review-src fetch "$PACKET/$id.bundle" "refs/jobs/$id/review"
git -C review-src merge --ff-only FETCH_HEAD
bash "$PACKET/replay.sh" "$PWD/review-src" "$PWD/replay-work" smoke
```

Use `ordinary` to run three GPU timing pairs and the unchanged legacy device
executable too. Use `instrumented` for the ordinary checks followed by
the CPU/GPU sanitizer matrix. Each attempt preserves its real exit and the
matrix exits nonzero if a sanitizer run fails. For capture comparison
directly from the unpacked packet, run in Bash with pipefail enabled

```bash
cd "$PACKET"
cmp <(gzip -dc gpu-raw-trace/guarded.bin.gz) <(gzip -dc gpu-linked-trace/guarded.bin.gz)
gzip -dc gpu-linked-trace/guarded.bin.gz | sha256sum
```

The opening pull in the shared checkout refused the pre-existing unstaged
readback_v1.md edit. All implementation commits and final verification used
isolated local main checkouts. No refs were pushed. Publication and Draw
adoption remain with their respective owners.
