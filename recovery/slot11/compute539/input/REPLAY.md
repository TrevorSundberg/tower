# Serve the ZIP

Extract three-regions.zip. All runtime assets are inside webgpu/. Serve that
directory from loopback in a WebGPU-capable browser. The first command below
checks the complete evidence packet. Run from the unpacked packet directory.

```sh
set -eu
sha256sum --strict --quiet -c SHA256SUMS
mkdir site
python3 -m zipfile -e three-regions.zip site
(cd site/webgpu && sha256sum --strict -c SHA256SUMS)
python3 -m http.server 8080 --bind 127.0.0.1 --directory site/webgpu
```

Open http://127.0.0.1:8080/. Select Orange and Green at each canvas size,
focus Fullscreen, press Return and restore with Escape.

## Check the retained device and reference evidence

Set PACKET to the absolute path of this unpacked evidence and run the
following in Bash on Linux x64. oracles/checker is the checksummed native
Tower checker from 8b288e80/package-gpu. Its source is included. The RGB
files are top-left-origin, tightly packed compositor crops, after completion.

```sh
set -eu
cd "$PACKET"
for size in 720x450 511x293; do
  for color in orange green; do
    cmp "hardware/$color-$size.rgb" "oracles/$size-$color.cpu.rgb"
  done
  oracles/checker "${size%x*}" "${size#*x}" "hardware/orange-$size.rgb" "hardware/green-$size.rgb"
done
oracles/checker 1440 844 hardware/orange-full.rgb hardware/green-full.rgb
cmp hardware/orange-restored.rgb oracles/511x293-orange.cpu.rgb
for stage in triangle draw_color; do
  cmp "hardware/$stage.consumed.wgsl" "checks/$stage.wgsl"
done
```

hardware.jsonl records the adapter, flags, module hashes and every command
sequence on the main page. The comparison booleans in draw-history test JS
object identity against the buffer from the bind group, the single pipeline
returned by createRenderPipelineAsync and the single group returned by
createBindGroup. wrong-binding records Dawn's validation message.
hardware/ contains compositor/desktop PNGs and lossless RGB data.
defaults.jsonl, defaults.exit, defaults/gpu.json and defaults.log are the
separate default GPU probe. static.jsonl is the local rerun of the prior
browser page. oracles/ contains the two prior reports, the actual archived
Vulkan draw words/trace summary, and the 2×2 control at its original revision.

## Reconstruct and rebuild

source.bundle contains local main from public base
a580e70af42e67d5309c4121737fa9e21652a9dd through the revision in REVISION.
The earlier local 62323bbe commit and the original browser/compiler parents
are reachable. TOWER is an authorized local checkout containing the base.
SOURCE is a new directory. In this recipe all fetches use local sources.

```sh
set -eu
base=a580e70af42e67d5309c4121737fa9e21652a9dd
git init -b main "$SOURCE"
git -C "$SOURCE" fetch --depth 1 "$TOWER" "$base"
git -C "$SOURCE" merge --ff-only FETCH_HEAD
git -C "$SOURCE" bundle verify "$PACKET/source.bundle"
git -C "$SOURCE" pull --ff-only "$PACKET/source.bundle" main
git -C "$SOURCE" merge-base --is-ancestor 50df1d1d HEAD
git -C "$SOURCE" merge-base --is-ancestor a7d3db5d HEAD
test "$(git -C "$SOURCE" rev-parse HEAD)" = "$(cat "$PACKET/REVISION")"
cd "$SOURCE"
unset TOWER_BOOTSTRAP_COMPILER
export TOWER_NATIVE_BUILD=$(mktemp -d) TOWER_BUILD_JOBS=1
bash playground/scripts/build-native.sh
export TC=$PWD/build/native/towerc
export NAGA_TGZ=$PACKET/naga-wasi-cli-0.1.0.tgz
```

Follow the shader replay block in the ZIP's webgpu/README.md with these
exports. Both stage SPIR-V and WGSL files must compare byte-for-byte. For
the native push control, run from SOURCE with SPIRV-Tools on PATH.

```sh
src=$PWD/scaffolding/examples/shader_fragment
work=$(mktemp -d)
for j in 1 4; do
  "$TC" "$src/color_regions_push.tower" --jobs "$j" --target vulkan1.1 --entry pixel --shader-stage fragment -o "$work/push.spv"
  cmp "$work/push.spv" "$PACKET/checks/push.spv"
  "$TC" "$src/color_regions_push.tower" --jobs "$j" --target webgpu-spirv --entry pixel --shader-stage fragment -o "$work/uniform.spv"
  cmp "$work/uniform.spv" "$PACKET/checks/draw_color.spv"
done
```

The baseline compiler and native references come from named input 8b288e80.
The input-manifest.json records both archive SHA-256 values. The compiler
archive was fully checked against its inner SHA256SUMS, including compiler.bundle,
linux/, gpu/ and package-gpu/. commands/ contains the exact split-root
host scripts. To replay them at the original paths, use /tmp/per_draw_11
as work directory with this packet in evidence/, 8b288e80 unpacked into
ref/, 20bbfa00 into static/, the pinned converter unpacked in naga/, and
the verified checkout at /home/agent/projects/tower. Use a fresh working
copy of the packet for commands that write logs, modules or timings.
commands/restore-sdk.sh extracts the hash-pinned LLVM 19 / Debian SDK.
The documented clean build command on this host was

```sh
w=/tmp/per_draw_11
"$w/evidence/commands/sdk-run" env TOWER_NATIVE_BUILD="$w/normal" TOWER_BUILD_JOBS=1 bash playground/scripts/build-native.sh
bash "$w/evidence/commands/generate.sh"
bash "$w/evidence/commands/regress.sh"
bash "$w/evidence/commands/oracles.sh"
for mode in address thread; do
  bash "$w/evidence/commands/build-san.sh" "$mode"
  bash "$w/evidence/commands/sanitize.sh" "$mode"
done
```

For a sanitizer replay remove prior result files by choosing a fresh
evidence scratch directory. build-address.log, build-thread.log and their
subdirectories retain the original logs, link maps, selected allocator,
worker transport and instrumented accesses. The upper bound on TSan startup
retries applies only to recognized startup errors.

## Repeat the hardware run

Use the assigned Quadro and a dedicated X11 display with Openbox, xauth,
xdotool, X11 Pillow and Xtigervnc. Install the Playwright version from the
Tower checkout via npm ci --prefix playground --ignore-scripts. Host 11 ran
that install offline. The Chromium binary and xdotool match host-binaries.sha256.
The public Debian package archive hashes and names are included for the
runtime. If using the private SDK, source commands/browser-env with its
SDK and display paths adjusted to the local setup. The flags for both runs
are recorded verbatim in their first JSON line.

```sh
export DISPLAY=:181 XAUTHORITY="$work/auth"
touch "$XAUTHORITY" && chmod 600 "$XAUTHORITY"
xauth -f "$XAUTHORITY" add "$DISPLAY" . "$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
Xtigervnc "$DISPLAY" -auth "$XAUTHORITY" -geometry 1440x900 -depth 24 -nolisten tcp \
  -rfbport -1 -rfbunixpath "$work/vnc.socket" -rfbunixmode 0600 -SecurityTypes None
```

In separate shells with that DISPLAY/XAUTHORITY run openbox and the loopback
server above. From SOURCE with CHROMIUM set to the Chromium executable, run
each command in a fresh process. The default probe reports nonzero on a
missing adapter. Host 11 observed exit 1. The flagged run must exit 0.

```sh
check=scaffolding/examples/shader_fragment/webgpu_check.mjs
url=http://127.0.0.1:8080/
env -u VK_DRIVER_FILES -u VK_ICD_FILENAMES node "$check" "$url" "$work/defaults" "$PACKET/oracles" "$PACKET/oracles/checker" --defaults
```

```sh
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json node "$check" "$url" "$work/hardware" "$PACKET/oracles" "$PACKET/oracles/checker"
```

The test includes trusted X11 fullscreen/restore, a wrong bind-group entry
under a validation scope, the observable page shutdown callback and trusted
fullscreen denial in a child frame. It exits nonzero on a pixel mismatch,
unhandled error or failed assertion. Other GPUs require a separate adapter
expectation and qualification. Physical scanout and shader GPU time were
unmeasured.
