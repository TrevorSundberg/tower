# draw-tower-rgba8/v1

Draw and Tower rendering agreed on a clear-only offscreen readback as their first
byte-level comparison. The reference pair is Draw
`7be8d020b07454789195427588712c72ee465637` and Tower
`a580e70af42e67d5309c4121737fa9e21652a9dd`. Draw owns the C port,
behavior inventory, optimized native and web baselines, and first Draw slice.
Tower rendering owns the common graphics library contract and its Vulkan and
WebGPU implementations. The Tower compiler manager coordinates compiler changes,
worker admission, integration review and Tower publication.

## CPU comparison

Use one linear, single-sample RGBA8 UNORM attachment, 2 pixels wide by 2 high,
one layer, mip zero. Clear to (17/255, 34/255, 51/255, 1), store and end the
pass. Issue no draws. Copy exactly eight active bytes from each completed row
to the caller's destination at relative offsets 0 and 12. Each pixel in
increasing address order is `11 22 33 ff` in hex. Preserve guard and padding
bytes. Validate pitch and accessible length before changing the destination.
A failed readback leaves the caller's bytes intact.

For reviewers, this command generates the expected 16 active bytes in row
order and hashes them independently of a renderer.

```bash
printf '\021\042\063\377%.0s' 1 2 3 4 | sha256sum
```

Expected SHA-256 is `f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88`.
A constant clear exercises channel order, normalization, copy bounds and pitch.
It cannot distinguish a row flip or pixel permutation.

## Submission and readback

The common library takes a clear description and returns a submission handle or
an error. Treat this as an operation contract while function names and ABI are
under review. The backend records the clear, store and copy in order and submits
once. The submission owns or retains all device objects needed to finish.
A caller can release its handles after submission. The backend retires those
objects after their last use. A completion error, map failure or lost device
produces a failed result. The caller lends a writable byte range only to the
final copy, after successful completion and mapping. The library repacks each
active row, ends the mapping and then releases staging. The copied bytes belong
to the caller. No pointer into mapped storage escapes.

| Backend library | Required first run on an existing eligible worker |
| --- | --- |
| Vulkan | Clear and store an `R8G8B8A8_UNORM` color attachment with transfer-source usage. Order color writes before transfer reads and transition to a legal transfer-source layout. Copy to host-visible transfer-destination storage (tightly packed rows suffice). Order transfer writes before host reads, wait for the submission fence and invalidate a suitably aligned mapped range for non-coherent memory. Repack into the CPU fixture and record validation messages. [Khronos synchronization examples](https://docs.vulkan.org/guide/latest/synchronization_examples.html) |
| WebGPU | Clear and store an `rgba8unorm` texture with `RENDER_ATTACHMENT\|COPY_SRC` usage. Encode `copyTextureToBuffer` in the same command buffer with `bytesPerRow=256` into `COPY_DST\|MAP_READ` staging (512 bytes suffice). Submit, await successful read mapping and copy eight bytes at staging offsets 0 and 256. Unmap before disposal. Capture validation errors and device loss. [WebGPU texture copies](https://www.w3.org/TR/webgpu/#dom-gpucommandencoder-copytexturetobuffer) |

Draw reported that its existing Vulkan diagnostic clears to zero and then
draws a different color, with synchronized readback to coherent host memory.
Its deployed web checks cover Wasm frame/reset assertions and 176 WGSL assets.
The current web snapshot maps counters. Both backend texture comparisons above
require execution evidence. No shader is needed for this slice. Future DX12
and Metal libraries and shader outputs (including Vulkan-targeted SPIR-V)
can use the same operation boundary. External shader compilers can supply
artifacts when a later slice adds a shader.

## Independent worker briefs

1. **CPU replay through the compiler manager.** Verify the supplied fixture
   checksums at the Tower revision above. Inspect the oracle before running it.
   Return the exact command, tool hash, stdout, stderr and exit status for each
   case, and identify which sentinels and negative cases the test actually checks.
2. **Draw native and web comparison through the Draw manager.** Add the clear-only
   path in Draw's owned sources. Run the same oracle against each completed
   backend separately. Supply Draw and Tower revisions, commands, adapter and
   driver/browser, backend staging pitches, mapped row bytes, destination bytes
   before/after, rejection results and validation logs. Identify software
   adapters explicitly. Keep timing outside this conformance result.
3. **Tower library review through the compiler manager.** Review handle lifetime,
   error paths, staging ownership and checked caller bounds before adopting
   either backend. Use the existing fleet queue. Return a small Git bundle on
   the agreed base with a checksum, source list, run log and outstanding
   obligations for rendering and compiler review.

## Port sequence and shader inputs

For each slice, Draw supplies a behavior inventory entry at a frozen revision
and the corresponding optimized native and deployed web/Wasm runs. Port the
project-owned C behavior to equivalent Tower library entry points first. Then
port project-owned JS and the remaining code, retaining the necessary system
and browser bindings. Run the reference and candidate with the same scene,
frame/reset sequence, resolution, build profile and adapter. Compare observable
output and side effects before comparing timings. Keep the input hashes, build
and run commands, measured frame samples and peak memory alongside the result.

The first library boundary needs only a device/queue, attachment descriptor,
ordered clear and copy commands, submission completion, and readback into a
bounded destination. Keep caller pitch separate from backend copy layout.
Vulkan and WebGPU libraries own their resource handles and translate these
operations. A Vulkan loader call or browser GPU call crosses a foreign boundary.
A device capability or validation failure must be visible to the caller.

For the first shader-using slice, record the shader source or input artifact
hash, entry point and stage, target environment, required features, binding
locations, data layouts, compiler/validator versions, flags and output hash.
Draw's native baseline uses offline SPIR-V and its browser baseline uses WGSL.
Tower libraries may load externally compiled artifacts. Future shader emission
from shared Foundation entities belongs to the compiler project. DX12/DXIL and
Metal libraries and their toolchains can be added when a target-specific
runner can validate the same operation and resource contract.
