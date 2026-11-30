# Untagged submission fence qualification

Assignment 5b68a843-57c2-46ed-b32d-43397cc68158, host 4. Import review.bundle
on the recorded public base. source-revisions.txt lists the implementation
and journal commits. The last journal entry describes results and open checks.

The new sealed Mac app is Tower-Shader-Window-macOS-universal.tar.gz.
prior-native contains the original reports and universal artifact from run
46283685078 along with GitHub metadata and the replay results. The artifacts
and reports in that directory belong to fdfee6f2.

## Native execution

The manager's main push triggers .github/workflows/macos_window.yml. Each Mac
checks the same transported archive. Inspect report/app.exit for the default
run and report/comparison.env for the separate comparisons. Positions 0 and
15 run the dedicated untagged path. Positions 1 and 14 run the untagged
shared control. The remaining positions run the six diagnostics in both
orders. Report subdirectories retain stdout, stderr and complete or partial
frames.bin even if the app exits nonzero. Check the selected UUID, launch
and checker exits, frame-by-frame packet and pixel comparisons and capture
hash for each process. The push and new Mac checks are pending.

## Linux reproduction

The two linux-route directories are Linux rehearsals of the workflow's two
architecture conditionals. They both ran the x86-64 Linux executable on the
same NVIDIA adapter. Each process's captured stream is compressed losslessly
as frames.bin.gz. The SHA in the adjacent report describes the uncompressed
stream. The bundle entry checks all guarded packets and image pixels against
the resources. A passing linux-route capture has 11,372,952 bytes and SHA-256
6f961402d78eb145e792a8b36f4232cd782b9b7d4c750c056e4340e341dbfd3e.

Commands assume a clean build/qualification under the review checkout, GNU
LLVM 19 tools, the host's accessible X11 display and NVIDIA ICD. Copy
commands/{build.sh,env,run-local,test-route.sh,measure.sh,faults.sh,resize.sh,
sanitize-baseline.sh,sanitizers.sh,replay.sh,negative.sh,package.sh} there,
using executable mode for run-local. Copy commands/bundle_entry.tower and
resources/generated_draw into build/qualification/native. Create its
evidence/ directory. Place Debian libvulkan1 1.3.239.0-1, libgbm1 and
libwayland-server0 under deps/ via dpkg-deb -x. Place libSDL3.so.0 from
the 38f34f96 worker's tower-window-linux-x64.tar.gz under deps/. The SDL
member is Tower shaders/lib/libSDL3.so.0. Input digests and environment
are recorded here. Adjust only the display, X authority and ICD locator
in env when changing hosts.

From the review checkout run the following commands.

```bash
d=$PWD/build/qualification
mkdir -p "$d/base"
git archive 4eb4d966c32b80de1a5a7984ade7bc0355f28b04 scaffolding | tar x -C "$d/base"
bash "$d/build.sh" "$d/base/scaffolding" baseline
bash "$d/build.sh" "$PWD/scaffolding" candidate
"$d/run-local" baseline generated-draw warm-base
"$d/run-local" candidate generated-draw warm-split
"$d/run-local" candidate generated-draw-shared-fence warm-shared
bash "$d/measure.sh"
bash "$d/test-route.sh"
```

For the fault run copy commands/faults-initial.tower to "$d/faults.tower",
then run bash "$d/faults.sh". For the resize failure copy commands/faults.tower
to that same location and run bash "$d/resize.sh". The test wrapper logs its
own API observations. Ordinary and shared release processes run without it.
The two initial wrapper build/link errors are retained. For the prior Mac
stream replay, put the two report ZIPs in "$d/evidence/prior-native" and run
bash "$d/replay.sh". That builds the standalone checker used by negative.sh.

For ASan and TSan run bash "$d/sanitizers.sh" and inspect each inner exit and
stderr. Then run bash "$d/sanitize-baseline.sh" to compare leaks. The first
instrumentation audit looked for an inlined function and exited before running
any tests. The final audit uses window_options. The sanitizer harness preserves
individual nonzero exits. The baseline and both untagged candidates reproduced
the 11,168-byte LSan report. TSan did not complete. The application has one
frame in flight and no application worker pool.

For synchronization validation extract Debian vulkan-validationlayers
1.3.239.0-2 under deps/, then run the following for each untagged mode.

```bash
for mode in generated-draw generated-draw-shared-fence; do
    VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation \
    VK_LAYER_PATH="$d/deps/usr/share/vulkan/explicit_layer.d" \
    VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT \
    VK_LOADER_DEBUG=layer "$d/run-local" candidate "$mode" "validation-$mode"
done
```

The Mac package used the pinned dcd640ac compiler. The canonical SDK input
fetch and package commands are in the push workflow. For this worker build,
git archive dcd640ac was extracted under compiler/. From there,
TOWER_NATIVE_BUILD="$d/compiler-build" TOWER_BUILD_JOBS=2 bash
playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1 built towerc.
The worker reused the frameworks, ICD and notices from the earlier sealed
Linux-built tar fb3aa390. The dylibs, SDL framework binary and ICD were
also compared to the prior native CI archive. The Zig libSystem stub and
rcodesign came from the pinned package URLs and hashes. commands/package.sh
records the invocation. package-fixtures.log contains the post-extraction
check for all twelve fixtures. The archive's cross-build checks are complete.
Apple's current signature check and native Metal execution require the Mac jobs.
