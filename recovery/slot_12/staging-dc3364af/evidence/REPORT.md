# Vulkan buffer acquisition and retirement on slot 12

Assignment dc3364af-203d-4f3e-8ec2-290c16cfc8c0 for the Tower rendering
coordinator. The handoff is one commit, 9c61c1c36054716a4ba354dfde03db490343628a,
with the specified published parent 53c0d291d98a2e0f0fcfba6506cc6b726ccab86e.
The shared main checkout had existing edits, so its initial pull refused to rebase.
All implementation took place in a separate clone on main. The coordinator
owns publication. No shared checkout, release ref, hosted app, or worker
allocation was changed.

The imported Tower buffer owner takes a logical size, usage mask and
required properties. Construction returns a bound pair and its memory flags
only after a successful bind. Earlier failures unwind exactly the acquired
objects. Release destroys the buffer before freeing its memory. The caller
owns submission, retirement, mapping and image lifetime. The old Win64 OSD
upload control stages a pinned fixture archive for its CountedBuffer
helpers. Its staged sources belong to that historical recipe.

## Checks and outcomes

* The standalone library object compiled first. The Tower driver recorder
  passed its five cases at logical/requirement sizes 4294967315/8589938688.
  Destruction events were empty for clobbered create −1, D for no compatible
  type, D for clobbered allocate −2, DF for bind −4 and DF after successful
  owner handoff. D and F checked distinct buffer and memory addresses.
  Empty and repeated release generated no driver call.
* All four ordinary raw and external SDK entries passed Khronos sync
  validation on NVIDIA GeForce RTX 3090, driver 565.57.01, API 1.3.289,
  physical index 0, queue family 0, queue 0. The signed hardware driver
  operations used in the healthy comparisons all succeeded. The parent and
  candidate printed identical results. Clear matched all 32 bytes, SHA-256
  19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374.
  Counted matched all 112 bytes, SHA-256
  a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6.
  The accepted 32- and 112-byte binary oracles came from the previous sealed
  slot 12 readback packet. The two Tower CPU fixture sources were also
  verified against 3dd5f11f, the direct child of the requested a580e70a.
  readback_v1.md identifies Draw's C reference at 36f61b4b. This assignment
  did not fetch Draw or rerun its C reference.
* Both clears requested 16 bytes, usage 2. Counted requested 327684 bytes
  with usage 289 for indirect/storage/source, 8 with usage 66 for indices,
  and 80 with usage 2 for staging. Real allocation sizes were 16, 327696, 8
  and 80 respectively. The first allowed type selected was 3 for staging
  (properties 6) and 0 for the others. All bound at zero. Traces match all
  buffer/memory pairs through the signaled fence, destruction and free.
* Sixteen candidate debugger controls stopped before submit, map or result
  publication. Both clears retained 32 guard bytes on each failure. Both
  counted callers made zero result comparisons. Signed create −1,
  allocation −2 and bind −4 and the no-type diagnosis were checked at the
  four application boundaries. The signed failures were injected.
* Seven traces on each of four entries on each revision checked retirement
  and mapping. Removing the coherent bit in the application exercised
  invalidate. Map −5, invalidate −2 and submit −1 were injected. A wait
  refusal drained only the submitting queue. A second drain refusal
  aborted with the resources live. Twelve two-queue runs kept the other
  queue pending until signaled. Hardware noncoherent memory and actual
  hardware faults remain open.
* Four Linux source closures and both Win64 links used the selected
  Foundation/Vulkan modules. Imports compared equal with the assigned
  parent. The release DSO, DLL and import library reproduced byte for byte.
  Their SHA-256 prefixes are 2d924e64, 8fc64f24 and 2d56f882. DSO exports
  count 16. Hardware execution on Win64 belongs to slot 11.
* The branch advanced at final pull. Separate compatibility builds used
  upstream 49a7e06f2e0939d59734cf17425b0b36e870d309 and local clean rebase
  930a94e68b8e938618c703eac7b4e18f97a2e405 (tree in
  build/compat-head-parent-tree). Its five-import Win64 ordinary and CRT
  executables cross-linked, and each retained exactly its own parent's
  import table. Its four Linux binaries and device outputs were identical
  to the corresponding assigned-base builds. The source handoff stays at
  the approved base. compat/ contains the separate qualification receipts.

## Costs and instrumentation

After device correctness checks, seven alternating paired time samples
followed one warmup, on the same EPYC 7282 (16 cores, 32 logical, quota
15.36) with one application process and submission thread. Median whole
process wall was 0.30–0.31 s. Median staging create-to-bound times in µs
were raw clear 356.17 → 359.63, SDK clear 349.70 → 352.86, raw counted
343.22 → 340.72 and SDK counted 339.38 → 341.79. Each pair's observed
ranges overlap. The separately compiled interval probe uses monotonic
time and writes outside the measured interval. profile/ contains the raw
wall/user/system/RSS/interval samples. Allocation totals and peaks matched
both revisions, with zero retained Tower bytes. Raw and counted-app compile
samples compare one and four compiler workers and verify artifact bytes.
The committed journal has the full performance table.

ASan passed the recorder (including leak detection) and all four hardware
entries (address checks). The full-process raw clear leak check exited 1
on both revisions reporting 3511 bytes in eight allocations with validation
layer frames. TSan stopped before main at the denied personality call
(exit 139). Native Tower UBSan is unavailable. sanitizers.sh returns nonzero
for these recorded outstanding checks. san/ retains reports, link maps and
instrumented function excerpts.

## Reproduction

On a reader containing the assigned parent, with the documented LLVM 19
toolchain, Linux Vulkan SDK and NVIDIA device configuration in commands/env.sh,
run from the extracted packet. The replay builds the parent, restores the
single-commit bundle into a fresh clone, builds the candidate, verifies
binaries and ordinary outputs against the packet, and runs the three Tower
recording and completion executables.

```bash
sha256sum --check --quiet SHA256SUMS
git -C "$TOWER_READER" bundle verify "$PWD/bound-buffer.bundle"
bash commands/replay.sh "$TOWER_READER" "$NEW_WORK_DIRECTORY"
```

The original worker used the following commands with its prepared directories.
commands/env.sh records the sysroot and tool locations. build/ contains
the compiler, runtime and loader hashes. build/win-debs.sha256 pins the
private MinGW extraction. Each .gdb file names the actual observed or
injected boundary. The compiler rejection and the first trace label mismatch
are preserved in logs/. Successful roots and replay have independent logs.

```bash
cd /tmp/staging-dc3364af/evidence/commands
bash build.sh before
bash run.sh before
bash unit.sh
bash build.sh after
bash run.sh after
bash controls.sh
bash win-setup.sh
for rev in before after; do bash windows.sh "$rev"; done
bash roots.sh
bash inputs.sh
for rev in before after; do bash interval.sh "$rev"; done
bash profile.sh
bash construction.sh
for rev in before after; do
    bash buffers.sh "$rev"
    bash faults.sh "$rev"
    bash alloc.sh "$rev"
done
bash two.sh
bash sanitizers.sh
```

The concurrent-tip follow-up used commands/compat.sh after preserving the
clean rebase in compat-src. logs/final-pull and logs/compat record that
separate comparison. logs/replay records the clean assigned-base replay.
