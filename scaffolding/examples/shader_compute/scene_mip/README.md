# Reduce the two-plane scene on the same WebGPU encoder

The caller supplies a device and a 13×11×5 `rgba32float` texture with two
mip levels and sampled, storage, copy-source and copy-destination usage.
Upload the scene packet to level 0 and initialize level 1 before recording.
Level 0 contains a guard, color, scene output, depth and a trailing guard
in layers 0 through 4. The mip stage reads the whole level through a
2D-array view. It writes the first four layers of level 1 (6×5) and
preserves the fifth. The scene's 2D output view and the mip input view
refer to the same level and overlap at layer 2.

## Install the combined application

From the checkout root, with the Linux development compiler in `TOWERC`,
build the Wasm and install the five host modules in an empty directory.

```bash
set -euo pipefail
app=$PWD/scaffolding/examples/shader_compute
build=$(mktemp -d)
make -C "$build" -f "$app/scene_mip/Makefile" TOWERC="$TOWERC" \
  sources="$(dirname "$TOWERC")/share/tower" install DESTDIR="$build/site"
```

The application's Tower entry imports the checked plane-pair and array-mip
selectors, the scene recorder and the mip recorder that reads its installed
group and slots. Both packages live in `scene_mip.wasm`. The Make depfile
tracks both supplier trees. Serve the Wasm with MIME type `application/wasm`.

Given the uploaded texture and two caller-owned MAP_READ | COPY_DST buffers
of at least 14,080 and 6,400 bytes, the caller can record both passes and
append its own copies.

```js
import {openBorrowedGraphics} from './graphics-imports.mjs';
import {openInstalledSceneMip, sceneMipRecorder} from './scene_mip.mjs';

const session = await openBorrowedGraphics(device);
try {
  const {planes, mip} = await openInstalledSceneMip(session);
  const record = sceneMipRecorder(session, texture, planes, mip);
  const encoder = device.createCommandEncoder();
  record(encoder);
  for (const [level, size] of [[13,11,5], [6,5,5]].entries()) {
    encoder.copyTextureToBuffer({texture, mipLevel:level},
      {buffer:buffers[level], bytesPerRow:256, rowsPerImage:size[1]}, size);
  }
  device.queue.submit([encoder.finish()]);
  await device.queue.onSubmittedWorkDone();
  // Both buffers can now be mapped for reading.
} finally {
  await session.finish(false);
}
```

The caller can also open its own passes and call
`planes(pass, color, depth, output, width, height)` and
`mip.record(pass, previous, next, width, height, layers)` directly with
session-borrowed view handles. The two-guest `openSceneMip(session, texture)`
and the individual `openScenePlanes` and `openMip` entry points remain available.

Open once and reuse the recorder while the session and texture are live.
The scene and mip run in separate compute passes so the storage write to
layer 2 ends before the overlapping sampled read begins. The caller owns
submission, completion, readback and resource disposal. Ending the passes
on an encoder that is subsequently discarded leaves both uploads intact.

## Reproduce the device check

Use an idle physical WebGPU adapter, the Linux development build
prerequisites, Playwright installed in `playground/node_modules`, and
`CHROMIUM` pointing to its matching headless shell. From the checkout root:

```bash
set -euo pipefail
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/kit"
export TOWERC="$out/kit/towerc"
bash scaffolding/examples/shader_compute/scene_mip/check.sh "$out/check"
```

The check verifies the retained composition packet from Tower
`3c9226666580437846654fae2aa8e7d043a686ed` and rebuilds both standalone
guests byte for byte. It builds the combined application from its public entry,
then relocates the sources and edits the mip scale and scene depth slot
independently. A rejected slot collision preserves the working Wasm and
depfile. Restoring both suppliers must reproduce the original Wasm.

Each single-guest run exposes one Wasm URL alongside the host modules and
two input uploads. The receiver checks the two strings actually passed to
`createShaderModule`, pipeline and view identities at dispatch, both copies
and one submission. The comparison loads the two-guest host from the accepted
Git revision on the same device, opens fresh sessions and alternates the
two configurations after qualifying both. The open interval includes fetching,
instantiation, digest checks, pipeline preparation and view registration.
Separate intervals cover CPU recording, submit through completion and mapping.

For each replay the receiver compares both complete mappings, including
the 256-byte prefix and 32-byte suffix of each buffer and the padding
in every 256-byte row. Each level-zero texel must match the frozen Tower
scene packet. A scalar Tower oracle computes level one from that packet
and again from the original upload for the omitted-producer control.
`physical/device.json` contains the adapter, driver, command trace, byte
counts, digests and raw clock samples. The `*.mapped` files contain the
original mapped bytes. The two retained standalone checks are documented in
the [scene example](../temporal_halo/scene_planes/README.md#installed-webgpu-application)
and the [mip example](../array_mip/README.md#resident-webgpu-application).
