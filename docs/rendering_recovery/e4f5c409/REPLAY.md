# Verify the receipt and rerun on Linux x86-64

Start in the extracted packet directory. The SHA-256 supplied by the worker identifies the complete archive. The public key verifies the packet contents.

```bash
set -euo pipefail
openssl pkeyutl -verify -pubin -inkey evidence-public.pem -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig
sha256sum -c --quiet SHA256SUMS
packet=$PWD
work=$(mktemp -d)
tar xzf input/tower-window-linux-x64.tar.gz -C "$work"
app="$work/Tower shaders"
(cd "$app" && sha256sum -c --quiet SHA256SUMS)
while read -r blob path; do
    test "$(git hash-object "$app/window_source/${path#scaffolding/}")" = "$blob"
done < input/checked-source.git
mkdir "$work/previous"
tar xzf input/ab4e9d21.tar.gz -C "$work/previous"
(cd "$work/previous" && openssl pkeyutl -verify -pubin -inkey evidence-public.pem -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig && sha256sum -c --quiet SHA256SUMS)
```

Tested toolchain is Debian bookworm amd64. The private package list depends on the already installed OS packages. On host 4 the commands below fetched the recorded versions. Use bash, jq, ripgrep, awk, procps and coreutils. Ltrace needs child ptrace permission for the primary live run.

```bash
mkdir -p "$work/apt/partial" "$work/sysroot"
sys="$work/sysroot"
apt-get -o Debug::NoLocking=1 -o Dir::Cache::archives="$work/apt" \
    --download-only --no-install-recommends -y install sway wtype grim gfxreconstruct mesa-vulkan-drivers libvulkan1 vulkan-validationlayers libwayland-egl1 netpbm vulkan-tools fonts-dejavu-core
(cd "$work/apt" && apt-get download ltrace && sha256sum -c "$packet/input/debian-packages.sha256" && sha256sum -c "$packet/input/ltrace.sha256")
for deb in "$work"/apt/*.deb; do dpkg-deb -x "$deb" "$sys"; done
export PATH="$sys/usr/bin:$PATH" LD_LIBRARY_PATH="$sys/usr/lib/x86_64-linux-gnu"
```

Recheck the retained and fresh scale-one controls, independently decode every output, and reconstruct frame lifetimes. A successful audit exits zero. A cmp failure names the first differing byte. Each saved run’s frame counts are expected to reproduce exactly when replayed offline.

```bash
bash "$work/previous/commands/audit.sh" "$work/previous/run1" "$app" | cmp - input/ab4e9d21-checks.txt
bash control-commands/audit.sh control "$app" | cmp - control/checks.txt
for run in mixed measured roundtrip; do
    bash commands/audit.sh "$run" "$app" | cmp - "$run/checks.txt"
done
for run in control mixed measured roundtrip; do
    bash commands/trace-replay.sh "$run"
done
```

For a fresh compositor run on the same host, execute the following in sequence. The live scripts expect new output directories. The control reuses the predecessor’s original commands. The mixed-DPI test sets WLR_BACKENDS=headless, WLR_HEADLESS_OUTPUTS=2, WLR_RENDERER=pixman, its own Wayland socket and the private lavapipe ICD. The process commands and keyboard/sway IPC commands for each original session are retained in the corresponding command log. A fresh run can vary in PIDs, Wayland serials, startup generation, SDL display enumeration and frames per generation.

```bash
bash -x control-commands/live.sh "$work/control" "$app" "$sys" >"$work/control.log" 2>&1
bash control-commands/audit.sh "$work/control" "$app"
SDL_TRACE=1 bash -x commands/live.sh "$work/roundtrip" "$app" "$sys" >"$work/roundtrip.log" 2>&1
bash commands/audit.sh "$work/roundtrip" "$app"
```

The primary run should produce ten checked capture rows. The three B rows should report 511×293 → 1022×586, 1280×720 → 2560×1440 and 511×293 → 1022×586. On A the two size columns should agree. Saved shorter runs ended at 08-A-returned. To repeat the corresponding eight-checkpoint path, copy commands/ into a private directory and remove only the two lines containing 09-A-full-again and 10-A-restored-again from its live.sh. Use SDL_TRACE=0 for the ordinary run and SDL_TRACE=1 for the SDL getter trace.

Raw per-output PNGs are named by checkpoint and output number. Sway trees and output descriptions use the same prefixes. See roundtrip/checks.txt for the output-relative physical crop origin and full-frame RGB digest. roundtrip/sdl.calls records logical and physical sizes independently of the Vulkan API. roundtrip/wayland.log records wl_shm buffers and surface commits, and roundtrip/window.gfxr records Vulkan calls. roundtrip/retirement.json gives create, last-present, idle and destruction indices. The package contains the original Tower shader source and CPU oracle, which is also supplied separately in input/. No GPU or timing conclusion follows from this software WSI replay.
