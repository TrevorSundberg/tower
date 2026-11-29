# Three regions on a WebGPU canvas

From this directory verify the files and serve them on loopback.

```sh
sha256sum --strict -c SHA256SUMS
python3 -m http.server 8080 --bind 127.0.0.1
```

Open http://127.0.0.1:8080/. Orange and Green change the color above the
diagonal. Select either size, enter Fullscreen and press Escape to restore.
The page uses local assets and requires a WebGPU adapter.

## Per-draw layout and lifetime

The third parameter of the checked Tower function in shaders/draw_color.tower
is a packed u32. This fragment reads group 0, binding 0, a uniform block
with one u32 at byte offset 0. Orange is 0x002854e1 and green is 0x005aaa18.
The page writes exactly four little-endian bytes using queue.writeBuffer
before each draw. It binds the same pipeline and group and draws three
vertices. Each draw is submitted before the next write to the shared buffer.
The pipeline, group and buffer survive resize and fullscreen. The presenter
drains the queue and unconfigures the canvas before the page destroys the
buffer and device on shutdown.

The generated fragment truncates framebuffer x and y to u32, evaluates the
checked Tower branches, forces alpha to 255 and unpacks the low byte as red.
The canvas uses the adapter's preferred format and opaque sRGB presentation.

## Reproduce both shader modules

Use the Linux development driver from this source bundle, with spirv-as and
spirv-val on PATH. Build it from the repository root with
`bash playground/scripts/build-native.sh`. From this directory, set TC to
the absolute path of the resulting build/native/towerc. Set NAGA_TGZ to the
naga-wasi-cli 0.1.0 npm tarball supplied in the evidence. Use Node 20+.

```sh
set -eu
site=$PWD
work=$(mktemp -d)
cd "$work"
echo "ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c  $NAGA_TGZ" | sha256sum --strict -c -
tar xzf "$NAGA_TGZ"
"$TC" "$site/shaders/draw_color.tower" --target webgpu-spirv --entry pixel --shader-stage fragment -o draw_color.spv
"$TC" "$site/shaders/triangle.tower" --target webgpu-spirv --entry vertex --shader-stage vertex -o triangle.spv
for stage in triangle draw_color; do
  node package/bin/naga.mjs "$stage.spv" "$stage.wgsl"
  cmp "$stage.spv" "$site/shaders/$stage.spv"
  cmp "$stage.wgsl" "$site/shaders/$stage.wgsl"
done
```

For Vulkan, select vulkan1.1 with the same entry and Tower source. The
third parameter then uses a four-byte fragment push constant at offset zero.

On native Wayland with Chromium 156, an RTX 3090 and Sway's virtual
outputs, the window moved from 1× to 1.5×, entered fullscreen and
returned. Both colors matched in all ten GPU readbacks. At each of
the five checkpoints the browser screenshot and compositor output
showed black or page background in place of the pattern. Visible
presentation on this configuration remains open. The recorded geometry
and pixel counts are in the [project journal](../../../../docs/temporal-opcode-research-journal.md#native-wayland-webgpu-canvas-failed-after-a-correct-texture-submission).
