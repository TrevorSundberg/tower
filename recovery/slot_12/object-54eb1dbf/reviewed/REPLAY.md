# Slot 12 Linux application acceptance

Restore the bundle on its published base. Use the registered read URL for Tower
in TOWER_READER. Set APP_REPO and SDK to new absolute paths. Run from the
extracted packet. CPU_REPLAY.sh requires a native Linux x86-64 SDK, the pinned
Tower bootstrap, LLVM/Clang 19, glibc development files, Vulkan headers and
loader, and GNU x86_64-linux-gnu-ld. The CPU kit contains no GPU package.

```bash
set -euo pipefail
PACKET=$PWD
sha256sum --quiet -c SHA256SUMS
git init -q -b main "$APP_REPO"
git -C "$APP_REPO" fetch --depth=1 "$TOWER_READER" refs/heads/rendering/linux-vulkan-application-f4f703cb
git -C "$APP_REPO" checkout -q -B main 6bf5d79d14e62c909e3e39b6bae85f26678d9862
git -C "$APP_REPO" bundle verify "$PACKET/linux-application-reviewed-54eb1dbf.bundle"
git -C "$APP_REPO" fetch "$PACKET/linux-application-reviewed-54eb1dbf.bundle" HEAD
git -C "$APP_REPO" merge --ff-only FETCH_HEAD
test "$(git -C "$APP_REPO" rev-parse HEAD)" = 96620d2ca9e964c49d377383dca24490486f7327
git init -q -b main "$SDK"
git -C "$SDK" fetch --depth=1 "$TOWER_READER" refs/heads/rendering/vulkan-image-lifecycle-0849da80
git -C "$SDK" checkout -q -B main FETCH_HEAD
test "$(git -C "$SDK" rev-parse HEAD)" = e42a7e438536cab25e2e1248babfb32e507e92c6
export TOWER_SDK_ROOT=/tmp/tower12/sysroot
bash CPU_REPLAY.sh "$APP_REPO" "$SDK" "$NEW_CPU_OUTPUT"
```

On a system-installed native SDK use TOWER_SDK_ROOT=/ instead. The recipe
sets the tool and shared-library search paths. The module root is the directory
of the exact SDK Foundation file passed to towerc. Positive source imports use
the same public paths in the source checkout and in the build. The recipe
checks the separate minimal combined object against the independently compiled
combined object, both complete eight-row outputs, the four rejections and the
ELF binding gates. It builds the DSO afresh from source. SHA256SUMS, frozen.rows
and modules.sha256 are included in the CPU kit.

The full packet also contains the frozen retirement fixture. From its extracted
directory, on slot 12, the following runs the canonical CPU lane, linked C/Tower
device workload, timings, oracle, CPU sanitizers and GPU ASan with leak checking
disabled, followed by the raw C retirement route with its original dependencies.
Use a new absolute OUT directory name.

```bash
V=scaffolding/library/graphics/vulkan
RETIREMENT="$PWD/inputs/e9a55c1c-b6be-4c00-ad4d-7786b0cebbe9.tar.gz"
bash SHIPPED_REPLAY.sh "$APP_REPO" "$SDK" e42a7e438536cab25e2e1248babfb32e507e92c6 \
  "$V/image_lifecycle.tower" "$V/image_lifecycle_types.tower" "$RETIREMENT" "$OUT"
bash raw_c.sh "$APP_REPO" "$OUT/device"
```

Run each open sanitizer diagnostic separately. Both commands return the actual
process failure. Each creates its own output directory. The first recorded exit
was 1 after verified readback. The second was 66 before verified readback.

```bash
bash device_diagnostic.sh "$OUT/device" address "$OUT/gpu-leak-diagnostic"
bash device_diagnostic.sh "$OUT/device" thread "$OUT/gpu-thread-diagnostic"
```
