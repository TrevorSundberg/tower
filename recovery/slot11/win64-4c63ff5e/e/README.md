# Host 11 Win64 shader and counted caller

Assignment 4c63ff5e-750b-46e3-b1f9-b6d4eca41319 uses SDK
99999a8a3cbd16abeb9b677694448c081f6087a0 and prior fixture
ea6ce0274d2de4166d526e2460f56868581b6937. HEAD names the reviewed
commit. review.bundle contains just that change on the SDK. win64-fixture.bundle
supplies the earlier fixture commits from their common published ancestor.
The checkout recipe and full report are in the commit. The exact ordinary
application sources are in source/, the shaders in fixtures/glsl and bin/,
and the packaged compiler and static PE inputs in inputs/. Host tools and Wine
come from the Debian package selections under scripts/.

## Replay

Use an authorized local Tower checkout containing the SDK pin and its ancestors,
the Linux tool/Win64 SDK tree and GDB/binutils. Host 11 has the following paths.
A fresh directory and private Wine prefix are created for every replay.

```bash
sha256sum --quiet -c SHA256SUMS
export READER=/home/agent/projects/tower
export PREPARED_SDK=/tmp/finish-cce07bd9/sdk
export EXTRA_TOOLS=/tmp/win64-4c63ff5e/tools
bash scripts/replay.sh
```

The final GPU PE is bin/counted.exe. The final executable linker is LLVM's
lld-link, invoked by the packaged Tower driver using --emit exe, the GNU
Win64 target and --linker lld-link. logs/external-link.argv contains the
actual provider link and application link, including temporary program and
runtime objects. logs/public-head.log records the build from the committed
checkout. The COFF fallback is bin/caller.exe. scripts/fallback.sh rebuilds
it using GNU-flavor ld.lld and the conventional CRT entry. bin/typed-normal.exe
is the earlier Win64 counted-import control from c18b38a8.

The built-in PE linker linked the MSVC-target two-import smoke and Wine
ran it with ICD discovery disabled. logs/driver.err, logs/msvc-driver.err,
logs/import-driver.err and logs/ordinary.err distinguish the unsupported GNU
target, GNU CRT startup object, missing CRT functions and libatomic member.
Earlier external-link iterations and the discarded stripped atomic-object
probe are retained. The experimental compact PE differed from the final PE
in five bytes of the output-name export string. The identical-output-name
rebuild with recorded linker arguments was byte-identical.

## Observations

* logs/counted.argv, .out, .err, .exit and .raw record the positive
  112-byte hardware capture. The prior PE used identical DLL and shader bytes.
  logs/final_selection.log identifies the loaded PE and Wine modules, device
  selection, shader and pipeline calls, destroys, submit, wait and map.
* logs/shader-0.out observes the three DLL returns and both pipeline results,
  with the device and handles at each create/use/destroy. logs/dispatch-0.out
  checks device PFN identity, both DLL arguments, both callback entries and
  both returns. logs/dispatch-1.raw is the GPU negative control after the
  debugger clamped the maximum to zero. The fixture exited 1, both GPU counts
  and records survived, and the second guarded tile stayed clear.
* logs/shader-1.out/.err capture the synthetic fragment error at the API entry.
  logs/short.out/.err capture the application's truncated-file rejection. The
  command traces contain no subsequent pipeline, draw or submission. The null
  destroy in the failure unwind is the owner's existing third slot.
* logs/guest.out records an actual guest-layer request and VkResult -6. The
  successful Wine runs used host loader/layer 1.3.239, NVIDIA 615.71.10 and
  Quadro RTX 6000. logs/host.log identifies the host, hardware and loader
  hashes. USB startup noise appears separately in the Wine logs.
* logs/summary.txt reports wall/CPU/peak RSS and five matched 10 MHz QPC
  medians. logs/qpc-*.out includes all warmups and samples with their pixel
  checks. scopes 1–5 are compute/vertex/fragment creation, count-zero
  recording and count-one recording. The QPC control keeps the same argv
  entry, target, linker and counted import as the combined arm. Only shader
  creation switches back to the original SDK helper. These are CPU timings.
* logs/cpu.log covers the CPU span, pitch and short source oracle, with
  provenance through 3dd5f11f. logs/nodriver-* contain the Win64 two-import
  refusal and original typed counted matrix, including its C UBSan harness.
  Native adapters and release DSO ran 4 × 1,000 synthetic sequences, then both
  providers and the application/recorder ran with ASan/LSan and TSan.
  logs/record-*.asm and .map identify instrumentation and link inputs.
  TSan startup failed twice before a completed run. The two prior PE address
  and thread build diagnostics are reused from c18b38a8. PE Tower, Wine and
  the GPU driver have no sanitizer instrumentation here.
* logs/compile-cost.log and compile-*.time retain the separate one/four-job
  raw and combined cross-compiles with byte comparisons at both widths.
  The driver and hardware tests operate on immutable inputs in separate build
  directories. The binaries, inputs and checksums correspond to the indicated
  test arm. Logs with fallback/, caller, driven, or compact in their names
  describe the preliminary or fallback runs.

Physical Windows and guest Khronos validation remain unverified. Draw owns
both shipping-application checks. The Linux executable link is slot 12's
separate assignment.

Review commit 2d069f723b63b45b5478f795588682ea6f188af8 was restored from
the two bundles into a fresh checkout. logs/replay-at-head.log records that
end-to-end replay, including both reproducible PEs, both device controls,
the four-pthread tests and the second set of timing samples. The final
debugger pass additionally observed queue submission result 0, then wait
result 0 for that same fence, before the first host map. It set stop-on-hit
breakpoints on the two pipeline APIs, the selected count PFN and submission
in the injected-failure run. logs/shaders-retirement.log records its argv.
