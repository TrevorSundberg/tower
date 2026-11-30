# Host 11 counted recording ABI

Assignment a2c7f8e1-5cec-4270-b126-2397c05902bf. Import `source.bundle` on
Tower 1db528e8505d4cd416f1c5f8aa6edf798b944e07. `commits.txt` contains the
ordered source revisions. The package is Linux x86-64 SysV and Windows x64.
Link C with `bin/indexed_draw_c.o` or `bin/tower_graphics.lib` and deploy
`bin/tower_graphics.dll` alongside the PE. Public headers are in `include/`.
The package contract and ordinary SDK commands are in the source tree under
scaffolding/library/graphics/vulkan/graphics_dll_windows.md.

## Reproduce

Run in Bash from this extracted evidence directory. Supply a new private
work directory, an existing authorized local Tower reader with all entries
in revisions.txt, and a live private X display on the NVIDIA host. The reader
must also have e8d7d20a and a580e70a. Install or extract the packages listed
in packages.txt and packages-gdb.txt. With PREPARED_SDK unset, replay
downloads and verifies those packages under the work directory. The two
strict loader/layer packages are supplied with their pinned hashes. With an
existing prepared SDK, set PREPARED_SDK to its absolute root.

```sh
export D=/tmp/count-replay-new EVIDENCE="$PWD" READER=/home/agent/projects/tower
export TOWER_TEST_DISPLAY=:139 TOWER_TEST_XAUTHORITY=/path/to/private-display-authorization
bash replay.sh >replay-run.log 2>&1
```

If CALLER_BUILD_ROOT is supplied it must name fresh empty scratch. For
the exact unstripped Linux integrated binary hashes on this host, the
observed replay set CALLER_BUILD_ROOT=/tmp/count-a2c7/b. The compiler
includes that path in a private symbol. Replay at other paths compares
stripped ELFs and full GPU output. All PE binaries and the release Linux
provider are compared byte for byte. The final replay.log records the
observed end-to-end build, C links, runs, diffs and bundle acceptance.

The entry scripts take paths from env.sh. assets.sh verifies the compiler
and shaders. input.sh checks the paired fixture against its pinned source
hashes. caller-build.sh direct builds the unchanged fixtures. package.sh
builds both providers and recording C controls. overlay.sh redirects one
Tower recording expression to bridge.c for caller-build.sh external.
gpu.sh executes the integrated caller and checks each returned byte.
trace.sh records the native PFN and clamp and the Wine loader calls.
wine-debug.sh observes Win64 argument registers/stack at the public export
and PFN. compat.sh runs the old consumers and clear/CPU controls.

For a retained replay directory the exact integrated runs are:

```sh
bash "$D/e/gpu.sh" linux-direct pair direct
bash "$D/e/gpu.sh" linux-external pair external
bash "$D/e/gpu.sh" pair-direct pair direct pair
bash "$D/e/gpu.sh" pair-external pair external pair
bash "$D/e/gpu.sh" wine-direct wine direct
bash "$D/e/gpu.sh" wine-external wine external
bash "$D/e/trace.sh"
bash "$D/e/wine-debug.sh"
```

Run these last two scripts after replay has created its comparison files.
With no separate settings the original env.sh defaults to /tmp/count-a2c7.
The measurements and instrumentation have their own scripts and logs.
measure.sh verifies every timed capture. build-measure.sh checks both
workloads at jobs 1 and 4. sanitize.sh builds and runs the instrumented C
controls, concurrent.sh the four-worker control, and stress-fixed.sh the
fixed-address TSan link. PIE sanitizer startup depends on address placement
and the container's personality permissions. All failures have their own
logs. Keep the original input roots while running instrumented steps.

## Results

* c-linux.log and c-wine.log record 20 exact forwarding/refusal controls.
  external-{linux,wine,pair}.raw matched their direct and independently built
  oracles. Expected and actual bytes, signaled fence, coherent staging and
  zero validation warnings/errors appear in each graphics log. trace-clamp.raw
  matched clamp-expected.raw, and the original paired program exited 1.
* Host API selected Quadro RTX 6000, PCI 10de:1e78, NVIDIA 615.71.10,
  API 1.4.351. Native Linux requested strict 1.4. Wine 8 used the core 1.3
  control through the host driver/layer. No physical Windows or full Draw run.
  The pinned Draw 7be8d020 call-site shape was supplied by the manager.
* provider-pe.txt, provider-elf.txt, wine-imports.txt, both ABI disassemblies,
  linker maps, and wine-debug.log / trace-ordinary.log identify executable
  linkage and actual driver arguments. artifacts.sha256 identifies all
  executables. The project journal records sample medians and test scopes.
* Source publication belongs to the rendering coordinator. The source bundle
  is incremental against the specified published Tower prerequisite.

The final same-path replay reproduced unstripped Linux and PE executables.
A second fresh checkout in a different path passed replay.sh with the
stripped Linux comparison. See replay.log, relocated-replay.log and
replay-hash-check.log. The standalone indexed_indirect_test passed all
four tests at jobs 1 and 4, including the signed vertex field at offset 12.
The four-thread TSan run completed using the fixed-address ELF. The
preceding PIE startup failures and the successful fixed link are both
retained. result.md is the source journal entry for this handoff.
