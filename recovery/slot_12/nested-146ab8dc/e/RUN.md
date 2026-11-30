# Reproduce the nested fragment on Linux x64

Use an isolated main with an authorized copy of Tower base
a580e70af42e67d5309c4121737fa9e21652a9dd, a writable working directory
and a Vulkan X11 desktop. In the following commands PACKET is the absolute
path to this extracted evidence. REPO is the isolated Tower checkout.

```sh
set -eu
(cd "$PACKET" && sha256sum -c --quiet SHA256SUMS)
cd "$REPO"
test "$(git rev-parse HEAD)" = a580e70af42e67d5309c4121737fa9e21652a9dd
for b in "$PACKET"/inputs/rc/rc-source.bundle "$PACKET"/inputs/xy/source.bundle \
         "$PACKET"/inputs/conditional/source.bundle "$PACKET"/source.bundle; do
  git bundle verify "$b"
  git pull --ff-only "$b" main
done
test "$(git rev-parse HEAD)" = fe36feb7f0eb0f36a1d597779a3add3a68449322
work=$(mktemp -d)
export KIT="$work/kit"
mkdir "$KIT"
tar xzf "$PACKET/inputs/kit/tower-window-shader-kit-linux-x64.tar.gz" --strip-components=1 -C "$KIT"
(cd "$KIT" && sha256sum -c --quiet SHA256SUMS)
unset TOWER_BOOTSTRAP_COMPILER
export TOWER_NATIVE_BUILD="$work/native" TOWER_BUILD_JOBS=1
bash playground/scripts/build-native.sh
export TOWERC="$TOWER_NATIVE_BUILD/towerc" PATH="$KIT/bin:$PATH"
export LD_LIBRARY_PATH="$KIT/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
EX="$REPO/scaffolding/examples/shader_fragment"
"$KIT/rebuild_shader" vertex
for tag in original edited two_arms; do
  cp "$PACKET/gpu/$tag.tower" "$KIT/color.tower"
  "$KIT/rebuild_shader" fragment
  for jobs in 1 4; do
    "$TOWERC" "$KIT/color.tower" --target vulkan1.1 --entry pixel --shader-stage fragment \
      --jobs "$jobs" -o "$work/new.spv" --depfile "$work/new.d"
    spirv-val --target-env vulkan1.1 "$work/new.spv"
    cmp "$work/new.spv" "$PACKET/gpu/$tag-modules/sh9"
  done
  cmp "$KIT/triangle.spv" "$PACKET/gpu/$tag-modules/sh8"
  cmp "$KIT/color.spv" "$work/new.spv"
  "$KIT/open_fragment" --frames 360
done
```

For an offline pixel check run the following after building. On a host with
a separate link SDK, add `--sysroot /path/to/sdk` to the executable link.

```sh
S="$REPO/scaffolding"
"$TOWERC" "$EX/check_region_rgb.tower" --library --bedrock "$S/bedrock.tower" \
  --foundation "$S/foundation.tower" -o "$work/regions.o"
"$TOWERC" --link-executable "$work/regions.o" "$TOWER_NATIVE_BUILD/guest-host-library.o" -o "$work/regions"
for size in 720x450 511x293; do
  for view in root window cpu; do
    "$work/regions" "${size%x*}" "${size#*x}" \
       "$PACKET/gpu/original-$size.$view.rgb" "$PACKET/gpu/edited-$size.$view.rgb"
    cmp "$PACKET/gpu/original-$size.$view.rgb" "$PACKET/gpu/two_arms-$size.$view.rgb"
  done
done
```

For exact host 12 orchestration the scripts use /tmp/nested-146ab8dc,
with the packet at e/, reconstructed source at src/, the extracted window
at kit/ and the expanded inputs/conditional/prior-evidence.tar.gz at prior/.
Use fresh output directories on a new run. commands/sdk-restore.sh downloads
and verifies the SDK package set. commands/build.sh normal invokes the
documented native build and commands/build-san.sh takes address or thread.
The two sanitizer caches and the normal cache are independent. The source,
runtime object and matching resources for the recorded build are available
through the source bundle and driver/ distribution.

For each tag run commands/prepare.sh followed by commands/window.sh. Prepare
uses the exact same editable source to build SPIR-V and the linked CPU
executable and compares both compiler widths. The window command captures
the original window then resizes it live, crops the desktop, extracts both
modules and verifies pipeline, command buffer, submission and presentation
handles and return values in the JSONL. commands/regions.sh runs the checker.
commands/check-phi.sh and commands/observe.sh recheck the phi edges, color
counts and oracle sensitivity. commands/compile-checks.sh, commands/order.sh
and commands/cli-suite.sh exercise the compiler outside the window.

The executed X11 display, loader, capture and validation paths are in
commands/display-env. inputs/capture-debs contains the Debian packages
extracted under /tmp/stages5117/capture-tools on this slot.
inputs/validation-debs holds the loader and Khronos validation layer used
from /tmp/tower12/sysroot. On a fresh host extract each package set to its
own directory using dpkg-deb -x, then set the corresponding paths, DISPLAY,
XAUTHORITY, NVIDIA ICD and runtime directory for the live desktop.
commands/window.sh also checks this slot's selected device UUID. The
capture requires the driver and desktop to expose a compatible UNORM
drawable with this window geometry and DirectColor mask layout.

commands/perf.sh before and normal, followed by commands/perf-nested.sh,
are the same-host timing commands. commands/instrument.sh and
commands/inspect-instrumentation.sh take the sanitizer configuration name.
The normal reference files must be present before those checks. Pin to
the CPU affinities recorded in the report when repeating these measurements.
