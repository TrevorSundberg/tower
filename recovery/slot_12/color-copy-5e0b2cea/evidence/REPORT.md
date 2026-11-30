# Vulkan stored color readback recording

Assignment `5e0b2cea-38b3-4b6c-b5d1-4cb475bad959`, Linux slot 12. The manager can review the single commit in `reconciled/stored-color.bundle`, **96ff154ede42db8b2404d5f419219b5a4ee2613d** on `25662b74d2d5a601bf14ed274cd726de768b2247`. The original measured commit is `1b59a588f3481506ea5664ff427c3b64d940b5c3` on the assigned `39f5205b327790b68c5e9ff3fc1a51fd4a43b438`. The only intervening changes were slot 11 journal and handoff documentation. Both bundles contain one commit. Both were replayed from source. The worker made no remote writes.

The production diff touches two Tower files. An internal function in readback_clear.tower records the outgoing image barrier and copy. The clear and counted calls pass the primary, image, supplied subresource range, staging buffer and u64 destination offset directly. The existing code still owns the pre-render transition, draw, end-rendering, refusal diagnostic, host barrier, submission, completion and resource retirement. The change also supplies a Tower recorder, a test recipe and a journal entry. Draw reference `36f61b4b312e41846742985bab4884f99f2c62ed` comes from the accepted packet. No Draw source or SDK export changed.

## Inputs and hardware

The accepted packet's SHA-256 is `72ee46f8a83541aafc435d7049df8503fd9cf5a0baf5f3351aa924a94167ef89`. Its manifest and baseline byte comparisons passed. Building the assigned SDK reproduced the frozen packet's four Linux apps, four counted Win64 links and three release library artifacts. The CPU oracle sources matched the authorized `3dd5f11fabb4b08cce2a12f2ef8109a277b35380` fixture commit, child of `a580e70af42e67d5309c4121737fa9e21652a9dd`. The independent Tower layout oracle emitted the complete expected pitched records. See oracle/inputs.sha256 and commands/fixture.sh.

Every application selected physical device 0, NVIDIA GeForce RTX 3090 discrete GPU, Vulkan 1.3.289, driver 565.57.01, device UUID cd3d9791fe794e0b3ec29fc16b74d31c, queue family 0 and queue 0. Khronos validation and synchronization validation were enabled. The full guarded clear record reproduced the short pitch and short span controls where supplied by the entry. For each lane, the whole successful stdout matched the accepted packet. The SDK executables bound the release library through their normal loader paths. build/ contains per-entry depfiles and import lists, SDK binding records, hashes of the bootstrap/LLVM/loader inputs, Win64 imports and the sixteen public Linux symbols.

## Command and byte checks

On each revision the four ordinary entries used the real driver. The debugger watched the SysV x64 loader ABI. For every successful render it required end rendering on the allocated primary, then one image barrier with src/dst stages 1024/4096 and access masks 256/2048, layouts 2/6, both queue-family indices 0xffffffff, and the original color range (1,0,1,0,1). It checked zero dependency flags, null unused barrier lists and the exact image identity. Next came a single copy on that primary from the same image at layout 6 into the bound staging buffer. Its fields specified tight rows, color mip 0, base layer 0, one layer, zero image origin and a 2×2×1 extent.

Each counted render also copied the producer's 24-byte count/command prefix from offset 0 to offsets 0 and 40. The image copies landed at 24 and 64 in the 80-byte buffer. Its second pre-render barrier was transfer-read to color-write. The traces matched the stream and index buffer barriers, the original device draw PFN, its command/count handles, offsets, capacity and stride. Each caller emitted its final host barrier after its last copy. The debugger matched the primary and fence at submit, the zero wait result for that fence, and the mapped allocation bound to staging. It read the actual mapped bytes immediately before unmap. For example, results/after.counted_app.trace.0 records the two complete passes and the hexadecimal mapped span. results/*.staging holds the exact binary bytes.

| Complete data compared for all applicable entries and revisions | SHA-256 |
| --- | --- |
| 16 tight clear staging bytes | f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88 |
| 80 counted staging bytes, including both commands | 2c942741acc1bea10c77699bff5cca4caeace9305dee698a0d898db17b50b556 |
| 32 clear caller bytes, pitch 12, offset 4, 0xa5 guards | 19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374 |
| 112 counted caller bytes, two prefixes and two guarded destinations | a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6 |

The zero-count record contained the original indexed command (3,1,0,0,0) and four clear pixels 112233ff. Count one used the same command and four raster pixels 4080bfff. Both pitches and every guard byte matched. A separate Tower test intercepts the two Vulkan calls, checks every descriptor field, forwards a distinctive supplied barrier range and checks offset 4294967360. The large offset is a recording test.

In the eight negative hardware-process runs, the debugger withheld the draw PFN at the selected callback on pass one or pass two. The ordinary raw or public SDK recorder rejected the null PFN. No draw occurred for that pass. The caller ended rendering, emitted its existing diagnostic, destroyed its command pool and exited 1 without a copy for that pass, a submit or a map. On a second-pass refusal the first pass had already recorded one copy. Both healthy and refusal traces required zero validation warnings/errors. commands/traces.sh fails on unexpected order, fields, bytes or exit status.

## Performance and instrumentation

AMD EPYC 7282, 16 cores / 32 threads, 15.36 CPU quota, one process at a time, single primary, Khronos validation active. One warmup and seven alternating pairs per app followed the byte checks. Each production process supplied wall/CPU/RSS and verified stdout. Separate otherwise equivalent probes timestamped the two recording calls together on the host, with the real loader. The second counted invocation was measured separately. CPU and RSS are process-wide. These measurements include driver recording overhead and do not measure GPU execution time.

| Entry | Median recording µs before / after | Second invocation µs before / after | Median wall s before / after | Median user+sys s before / after | Max RSS KiB before / after |
| --- | --- | --- | --- | --- | --- |
| Raw clear | 54.65 / 57.23 | — | 0.30 / 0.30 | .02+.27 / .03+.27 | 91856 / 91840 |
| SDK clear | 56.00 / 51.94 | — | 0.30 / 0.30 | .02+.27 / .02+.27 | 91760 / 91752 |
| Raw counted | 30.91 / 32.34 | 15.28 / 15.16 | 0.31 / 0.31 | .02+.28 / .02+.28 | 94992 / 94940 |
| SDK counted | 30.99 / 32.05 | 15.04 / 14.83 | 0.31 / 0.31 | .03+.28 / .03+.28 | 94936 / 94860 |

All paired series had overlapping ranges. The helper owns no allocations or jobs. Debugger allocator traces found clear 2 allocations, 152 total / 152 peak / 0 final Tower bytes, and counted 5 allocations, 3376 / 1752 / 0. Independent warm rebuilds with one compiler worker reproduced each raw clear object and SDK counted executable (three pairs). profile/ contains individual samples. Parallel recording into this single primary is outside the caller's contract.

LLVM 19 address instrumentation in the actual code enclosing the copy passed in all four hardware entries with leak detection disabled. The isolated recorder passed ASan with leak checking and TSan. In paired full-process raw-clear leak runs, both revisions exited 1 with 3511 bytes in eight allocations and validation-layer frames. For both revisions, TSan sometimes stopped at its denied personality call before main. When it reached main, raw clear faulted in libclang_rt.tsan on an NVIDIA thread at the calloc interceptor. See san/before.raw.debug.13 and san/raw.debug.14. Hardware TSan is incomplete. The link maps, IR extracts, debugger transcripts and nonzero aggregate status are retained. Tower lacks UBSan frontend instrumentation. Browser execution does not exercise these Vulkan entry points. Win64 device runs belong to slot 11. Noncoherent memory, actual device loss and GPU execution-time profiling were outside this check.

## Win64 cross-links

| Win64 startup | Fixture | Candidate SHA-256 |
| --- | --- | --- |
| Ordinary Tower | Two-import control | 2720dd578df24e8ac32227b3cfb3dd1ed999310b45af98c80966a758a5e2efaa |
| Ordinary Tower | Five-import SDK | 281b6d2e7ee571fcf1dc5535670b9657fefa6be1d9a90b488d30c21f6b3efdea |
| MinGW CRT | Two-import control | 2d8ea1ebc93f0d3195d616e92fe1d72fea19794be761e1a7d9fbab8940a0e0b8 |
| MinGW CRT | Five-import SDK | 872929b6bcb964ade083411b5cd412d7effe1cb5d836a12fe396578098fcc445 |

Both fixtures import shader creation and counted recording. The five-import version additionally imports begin, end/prepare and submit. All four PEs, import tables, release DLL, import library and Linux DSO are included. EXECUTABLES.sha256 identifies before and after artifacts. Each source replay rebuilt and compared the four PEs, four Linux apps, recorder and release libraries, and reran the Linux apps and oracle. The reconciled candidate has the same runtime sources and binary identities as the pinned candidate.

## Reproduction on slot 12

Use the released Linux x64 bootstrap in each source tree and the existing worker sysroot/tool directories identified in commands/env.sh. The replay takes a Tower reader containing the specified bundle parent, a new directory and the accepted image-owner archive. It verifies the parent, bundle, tree, archive SHA-256 and inner manifest. Build flags, GLSL/SPIR-V checks, Windows SDK package hashes and signing-independent PE linker arguments are recorded in the commands and logs. To replay both sources from the extracted packet, run in Bash.

```bash
bash commands/verify.sh
bash commands/fixture.sh "$TOWER_READER"
bash commands/replay.sh "$TOWER_READER" "$NEW_PINNED" "$IMAGE_ARCHIVE"
RECONCILED=1 bash commands/replay.sh "$TOWER_READER" "$NEW_RECONCILED" "$IMAGE_ARCHIVE"
```

For the hardware observations, work in one replay directory and run sequentially. Preserve nonzero sanitizer command exits separately.

```bash
export WORK="$NEW_PINNED"
cd "$WORK/evidence/commands"
mkdir -p ../san ../profile
for tag in before after; do bash traces.sh "$tag"; bash alloc.sh "$tag"; bash interval.sh "$tag"; done
bash profile.sh
bash compile-profile.sh
bash summary.sh
ulimit -c 0
bash sanitizers.sh
bash tsan-control.sh
```

The initial shared-checkout pull refused the existing readback_v1.md edit. An isolated local main supplied the pinned checkout. The unit recipe initially selected a nonexistent file and the test needed an explicit foreign declaration for puts. The corrected recipe and results are included. A bounded pull/rebase preserved the concurrent Win64 publication; only three Markdown files differed between candidate trees. Source and journal additions were compared after rebase. Publication and Win64 execution remain with their respective owners.

The archive verifier accepts the original SDK clear message `fence signaled` and the other entries' `fence=signaled`. The underlying loader check independently verified a successful wait in each entry.
