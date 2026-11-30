# Replay on Debian bookworm x86-64

Run the following from the extracted packet directory. The local signature binds the manifest. The digest delivered with the packet identifies the archive.

```bash
set -euo pipefail
openssl pkeyutl -verify -pubin -inkey evidence-public.pem -rawin -in SHA256SUMS -sigfile SHA256SUMS.sig
sha256sum -c --quiet SHA256SUMS
packet=$PWD
work=$(mktemp -d)
tar xzf input/tower-window-linux-x64.tar.gz -C "$work"
app="$work/Tower shaders"
(cd "$app" && sha256sum -c --quiet SHA256SUMS)
```

Use a host with jq, ripgrep, Bash, coreutils, and the package's documented SDL dependencies. The tested host prepared the additional tools in a private prefix using its configured Debian package metadata. The downloaded package versions and hashes appear in input/debian-packages.sha256. When the tools and libraries are installed system-wide, set sys=/ and skip the download and extraction.

```bash
mkdir -p "$work/apt/partial" "$work/sysroot"
sys="$work/sysroot"
apt-get -o Debug::NoLocking=1 -o Dir::Cache::archives="$work/apt" \
  --download-only --no-install-recommends -y install sway wtype grim gfxreconstruct mesa-vulkan-drivers libvulkan1 vulkan-validationlayers libwayland-egl1 netpbm vulkan-tools fonts-dejavu-core
(cd "$work/apt" && sha256sum -c "$packet/input/debian-packages.sha256")
for deb in "$work"/apt/*.deb; do dpkg-deb -x "$deb" "$sys"; done
export PATH="$sys/usr/bin:$PATH" LD_LIBRARY_PATH="$sys/usr/lib/x86_64-linux-gnu"
```

To recheck the retained observations, regenerate both traces and check the screenshots independently.

```bash
bash commands/audit.sh run1 "$app" >"$work/checks.txt"
cmp run1/checks.txt "$work/checks.txt"
gfxrecon-convert run1/window.gfxr --output "$work/current.jsonl"
jq -es --argjson shader true -f commands/trace.jq "$work/current.jsonl" | cmp - run1/retirement.json
gfxrecon-convert input/predecessor-window.gfxr --output "$work/before.jsonl"
jq -es --argjson shader true -f input/predecessor-trace.jq "$work/before.jsonl" | cmp - input/predecessor-retirement.json
```

For a fresh live run, use a normal user able to launch headless Sway and the shipped Linux Vulkan game. The script creates its own Wayland socket, Sway configuration context and two virtual outputs. The output directory must be new. Per-generation frame counts can vary with scheduling.

```bash
bash -x commands/live.sh "$work/live" "$app" "$sys" >"$work/live-command.log" 2>&1
bash commands/audit.sh "$work/live" "$app"
```
