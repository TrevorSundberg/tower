# Host 11 Win64 counted SDK handoff

Assignment `f22cca24-24d8-4369-b934-8f7359fa710f` used reserved slot 11 and
Tower SDK parent `447be31a472f95e4f0cc9d607f8f1837670560d8`. The bundle contains
two commits. `47f6b767690506d38d8c99cf8f0b1ed24e3e3d3b` implements the
change. `5871c86938cfc39263baff060fa585ab0f2187fb` records results and tool
versions. No remote writes. The final commit's journal section “Single-tree
Win64 counted application on host 11” contains the device results and
integration notes. The review bundle requires only the specified parent.

## Rebuild

From a repository containing the parent, with this packet extracted in
`$packet`, use the pinned release tools on x86-64 Linux. The README under
`scaffolding/library/graphics/vulkan/osd_checks/tower_client/counted_win64`
gives the environment and command. The build consumes the exported tree and
the external LLVM, MinGW and Vulkan dependencies. The bundle is transport
for review. An exported tree can be reused without Git.

```bash
set -euo pipefail
(cd "$packet" && sha256sum -c --quiet SHA256SUMS)
git bundle verify "$packet/review.bundle"
git fetch "$packet/review.bundle" HEAD
out=$(mktemp -d)
mkdir "$out/sdk"
git archive 5871c86938cfc39263baff060fa585ab0f2187fb | tar -xC "$out/sdk"
# Set PATH, MINGW_SYSROOT and MINGW_GCC_LIB as in the SDK guide.
bash "$packet/scripts/replay-build.sh" "$out/sdk" "$out/win64"
```

The host used Wine 8.0, NVIDIA 615.71.10, Khronos validation/loader 1.3.239,
glslang 12.0.0, SPIRV-Tools 2023.1 and LLVM 19.1.7. Both the earlier SDK
and new SDK used the same checked tool and Vulkan SDK inputs. `fixtures/`
contains the x64 Vulkan import library and source definition. `toolchain.sha256`,
`device-inputs.sha256`, `recipe-inputs.sha256` and `fixtures/packages-sdk.txt`
identify the other inputs. The GCC and MinGW packages retain their original
licenses. The worker reused its existing provisioned SDK. GNU Make 4.3 was
obtained separately from the anonymous Debian HTTPS package pool for the
depfile touch experiment. Its package SHA-256 is
`a1a83af8cbd854af887b72ad196b1f4af58387815e21ced1000253a116a46e2a`.

## What was executed

- `two-revisions.diff` compares the historical Win64 files and baseline.
  `deps/before-staging.sha256` lists the old 31-file source copy. The new
  build stages no Tower files. `deps/counted.d` contains 32 Tower files,
  seven explicit libraries and one Windows runtime. `deps/caller.d` contains
  the 31 Tower inputs of the library object. The 13 DLL object depfiles
  name 34 unique Tower paths. The build uses 48 distinct Tower files overall.
  Source-relative SHA-256 lists accompany each closure. `deps/gnu-link.sha256`
  and `response.txt` in that directory identify the actual GNU CRT link
  files from LLD's reproduction archive. Relinking reproduced the PE.
- `offline.tower` applies libseccomp to the process and descendants,
  denies socket and connect and probes for EPERM before exec. Build the
  wrapper with the packaged compiler in library mode and link its ELF
  object with the native CRT, libseccomp.so.2 and libc. The host command
  appears in `scripts/make-offline.sh`. An unprivileged network namespace
  was unavailable on this host. The baseline archive exited 128, the
  baseline checkout with the earlier object exited 0, and the final archive
  built offline and verified both PEs and their input hashes with exit 0.
  `logs/final-replay.log` contains the last replay.
- `logs/before-both.log` and `logs/after-both.log` give argv for both PE
  forms. `before1.sha256` and `after1.sha256` give product hashes. The
  `before4` through `after6` time files record the final three complete
  builds per arm, after warmup, with fresh outputs and one Tower job. Their
  columns are wall seconds, user seconds, system seconds, peak RSS KiB and
  exit status. Old medians were 9.07 / 9.11 CPU / 128644. New medians were
  9.02 / 9.06 CPU / 130748. All product comparisons passed on all samples.
- `deps/touch-results.txt` records one executable rebuild followed by a
  clean invocation for each persistent link input. Every input was a private
  copy. The object target stayed clean across all eight touches.
- `logs/{counted,caller,before-ordinary,before-crt}.{argv,exit,out,err,raw}`
  record both PEs on each revision. In the directory containing the DLL and
  SPIR-V, each used `wine64 ./NAME.exe counted-core13 produce.comp.spv
  triangle.vert.spv color.frag.spv --external-layer`. All four exited 0.
  All 112 captured bytes compared equal to the independent oracle, SHA-256
  `a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
  The discrete Quadro RTX 6000 UUID is `26f60f6cead65faf0253a959b2e93a2d`.
  The fence signaled on family/queue 0/0 and the validation messenger
  counted zero warnings/errors. Host loader insertion is in the stderr log.
- `logs/dispatch-{0,1}.*` compare normal and zero-maximum calls at the SDK
  and the device-selected Wine Vulkan procedure. The count and command
  records stayed intact and only the four drawn pixels changed to clear.
  The zero-maximum oracle is `9d9541d989b15ae92d43eae70b32743be9d15949df48b84d185113d3b6840494`;
  the pixel checker exited 1. `logs/shader-{0,1}.*` observe three SDK calls
  and the separately injected third-driver failure. In the latter case the
  DLL preserved VkResult −2 and returned a null candidate to the application.
- For both PEs, the `short`, `trailing` and `digest` variants exited 1
  with distinct diagnostics before pipeline creation. The fragment was
  respectively 376 bytes, 381 bytes, or 380 bytes with a modified last byte.
  The explicit guest layer request exited 1 with VkResult −6. The unrecognized
  flag exited 2. The logs contain the individual argv, output and status.
- `logs/raw-linux.*` and `logs/linux-draw14.*` cover the raw Linux entry.
  `elf-client.sha256` compares the existing Linux shader/image/frame client.
  `oracle-source.txt` names the original rendering row-copy and CPU-oracle
  Git blobs at the child of compiler base a580e70a. `logs/row-controls.out`
  records the fresh rejection and positive cases. `reused-abi/` carries the
  earlier Win64 38-row recorder/UBSan receipts. The archived normal and
  zero-maximum oracles, recorder logs and DLL were compared to the originals
  inside the checksummed `4c63ff5e` packet.
- The four-pthread read test completed ASan/leak and TSan with 64 sequences
  per thread, 1024 reads total. Full native ASan with no host layer selected
  passed and captured the same image. Explicit validation gave the same
  LeakSanitizer findings on the old and new implementations (4075 bytes).
  Pinning the Vulkan libraries for attribution yielded 4023 bytes on each
  and identified allocations in the Khronos layer. There were TSan startup
  failures, and full-device TSan executions that reached the driver faulted
  in another thread. These runs did not complete. See `logs/tsan-fixed.log`,
  `logs/sanitizer-comparison.log` and individual logs. No Win64 sanitizer or
  physical Windows run is claimed. Timing covers host builds only.

## Coordinator integration

The published SDK reached `ea88e0009af4eec24cd64db9d784f843e1413ccc` after
the assigned baseline. The Linux `CountedCalls` and `counted_run` provide
the operation selection on that tip. Keep its existing Linux entry and
begin/prepare/submit behavior. Carry the strict bounded reader and the
Win64 layer choice into those modules and select the two SDK imports for
Win64. Its interim Win64 script reads four historical files. The
single-tree recipe supersedes that staging. Overlap covers the shared
fixture/capture/record/pipeline, Win64 README/build script and journal.
The bundle and device qualification use the assigned baseline. A merged
tree requires both the Win64 and Linux checks.
