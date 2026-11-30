# Run the sample

Extract three-regions.zip into an empty directory. From that directory run
the following and visit `http://127.0.0.1:8080/` in a WebGPU-capable browser.

```sh
sha256sum --strict -c SHA256SUMS
python3 -m http.server 8080 --bind 127.0.0.1
```

Use Original and Edited at each canvas size. Focus Fullscreen and press
Return, then Escape. The sample needs a secure context such as loopback.
There are no server-side dependencies or remote page assets.

## Verify the evidence offline

Set PACKET to the absolute directory containing this file. ROOT is an
absolute path to a separate empty working directory. Use Linux x64, GNU
coreutils, tar, Node 20+ and Python 3. The included regions executable uses
glibc. The independent Tower checker source is check_region_rgb.tower.

```sh
set -eu
cd "$PACKET"
sha256sum --strict --quiet -c SHA256SUMS
sha256sum --strict -c cpu.sha256
mkdir "$ROOT/site" "$ROOT/converter" "$ROOT/modules"
python3 -m zipfile -e three-regions.zip "$ROOT/site"
(cd "$ROOT/site" && sha256sum --strict -c SHA256SUMS)
tar xzf naga-wasi-cli-0.1.0.tgz -C "$ROOT/converter"
cp "$ROOT/site"/shaders/*.spv "$ROOT/modules/"
cd "$ROOT/modules"
node ../converter/package/bin/naga.mjs --version
for name in triangle original edited; do
  node ../converter/package/bin/naga.mjs "$name.spv" "$name.wgsl"
  cmp "$name.wgsl" "$ROOT/site/shaders/$name.wgsl"
  cmp "$name.wgsl" "$PACKET/raw/fresh/$name.consumed.wgsl"
done
cd "$PACKET"
for size in 720x450 511x293; do
  for variant in original edited; do
    cmp "inputs/$variant-$size.cpu.rgb" "raw/fresh/$variant-$size.rgb"
  done
  ./regions "${size%x*}" "${size#*x}" "raw/fresh/original-$size.rgb" "raw/fresh/edited-$size.rgb"
done
./regions 1440 844 raw/fresh/original-full.rgb raw/fresh/edited-full.rgb
cmp raw/fresh/original-restored.rgb inputs/original-511x293.cpu.rgb
```

## Restore and inspect the source

Use an authorized local Tower checkout as TOWER. SOURCE points to a new,
empty path for an isolated main. The complete review bundle has one
prerequisite, a580e70af42e67d5309c4121737fa9e21652a9dd.

```sh
git init -b main "$SOURCE"
git -C "$SOURCE" fetch "$TOWER" a580e70af42e67d5309c4121737fa9e21652a9dd
git -C "$SOURCE" reset --hard FETCH_HEAD
git -C "$SOURCE" bundle verify "$PACKET/review.bundle"
git -C "$SOURCE" pull --ff-only "$PACKET/review.bundle" main
test "$(git -C "$SOURCE" rev-parse HEAD)" = "$(cat "$PACKET/REVISION")"
git -C "$SOURCE" diff --stat fe36feb7..HEAD
diff -rq "$SOURCE/scaffolding/examples/shader_fragment/webgpu" "$ROOT/site"
```

To rebuild the independent checker, DRIVER is the absolute path to the
verified driver/ directory in receipt 146ab8dc. SYSROOT points to a Linux
x64 development sysroot with Scrt1.o, crti.o, crtn.o and libc.so.6.
Use / on a matching Debian host with libc6-dev installed. On host 11 the
private linkroot mapped usr to the extracted development SDK's usr, lib to
host /lib and lib64 to /lib64. Tower uses its own linker.

```sh
(cd "$DRIVER/.." && sha256sum --strict --quiet -c "$PACKET/driver.sha256")
s="$SOURCE/scaffolding"
"$DRIVER/towerc" "$s/examples/shader_fragment/check_region_rgb.tower" --jobs 1 \
  --library --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" -o "$ROOT/regions.o"
"$DRIVER/towerc" --link-executable "$ROOT/regions.o" "$DRIVER/guest-host-library.o" \
  --sysroot "$SYSROOT" -o "$ROOT/regions"
"$ROOT/regions" 511 293 "$PACKET/raw/fresh/original-511x293.rgb" "$PACKET/raw/fresh/edited-511x293.rgb"
```

## Repeat the hardware check on host 11

The test expects the leased Quadro, a dedicated X11 desktop, xauth,
Xtigervnc, Openbox, xprop, X11-enabled Pillow and the browser runtime from
19cfc1b0. Host 11 reused the installed private runtime. Its two executable
hashes are in raw/host-binaries.sha256. To restore the runtime on Debian 12
use the recorded package set and verify the downloads before extraction.

```sh
mkdir "$ROOT/deb" "$ROOT/sdk"
(cd "$ROOT/deb" && xargs -a "$PACKET/runtime-package-names.txt" apt-get download && \
 sha256sum --strict -c "$PACKET/runtime-packages.sha256" && \
 for deb in *.deb; do dpkg-deb -x "$deb" "$ROOT/sdk"; done)
export SDK="$ROOT/sdk"
npm ci --prefix "$SOURCE/playground" --ignore-scripts --no-audit --no-fund
```

Set DISPLAY to an unused local display number. Keep the dedicated X server,
window manager and loopback server running while the browser test executes.
Host 11 used :172, Node 24.22.3 and the checkout lockfile with npm ci --offline.

```sh
export DISPLAY=:172 XAUTHORITY="$ROOT/Xauthority"
touch "$XAUTHORITY"
chmod 600 "$XAUTHORITY"
xauth -f "$XAUTHORITY" add "$DISPLAY" . "$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')"
Xtigervnc "$DISPLAY" -auth "$XAUTHORITY" -geometry 1440x900 -depth 24 -nolisten tcp \
  -rfbport -1 -rfbunixpath "$ROOT/vnc.socket" -rfbunixmode 0600 -SecurityTypes None
```

In separate terminals with the same display and authority exports, start
`openbox` and `python3 -m http.server 8080 --bind 127.0.0.1 --directory "$ROOT/site"`.
Then run the hardware test with the exported paths.

```sh
export SOURCE PACKET SDK DISPLAY XAUTHORITY
export URL=http://127.0.0.1:8080/ OUTPUT="$ROOT/capture"
bash "$PACKET/run-host11.sh" >"$ROOT/check.log" 2>&1
```

A successful process exits 0. The final JSON line records result passed.
The runner captures the sources accepted by createShaderModule, adapter
identity, submit sequence, queue completion, physical window geometry and
lossless screenshots. Raw .rgb files are the complete canvas crops from
those screenshots. Each selectable size must pass both the CPU byte
comparison and the independent Tower coordinate checker. In fullscreen
the checker derives its dimensions from the browser content viewport.
