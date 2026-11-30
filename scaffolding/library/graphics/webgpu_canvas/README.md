# Tower canvas presentation v1

**Harbor light** is an ordinary Tower program compiled for wasm32. Run the
following command from this directory or the extracted `served` folder and
open http://127.0.0.1:8183/ in a WebGPU browser.

```sh
python3 -m http.server 8183 --bind 127.0.0.1
```

The five runtime files are index.html, page.mjs, presentation.mjs,
rgba8_canvas.mjs and harbor.wasm. Loopback HTTP or HTTPS is required.
The default requests a normal adapter. Append `?adapter=software` to
explicitly request a fallback. Pause freezes the Tower frame. Step advances
one. The Fullscreen button requests the stage from its activation handler.
Escape and Exit fullscreen restore the page. Reconnect creates a fresh
device and guest at the start of the animation.

## Using a Draw frame

A browser client can import `presentCanvas` from `presentation.mjs` with
its existing GPUDevice. It chooses the format and texture usage, supplies
a synchronous callback and owns its pipelines, buffers and application state.

```js
const presenter = presentCanvas(canvas, device, frame => {
  draw.encode(frame.encoder, frame.texture.createView(), frame.width, frame.height, frame.advance);
  return draw.frameNumber;
}, reportStatus, {format: navigator.gpu.getPreferredCanvasFormat()});
await presenter.close();
```

Here `draw.encode` stands for the integrating application's render entry.
The callback receives one current texture and one encoder on the same RAF.
End passes before returning. The presenter finishes and submits once.
Frame-local views and encoders expire after the callback. The return value
is reported as `frame`. A `submitted` event records enqueue. The host waits
on `queue.onSubmittedWorkDone()` where completion is required. Presentation
reads no pixels back. The test pauses, waits for completion, and samples
the browser's composited PNG.

Use a CSS-sized canvas with no border or padding. The host rounds each
dimension of its bounding rectangle times DPR, skips zero or invisible
surfaces, and resumes when visible. A fixed-texel client can provide a
synchronous `onDensityChange(dpr)` option to set its axis-aligned scale.
The presenter calls it before measuring on the first frame and on each
change of DPR. An excessive extent reports an error. Use `setPlaying(false)`
and `step()` for playback control. A paused resize redraws with `advance`
false. Close and terminal loss cancel RAF, drain submitted work, unconfigure
and release the canvas. Close is idempotent. Keep the client resources live
until its promise settles. An uncaptured device error terminates the presenter.

For CPU pixels, import `canvas_rgba8.tower` and export
`fn canvas_frame(advance: bool): u32`. Update application state when requested
and call `canvas_upload_rgba8(pixels, width, height)` once per callback.
Each row contains width packed little-endian RGBA8 words with no padding.
Keep the nonempty image in Wasm memory through the synchronous import.
Source dimensions can change. The module exports `memory` and `tower_main`
for initialization. `openRgba8Canvas(canvas, wasmURL, onStatus, adapterOptions,
imports)` loads the guest once, binds the upload import, owns its device
and source image, and nearest-samples into the current preferred canvas
format. It returns the presenter methods plus device and identity. Additional
imports pass through. Harbor.tower is the complete standalone client.
The public Draw island has its own renderer and Wasm module. A separate
hardware run exercised its Play button, camera input and resize.
[Open the Draw island](https://trevorsundberg.github.io/draw/).

## Build and replay

From the Tower repository root on Linux x64, use the checked-in compiler
and resources with LLVM/Clang 19. The second Wasm module checks screenshots.

```sh
set -eu
d=scaffolding/library/graphics/webgpu_canvas
mkdir -p build
for entry in harbor display_checks; do
  bootstrap/linux-x64/towerc "$d/$entry.tower" --jobs 1 \
    --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
    --cc clang-19 --target wasm32-unknown-unknown --depfile "build/$entry.d" -o "build/$entry.wasm"
done
cmp build/harbor.wasm "$d/harbor.wasm"
npm ci --prefix playground --ignore-scripts --no-audit --no-fund
python3 -m http.server 8183 --bind 127.0.0.1 --directory "$d"
```

In another shell on the same worker, set CHROMIUM to its Chromium executable.
Use a dedicated X11 desktop with a window manager, xdotool and, for the
native-window check, xprop and Python Pillow's X11 ImageGrab. Run separately.
Hardware requires the NVIDIA ICD and its EGL dispatch library.

```sh
set -eu
d=scaffolding/library/graphics/webgpu_canvas
url=http://127.0.0.1:8183/
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json timeout 100 node "$d/browser_check.mjs" hardware "$url" build/canvas_hw
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json timeout 60 node "$d/native_window_check.mjs" "$url" build/canvas_window
VK_DRIVER_FILES="$(dirname "$CHROMIUM")/vk_swiftshader_icd.json" timeout 100 node "$d/browser_check.mjs" software "$url" build/canvas_sw
```

The matrix checks eight displayed landmarks per screenshot, including both
sails and the moving hull. It exercises device destruction, reconnect,
double-close, browser permissions-policy denial, two exit paths and
fractional DPR. The native test verifies X11 fullscreen and restored
geometry. A headless diagnostic uses the first command with
`hardware-headless`. Host 11 returned **No WebGPU adapter** in the baseline
headless configuration. The project journal's “WebGPU RGBA8 reference on
SwiftShader” includes the offscreen replay commands.

## Reference boundary

Tower `eef7b6ce2d1473cd997a39dacb639bb990b6ccdf` includes the WebGPU
fixture from `9560c659` on `a580e70a`. The separate published Vulkan
contract at Tower `04cacddc0334a5636a80fe6c69cc938368f0700a` identifies Draw
C oracle `36f61b4b312e41846742985bab4884f99f2c62ed` on Draw `7be8d020`.
The 2×2 linear clear produces (17,34,51,255) repeated twice per row. Copy
eight bytes to each of offsets 4 and 16 in a guarded 32-byte allocation,
pitch 12, writable span 24. Short pitch 7, destination 19 and source 263
must preserve the destination. The WebGPU fixture submits, waits, maps,
checks, unmaps and destroys. The Vulkan fixture submits once, waits on a
fence, maps and handles noncoherent memory before checking. The Vulkan
contract records matching rows and intact guards on RTX 3090 and llvmpipe.
These are published host 12 observations. Host 11 replayed the WebGPU path.
The original compiler-manager fixture file is still unidentified at
a580e70a. The packet hashes the available Tower oracle and WebGPU files.
Using this presenter in Draw, DX12, Metal and spontaneous driver resets remain open.
See the [WebGPU canvas context specification](https://www.w3.org/TR/2026/CRD-webgpu-20261116/#canvas-context).
