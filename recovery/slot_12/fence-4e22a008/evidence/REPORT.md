# Unsignaled fences after Vulkan recording

Slot 12 completed assignment `4e22a008-d279-4701-894a-d9cd5b4ae820`.
The one-commit bundle contains `68c1e47c7bcd53bcd57d5689484ef321b06570e6`
on the assigned public SDK `cca2a0db0685889b8d84f4ce0f9efe6945608d69`.
Tree `add47ef4b1d58b4a6e5e22b7ffae64018a3cb3ca`. The bundle SHA-256 is
`132a9e69ef3cf38316ddafcd0f8620bc60c25e8da26432cfd5721d889fa12391`.

The raw clear, SDK clear and common counted caller use the private Tower
constructor in readback_completion.tower after successful recording. Each
caller retains its submit descriptor, borrowed command slot, queue and
fence destruction. The helper supplies flags zero, null pNext and null
allocator. Its private output transfers only on success. The labels remain
`create fence` for SDK clear and `vkCreateFence` elsewhere. The graphics
DSO, DLL and import library are byte-identical to the frozen parent.

## Observations

* Forty debugger traces cover both revisions, four programs and five modes
  per program. The debugger finished the real end-command call on the
  allocated primary before entering vkCreateFence. In the refusal it
  wrote 0xdecafbad to the driver's output and returned −2. Each program
  exited 1 at its original label. No fence destruction, submit, wait,
  drain, map or counted output was observed. Pool destruction released
  the primary, then the matched staging buffer and bound memory were
  released. All 32 clear destination bytes remained 0xa5.
* The standalone recorder requires the driver's output address to differ
  from the caller's and sees its sentinel survive −2. In a separate
  two-queue hardware test, the caller used the pending queue 1 fence as
  its sentinel. A clobbering refusal after recording preserved it. In all
  twelve candidate trials, queue 0 subsequently submitted real work,
  recovered after a wait −1 and released its pool and fence while queue 1
  remained pending. Queue 1 signaled after host release. Twelve parent
  runs exercised the original two-queue recovery.
* Healthy SDK counted traced command `0x5ab8d893a8a0` from pool
  `0x140000000014` to queue `0x5ab8d8731580` with fence
  `0x150000000015`. Wait returned 0 on that fence. After map and unmap,
  it destroyed the fence and pool, then staging buffer `0xf000000000f`
  and memory `0x100000000010`. The separate per-process handle traces
  for all four applications appear in results/fence-traces.txt and
  results/*.gdb.*.
* Submit −1 released the unsubmitted owners directly. Wait −1 drained only
  the submitting queue, returning failure without mapping. With drain −2
  the unknown-retirement path raised SIGABRT before destruction. Additional
  recorder cases for device loss and indeterminate submits are in
  results/counted_completion_checks.log.
* Each real application selected NVIDIA GeForce RTX 3090, Vulkan 1.3.289,
  driver 565.57.01, UUID cd3d9791fe794e0b3ec29fc16b74d31c, adapter 0,
  family 0 and queue 0. All eight healthy runs signaled and reported zero
  validation messages. Every Linux stdout and returned byte matched the
  previous verified RTX 3090 packet b6d43b6e. Its SHA-256 was
  `08f6938a7b320dd4d4fec55f92c602725d5afad08c6132318937dd8bf35e8647`.
  The separate layout_oracle.tower generated the expected 32 and 112
  bytes from the guards, pitches, two colors and signed command layout.
  Their respective SHA-256 hashes were
  `19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374`
  and `a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
  The two CPU source blobs matched Tower 3dd5f11f, child of a580e70a.
  The prior Draw reference is 36f61b4b312e41846742985bab4884f99f2c62ed.
* Ordinary Tower and MinGW CRT Win64 links each selected two imports in
  the control and five in the SDK entry. The imports, shader inputs,
  prior binary hashes, checksummed tool packages, 16-export SDK DLL and
  import library were checked. Slot 11 retains Windows device execution.
  EXECUTABLES.sha256 identifies every parent and candidate application
  binary in bin/. build/ contains import tables, depfiles and link inputs.

## Timings and sanitizer limits

After the byte checks, one warmup and seven alternating pairs ran one
application at a time on the EPYC 7282, 16 cores and 32 logical CPUs,
15.36-CPU quota. All Tower builds used one worker. Medians cover caller
entry to successful fence creation, measured with CLOCK_MONOTONIC in
separate probe binaries. The production applications supplied wall,
user/system CPU and peak RSS samples in profile/process.tsv.

| Entry | Parent median µs (range) | Candidate median µs (range) |
| --- | --- | --- |
| Raw clear | 283.35 (276.05–293.49) | 283.10 (274.03–290.19) |
| SDK clear | 286.13 (272.94–290.42) | 281.37 (278.07–284.48) |
| Raw counted | 287.30 (285.34–289.89) | 290.94 (282.54–325.40) |
| SDK counted | 289.97 (287.78–304.79) | 292.24 (285.01–330.83) |

Whole-process wall medians were 0.30–0.31 s. Allocated/peak/live Tower
bytes were 152/152/0 for each clear and 3376/1752/0 for each counted
program on both revisions. Three warm compiler samples reproduced the
raw-clear object and SDK-counted executable per revision. This change
adds no worker dispatch.

LLVM ASan passed the recorder including leak checks and all four real
applications with address checks. Raw-clear full-process leak checking
reported 3511 bytes in eight allocations with validation-layer frames
on both revisions. The baseline used a preloaded allocator on its original
executable and the candidate used the ASan executable. TSan stopped
before main at the denied personality call, exit 139. The sanitizer
command returned 1. There is no Tower UBSan frontend. Actual device loss,
physical allocation refusal and noncoherent hardware remain unexercised.

## Reproduction on slot 12

From the extracted packet, with the LLVM, Vulkan and shader tools in
commands/env.sh available, run the following. TOWER_READER must contain
the assigned parent. NEW_WORK_DIRECTORY must be a fresh path.

```bash
bash commands/verify.sh
bash commands/replay.sh "$TOWER_READER" "$NEW_WORK_DIRECTORY"
```

The fresh replay imports the incremental bundle, rebuilds the DSO and all
eight applications plus the recorder, compares their hashes and hardware
stdout, and runs the completion and mapping controls. For the remaining
checks use the two source trees prepared by replay and the packet's
oracles, control sources and frozen Windows input hashes.

```bash
export WORK="$NEW_WORK_DIRECTORY"
cp -a commands/. "$WORK/evidence/commands/"
cp build/{vulkan-1.def,win-debs.sha256} "$WORK/evidence/build/"
mkdir -p "$WORK/evidence"/{profile,san}
cd "$WORK/evidence/commands"
bash oracle.sh
bash win-setup.sh
for tag in before after; do
    bash windows.sh "$tag"
    bash win-control.sh "$tag"
    bash faults.sh "$tag"
    bash two.sh "$tag"
    bash alloc.sh "$tag"
    bash interval.sh "$tag"
done
bash roots.sh
bash profile.sh
bash compile-profile.sh
bash sanitizers.sh
```

The shared main already had an uncommitted readback_v1.md and its initial
pull refused. It was preserved. In the isolated checkout an unbounded
fetch was interrupted and the remote was narrowed to the SDK ref. The
first recorder build missed the direct import for puts. A mutable-global
two-queue probe was rejected in library mode. Both corrected checks ran.
At final rebase the SDK advanced to 161ec5fe with slot 11 documentation.
The local rebased commit is b3a865067c6029015648aaaf36a6fa91d84f7f61.
The rebase changed only the journal and counted Win64 README relative
to the submitted tree. Rendering owns these source changes. Publication
and review belong to the manager.

The clean rebased build also reproduced the DSO, all four Linux application
hashes and their hardware stdout. Both mapping and completion controls ran
on the rebased tree. logs/rebase-build-run records those comparisons.
