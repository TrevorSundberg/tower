# Generated-draw fence experiment on host 4

The source bundle requires public Tower main 3f652114. Its two commits
contain the implementation and journal. The native Apple route is
.github/workflows/macos_window.yml. Only manager publication is pending
for the new CI comparison. This evidence includes Linux qualification
and the previously published Intel ZIP.

The original Intel report came from the run and artifact ID in
incident.json. SHA-256 appears in the journal and the enclosed manifest.
The generated_draw resources and previous bundle entry came from the
reviewed host-4 archive for assignment 8a289fb4. The SDL Linux library
came from the Tower window tar in host-4 assignment 38f34f96. Tool and
library hashes appear in environment.txt. The sealed Mac vendor files
came from the previous local package with digest 832ee1f3. The Zig stub
and rcodesign digests are in the checked fetch_inputs.sh.

For the Linux rehearsal the working directory was the repository root.
commands contains the exact local build, launch and checking scripts,
with build/probe paths. Set up build/probe/deps with libSDL3.so.0 at its
root and extract the four Debian runtime/layer packages in that prefix.
Extract the Debian SPIR-V tools package there for packaging. Put the
bundle entry and generated_draw resources in build/probe/native, the
fixture digest list in build/probe/receipts and the Intel ZIP in
build/probe/intel.zip. Copy the scripts from commands into build/probe.
The scripts expect new report directories. The host's X11 session, NVIDIA
manifest and access to the Vulkan device are required.

The baseline compiled the b55825a5 scaffolding tree. The concurrent
documentation and Pages integration on current main is not a compiler
dependency. Use an archived baseline scaffolding directory for that
first build, and current scaffolding for the candidate.

```sh
mkdir -p build/probe/base-source build/probe/evidence
git archive b55825a5 scaffolding | tar -xf - -C build/probe/base-source
bash build/probe/build.sh "$PWD/build/probe/base-source/scaffolding" baseline
build/probe/run-local baseline staging-quiet-tag base-warm
bash build/probe/build.sh "$PWD/scaffolding" candidate
bash build/probe/test-route.sh
bash build/probe/measure.sh
bash build/probe/faults.sh
bash build/probe/replay.sh
bash build/probe/negative.sh
bash build/probe/sanitizers.sh
```

The four warm-* directories outside the perf series are initial smoke
captures taken before the final PresentDevice field layout. The receipt
rejection controls used these logs. Measure.sh uses its own warm-ups.
The trace controls in both final forward/reverse blocks and the timing
series used the final Linux executable. frames.bin.gz decompresses to
the raw native stream. For receipt-controls.sh first run both logged modes
via run-local, naming them warm-trace-shared-fence and warm-trace-split-fence.

Validation launches used VK_LAYER_PATH pointing at the extracted
usr/share/vulkan/explicit_layer.d, VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation,
VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT and
VK_LOADER_DEBUG=layer. See sync-* for layer insertion and capture results.
The stand-alone window_usage_recording check used the project's
scaffolding/examples/vulkan_generated_draw/check_usage build/probe/native
with TOWERC and VULKAN_LOADER set to the digested files in environment.txt.
The negative tests and sanitizer startup failures have their actual exits.

For the local Mac build, git archive dcd640ac supplied the CI compiler
sources. The public bootstrap passed its resource hashes, then
TOWER_NATIVE_BUILD pointing to build/probe/compiler-native, TOWER_BUILD_JOBS=2
and bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1 built
the driver in that archive. commands/package.sh ran the checked packager
on the application checkout using the verified vendor bundle, stub,
notices and signer. The workflow can build this directly from its original
pinned SDK inputs. The publication receiver must use the Mac jobs to
check the sealed app on Apple hosts. Neither Linux architecture branch
executes Apple code.
