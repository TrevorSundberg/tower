# Windows x64 Vulkan shader-module DLL, host 11

Assignment `ae126103-8417-471b-a3df-eba172943df8`. Verify MANIFEST.sha256
from this directory. The incremental source.bundle advertises HEAD
`edb8c3336e0026821422142c3bd66afb631996cc` on its single prerequisite
`5e649360258171d66e924a1f1281080147cf957b`. The counted test overlay uses
the separate Git input `ea6ce0274d2de4166d526e2460f56868581b6937`. Both
were present in the worker's registered Tower reader. The receipt and
public build instructions are in the journal and shader_module_windows.md
at the bundle tip. The tested production Tower sources are unchanged from
the Linux source c41428c4. The test-only material in tests/ is part of the
evidence. It requires no change to the production renderer.

## Results and inspection

- linked-live.log and dynamic-live.log show the same exact-digest module,
  caller word release, single retirement and live refusal checks. consumer.c
  contains only C/Windows ABI transport. The application and its checks are
  in Tower. standalone.log is intentionally empty on exit 0.
- dll.txt lists one name exported at ordinal 1, one loader symbol imported,
  AMD64, zero entry point. dll.map locates the export in the Tower COFF.
  wrapper.ll and consumer.ll contain the matching external signatures.
  inputs.sha256 identifies the compiler, headers, loader, ICD and driver.
  products.sha256 identifies the generated binaries. loaded.txt excerpts
  the full bindings.err run. GetModuleFileNameA printed the runtime-resolved
  DLL path four times. The explicit-load PE omits the Tower DLL from its
  import table. The import-linked executables import the Tower entry and
  obtain vkCreateShaderModule exclusively through it.
- simulated.exit is 0. The mock writes a candidate even when returning −2.
  tests/sim_checks.tower runs the original assertions across the real Tower
  DLL. simulated.err records the separate test Vulkan DLL path. The signed
  result on driver error was simulated. All normal device calls used
  system32's Wine Vulkan DLL.
- linked-counted.log and baseline-ok.log were byte-identical. expected.raw
  and linked.raw are the independently constructed and observed 112 bytes.
  The loader inserted the host Khronos validation layer and selected the
  Quadro RTX 6000 with libGLX_nvidia.so.0. The host sync-validation setting
  is recorded in linked-counted.cmd. The prior counted assignment
  b73e2ea3-4b84-40b7-9469-6293e810088b holds the separate sync-hazard
  activation controls. missing.exit is 1 with no submit. No Draw assets ran.
- measure.log has the checked before/after process and jobs 1/4 compile
  commands. Each *.txt timing row is elapsed, user, sys, peak KiB,
  voluntary and involuntary context switches, exit. Each arm contains
  three samples. CPU, quota and GPU are recorded separately.
- Linux ELF matched the published Linux object's hash. Both standalone C
  link forms, the focused Tower suite, and ASan with default leak detection
  exited 0. TSan refused startup in the container (139). The sanitizer maps
  and wrapper disassembly are retained. c-ubsan.log is the Windows C
  explicit-loader boundary with trapping UBSan. The Tower DLL and GPU driver
  were uninstrumented there. Native Windows is untested.
- baseline.err retains the first lost-display failure (−3, exit 1).
  build-dynamic.log retains the first strict C compilation failure. The
  corrected build and all final replay checks passed. final-replay.log traces
  a fresh repository, bundle verification, exact HEAD, fresh Wine prefix,
  binary equality and repeat live, simulated and counted checks. final-replay/
  holds the runtime receipts. preflight.log is the earlier replay of the
  recipe commit before the journal-only tip.

## Reproduce on the worker class

Use Bash, a local authorized Tower reader containing the two pinned commits,
the existing NVIDIA driver, and the packages listed in packages.txt.
Set EVIDENCE to this extracted e/ directory. replay.sh creates a new source
checkout without altering READER. RDIR must be an empty new directory.
The first two commands below prepare a private SDK and Wine's command links.
Use an available X display and keep its Xvfb process running until replay
exits. The recorded first baseline failed when its terminal closed before
Wine could connect. No private prefix or authentication data is archived.

```bash
set -euo pipefail
(cd "$EVIDENCE" && sha256sum -c --status MANIFEST.sha256)
export D="$(mktemp -d)"
mkdir "$D/e"
cp "$EVIDENCE/packages.txt" "$D/e/"
bash "$EVIDENCE/sdk.sh"
export PREPARED_SDK="$D/sdk" PATH="$D/sdk/usr/bin:$PATH"
export LD_LIBRARY_PATH="$D/sdk/usr/lib/x86_64-linux-gnu"
ln -s /lib "$PREPARED_SDK/lib"
ln -s /lib64 "$PREPARED_SDK/lib64"
ln -sfn wineserver64 "$PREPARED_SDK/usr/lib/wine/wineserver"
export TOWER_TEST_DISPLAY=:126 TOWER_TEST_XAUTHORITY="$D/xauth"
touch "$TOWER_TEST_XAUTHORITY"
chmod 600 "$TOWER_TEST_XAUTHORITY"
xauth -f "$TOWER_TEST_XAUTHORITY" add "$TOWER_TEST_DISPLAY" . "$(mcookie)"
Xvfb "$TOWER_TEST_DISPLAY" -screen 0 640x480x24 -nolisten tcp -auth "$TOWER_TEST_XAUTHORITY" &
display_pid=$!
trap 'kill "$display_pid" 2>/dev/null || :' EXIT
export RDIR="$(mktemp -d)"
# Export READER and EVIDENCE as absolute directories.
bash "$EVIDENCE/replay.sh"
```

build-dll.sh and standalone.sh show the complete DLL, import library and
standalone C commands. prepare-app.sh makes the test overlay from its Git
input. build-app.sh builds the strict-header C consumers and links the
three real-device PEs. build-sim.sh builds the private driver-error test.
live.sh and the *.cmd files preserve the environment and invocations.
The full replay uses the original host's Vulkan loader 1.3.239, LLVM
19.1.7, glslang 12.0.0, SPIRV-Tools 2023.1 and Wine 8.0. The package list
pins each downloaded Debian file by SHA-256. The 1.4 draw integration and
native Windows execution have separate requirements.
