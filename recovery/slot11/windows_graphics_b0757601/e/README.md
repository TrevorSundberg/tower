# Win64 combined Tower Vulkan library, host 11

Assignment b0757601-2785-4a65-bae3-d37a7a6aeb8e. The incremental source.bundle
advertises HEAD 1db528e8505d4cd416f1c5f8aa6edf798b944e07 and needs published
edb8c3336e0026821422142c3bd66afb631996cc. Both dependency refs were checked
through the registered reader before and after the work. See refs, refs-final,
abi.diff, provider-blobs, the three .tree files and commits. The published
async module and C header retain their original blobs. No compiler, Draw,
command-end or frame-preparation source changed.

## Use the deliverable

The checkout contains scaffolding/library/graphics/vulkan/graphics_dll_windows.md
with the one-command Linux-host build, SDK variables, C usage and expected
standalone output. The built release files are under package/. Use the Tower
headers from the bundle and the standard Windows x64 Vulkan loader. The DLL
and the import library are sufficient to add these two functions to an
existing C application. The example executable sets a GPU event and verifies
it after caller-managed fence completion. Verify this archive from its e/
directory with `sha256sum -c --quiet MANIFEST.sha256`.

## Replay the checked results

Use Bash, a local registered Tower reader with the three commits in refs,
the existing host NVIDIA driver and an available X server. packages.txt
pins all Debian downloads. To prepare the extracted SDK on the worker class,
set EVIDENCE to the extracted e/ directory and execute:

```bash
set -euo pipefail
export D="$(mktemp -d)"
mkdir "$D/e"
cp "$EVIDENCE/packages.txt" "$D/e/"
bash "$EVIDENCE/sdk.sh"
export PREPARED_SDK="$D/sdk"
ln -s /lib "$PREPARED_SDK/lib"
ln -s /lib64 "$PREPARED_SDK/lib64"
ln -s wineserver64 "$PREPARED_SDK/usr/lib/wine/wineserver"
export TOWER_TEST_DISPLAY="$DISPLAY" TOWER_TEST_XAUTHORITY="$XAUTHORITY"
export RDIR="$D/replay"
# READER is the absolute path of the local authorized Tower repository.
bash "$EVIDENCE/replay.sh"
```

replay.sh creates a new isolated checkout on main, verifies the incremental
bundle, compiles from source, compares the DLL, import library, PE and
objects byte-for-byte against package/ and runs the real GPU and simulated
checks in a fresh Wine prefix. It independently compiles the direct PE from
ea6ce027 and checks it against the prior counted receipt. final-replay.log
contains the verified final run. final-replay/ has its exits, selected
captures and hashes. The build requires no private compiler override. Only
the broader verification needs the cross-branch fixtures and packet scripts.

## Locate the evidence

| Files | Observation |
| --- | --- |
| package/tower_graphics.map, dll.asm, dll.txt, import-lib.txt, graphics-consumer.pe, counted_fixture.pe/.map/.asm, submit-c.asm, shader-c.asm | Actual release exports, imports, IAT and external C relocations. Both the standalone PE and the traced counted PE take the two operations from the same DLL. |
| trace-selection.txt, trace.err, loaded.txt | Module path, Wine Vulkan bridge, validation layer and selected ICD. Three actual shader creates, three same-device null-allocator destroys, one driver submit, one caller fence wait and a host map. ProcAddr queries are listed separately by Wine from executed thunks. |
| direct.log, counted.log, expected.raw, direct.raw, counted.raw | Same 112 bytes, complete stdout equality, exit 0, zero callback warnings/errors. The earlier counted and shader receipts are preserved separately. |
| live.log, sim_checks.*, frame_submit_checks.*, mock.pe, extra-wait.* | Live create/refusal/ownership, simulated shader error −2, recorded submit −4 and success with both descriptor shapes, exact count/identity and unchanged arrays. The negative extra-wait guard exits 9. No actual loss occurred. |
| gate-raw.*, gate-shared.*, prepare.sh | Pending subject fence after return with a host timeline gate, two binary semaphores, executable command, two retired fences, GPU event set. Both modes exit 0. |
| timed-*.log/.time, compile-*.time, measure.sh, cpu.txt, cpu.max, affinity, nvidia.txt | Scoped host ticks on three creates plus submit, capture equality per sample, GNU time rows (elapsed, user, sys, peak KiB, voluntary and involuntary switches, exit). All release decisions and medians are in the project journal at HEAD. |
| elf-submit.txt, elf-*.exit, *recording*.map, recording-{asan,tsan}.*, {asan,tsan}-wrapper.txt, c-ubsan.asm, pe-{address,thread}.* | Linux standalone objects and DSOs, ASan/LSan successes, TSan startup denial (139), trapping C UBSan PE success, Windows ASan runtime missing (link 1) and PE TSan unsupported (compile 1). |
| inputs.sha256, fixture-sources.sha256, products.sha256, prior.sha256 | SHA-256 for native toolchain, release/build objects, original inputs, generated fixtures and previous packet. The prior input package is ae126103-8417-471b-a3df-eba172943df8. |
| prepare.sh, pe.sh, sim.sh, control.sh, compat.sh, identity.sh, sdk.sh | Exact builds and controls; run.sh captures command, stdout, stderr and exit. The historical input fixture is also independently identified by Git blob and commit. |

The early empty-submit smoke was superseded by the checked-in command-buffer
consumer. Its logs are under empty-submit-prototype. The early PE overlay
and timing build diagnostics are retained. The first shallow checkout
attempt from the partial reader failed resolving a missing object during
upload-pack. A local shared clone supports the clean checkout and full
replay. The initial ASan DSO link order and TSan missing unwind symbol
failures are separate from the final sanitizer runs.

To repeat the Linux checks in a prepared verification directory, export D
to that directory, copy tests/smoke.c to b/standalone/smoke.c, and run
elf-submit.sh, linux.sh, linux-c.sh and instrument-submit.sh using Bash.
linux.sh and instrument-submit.sh each deliberately propagate the final TSan
startup failure on this host. measure.sh builds the timed PEs and runs five
sample pairs. compile-time.sh records the 1/4 job compile comparison.
These scripts use the prepared assets generated in the Windows replay.

Native Windows GPU validation, Draw WSI and real device loss remain open.
This receipt covers the offscreen Windows x64 ABI under Wine on Quadro and
the stated standalone Linux regression/instrumentation checks.
