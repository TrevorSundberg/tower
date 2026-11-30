# Three regions on a WebGPU canvas

Serve this directory from loopback and open the address in a WebGPU-capable
browser. No build step is required.

```sh
sha256sum --strict -c SHA256SUMS
python3 -m http.server 8080 --bind 127.0.0.1
```

Open `http://127.0.0.1:8080/`. Select **Edited** to change the region
above the diagonal from orange to green. The size selector resizes the live
canvas. On a narrow window the canvas scales to fit. **Fullscreen** requests
the canvas on a user gesture. Escape returns to the page.

## Reproduce the shaders

Tower revision fe36feb7f0eb0f36a1d597779a3add3a68449322 and evidence
146ab8dc supply the signed clip-position vertex and the two nested-return
fragments. The shaders directory includes each ordinary Tower source, its
checked SPIR-V, and Naga's WGSL output. For the Tower-to-SPIR-V commands
use receipt 146ab8dc, RUN.md, and the parent shader_fragment README in Tower.
The one source edit replaces the x > y packed literal 2643169 with 5941784.

From this directory use Node 20 or later and the pinned converter. The
evidence archive includes the npm tarball for a fully offline replay. To
obtain the same tarball from npm, use `npm pack naga-wasi-cli@0.1.0`.

```sh
set -eu
site=$PWD
tools=$(mktemp -d)
tarball=/absolute/path/to/naga-wasi-cli-0.1.0.tgz
echo "ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c  $tarball" | sha256sum --strict -c -
tar -xzf "$tarball" -C "$tools"
mkdir "$tools/replay"
cd "$tools/replay"
cp "$site"/shaders/*.spv .
for name in triangle original edited; do
  node ../package/bin/naga.mjs "$name.spv" "$name.wgsl"
  cmp "$name.wgsl" "$site/shaders/$name.wgsl"
done
```

The converter runs with default validation and coordinate conversion. In
the vertex entry it accepts unsigned WebGPU vertex_index, supplies the
signed SPIR-V input and negates clip Y. The fragment entry receives WebGPU
position directly and truncates the positive pixel-center x and y to u32.
The translated unpack4x8unorm maps the low byte to red. Chromium's selected
canvas format on host 11 was rgba8unorm with opaque alpha and sRGB canvas
color space. The pipeline has one color attachment, no blending, no culling
and three vertices. No shader string is assembled by the page.

The public presentCanvas implementation is byte-identical to receipt
19cfc1b0. The page owns the device and pipelines. The presenter sizes the
backing, borrows the current surface texture for the frame callback, finishes
and submits the encoder, and drains the queue before unconfiguring on close.
Rendering occurs on selection and resize. The browser checker records the
actual createShaderModule strings, waits for the submitted queue, then
captures the compositor. The evidence packet contains the hardware recipe
and full-canvas comparisons at both selectable sizes and in fullscreen.
