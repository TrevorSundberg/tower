# Vulkan command pool and primary acquisition

Slot 12 assignment `b6d43b6e-508b-470d-8d2f-75b19b39a323`. The verified
one-commit bundle contains `f56b272a0f812dcda2b9ea042320a0dc192f3c22`,
parent `a2d79120f068fe7f57dceb656b1c0d427a81ae1a`, tree
`69bf439e377e90cdb17a55d6282cdb451def6272`. Rendering owns these
Vulkan library and client changes. The manager owns remote publication.

The raw clear, SDK clear and common counted capture pass device, selected
family, flags and operation labels to a Tower helper. Only the counted
caller requests RESET_COMMAND_BUFFER. The helper transfers the device,
pool and one primary together after both acquisitions succeed. The caller
borrows its command slot through begin, recording and submission, then
releases the pool after the existing completion decision. On allocation
failure the helper destroys its private pool on the device that created
it. Pool destruction releases the primary. The caller still owns its
fence, staging resources, mapping and completion recovery.

## Observed on the assigned parent and candidate

* Both signed failures clobbered driver output slots in the standalone
  Tower recorder. Its initialized owner stayed empty. Create −1 triggered
  no allocation or release. Allocate −2 triggered one matched pool
  destruction. It tested a nonzero family (13), flags 0 and 2, both
  descriptor tags, null allocator, primary level, count one, successful
  transfer, empty release and repeated release.
* Four separate Linux applications selected the RTX 3090, NVIDIA
  565.57.01, Vulkan 1.3.289, physical device 0, family 0 and queue 0.
  Both SDK entries bound their production DSO imports. Each fence
  signaled and every healthy validation count was zero. Raw and SDK
  clear each matched the 32-byte guarded binary, SHA-256
  `19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374`.
  Both counted entries matched the 112-byte binary, SHA-256
  `a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
  Complete parent and candidate stdout matched for each entry.
* Each application and revision ran nine debugger controls. Real
  operations checked the original device and queue family, pool flags,
  level/count, allocated primary through reset (counted), begin, end and
  submit, and fence/pool destruction relative to wait, staging map/unmap
  and memory release. Both construction failures injected non-null
  driver outputs, checked the exact label and signed result, and
  stopped before any begin or submit. Both clear guards stayed intact
  and counted made zero comparisons. Each allocate failure destroyed
  the successful pool exactly once. See results/*.gdb.7 and *.gdb.8.
* The other seven modes were healthy coherent, forced noncoherent
  selection, map −5, invalidate −2, wait −1 with real queue recovery,
  submit −1, and wait −1 followed by drain −2. The last mode reached
  SIGABRT with the fence and pool live. Faults were injected. The
  dedicated two-queue test ran twelve times per revision. Queue 0's
  real fence signaled and the owner released its pool while queue 1
  remained pending. A separate host signal allowed queue 1 to finish.
* All four Linux depfiles and both Win64 five-import source closures
  selected the intended Tower files. Ordinary and MinGW CRT links
  reproduced the existing five SDK imports. Both documented two-import
  controls also cross-linked. The parent PE hashes reproduced the four
  reviewed SDK builds. The Linux DSO (16 exports), DLL and import
  library were byte-identical between revisions. build/win-artifacts.sha256,
  build/control-*.sha256 and the normalized import tables identify
  each output. Win64 hardware execution belongs to slot 11.
* The binary references were taken from the manager-reviewed dc3364af
  packet, SHA-256 `55a80ec0df7c499c467b76928a7cb89c4e2e0f0e5397d7da03685db75553b918`.
  We verified its member manifest, directly compared its archived bytes
  and checked the Tower CPU fixture source blobs at 3dd5f11f, child
  of a580e70a. Draw's reference revision is 36f61b4b, as recorded in
  readback_v1.md. Linux clear kept its prior 20-byte loan. The full
  caller array, including row padding and exterior guards, was checked.

## Measurements and limits

One application at a time on the EPYC 7282 (16 cores/32 logical, 15.36
CPU quota) and RTX 3090. All builds used the published Linux x64
bootstrap and one compiler worker. After verifying pixels, seven
alternating paired samples followed one warmup. Separate instrumented
builds timed just pool creation through successful primary allocation.
All timed outputs matched the corresponding healthy outputs. Median
acquisition µs, parent → candidate, were 39.95 → 41.88 for raw clear,
42.43 → 43.28 for SDK clear, 32.74 → 33.87 for raw counted and
33.25 → 30.42 for SDK counted. Each pair's ranges overlap.
Whole-process median wall was 0.30–0.31 s. profile/process.tsv contains
wall, user, system, peak RSS KiB and elapsed ns for each sample.
Tower allocation totals/peaks were 152/152 bytes per clear and
3376/1752 per counted run, with zero live bytes at exit. Three warm
serial builds per revision and representative entry reproduced their
binaries. See profile/compile.tsv and the committed journal.

LLVM ASan passed the recorder with leak checking and all four real
application paths with address checking. The full-process raw clear
leak check reported 3511 bytes in eight allocations, with Khronos
validation-layer frames, on both revisions. TSan failed before main at
the denied personality call (139). The sanitizer command returned 1.
There is no native Tower UBSan frontend. The link maps, instrumented
functions, raw reports and statuses are under san/. Actual device loss,
real allocation refusal and noncoherent hardware remain unexercised.

## Reproduce

On a reader containing the assigned parent, from the extracted packet,
with the slot 12 LLVM 19, glslang, SPIR-V tools, Linux Vulkan SDK,
validation layer and NVIDIA ICD configured as in commands/env.sh, run

```bash
bash commands/verify.sh
bash commands/replay.sh "$TOWER_READER" "$NEW_WORK_DIRECTORY"
```

Replay fetches a shallow copy of the assigned parent, verifies and
imports the bounded bundle, rebuilds each revision and rechecks the
Linux binaries, DSO and hardware stdout against the packet. It also
builds and runs the recorder and the existing completion and mapping
controls. logs/replay records the completed clean run. The first
shared-clone replay could not traverse a missing historical blob in
the workspace's partial reader. Fetching only the complete parent
snapshot resolved the dependency. The initial observer stop error and
sanitizer failures have separate logs.

The following commands ran in commands/ with fresh base/ and src/
snapshots, runtime/, and the evidence subdirectories prepared. env.sh
records the exact host paths and accepts WORK and TOWER_SDK_ROOT.

```bash
bash build.sh before
bash run.sh before
bash unit.sh
bash build.sh after
bash run.sh after
bash win-setup.sh
for tag in before after; do bash windows.sh "$tag"; done
bash roots.sh
bash inputs.sh
bash controls.sh
for tag in before after; do bash interval.sh "$tag"; done
bash profile.sh
for tag in before after; do
    bash faults.sh "$tag"
    bash alloc.sh "$tag"
    bash two.sh "$tag"
    bash win-control.sh "$tag"
done
bash compile-profile.sh
bash sanitizers.sh
```

The shared main checkout already had a modified readback_v1.md and the
initial pull refused to rebase. Its work was preserved. Implementation
used main in an isolated clone. At final pull the SDK advanced to
`a4369920a1c7b43a071701de6b2121310c0b7288` with slot 11's documentation.
The clean local rebase is `82091daa9732bebf8764aecc80d37813ecea54ef`.
Only the journal and Win64 README differ between the pinned and rebased
trees. build/rebase-delta and build/rebase-commit-parent-tree record
that check. The source bundle and fresh replay use the assigned parent.
