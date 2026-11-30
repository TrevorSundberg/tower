# Win64 qualification on host 11

Run from an extracted archive with `TOWER_CHECKOUT=/path/to/tower PREPARED_SDK=/path/to/sdk bash replay.sh`.
Host 11's SDK is /tmp/finish-cce07bd9/sdk. Supply a local authorized
checkout containing 45944492. The command verifies the archive contents,
loads two independent base-bounded bundles, then rebuilds and runs each
in its own directory and Wine prefix on the existing Quadro. Set REPLAY_DIR
to a new absolute path to select the output location.

## Preflight release for review

preflight.bundle contains the ordinal-12 build and receipt. The two provider
blobs come directly from b68b1835. release/ contains the actual DLL,
import library, provider COFF, linked C capture and recording PEs, and link
maps. preflight/products/ contains the older frozen SDK controls and
prospective client PEs. The two relinked clients are byte-identical to
those prospective clients. receipt-preflight/ contains the Quadro, rejection,
compatibility and sanitizer logs, statuses, Wine loader evidence and
timings. The real Tower provider passed all 28 recording cases, both
zero-width refusal paths, the retained clients, ten queue completions
and all guarded bytes. The DLL is 6656 bytes and its SHA-256 is
66117872f626339ab74f235e7e2e5806aab98a0548574cd83ea7555ab3d500c9.

## Independent post-create allocation check

allocation.bundle is based on the same eleven-export Win64 tree. Its
production DLL is untouched. From that checkout the focused recording
entry is scaffolding/library/graphics/vulkan/osd_checks/check_allocation.sh.
The SDK control has a separate PE and the external C caller has its own
relocation. The default recording provider is an SDK test DLL. No public
allocation ordinal is specified. The same external symbol in the hardware
comparison is supplied by the test COFF. Slot 12 owns the portable production
allocation implementation. A real-provider Win64 run, physical Windows and
Draw's shipping Win64 application are outside the observed results.

receipt-allocation/ contains the raw per-shape create, table, requirements,
output, allocation, memory and bind fields. The verified summaries are
alloc-{raw,planned}.checked, and calls-* / handles-* are independent Wine
retirement traces. Each source mask was 3 and alignment 1024. All five
required DEVICE_LOCAL and selected index 1. In shape order, sizes were
25165824, 569856, 569856, 1572864 and 32768 bytes. All ten submits
completed. The 27,542,768-byte guarded captures in both qualifications
matched 5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811.
Hardware was Quadro RTX 6000, driver 615.71.10, family/index 0/0. The
receipt includes ten-case external and SDK outputs, a rejected status-2
provider, and the separately labeled accounting owner double. Native
ASan/leak and TSan completed 160 rows per pass for allocation and 448 for
preflight. Each TSan's first startup failed on the personality restriction.
The Win64 trapped-UB checks cover C code. Earlier Win64 ASan/TSan toolchain
refusals are included in preflight/. Work did not exercise native Windows.

Timing rows give elapsed/user/system seconds, peak process RSS KiB and exit.
Host and concurrency are in host.txt and the source journals. The full device
checks and interleaved pairs ran one PE at a time; the native stress suite
used four threads. The paired timings include driver work and readback.
inputs.git distinguishes the stated initial Tower revision from the actual
successor CPU fixture blobs. All changes and binaries are for manager review.

Fresh bundle replay completed all seven phases with exit 0. clean.log and
clean-{allocation,preflight}/ contain that second run. A separate run of
the shared recording transport used the actual preflight COFF as its provider
argument and reproduced the prior 28 SDK rows through a private DLL.
The two source tips are ad8d8d41f7c54f1c1a4df0ffc3d346426a9af5d2
(allocation) and 752a872f700803d62dead0375728a1692605c2d3 (preflight).
The assignment-named bundle also carries both tips together, with HEAD
at the priority preflight release. Its only prerequisite is
45944492c11079f44e0c896ba006f5b06b8de813.
