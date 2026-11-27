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

## Draw C replay

The Draw manager reported exit 0 for the following command on candidate
`36f61b4b312e41846742985bab4884f99f2c62ed`, based on the Draw revision above.
`tests/rgba8-reference.c` has SHA-256
`bdeb65aad2a20c1144c49093eac4db29bbac15aa7f59388cf99659a2afa7e65c`.
The test used the manager's local TCC sysroot.

```sh
tcc -Wall -Werror -run tests/rgba8-reference.c
```

Reported first output line:

```text
draw-tower-rgba8/v1 CPU: 112233ff x4; pitch 12; guards and padding a5; short pitch/dst/src rejected.
```

Draw also reported a successful independent second-row marker check. This C
test supplies CPU staging data with pitch 256, accessible length 264. It lends
24 bytes at offset 4 in a 32-byte destination filled with `a5`, pitch 12.
Active bytes occupy absolute offsets 4–11 and 16–23. With pitch 7, destination
length 19 or source length 263, the whole guarded array stays intact.
This receipt covers the C repack and guard checks on the candidate. The native
and deployed web GPU paths still need the completed texture readback below.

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
The current Draw web snapshot maps counters. Tower Vulkan has a verified
20-byte-span hardware reference. WebGPU passed the 24-byte case on SwiftShader.
The 24-byte Vulkan hardware replay and WebGPU hardware run are pending.
No shader is needed for this slice. Future DX12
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
   either backend. Use the existing fleet queue. Identify the base and candidate
   commits in the rendering review PR. Include the test command, output, exit
   status and remaining backend checks. Pin dependencies by Git ref and commit.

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

## Hardware acceptance record

For each backend run, attach the revision, build profile, command, API/backend,
the device actually selected by that API, driver identity and evidence of the
adapter type. An enumeration listing alone cannot identify the device that
executed a command. In the same receipt, include completion/map status, expected
and observed active row bytes, padding and guards, and validation diagnostics.
Measure hardware performance only after that path passes correctness on the
selected adapter. Label CPU, llvmpipe and SwiftShader observations separately.

The project coordinator reported that Draw slot 9 selected llvmpipe by default
while NVML enumerated an RTX 3060, and slot 10 reproduced optimized Wasm but
failed its native raster pixel-zero check. Draw was asked for repeatable device
selection, diagnosis, rerun commands and output. Preserve the original failure.
Track the indexed raster color, shaderless RGBA8 clear and deployed Wasm hashes
as three independent results.

## Draw C and Tower differential

Draw acknowledged the reviewed contract at `bd2f19d3` and reported a passing
CPU differential at Draw `0fe96fec9284e1ae062742f0d1798fc5fa9ddb3b`, a
child of its C oracle. It used Tower `a580e70a`, Linux x64 bootstrap SHA-256
`7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896`.
With `TOWERC` set to that driver and `CC` set to its Clang 19 wrapper, Draw ran
`tools/verify-tower-rgba8.sh`. It compiled an optimized Tower object and a C17
harness with `-O2 -Wall -Wextra -Werror`. Exit status was 0. Both implementations
reported `112233ff112233ff112233ff112233ff` and the active-byte SHA-256 above.
Draw reported guard, padding, short pitch, short destination, short source and
second-row marker checks passing, together with all 16 first-bad-channel checks.
This tests completed CPU staging. Draw later reported separate Vulkan RTX 3060
and nonfallback WebGPU NVIDIA Blackwell adapter checks. The hardware acceptance
record still requires a Draw clear/readback on each selected device.

Draw's wasm32 CPU comparison at `b6adaac1d2e369631f9d78e07d5a34a1c3ff7a10`
also produced the active-byte digest. Slot 9 receipt
`c30f2603-2c87-409b-9370-77aeda0e932b` identifies RTX 3060 via the NVIDIA
ICD in vulkaninfo, Vulkan 1.4.329, driver 595.99.02 and MDI/count support.
The llvmpipe run used Vulkan 1.3.230. Slot 10 receipt
`602265f8-30ce-435a-a47d-970096e45c2f` reports the baseline raster failure
at pixel zero, native cause and observed bytes pending. Chromium reported a
nonfallback NVIDIA Blackwell adapter under the explicit configuration and
SwiftShader under its default launch.

## Next Draw caller

At Draw `7be8d020`, `gpu_check` in `draw.c` submits an indexed indirect
count draw from a 327684-byte allocation. The count word starts at 0. The
commands start at 4 with stride 20 and capacity 16384. Indices are uint16.
`mega.glsl` matches the five fields of `IndexedIndirectArguments`. Its base
vertex is signed. The particle path uses stride 32. The web scene supplies
offsets, count and maximum to experimental multi-draw, with a pre-recorded
indexed draw fallback. The Tower library checks counted-command and count-word
spans independently so either may refer to a shared allocation.

Draw's native path requires Vulkan 1.4, multiDrawIndirect, drawIndirectCount,
drawIndirectFirstInstance, shaderDrawParameters and a maxDrawIndirectCount
of at least 16384. The backend owns feature/usage checks and ordering from
shader command production to indirect consumption. The span checks implement
the layout subset. The buffer may remain device-resident throughout.
[Khronos counted draw](https://docs.vulkan.org/refpages/latest/refpages/source/vkCmdDrawIndexedIndirectCount.html)


## Tower Vulkan hardware reference

At worker commit `26c55f4773e5d17ece4cff88f37a9463914797dc`, Tower submitted
the shaderless clear and copy on a discrete RTX 3090. The same process reported
Vulkan 1.3.289, driver 565.57.01, a signaled fence, coherent staging and zero
synchronization validation warnings or errors. Both rows matched the oracle
and every other byte in the caller array stayed `a5`. The verified 32-byte
digest is `19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374`.
The backend exposed a synchronous operation. The successful run used a
20-byte destination span at offset 4. Slot 12 is testing the contract's
24-byte span and isolating the unfiltered LeakSanitizer finding. The compiler
manager's original fixture and GPU results from Draw remain separate evidence.
[Source and reproduction](https://github.com/TrevorSundberg/tower/blob/cf53212cf8b7299916e98971555e844058a30e61/scaffolding/library/graphics/vulkan/readback_v1.md)

## Tower WebGPU software reference

Worker commit `9560c6599553e0037d909ad9b50505d9e03c5694` ran the 24-byte
destination contract in Chromium 156.0.8078.108. WebGPU reported SwiftShader
Device (Subzero), CPU, Vulkan backend, driver 5.0.0 and fallback true. After
one completed submission, staging rows at 0 and 256 both matched. The mapping
covered 264 bytes, unmap completed and validation was clean. The full 32-byte
guarded result and the tight active digest matched the observed Vulkan bytes.
The CPU marker and the three no-write rejection cases passed. Chromium's
separate hardware request returned no adapter. [WebGPU source and verification record](https://github.com/TrevorSundberg/tower/tree/eef7b6ce2d1473cd997a39dacb639bb990b6ccdf/scaffolding/library/graphics)
