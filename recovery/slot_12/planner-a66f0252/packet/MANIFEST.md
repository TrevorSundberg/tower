# Linux image allocation planner, worker 12

Job `a66f0252-1d11-4f29-b6f2-0ef64da646d1`, base
`9840659b127e69eec2902bec33397dfa1821b3d5`, recorded Draw caller
`2f38b19c8218fef304993df5708a7458fa16776b`. The Git bundle advertises
`refs/jobs/a66f0252-1d11-4f29-b6f2-0ef64da646d1` at
`182eaee53c10234eb35aa5d43122031c1f23627a`. It needs the base commit.
The commits file identifies the original provider (29179412), external SDK
recording (51982340), fixture owner and tracing (6eabd0e5), integration
(1392cbf8), bootstrap test fixes (177c9515), measured final provider
(0647ddc0), and evidence record (182eaee5). The header and 1,088-byte
ELF object are in bin with independent SHA-256 sums. This is a local
handoff. The rendering manager owns Tower publication and export packaging.
Draw owns caller policy. No combined library, Win64 ordinal or compiler change.

## Inputs and provenance

The contract commit is from the authorized Tower reader. The Draw revision
is the caller identified in that contract. The packed Linux fixture source
is the unmodified Vulkan directory archived from the reviewed Tower
`5dd53312b20bd063cd9d469dc1549d3720017a2b`. Recreate the compressed
input with the following command in a Tower reader that has the revision.

```bash
git archive 5dd53312b20bd063cd9d469dc1549d3720017a2b scaffolding/library/graphics/vulkan | gzip -n > linux-vulkan.tar.gz
```

The archive matched the shipped file byte for byte. The build recipe applies
the job patch and copies the test-only Tower owner. It compiles one GPU
caller per build and links that object into all three comparison arms.
The recorder, raw and linked clients, trace and case objects compared byte
for byte across the initial and optimized builds. The device object's local
symbols include its absolute build path. Its machine text and its LLVM IR
after normalizing that path were identical (frozen-callers.sha256).

The remaining fixture assets were reused with their reviewed hashes from the
worker 12 preflight packet `098ed838-0613-4ba0-9e4a-ee201427aeea`
(fixture directory). They include the reference capture, SPIR-V, prior
provider libraries, staging recorder, libc process timer, trace library and
Tower lifetime verifier. The reference inflates to 103,158,144 bytes,
SHA-256 `140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b`.
All loader, SDK-header, compiler and resource requirements checked by the recipes
are in toolchain.sha256, native-tools.sha256, fixture/SHA256SUMS and the
repository's bootstrap/linux-x64/SHA256SUMS. host.env describes the prepared
worker SDK and ICD. The harness source and output tables use that SDK's
native layouts. The compiled entry owns one automatic requirements record
and leaves all Vulkan memory ownership with the caller.

## Results and raw data

The initial implementation's results are under results. The final optimized
provider's results are under final. The clean bundled checkout's evidence
is under clean-results. Each successful GPU timing is conditioned on comparing
the full capture and both recorder streams, checking CPU-expected guarded
samples, independently checking the interleaved retirement/destruction events
and checking the selected physical device. The three arms are raw SDK,
external C to the standalone provider (external), and separately compiled
Tower to the same object (tower). No Draw binary was executed.

- The *-1, *-2 and *-3 folders contain original CPU/GPU logs, exit codes and
  timings. Each .time contains wall ns, user µs, system µs, peak RSS KiB.
  Each CPU run checks 100,000 repetitions of nine cases. The first sweep
  also retains each arm's complete raw compressed pixels and event rows.
  Unmatched outputs display the original 0xa5 bytes interpreted as integers.
  Every row checks the whole input table and guards. A success checks the
  SDK tag, null chain, index, size and exact boolean. Recording uses a
  thread-local driver capture and verifies the two query handles.
- gpu.log records the API device, driver, memory table, requirements, actual
  plan and the same plan address received by allocation, image, memory,
  result, bind offset and accounted bytes. All five images use type 1. The
  five views remain live through retirement of 16 reads. events.txt is an
  array of native unsigned-64 tuples, kind/a/b/c. fixture-event-kinds.tower
  names the kinds. For a source, follow bind (2) and create view (4) through
  final queue idle (6) and destruction of view (10), image (11), memory (9).
- EMPTY_PLAN, FAIL_PLAN_ALLOC and FAIL_PLAN_BIND are test-owner controls on
  the first live source. The empty table still queries and returns false.
  Only the latter two produce a signed Vulkan −2, injected before accounting
  or after accounting the real 25,165,824-byte allocation. Fixture process
  status is 1 in each control. The ordinary hardware runs observed zero for
  both operations on all five images. No naturally occurring device failure
  was observed.
- final/link contains live loader bindings and final executable disassembly.
  The two client objects relocate to the planner and then the single query.
  The raw reference has its own query site. The exact GNU ld maps identify
  the final object, runtime, SDK loader and trace boundary. The final/faults
  directory contains three rejected mutants and their actual exit 1 rows.
- final/address and final/thread record the instrumented planner IR, sanitizer
  hooks, dynamic dependencies and link maps. Four libc pthreads each run
  the full recording suite with private inputs. CPU checks passed ASan with
  leak detection and TSan, including C UBSan checks. Baseline GPU ASan with
  sync validation and leak detection disabled passed on raw and external.
  GPU leak detection with sync validation reported 4,187 bytes in 15
  allocations on both, exit 1. Core-validation-only runs in final/validation
  passed with leak detection enabled. Matched TSan GPU processes hit a nested
  sanitizer failure, exit 66, after startup retries for a restricted Linux
  personality call. These GPU instrumentation limits remain open. Production
  loader, layer and driver binaries were the prepared native binaries.

The original commands, flags, working paths, output and shell exits are in
logs. Build failures include the reserved word and numeric syntax, import
order, the native linker's initial TLS selection, a checked narrowing mutant,
and two Clang-driver smoke links missing a usable default linker or sysroot
libc layout. The published quick-check uses the verified explicit GNU ld
command. The shared working checkout's initial pull returned 128 because
readback_v1.md had an existing edit. All subsequent work used a private
checkout on main at the exact rendering contract. The final pull/rebase
against that pinned commit was already up to date. No push or deployment.

## Clean replay

On the prepared Linux worker, extract this packet, set PACKET to its
absolute path, TOWER_READER to an authorized Tower repository containing
the base, and D to a fresh absolute directory. The bundle only contains
the commits above its declared base. Build and check outputs go outside
the source checkout. Allow about 1 GiB of temporary disk for the raw
captures, independent compiler trees and instrumentation.

```bash
set -euo pipefail
(cd "$PACKET" && sha256sum --quiet -c SHA256SUMS)
job=a66f0252-1d11-4f29-b6f2-0ef64da646d1
mkdir -p "$D"
git clone --no-checkout --single-branch -b main "$TOWER_READER" "$D/src"
cd "$D/src"
git checkout -B main 9840659b127e69eec2902bec33397dfa1821b3d5
git bundle verify "$PACKET/$job.bundle"
git fetch "$PACKET/$job.bundle" "refs/jobs/$job"
git merge --ff-only FETCH_HEAD
export OUT="$D/build" RESULTS="$D/results"
bash "$PACKET/replay.sh"
```

If using a remote reader, explicitly fetch the rendering contract ref to
supply the base before checkout. The local replay used a shared object
reader. The fast external C recording recipe is also in the contract
document and quick-check.sh. To repeat the two open instrumentation checks
individually, preserve their original return statuses.

```bash
bash "$PACKET/sanrun.sh" address leaks
bash "$PACKET/sanrun.sh" thread gpu
```

The clean replay exited 0. It rebuilt the packaged object byte for byte,
checked all nine recorder rows, reproduced the three-arm hardware captures,
release checks and injected failures, rejected the three mutants, verified
actual linker bindings and reran the supported instrumented comparisons.
The separate failed sync-validation LSan and GPU TSan probes are in final.
