# Host 2 unequal-w Vulkan qualification

Worker tip c9383c219d97bb7f86212fdf51935ea972d72149, implementation
fca39d0d0ba63fd387a31fb564c4c2abd93c36b5, parent main
f80e2c305d10766a548083bf0ed0e34f901ccffc. The bundle is incremental
from the assigned base 6451b90728636a7026067c3b49d0aaaa8d4f1416.
Publication is pending rendering-manager review.

On NVIDIA GeForce RTX 3060, driver 615.71.09, all eight selected red codes
matched the rational perspective prediction. Rounded affine differed by
10–44 codes. The original reds were 29,60,34,58 and the edited reds
39,81,38,68 in the sample order in the fixture README. All covered GBA
bytes and all clear pixels passed. The host-12 constant-w and flat
controls reproduced byte for byte. The production and traced runs had
zero synchronization-validation warnings or errors. In the unequal-w
captures ten of 320 interior reds were one code below nearest perspective
rounding, none matched affine. In the retained host-12 constant-w frames
16 of 320 were one code low within 3/64 of a half-code.

Run the fixture from the source bundle with the packaged compiler and
adjacent resources. Commands below assume the repo root and the extracted
evidence directory supplied in E. The ordinary check requires clang and
LLVM 19, SPIRV-Tools, libatomic, a Vulkan 1.3 hardware ICD and Khronos
validation. This worker used privately extracted Debian packages listed
in host.txt and the ICD in device/nvidia_icd.json.

```sh
mkdir -p .qualification/compiler
tar xzf "$E/package/linux-x64.tar.gz" -C .qualification/compiler
(cd .qualification/compiler && sha256sum -c "$E/package/distribution.sha256")
TOWERC="$PWD/.qualification/compiler/towerc" \
  scaffolding/examples/shader_vertex_color/check .qualification/final --perspective
for f in .qualification/final/*.spv .qualification/final/*.rgba; do
  cmp "$f" "$E/device/${f##*/}" || exit 1
done
```

The compiler archive SHA-256 is
0e8073097e1736c36c250d783c8c88f4ac6d5b0528638ba905d6d2320821fdf5
from the original registered source and compiler evidence. Both manifests
verified. The original receipt has an empty members selector.

The final.log shell trace records the actual compiler and linker commands.
device contains the linked executable, all five modules, disassemblies,
depfiles, three capture pairs and separate unequal-w frames. trace/draw.gfxr
and its JSON Lines dump contain the Vulkan calls, six draws and three
successful fence waits. trace/run.log records layer initialization and
pixel checks. trace-env-layer preserves the earlier run with two loader
notices. environment.sh records local paths to the tools. The final
trace used the implicit-layer manifest under XDG_DATA_HOME as follows:

```sh
source .qualification/env
mkdir -p "$q/xdg/vulkan/implicit_layer.d"
cp "$E/trace/VkLayer_gfxreconstruct.json" "$q/xdg/vulkan/implicit_layer.d/"
cd "$q/final"
XDG_DATA_HOME="$q/xdg" GFXRECON_CAPTURE_FILE="$PWD/draw.gfxr" \
GFXRECON_CAPTURE_FILE_TIMESTAMP=false GFXRECON_MEMORY_TRACKING_MODE=unassisted \
  ./framebuffer trace-flat.rgba trace-smooth.rgba trace-perspective.rgba
gfxrecon-convert draw.gfxr
```

measure.sh and its trace cover the five modules at jobs 1/4, warm-up and
three samples. The GNU time columns in modules.tsv and timing.tsv end in
wall/user/system seconds and KiB max RSS. Baseline measurements used the
unmodified framebuffer and the same taskset. The GPU was used only for
correctness and process timings. The sample selector and the independent
edge-function CPU replay are Tower sources. The sanitizer status and logs
include full host GPU failures, the successful CPU replays, and separate
mutation refusals. Baseline and candidate GPU executions under TSan both
faulted at 0x1048. Unfiltered LSan reported 7,790 and 11,685 bytes,
respectively. The slow-unwind and library base addresses are in
lsan-maps.log. The journal in the bundle gives the instrumentation scope,
timing table, CPU fixture provenance, limits and decision.
