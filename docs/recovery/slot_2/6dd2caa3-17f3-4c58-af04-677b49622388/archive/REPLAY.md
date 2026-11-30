# Replay on Linux x64

The archive is the evidence directory. Extract it into an empty directory, set
PACKET to that absolute directory, and start the commands below in a Tower
worktree with a580e70af42e67d5309c4121737fa9e21652a9dd available. Use a
fresh worktree and scratch directory to keep the sealed evidence immutable.
The renderer reads only the extracted ZIP on HTTP loopback.

## Source and assets

```bash
set -eu
(cd "$PACKET" && sha256sum --strict --quiet -c SHA256SUMS)
base=a580e70af42e67d5309c4121737fa9e21652a9dd
git bundle verify "$PACKET/inputs/source.bundle"
git switch -c rendering/replay-window-density "$base"
git fetch "$PACKET/inputs/source.bundle" main
git merge --ff-only FETCH_HEAD
test "$(git rev-parse HEAD)" = "$(cat "$PACKET/inputs/REVISION")"
mkdir -p .density/{run,stock,oracle}
cp -a "$PACKET" .density/out
ln -s out/inputs .density/input
python3 -m zipfile -e .density/input/three-regions.zip .density/stock
(cd .density/stock/webgpu && sha256sum --strict -c SHA256SUMS)
diff -qr .density/stock/webgpu scaffolding/examples/shader_fragment/webgpu
```

## Offline pixel verification

The two supplied executables are x86-64 Linux. Rebuild either with the supplied
producer compiler, LLVM 19 system libraries/linker and the retained Linux
host object by running `bash .density/out/replay/build-oracles.sh`. The CPU
executable uses the exact Tower shader source and accepts width, height and
draw word. The compare executable returns 0 for complete equality, 1 for a
pixel difference and 2 for an invalid input. It prints pixel count, differing
pixels, first differing row-major index and maximum absolute channel delta.
The separate retained Tower checker tests the row regions for both words.
The browser/image boundary uses jq, Python 3 and Pillow for lossless decoding
and X11 grabs. The expected pixel calculation and comparison both run in Tower.

```bash
cp .density/out/replay/{cpu,compare} .density/oracle/
bash .density/out/verify.sh
```

The final line must report 108 compositor, 36 texture and 18 desktop checks.
To independently verify the legacy fixture against Git, fetch its named
commit from an authorized Tower repository, then run the following.

```bash
for f in readback_rows readback_oracle; do
  git show "3dd5f11fabb4b08cce2a12f2ef8109a277b35380:scaffolding/library/graphics/vulkan/$f.tower" |
    cmp - ".density/input/oracles/legacy/$f.tower"
done
```

## Visible browser replay

Host 2 used Debian 12 amd64, Chromium 156.0.8078.108, Playwright 1.65.1,
Node 24.22.3, TigerVNC, Openbox, XTest through xdotool, jq and X11-enabled
Pillow 9.4.0. packages.plan and debs.sha256 identify the downloaded packages.
The shared runtime and unprivileged, locally extracted packages are sufficient.
On host 2, apt's installed index supplied the following recipe. Package mirrors
must carry the versions in the manifest or a matching local cache must be used.

```bash
mkdir -p .density/{sdk,debs}
(cd .density/debs && apt-get download chromium chromium-common xdotool libxdo3)
(cd .density/debs && awk '/^\x27http/ {print $1}' ../out/packages.plan | tr -d "'" | xargs -P 8 -n 1 curl -fsSLO)
(cd .density/debs && sha256sum --strict --quiet -c ../out/debs.sha256)
for p in .density/debs/*.deb; do dpkg-deb -x "$p" .density/sdk; done
source .density/out/replay/env.host2
# If the host-specific Playwright module path differs, set PLAYWRIGHT
# to the absolute path of playwright/index.mjs for the version above.
```

Choose an unused display and port, or reproduce the host's :176 and 18376.
Use a private socket and root-owned or user-only Xauthority. Run the display,
WM and HTTP server for the duration of the captures. Host 2 used the following
commands, running each server in its own shell with the same environment.

```bash
(cd .density/run && touch auth && chmod 600 auth &&
 xauth -f "$PWD/auth" add "$DISPLAY" . "$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')" &&
 exec Xtigervnc "$DISPLAY" -auth "$PWD/auth" -geometry 1680x1050 -depth 24 \
   -nolisten tcp -rfbport -1 -rfbunixpath vnc -rfbunixmode 0600 -SecurityTypes None)
openbox
python3 -u -m http.server 18376 --bind 127.0.0.1 --directory .density/stock/webgpu
```

```bash
xrandr --newmode 2400x1760 320.00 2400 2450 2500 2600 1760 1763 1768 1800
xrandr --addmode VNC-0 2400x1760
xrandr --output VNC-0 --mode 2400x1760
set -e
for scale in 1 1.5 2; do
  for mode in observed plain diagnostic; do
    bash .density/out/launch.sh "$mode" "$scale"
  done
done
bash .density/out/verify.sh
```

The browser harness requires the selected discrete Vulkan RTX 3060 for the
observed and diagnostic runs. Each run uses a fresh disposable profile.
The native click uses screen geometry, detaches CDP before clicking, then
reconnects to the same page. Escape follows the same detach/reconnect sequence.
The synthetic pagehide allows inspection before document disposal. Re-importing
the sealed page module with a fresh module identity opens the full application
again on the same DOM canvas. Capture uses the active configuration's own
queue. The diagnostic adds COPY_SRC and a separate padded texture-to-buffer
copy in the same frame, before presentation. It strips row padding after map
and retains every RGBA byte. No diagnostic usage flag is enabled on the plain
or observed runs. Plain uses an external same-RAF texture-size query. Raw
chromium.log files omit ephemeral DevTools endpoint identifiers.

The default GPU probe is separate. On this host it terminated with status 1
and the page's missing-adapter message.

```bash
env -u VK_DRIVER_FILES -u VK_ICD_FILENAMES bash .density/out/launch.sh defaults 1
```
