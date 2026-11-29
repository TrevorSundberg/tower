# Compute a WebGPU indirect draw count in Tower

Serve this directory on loopback and open the page in a WebGPU-capable browser.

```sh
python3 -m http.server 8080 --bind 127.0.0.1
```

Open http://127.0.0.1:8080/. **Count 0** clears the canvas to RGBA8
`11 22 33 ff`. **Count 3** draws a right triangle with three fragment
colors from the earlier checked Tower raster sample. The size selector
changes the canvas backing extent. Each button waits for completion and
checks the four indirect words and both guards. **Test missing INDIRECT usage**
displays the browser's validation error. Either count button runs a fresh valid
encoder afterward.

## Rendering contract v1

The browser owns one device, queue, canvas context, compute pipeline, render
pipeline, input buffer, color uniform and persistent draw buffer. Each frame
borrows them through completion. The draw buffer uses STORAGE, INDIRECT,
COPY_SRC and COPY_DST. Its 284 little-endian bytes have this layout.

| Byte offset | Data |
| ---: | --- |
| 0–255 | Prefix guard, every byte a5 |
| 256 | u32 vertexCount, seeded from immutable inputs and written by compute |
| 260 | u32 instanceCount = 1 |
| 264 | u32 firstVertex = 0 |
| 268 | u32 firstInstance = 0 |
| 272–283 | Suffix guard, every byte 5a |

Tower generates the initial packet, both expected packets, the 0/1 input
words and the color uniform. At startup the browser checks the storage
alignment and uploads the initial data. For each frame one command encoder
copies a four-byte seed to byte 256. Compute group 0 binding 0 exposes
exactly those four bytes. A single 1×1×1 workgroup runs `vertex_count`.
The following render pass calls `drawIndirect` on the same buffer at byte
256 with a cleared, stored, opaque rgba8unorm canvas attachment. In encoder
order, copies after the render pass preserve the entire draw buffer and the
current canvas texture for inspection. The page submits once and awaits
queue completion. There are no host writes or maps between the two passes.

The staging map covers `[0, 512 + stride * height)`. The packet starts at
zero and pixels at 512, with `stride = ceil(width * 4 / 256) * 256`.
Active texels are four bytes each in R,G,B,A order. The caller copies mapped
bytes before unmapping and destroying staging. Canvas resize keeps the two
pipelines, both bind groups and all three persistent buffers. Closing drains
the active frame and queue, unconfigures the canvas, destroys the buffers
and destroys the device. The refusal uses a separate STORAGE-only buffer and
finishes its encoder under a validation scope. Its command buffer never
enters the queue. The page's initial frame has already submitted by then.

The CPU oracle samples pixel centers against the exclusive diagonal from
upper right to lower left. Inside the triangle it calls the same Tower
fragment function natively. Outside it emits the clear color. Counts zero
and three have independent literal packet references. The browser harness
compares every active RGBA byte, separately, in the mapped texture copy and
in a decoded, unscaled compositor PNG.

## Rebuild and check

This example uses the ordinary Linux development driver from Tower rendering
implementation `ff00d042dfb3a68de124e4fa89c0275183725d17`, retained at
`7852defc1f425e8879a0d4549e9eda081fe7be2c`. Its driver SHA-256 is
`348a2de67629e104f56461421dd07b4d6310c6aaa8f48cd11123892763d728f1`.
Keep its complete adjacent share/tower directory. Use LLVM 19, SPIRV-Tools
2023.1 and the supplied naga-wasi-cli 0.1.0 archive with SHA-256
`ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c`.

From this directory, with absolute paths to the retained driver and extracted
Naga package, use the following commands. The rebuild script shows the full
commands for each stage and native fixture. If the Linux startup objects are in
an extracted SDK, set `TOWER_SYSROOT` to its root before running the script. SPIR-V validation and WGSL
translation run offline. The page only fetches local generated WGSL and data.

```sh
export TOWERC=/absolute/path/to/driver/towerc
export NAGA=/absolute/path/to/package/bin/naga.mjs
bash rebuild /tmp/tower-indirect-check
for f in shaders/*.spv shaders/*.wgsl data/*.bin; do cmp "$f" "/tmp/tower-indirect-check/$f"; done
```

For the recorder, use the source checkout and install its pinned dependencies
with `npm ci --prefix playground --ignore-scripts` from the repository root.
Use Node 24, a headed Chromium executable, X11 and Python with Pillow/XCB.
Run the server above in the example directory and use fresh output directories.

```sh
export CHROMIUM=/absolute/path/to/chromium
env -u VK_DRIVER_FILES -u VK_ICD_FILENAMES node check.mjs http://127.0.0.1:8080/ defaults /tmp/tower-indirect-check/fixture defaults
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json node check.mjs http://127.0.0.1:8080/ hardware /tmp/tower-indirect-check/fixture hardware
```

The default probe returns nonzero when the browser supplies no adapter.
The hardware run requires a discrete Vulkan adapter. It records the actual
shader strings passed to module creation, device/driver, raw map ranges,
frame command order, guard and pixel comparisons, screenshots and cleanup.
It checks 0,3 then 3,0 at both 720×450 and 511×293. After validating the
hardware output it times a direct-draw control on the same device. The
control substitutes a known direct count for the indirect call and retains
the compute, transfers, map and checks. The native fixture is single-threaded.

## Ancestry and scope

The source branch starts at Tower `8dc7929c369b08ee64365da95f6e90e29da3d3eb`.
The shader-capable driver is an explicit build input from the sibling rendering
history. The vertex comes from `48c5485b63c36812f9cdad4bc99e5a3289a6d7c5`,
with its two extents halved to expose the triangle edge. The fragment and its
generated modules match that revision byte for byte. Both retained histories
share Tower base `a580e70af42e67d5309c4121737fa9e21652a9dd`.

The earlier RGBA8 contract used a 2×2 clear to 17/34/51/255, CPU pitch 12,
four-byte destination offset and guards. Its CPU row-copy and short-span/
short-pitch controls are recoverable at `3dd5f11fabb4b08cce2a12f2ef8109a277b35380`.
The supplied Tower evidence identifies Draw's C oracle at
`36f61b4b312e41846742985bab4884f99f2c62ed`. This example exercises the
browser WebGPU contract. Native Vulkan indirect execution, other backends,
device loss and physical monitor scanout remain open.
