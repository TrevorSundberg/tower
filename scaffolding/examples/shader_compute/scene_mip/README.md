# Reduce the two-plane scene on Vulkan and WebGPU

The stock example supplies a device and a 13×11×5 `rgba32float` texture with two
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
import {openInstalledSceneMip} from './scene_mip.mjs';

const session = await openBorrowedGraphics(device);
try {
  const pair = await openInstalledSceneMip(session);
  const record = pair.recorder(texture);
  const encoder = device.createCommandEncoder();
  record(encoder);
  record.release(); // The caller can still finish and submit this encoder.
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

At setup, Tower selects the three plane views and two whole-level views.
The returned recorder stays callable until its synchronous `release()` or
session finish. Release expires its five handles and evicts a scene bind
group that references any of those views. Repeated release is harmless,
including after session finish. Other prepared recorders and the installed
pipelines remain usable in the live session. Omit release to retain the
views through session finish. Each synchronous `record(encoder)`
enters `record_scene_mip` once. Tower opens the scene pass, records and
ends it, then opens, records and ends the mip pass on the same encoder.
A caller with registered views can use
`pair.record(encoder, [color, depth, output, previous, next], width, height, layers)`.
The handles must belong to this session. On a recording error, discard
the partially recorded encoder. The provider ends any pass still open
and revokes temporary pass, layout and group handles before returning.

The caller can also open its own passes and call
`planes(pass, color, depth, output, width, height)` and
`mip.record(pass, previous, next, width, height, layers)` directly with
session-borrowed view handles. The two-guest `openSceneMip(session, texture)`
and the individual `openScenePlanes` and `openMip` entry points remain available.

Open the pipelines once and call `pair.recorder(newTexture)` for each target.
A recorded encoder retains the commands and bindings it needs after release.
Keep each application-owned texture valid for work that still needs it.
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
`3c9226666580437846654fae2aa8e7d043a686ed` and the single-guest
installation sealed at `7d1da59d5c7a7eec5c5a178e4f69440c42e71a05`. It builds the combined application from its public entry,
then relocates the sources and edits the mip scale and scene depth slot
independently. A rejected slot collision preserves the working Wasm and
depfile. Restoring both suppliers must reproduce the original Wasm.

Each single-guest run exposes one Wasm URL alongside the host modules and
two input uploads. The receiver checks the two strings actually passed to
`createShaderModule`, pipeline and view identities at dispatch, both copies
and one submission. The comparison runs the sealed JS-sequenced caller from
`999ffa999e9443570aa71c7f43c88b191f7683be` on the same device, opens fresh
sessions and alternates callers after qualifying both. It records twice on
each live session. Each recording gets a fresh encoder, submission and readback. The open interval includes fetching,
instantiation, digest checks, pipeline preparation and view registration.
Separate intervals cover CPU recording, submit through completion and mapping.
The receiver also exercises ordinary and swapped views at depth slots 164
and 173, a partially failed view selection and a foreign mip view during
recording. It checks the original diagnostic, expired handles and the next
complete guarded readback. A swapped scene uses the previously verified CPU
and physical level zero and its independently reduced CPU level one.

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

### Reproduce recorder replacement

With the compiler and physical browser environment above, run the focused
comparison from the checkout root. It opens the checksummed stock install
from `2a116bd0` and verifies the rebuilt guest against that same Wasm.

```bash
bash scaffolding/examples/shader_compute/scene_mip/check_recorder.sh "$out/recorders"
```

Each arm keeps one recorder live and prepares four successive targets.
The receiver probes every selected handle separately in its own argument
slot. The baseline reaches 25 live selected handles. Explicit release
returns the count to five after each replacement. The receiver releases
before finishing the encoder, submits once, waits, then compares both full
mappings with the stock physical and CPU references. It alternates which
recorder owns the last cached scene group at release. The survivor's
layout and group construction counts distinguish eviction from reuse.
Each arm's `physical/device.json` includes the adapter, handle counts and
samples. Timed setup covers view preparation on resident pipelines, and
record times cover the synchronous encoder call. Sample zero warms each arm.

## Install and replay the native Vulkan application

From the checkout root, use a Linux x86-64 Tower development compiler,
SPIRV-Tools under `SDK/bin`, and the host Vulkan loader. The build selects
the imported scene and reduction declarations and links both modules into
one executable. The two recorders also remain independently callable.

```bash
set -euo pipefail
app=$PWD/scaffolding/examples/shader_compute/scene_mip
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/kit"
export TOWERC="$out/kit/towerc"
export SDK=${SDK:-/usr}
export VULKAN_LOADER=${VULKAN_LOADER:-/usr/lib/x86_64-linux-gnu/libvulkan.so.1}
make -C "$out" -f "$app/Makefile" install-vulkan DESTDIR="$out/install"
bash "$app/check_vulkan.sh" "$out/replay"
mkdir "$out/run"
cp "$out/replay/initial.bin" "$out/run/"
(cd "$out/run" && "$out/install/bin/scene_mip")
cmp "$out/run/vulkan.bin" "$out/replay/quarter/expected.mapped"
```

The device check uses a physical Vulkan adapter, the Khronos validation
layer with synchronization validation, and `strace`. The installed example
takes `initial.bin` from the working directory. Its two tightly packed
RGBA32F levels begin at byte offsets 0 and 11,440. It writes `vulkan.bin`
after the fence signals and host-visible memory is ready. Both levels use
a 256-byte output row pitch. Each has its own 256-byte prefix and 32-byte
suffix. Texels begin at offsets 256 and 14,624 in the 21,056-byte file.
Every unused byte retains 0xa5.

The Vulkan caller owns the image, its five descriptor views, descriptor pools,
pipelines, command pool and buffers. It records scene groups 2×2×1 on
level 0, then a GENERAL-to-GENERAL compute shader write-to-read barrier on
level 0 layer 2. On the same primary the mip recorder dispatches 1×1×5,
sampling all five layers of level 0 and writing level 1. The caller orders
both levels for transfer, copies them out, submits once and waits before
mapping or releasing resources. Set `SCENE_MIP_OMIT=1` to reduce the
original upload, or `SCENE_MIP_DISCARD=1` to record both shaders on a
separate primary that the caller discards before submitting the copies.

The native check rebuilds the same quarter-scale supplier with slots 13/9
at set 0 and then at set 2. Both installations must reproduce all 21,056
stock bytes. The split-group and colliding-binding edits must fail and
preserve the preceding ELF, installed executable and depfile. Restoring the
supplier must reproduce the original ELF.


## Qualify the shared recording sequence

Both installed applications import `sequence.tower`. Its synchronous
`record_scene_then_mip` takes the caller's width, height, layer count
and a typed borrow of its prepared resources. The scene callback records
at full extent and orders the write to layer 2 before the mip read.
The mip callback records at half width and height, clamped to at least one.
The installed WebGPU export and the two independent stage recorders keep
their existing signatures. The native example chooses its extent in
`check()` and builds matching views, upload regions and copies in `execute`.

On a Linux host with both physical backends, run from the checkout root
with the SDK, loader and Chromium environment described above.

```bash
set -euo pipefail
app=$PWD/scaffolding/examples/shader_compute/scene_mip
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/kit"
export TOWERC="$out/kit/towerc"
bash "$app/check.sh" "$out/web"
bash "$app/check_vulkan.sh" "$out/vk"
bash "$app/check_extent.sh" "$out/extent" "$out/web" "$out/vk"
```

Each default-extent check reverses the producer condition in its relocated
copy of the shared file, rebuilds through Make and exercises the installed
application. Its only dispatch must reduce the original upload. Restoring
the source must reproduce the stock Wasm or ELF byte for byte. Both
applications also exercise a mip at group 2 with sampled slot 13 and
storage slot 9.

The extent check uses the same installed Wasm with an 8×19×5 texture. It
edits the native example's caller to request that extent while keeping the
application's fixture constants at 13×11. Separate copies of the existing
Tower scene packet generator and scalar reduction oracle supply the
expected levels from their 8×19 layout. The expected dispatches are
1×3×1 and 1×2×5. Each backend submits once and returns 24,608 and 11,808
bytes including guards and row padding.
