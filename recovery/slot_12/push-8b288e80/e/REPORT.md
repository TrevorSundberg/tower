# One fragment module, two draw-time colors

Assignment 8b288e80-f0a9-470c-b233-fd93384e1d57 passed the image and
command-buffer acceptance check on rendering slot 12. The packaged window
presented 300 frames in one process, including both requested colors on
each side of a live resize. Every sampled desktop and client RGB triplet
matched the separately linked native Tower pixel function and an independent
checker of the three region colors. The full captures also matched the
corresponding retained static-shader captures from assignment 146ab8dc.

| Region | Orange / green RGB8 | Count at 720×450 | Count at 511×293 |
| --- | --- | ---: | ---: |
| x < y | 20,100,180 in both | 101025 | 42778 |
| x > y | 225,84,40 / 24,170,90 | 222525 | 106652 |
| x == y | 255,255,224 in both | 450 | 293 |

The packaged shader is the checked Tower function
`pixel(x: u32, y: u32, color: u32): u32` in linux/color_regions_push.tower.
The positional third argument opts into one fragment-visible PushConstant
Block containing one unsigned 32-bit member with Offset 0. There are no
descriptor sets. Color packing is 0x00BBGGRR for the supplied examples,
with opaque output alpha. With `--push-colors FIRST SECOND` the launcher
selects the push module. The window declares the four-byte range and pushes
the caller's current word on every draw. Without the option it uses the
earlier module, an empty pipeline layout and the original draw interface.

## What reached the selected GPU

The X11 process used discrete NVIDIA GeForce RTX 3090, device UUID
cd3d9791fe794e0b3ec29fc16b74d31c, NVIDIA 565.57.01, Vulkan 1.3.289,
graphics/present family 0. The FIFO swapchain was B8G8R8A8_UNORM.
The packaged capture recorded module IDs 8 (vertex) and 9 (fragment),
layout 10, primary command buffer 7 and graphics queue 5. The two pipeline
creations reference the same stage handles and entry main. Each draw was
preceded by a graphics bind and a push on 7 with layout 10, stage mask 16,
offset zero and size four. GFXReconstruct stores the actual pointed-to
bytes in the binary call record. package-gpu/draws.txt joins each payload
to its bind and frame. The two words have little-endian bytes e1 54 28 00
and 18 aa 5a 00.

| Packaged run frames | Size | Pipeline | Actual pushed u32 |
| --- | --- | ---: | ---: |
| 1–90 | 720×450 | 19 | 2643169 |
| 91–113 | 720×450 | 19 | 5941784 |
| 114–180 | 511×293 | 28 | 5941784 |
| 181–270 | 511×293 | 28 | 2643169 |
| 271–300 | 511×293 | 28 | 5941784 |

The completed run recorded 300 draws, 300 submissions and 300 successful
presents, two successful device-idle calls, 3039 VK_SUCCESS results and zero
Khronos synchronization validation warnings/errors. The earlier completed
run used pipeline 19 for 110 frames. The first capture attempt straddled a
color change between two surface reads. It was stopped and reaped. Both
completed runs paused the process for paired surface reads. Each preserves
its own ordered GPU trace and screenshots.

| Bound stage | Bytes | SHA-256 |
| --- | ---: | --- |
| Vertex | 856 | 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 |
| Fragment | 876 | 419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70 |

Driver builds at jobs 1 and 4 reproduced the device-bound stage bytes.
spirv-val accepted the actual Vulkan 1.1 module. In its disassembly %15
is the PushConstant variable, %27 addresses member zero, %28 loads its
u32 and the inner Phi selects it on the x > y path. Eight legacy controls
matched their retained bytes at both widths, including compute, vertex and
one-/two-coordinate fragments. The default launcher presented three frames.
The old compute control matched all eight GPU output words and signaled
the fence with zero validation warnings. Its first run explicitly added a
layer already requested by the control, producing two loader warnings.
The successful run used its own layer request.

At each width the CLI test checked eight invalid signatures, four invalid
bodies and a missing return against the previous published module and depfile.
Separate commands rejected an exported aggregate, compute-stage misuse
and attempts to overwrite the source with a module or depfile. The source
hashes and previous outputs survived. Three damaged copies of the SPIR-V
also failed independent validation for misalignment, missing Offset and
missing Block. An early negative fixture put an inadmissible foreign
aggregate in the common signature module and triggered frontend rejection
too early. It now runs separately. The first controls comparison selected
a retained single-selection file named original. The corrected reference
is the nested device-bound original module. Failed diagnostics are retained.

## Reproduction and measurements

Compiler implementation 1ca69bf43e3fdc2688320f2bf6ce7f61657b95f2 descends
from reconstructed fe36feb7f0eb0f36a1d597779a3add3a68449322. Two independent
51-action builds with the checked-in Linux bootstrap and no private override
produced identical compiler and resource trees. The window rebuilt
byte-identically using both the original kit compiler and the candidate.
The delivered package recipe reproduced the full distribution in a fresh
directory. The window patch applies to the verified f50ae27c kit. Its two
Tower source files also compared byte-identically against cf554cf2 before
application and against the packaged sources after applying the
scaffolding-path patch. The synthetic closure commit is def6518e462c488cab153a6b40f12af9cef3c024.
RUN.md lists build, launch, resize and offline verification instructions.

| Executable | SHA-256 |
| --- | --- |
| Linux x64 towerc | 9de6c3853aba129927d9cb594e610bf7562d624f2f40fbc6994ba6273e3da2f3 |
| Linux x64 window | e3c3059ef2c9a514f0b2a5e986d69b51404cede3ab7058d33ae23a86e6671b07 |

The AMD EPYC 7282 host had 16 cores, 32 hardware threads and a 15.36-CPU
quota. Timing used CPU affinity 4–7, fresh release processes, one warmup,
three samples and a shared OS page cache. Small is the previous nested
fragment. Larger adds compiler.units.entities. The checked output on both
compilers was the retained 748-byte fragment. No build jobs ran in the
timed candidate comparisons. Raw TSVs include user/system CPU time, peak
KiB and voluntary/involuntary switches. These are end-to-end CLI timings.

| Input / jobs | Median wall before / after, s | Median user before / after, s | Max RSS before / after, KiB |
| --- | --- | --- | --- |
| Small / 1 | .29 / .30 | .22 / .23 | 71416 / 71472 |
| Small / 4 | .34 / .34 | .28 / .29 | 77008 / 77232 |
| Larger / 1 | 1.62 / 1.61 | 1.32 / 1.30 | 259232 / 259320 |
| Larger / 4 | 1.52 / 1.52 | 1.61 / 1.61 | 264696 / 264404 |

Serial libc heap peaks were 20329718 / 20329694 bytes on small and
209922832 / 209922808 on larger. The new pushed input took .30 / .33 s
median wall at jobs 1 / 4. Before window timing, both executables' full
720×450 output matched the same native reference. Alternating 60-frame
fixed-input runs without capture/validation gave median wall .92 / .90 s,
user .02 / .03, system .37 / .36 and max RSS 67372 / 67328 KiB.
These process timings include startup, WSI, explicit delays and retirement.
GPU-only execution time, hardware counters and physical scanout were unmeasured.

## Instrumentation and open checks

Compiler ASan/LSan and TSan each completed four positive/negative ordinary
CLI runs across jobs 1 and 4 with correct outputs and no finding. TSan
also had 30 personality startup failures recorded before successful retries.
The link maps select runtime-allocate.o and pthread worker transport.
The retained IR excerpts show instrumented accesses in word_shader and
fragment_module. The window instrumentation covers the actual specialized
draw path in the linked executable.

Window ASan address checking completed 115 frames including both colors.
With leak detection enabled the process exited 1 after 115 frames.
The retained maps for the repeated run place 5456 bytes at allocation
callers in NVIDIA GLCore, 3660 in Khronos validation and 31 in libstdc++.
LSan reported 9147 bytes across 17 allocations. The coordinate-only
baseline in the same instrumented executable reported 9023 bytes across
12 allocations. With validation disabled LSan reported 5456 bytes in
GLCore. An attempt to preload the validation library returned signed
VK_ERROR_LAYER_NOT_PRESENT (-6) during SDL initialization, before a draw.
Allocation-site attribution leaves the lifetime cause open.

Window TSan exited 66 with a read fault at 0x1048 before a confirmed frame.
The coordinate-only control, the run without the validation layer, and
preloading TSan into the original factory window reproduced the fault.
Window race coverage remains open. No source-level UBSan configuration was
available in the supported driver builds. Other platforms, APIs, portable
release qualification, output alpha readback and presentation under device
loss remain untested. Capture and timing use hardware on the single
assigned slot. No remote repository or deployment was updated.

The historical draw-tower-rgba8/v1 control identifies Tower base a580e70a
and Draw C oracle 36f61b4b312e41846742985bab4884f99f2c62ed. The verified
Tower fixture sources are present at 3dd5f11f, absent at the public base.
The retained Quadro RTX 6000 run shows RGB 17/34/51 and alpha 255 at
2×2, CPU row pitch 12, intact guards, pitch 7 and span 19 rejections,
signaled fence and zero validation warnings. The active-byte digest was
f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88.
inputs/legacy contains the exact sources, Git-verified hashes, retained
transcript and contract from 9d4f7286. These earlier results have their
original device and source identity.
Compiler bundle tip a7d3db5df73ad5fc7784b69582c94fe00684d3f7 includes the final journal evidence.
