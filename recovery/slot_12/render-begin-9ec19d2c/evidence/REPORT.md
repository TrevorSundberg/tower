# Vulkan readback attachment recording on Linux slot 12

Review commit `3d718807426d785d3ac8b4d3f13d4602ad31c1e1` is in
`rendering-begin.bundle` on SDK parent `03d1dd4a05c3decd45a4a6d08258b2aa88ceaca7`.
The measured source commit `79f1f8ee651337d1cdfb3b96d61533393424530b`
on the assigned SDK `28165019f1abad9828c7de8e1b02ae2f859bc8c4` is in
`pinned/rendering-begin.bundle`. Each bundle has one child commit and one
required parent. HEAD, PARENT and TREE in each directory identify the
respective revisions. The latest parent added slot 11's image-owner
qualification to its journal and Win64 README. Those changes are present
in the review tree. Its Linux and Win64 source inputs match the measured tree.

`vk_record_clear` and `counted_case` now call the same ordinary Tower
function for the incoming transition and Vulkan 1.3 begin-rendering.
The prior-use enum identifies first use or a previous transfer read.
The production diff touches two files. The third Tower file is an
isolated executable that intercepts the Vulkan calls. The declared public
SDK interface and the released DSO, DLL and import library matched the
assigned baseline. The worker made local commits. Publication belongs
to the rendering manager.

## Observations

* `JOURNAL.md` is the project journal entry, including input provenance,
  commands, barrier/attachment semantics, output hashes, first/second
  timings, CPU/RSS, sanitizer limitations and all four cross-link hashes.
* `results/` contains the ordinary outputs, guarded byte records, mapped
  staging spans, native ABI traces and allocation events. At driver entry
  each healthy or refused pass checked both descriptor tags, null pNext
  chains, zero flags, view mask, area, layers, color count, the actual
  attachment pointer and its view, layouts, resolve fields, load/store
  and the four f32 words. The barrier checks compared the recorded range
  with the range used at view creation and checked the created image,
  allocated primary, ignored family indices, masks, layouts and stages.
  The isolated test used non-default, distinguishable ranges.
* The selected discrete RTX 3090, NVIDIA 565.57.01, Vulkan 1.3.289,
  returned four clear pixels 112233ff and count-one pixels 4080bfff. The
  production raw/SDK processes matched the verified baseline stdout.
  Prefixes, pixels, pitch and all guards compared byte-for-byte with the
  separate Tower oracle. Image copies used 0/24/64, with a successful
  submitted-fence wait before each map. The eight refusal injections
  across both revisions preserved the diagnostic and ended the refused
  pass without its draw, image copy, submission or map. Refusing the
  second pass preserved exactly one preceding copy. All sixteen runs
  reported zero validation warnings/errors.
* `profile/process.tsv` retains each process and pair of host recording
  intervals, including the distinct second counted invocation. Median
  process wall times were 0.30 s for clear and 0.31 s for counted on
  both revisions. Each recording-time range overlapped its baseline.
  `profile/compile.tsv` records the output-checked serial compiler samples.
* `san/` contains the inspected begin-call functions, actual link maps
  and separate sanitizer outcomes. The four address-instrumented
  hardware entries passed. The isolated test passed ASan, leak detection
  and TSan. Both full raw-clear leak checks found 3511 bytes in eight
  allocations with validation-layer frames. Full hardware TSan faulted
  inside its calloc interceptor on an NVIDIA thread on both revisions.
  Pre-main personality failures have separate logs. Both aggregate
  commands returned 1. Tower has no native UBSan frontend. Driver code
  used the installed binaries. Win64 device execution of these PEs is
  open and independent of the earlier image-owner qualification.
* `build/` includes input hashes, depfiles, exports, loader bindings,
  imported SDK symbols and PE import tables. `bin/` and
  `EXECUTABLES.sha256` identify the before/after products. The Windows
  control has two SDK imports, the ordinary SDK fixture has five, with
  both Tower startup and MinGW CRT startup. `logs/replay-pinned` and
  `logs/replay-reconciled` retain ordinary source builds, application
  runs and binary comparisons.

## Reproduction

Extract this packet into an empty directory on slot 12. The scripts use
Bash, the packaged Tower bootstrap in the source revision, LLVM 19, the
existing slot sysroot and the NVIDIA ICD identified in `commands/env.sh`.
They verify the tool hashes, frozen SPIR-V, baseline and expected bytes.
The first command below checks the packet contents. Provenance checks all
three generations of binary identity. The fixture check takes a reader
which has the recorded Tower fixture commit. The replay accepts a Tower
Git URL or a reader that can supply all blobs for the bundle parent.
The shared partial checkout failed to serve a promised object with local
upload-pack. Direct authorized read access to the Tower repository worked.

```bash
bash commands/verify.sh
bash commands/provenance.sh "$STORED_COLOR_ARCHIVE" "$IMAGE_OWNER_ARCHIVE" "$NEW_PROVENANCE_DIR"
bash commands/fixture.sh "$TOWER_FIXTURE_READER"
bash commands/replay.sh "$TOWER_READER" "$NEW_RECONCILED_DIR" "$STORED_COLOR_ARCHIVE"
PINNED=1 bash commands/replay.sh "$TOWER_READER" "$NEW_PINNED_DIR" "$STORED_COLOR_ARCHIVE"
```

`replay.sh` compiles both revisions from source, runs raw and SDK clear
and counted fixtures, compares canonical stdout and guard bytes, builds
the four counted PE variants, checks their imports, and runs the synthetic
recorder and independent layout oracle. It compares each binary with its
packaged hash. To reuse the checksum-verified cross-tools from a previous
replay, append its `wtools` directory and `vulkan-1.lib` as two arguments.
The original win-setup command downloaded and verified all four package
hashes.

To collect the extended runtime evidence, run sequentially in one replay.
The sanitizer commands have individual nonzero exits documented above.

```bash
export WORK="$NEW_RECONCILED_DIR"
cd "$WORK/evidence/commands"
mkdir -p ../san ../profile
for tag in before after; do
    bash traces.sh "$tag" && bash alloc.sh "$tag" && bash interval.sh "$tag" || exit 1
done
bash profile.sh && bash summary.sh && bash compile-profile.sh
ulimit -c 0
bash sanitizers.sh
bash tsan-control.sh
```
