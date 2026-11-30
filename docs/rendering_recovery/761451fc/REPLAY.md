# Replay on host 4

Extract this archive as .worker/out in a dedicated Tower checkout containing
56aef337. Extract the unchanged producer packet as .worker/input. Commands
below run from the source root. All builds write to new output directories.

```sh
set -eu
source .worker/out/driver/env
(cd "$E" && sha256sum --strict --quiet -c SHA256SUMS)
(cd "$P" && sha256sum --strict --quiet -c SHA256SUMS)
(cd "$P/kit" && sha256sum --strict --quiet -c SHA256SUMS)
(cd "$P/window-source" && sha256sum --strict --quiet -c ../closure.sha256)
git bundle verify "$P/source.bundle"
git fetch "$P/source.bundle" refs/heads/rendering/vulkan-window-generated-draw
test "$(git rev-parse FETCH_HEAD)" = cdd191550ddd3edad468f6c10571768b3ccb9859
mkdir -p .worker/review
git archive FETCH_HEAD | tar xf - -C .worker/review
.worker/review/scaffolding/examples/vulkan_generated_draw/build "$PWD/.worker/before"
git bundle verify "$E/source.bundle"
git fetch "$E/source.bundle" refs/heads/rendering/same-window-image-usage
test "$(git rev-parse FETCH_HEAD)" = "$(cat "$E/REVISION")"
git switch --detach FETCH_HEAD
example=scaffolding/examples/vulkan_generated_draw
"$example/build" "$PWD/.worker/after"
"$example/check_usage" .worker/after
.worker/after/run --adapter 0
cmp .worker/after/frames.bin "$P/raw/frames.bin"
(cd .worker/after && ./check "$P/inputs/webgpu")
"$E/check-controls"
```

Use `"$example/check_usage" .worker/before` with the integrated test source
and the old build closure to reproduce exit 3. The original kit's compiler
source can be recovered by verifying/fetching the five prerequisite bundles
in inputs/kit-RUN.md order. compiler-bundles.log records each prerequisite.
The main build validates and disassembles the three shader stages. For the
width controls, repeat its three towerc invocations with --jobs 1 and 4,
validate each with the kit's spirv-val and compare to the supplied linux/*.spv.

For validation and tracing, privately unpack Debian bookworm gfxreconstruct
0.9.18+dfsg-1 and vulkan-validationlayers 1.3.239.0-2 with dpkg-deb -x
into .worker/sdk. Their .deb hashes are in identities.sha256. Run a copy
of layer-check with E pointing to a fresh writable output directory to keep
the received traces intact. In the recorded validation run the layer loaded
with synchronization validation enabled. For the switch trial, copy the after
build directory to .worker/switch, apply hardware-switch.patch to its
source/examples/vulkan_generated_draw/window_draw.tower, then repeat the
native window compile, llc and cc commands from the repository build script
against this source directory. Use ./run --adapter 0 with the same layer
settings. switch-creates.tsv and switch-presents.tsv give the expected chain
lifetimes. The sources for the production measurement are exactly those in Git.

The sanitizer and control scripts show the LLVM passes and linker flags.
Use a fresh output directory for replay. The captured instrumented runs include
expected nonzero exits recorded in san/*.exit. The ASan instrumentation
files show the inlined acquisition path. The corruption controls use fresh
frame copies, overwrite one byte at offset 16 (guard) or 303 (first alpha)
with zero, and run check_frames on the copy in the build directory.
