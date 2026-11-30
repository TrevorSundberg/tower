# Replay the pixel evidence

Run these commands on Linux amd64 with Bash, jq, Python 3, Pillow and NumPy. The three executables in raw/oracle are the producer's checksummed Tower CPU shader, coordinate checker and RGB comparator. The browser image is the original CDP Page.captureScreenshot fromSurface PNG. The desktop image is the original full-resolution grim output on Wayland or Pillow XGetImage root snapshot on X11. The decoder locates the windowed page using the solid header rule outside the canvas, measures the DOM offset in device pixels, checks image bounds and retains the PNG alpha extrema. The fullscreen viewport is bottom aligned to the output. The qualifying fullscreen image covers the entire output. A comparator exit of 1 means different pixels and 2 means invalid input.

```sh
sha256sum --strict --quiet -c SHA256SUMS
mkdir -p prev xprev
tar xzf inputs/129460a6-17b0-42bd-8e3f-4ca38ea8ea8a-evidence.tar.gz -C prev
tar xzf inputs/6dd2caa3-17f3-4c58-af04-677b49622388-evidence.tar.gz -C xprev
bash prev/verify.sh
bash raw/retained-x.sh
bash raw/probe-check.sh
bash raw/gpu-vk-check.sh
bash verify.sh
```

The original archive receipts and empty member maps are in inputs/manifest.json. The two original tarballs are preserved byte-for-byte. raw/inputs-verify.log includes the browser, site, legacy Git fixture and executable digests. The two unpacked evidence directories are only needed for the retained comparisons. The main visible check in verify.sh runs solely on the new raw files.

## Live environment

The base OS was Debian 12 with the NVIDIA container driver libraries, X keyboard data and node 24 already available. From the packet directory extract prev as above. The scripts below assume this directory is the working directory. Supply an installation of playwright-core 1.65.1 through the PWC environment variable, for example after installing it into a private prefix. Browser and compositor packages were extracted privately. Bookworm and trixie archive names and digests are in packages.sha256. The trixie compositor uses its own dynamic loader. The X server uses a per-run Xauthority file and accepts no TCP or VNC connections. Use an unused local display in place of :123 throughout if necessary. The loopback port 18376 must be available.

```bash
set -euo pipefail
mkdir -p debs/partial sys run site
chmod 700 run
bash book.sh
bash prev/modern-tools.sh "$PWD"
apt-get -o Debug::NoLocking=1 -o Dir::Etc::sourcelist="$PWD/book.sources" -o Dir::Etc::sourceparts=- -o Dir::Cache::archives="$PWD/debs" --download-only --no-install-recommends -y install wayvnc
for deb in debs/*.deb; do dpkg-deb -x "$deb" sys; done
(cd modern/apt && apt-get -o Dir::Etc::sourcelist="$OLDPWD/modern/sources.list" -o Dir::Etc::sourceparts=- -o Dir::State::lists="$OLDPWD/modern/lists" download wlrctl)
dpkg-deb -x modern/apt/wlrctl_*.deb modern/sys
python3 -m zipfile -e prev/three-regions.zip site
(cd site/webgpu && sha256sum --strict -c SHA256SUMS)
mktemp -d /tmp/tower-pixman.XXXXXX >run/path
mktemp -d /tmp/tower-gles.XXXXXX >run/path-gles
npm install --prefix ui playwright-core@1.65.1 --no-audit --no-fund
export PWC="$PWD/ui/node_modules/playwright-core/index.mjs"
```

Start each required service in a separate shell, with the same PWC available to the browser launcher. Keep one browser live at a time. Use new output directory names. For the Pixman and X11 comparisons start the HTTP server, X desktop and Pixman compositor.

```bash
bash services.sh server
bash services.sh x
bash services.sh wm
bash services.sh way pixman
```

```bash
bash arm.sh x11 repeat-x stock
bash arm.sh wayland repeat-pixman stock
bash arm.sh wayland repeat-probe diagnostic
bash arm.sh wayland repeat-redraw continuous
bash raw/analyze.sh repeat-x repeat-pixman repeat-probe repeat-redraw
```

For the working GPU compositor start the following in a separate shell. The render device on host 4 is /dev/dri/renderD129. The output definitions in prev/sway.conf leave XWayland disabled. Keep that compositor live for the complete move/restore sequence.

```bash
export RUNTIME_FILE="$PWD/run/path-gles"
bash services.sh way gles2
```

In another shell run the following. The local WayVNC listener gives the virtual seat a persistent pointer and keyboard. The successful run used no connected VNC client. Sway and wlrctl supply native pointer input. All compositor evidence still comes directly from grim.

```bash
export RUNTIME_FILE="$PWD/run/path-gles"
source env.sh
sock=("$XDG_RUNTIME_DIR"/sway-ipc.*.sock)
export SWAYSOCK=${sock[0]} WAYLAND_DISPLAY=wayland-1
swaymsg -r 'floating_modifier Mod4 normal; mouse_warping none; seat seat0 hide_cursor 100; output * scale_filter smart'
wayvnc -L info -u -o HEADLESS-1 "$XDG_RUNTIME_DIR/pointer.vnc"
```

In the browser shell set RUNTIME_FILE and PWC as above. The two colors remain fixed independently. The test clicks the browser warning close control using native input. It drains the real device queue and saves the full screenshots for each color, gates the 1× pair with Tower, moves the same window, and detaches CDP around native fullscreen and restore input. The program's HTML, JS, pipeline and shaders are unchanged.

```bash
RUNTIME_FILE="$PWD/run/path-gles" CLOSE_BANNER=1 PARK_POINTER=1 SETTLE_MS=6500 bash launch.sh wayland repeat-qualified matrix --enable-unsafe-webgpu --enable-webgpu-developer-features --ignore-gpu-blocklist --use-angle=gl
bash raw/analyze.sh repeat-qualified
```
