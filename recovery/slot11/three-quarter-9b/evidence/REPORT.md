# Checked three-quarter fragment on the native Linux desktop

Assignment 9bfec507-f402-42d6-b093-e37ec095d9ea, host 11. Acceptance passed.
One mapped X11 client showed the original vertices, the ordinary C key edit
and the edited state after a 3× resize. The independent Tower integer oracle
checked 22,528 RGB pixels. Both 64×32 client crops equal the retained native
offscreen frames after removing alpha.

## Source and replay

The two local main commits in review.bundle apply over public
a04d5abbdce7e503b70bb962361ad7a5082db5c5. The implementation is
2ade4a834c7007e0133b49da2c68f0005e4a0d49. The journal follow-up is
825de0e48f8ac0eff3c7ac2557db712e67a52beb. The initial shared checkout had
19 local commits. Its pull conflicted in older compiler work. Aborting
restored its original main and a separate main checkout held this assignment.
The manager owns publication. No deployment or push was performed.

On Linux x86-64 with jq, X11 and Netpbm tools available, run `bash replay`
in the extracted packet. It checks the member hashes, decoded Vulkan calls,
stage bytes and all three root crops. It runs the included Tower oracle
and compares the 64×32 captures with the sealed pair. Recreate the JSON
and extracted modules using GFXReconstruct 1.0.5 (Vulkan 1.4.328):

```sh
gfxrecon-convert --include-binaries --format jsonl --output qualified.jsonl qualified.gfxr
gfxrecon-extract --dir qualified-shaders qualified.gfxr
jq -esf frame-check.jq qualified.jsonl
```

The source fixture is scaffolding/examples/shader_vertex_color/literal_factors.tower.
Run the following at the candidate Tower root using the extracted bb8ff1d4
driver. The sample builder needs its LLVM 19, SPIRV-Tools, SDL3 and Linux
Vulkan host dependencies. scripts/env, env328 and the build logs record the
worker's SDK paths. Set TOWERC to the released driver and create fresh output
directories. The observer expects an unobscured 1× X11 desktop with a WM.

```sh
"$TOWERC" scaffolding/examples/shader_vertex_color/literal_factors.tower --target vulkan1.1 --jobs 1 --shader-stage fragment --entry three_quarters -o factor.spv
spirv-val --target-env vulkan1.1 factor.spv
cmp factor.spv "$PACKET/prior/merged-draw/three_quarter_fragment.spv"
scaffolding/examples/vulkan_generated_draw/build build/three-quarter --three-quarter
GFXRECON_CAPTURE_FILE="$PWD/qualified.gfxr" GFXRECON_CAPTURE_FILE_TIMESTAMP=false VK_INSTANCE_LAYERS=VK_LAYER_LUNARG_gfxreconstruct scaffolding/examples/shader_vertex_color/check_window build/three-quarter build/display-quarter --three-quarter
```

## Receipt and observations

The verified manifest lists one 9,426,462-byte input archive, SHA-256
00e530b3fb60f9cc252a754c80ab046f9f884e842d572c54284cd2d00c382f32,
with no separately named mandatory members. input.log lists the selected
merged-draw references. The 3,052,420-byte compiler download verified against
1448e04120b9b3e6918282878556b77f4a6cd9d8d541a1085c56b36079c3fe07 and
all 74 internal hashes passed. Jobs 1 and 4 emitted the same 384-byte
fragment as the sealed module. Its SHA-256 is
79d06d1dc93a4795f6d5832af1a864aad3f8874228284072a07027416b8c452c.

The private 800×600 TigerVNC/Openbox desktop used X11 display :178. All
three qualified geometry reports name client 0x40000e. SDL selected x11
and created an Xlib surface on discrete Quadro RTX 6000 (10de:1e78,
UUID 26f60f6c-ead6-5faf-0253-a959b2e93a2d, NVIDIA 615.71.10). Family
0 queue 0 submitted and presented. Both swapchains used three
B8G8R8A8_UNORM images and FIFO. The decoded graphics pipeline bound
shader modules 21 and 22. Both extracted modules match the checked bytes.
Position upload 9 contained (4,−3), (12,−9), (4,2) as signed i16 pairs.
The f32 data uploaded to buffer 11 changed from (0,.5,.25) to (0,.75,.25).
The trace contains exactly three buffer updates. Resizing changed the
swapchain, viewport and scissor while keeping pipeline 23 and both
vertex buffers. All 84 recorded draws used those bindings.

frames.json and frame-check.jq join each of 57 old-extent and 27 new-extent
presentations to its acquired image, draw, submit and successful fence
wait. The device drained twice. The production, matched GFXReconstruct
and API-dump captures had identical pixels. The 1.4.328 captures enabled
synchronization validation with zero validation warnings or errors.

| Extent and state | Exact clear | Nearest / adjacent red | Four exact probe reds |
| --- | ---: | ---: | --- |
| 64×32 original | 1,888 | 156 / 4 | 22, 45, 26, 44 |
| 64×32 edited | 1,888 | 156 / 4 | 29, 61, 28, 51 |
| 192×96 edited | 16,992 | 1,383 / 57 | 29, 61, 28, 51 |

At every covered center green and blue were zero and red was within 5/8
of a code of 3/4 times the perspective rational. The original and edited
crops exactly matched the sealed RGBA pair
6cf49fee01ee80ff63e35234236a6f75d7bc89b259be177febf0453e8994e3f1
after dropping alpha. The same-size valid half-scale module caused
“Unrecognized control shader digest” and exit 1. Castle, generated draw,
flat and unscaled perspective controls passed. A fresh reconciled build
reproduced the executable, selected shader pair, runtime object, pixel
checker and three displayed images.

## Measurements and limits

timings.txt records the matched 90-frame measurements after pixel checks.
Raw wall, user CPU, system CPU, RSS KiB and voluntary/involuntary context
switch counts are in timing/*.time. Sample 0 warmed each configuration.
Three subsequent samples used CPU 4 alone or CPUs 4–7 on the two-socket
Xeon E5-2699 v4. The host launcher has one Tower thread. Driver scheduling
and FIFO affect whole-process times. No physical scanout, GPU timestamp,
per-allocation throughput or presentation latency was measured.

AddressSanitizer reached the changed vertex recorder and reproduced
the three images with leak detection off. With leak detection on, both
baseline and candidate reported 11,168 bytes in six allocations. The
caller PCs in the live process maps belong to NVIDIA GLCore. TSan stopped
before window creation when the sandbox denied ADDR_NO_RANDOMIZE. The
Tower instrumentation utility has no UBSan mode. The initial older
1.3.239 validation/recording stack warned about a latest-ready extension.
Its check failed and those logs are retained separately in captures/.
The first vulkaninfo inventory request failed an XCreateWindow visual
check. The SDL/Xlib application and captured device/queue operations
establish the session and adapter directly. A display-independent inventory
also returned the same hardware UUID.
