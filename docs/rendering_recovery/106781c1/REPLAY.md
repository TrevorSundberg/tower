# Reproduce from the packet

Set P to the absolute extracted packet directory. Linux x64 was used.
Verify the archive and recover the example first.

```sh
(cd "$P" && sha256sum --strict --quiet -c SHA256SUMS)
(cd "$P/toolchain/driver" && sha256sum --strict -c ../final-driver.sha256)
python3 -m zipfile -e "$P/shader_indirect.zip" site
(cd site/shader_indirect && sha256sum --strict -c "$P/zip-files.sha256")
python3 -m http.server 8164 --bind 127.0.0.1 --directory site
```

Open http://127.0.0.1:8164/shader_indirect/ in a visible browser. The page
loads the included WGSL and Tower-generated data on loopback. The ZIP's
README documents its byte layout, UI, queue and cleanup contract.

For the source checkout, use a Tower repo containing 8dc7929c. The two
new commits live in source.bundle. Use git bundle verify, then fetch the
bundle's refs/heads/rendering/webgpu-compute-indirect into a local review
checkout. Its tip and immediate parent are REVISION and implementation.
Each original evidence archive in inputs/ has its own SHA256SUMS,
source.bundle, toolchain and replay instructions. The compiler and raster
bundles require Tower a580e70af42e67d5309c4121737fa9e21652a9dd. The tiny
legacy-fixture.bundle also requires that base.

With LLVM 19 and Debian spirv-tools 2023.1-2 on PATH, regenerate and
byte-compare from the source checkout. Its package-lock is the Playwright
pin. The local toolchain is the retained Linux development package.

```sh
mkdir -p converter
tar xzf "$P/toolchain/naga-wasi-cli-0.1.0.tgz" -C converter
export TOWERC="$P/toolchain/driver/towerc" NAGA="$PWD/converter/package/bin/naga.mjs"
example="$PWD/scaffolding/examples/shader_indirect"
bash "$example/rebuild" "$PWD/build-check"
for f in "$example"/shaders/*.{spv,wgsl} "$example"/data/*.bin; do cmp "$f" "build-check/${f#"$example"/}"; done
JOBS=4 bash "$example/rebuild" "$PWD/build-four"
diff -r build-check/shaders build-four/shaders
diff -r build-check/data build-four/data
npm ci --prefix playground --ignore-scripts
```

Use Bash for the brace expansions. Use Python 3 with Pillow/XCB, Node 24,
Playwright 1.65.1, Chromium 156.0.8078.108, X11, and the visible GPU's
installed Vulkan driver. On host 4 the Debian browser, dependency libraries
and SPIRV-Tools were unpacked privately with apt-get download and dpkg-deb
-x. raw/packages.sha256 pins those .deb files. raw/apt.log and
raw/extra-packages list the package versions/names. commands/env points to
the private SDK and loopback server's original paths. Never reuse an active
X11 display number. An equivalent setup on the original host was:

```sh
export DISPLAY=:184 XAUTHORITY="$PWD/auth"
(umask 077 && touch "$XAUTHORITY")
xauth -f "$XAUTHORITY" add "$DISPLAY" . "$(mcookie)"
Xtigervnc "$DISPLAY" -auth "$XAUTHORITY" -geometry 1200x850 -depth 24 -nolisten tcp -rfbport -1 -rfbunixpath ./vnc.sock -rfbunixmode 0600 -SecurityTypes None
```

Start openbox on that display in a second terminal. With the source
checkout's checker, the served ZIP directory above, a new output directory
for each mode, and CHROMIUM pointing to the browser executable:

```sh
url=http://127.0.0.1:8164/shader_indirect/
env -u VK_DRIVER_FILES -u VK_ICD_FILENAMES node "$example/check.mjs" "$url" defaults "$P/fixture" defaults
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json node "$example/check.mjs" "$url" hardware "$P/fixture" hardware
```

The first command returned 1 on host 4. Use separate shells or record its
exit explicitly when scripting. The second returned 0. raw/defaults/ and
raw/hardware/ contain separate command lines, browser versions, CDP system
information and event observations. raw/hardware.log contains digests.
The final server mounted the extracted ZIP at /indirect/. commands/run-browser
records the exact time and timeout invocation and SDK environment. raw/build.log
and raw/regress.log contain expanded compiler/converter/control commands.
commands/regress, commands/sanitize, commands/legacy-check, raw/sanitize.log,
raw/legacy/cpu.log and both sealed packets cover the independent controls.

The parent raster recorder ran with the original adapter check, then with one
model assertion changed in an extracted copy. These are the host-4 commands,
from the original worktree after sourcing commands/env and serving the
predecessor pages at /raster/ and /compute/:

```sh
p="$w/parent/scaffolding/examples"
export VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json LIBGL_DRIVERS_PATH="$w/sdk/usr/lib/x86_64-linux-gnu/dri"
timeout 60 node "$p/shader_compute/webgpu_check.mjs" http://127.0.0.1:8164/compute/ "$w/raw/prior-compute" hardware
timeout 75 node "$p/shader_fragment/webgpu_check.mjs" http://127.0.0.1:8164/raster/ "$w/raw/prior-raster-original" "$w/raster/oracles" "$w/raster/oracles/checker"
sed 's#assert.match(adapter.description, /Quadro RTX 6000/);#assert.match(adapter.description, /RTX 3060 Laptop GPU/);#' "$p/shader_fragment/webgpu_check.mjs" > "$p/shader_fragment/host4.mjs"
timeout 90 node "$p/shader_fragment/host4.mjs" http://127.0.0.1:8164/raster/ "$w/raw/prior-raster-host4" "$w/raster/oracles" "$w/raster/oracles/checker"
```

The original model-specific check returned 1 and the host-4 copy returned 0.
Check raw/prior-raster-host4.log for pixel and lifecycle assertions.
