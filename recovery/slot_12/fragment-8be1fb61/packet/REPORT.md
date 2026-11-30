# Host 12 checked Tower fragment draw

**Acceptance passed.** On the reserved RTX 3090 X11 desktop, two edits to one
ordinary exported Tower function produced different visible bands. Each
entire client drawable and the corresponding visible desktop rectangle
equalled its independently compiled native Tower result, byte for byte.
Both processes presented 280 frames, survived a live resize from 720×450
to 511×293 and exited 0. Khronos synchronization validation reported no
warning or error on these captures.

| Case | Pixel at x=0 | RGB at 720×450, SHA-256 | RGB at 511×293, SHA-256 |
| --- | --- | --- | --- |
| primary | 34, 34, 187 | a0ce04c99d9aee7c568b552648c864f8dd4ad106484a12f34bc1f1af0e68715c | 9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a |
| edited | 143, 170, 17 | 5e3ee4c55817fcf98ced4c81f4033f12f5d2983b14234d908f49108925e658c3 | 7c0672fc9bb92b29670771dce02faa1bb9c75a53e1dc461611c5d9a3202adc97 |

**Device and call evidence.** The observed adapter was NVIDIA GeForce RTX
3090, NVIDIA 565.57.01, API 1.3.289, UUID cd3d9791fe794e0b3ec29fc16b74d31c.
Validation 1.3.239 and GFXReconstruct 0.9.18 were both in the measured
processes. Both traces on family 0 created a 1092-byte vertex module (8)
and a 532-byte fragment module (9). The extracted sh9 digests are
a0ab209b07aea7bf3569695e5d017a6814f26bbba7c16d191749c1d4bf12b0ad
and 2c46ce8e0eda72ee3874064a7fb1daeda66f3ec63d37008003e261723ddcf114.
Each exactly matches the corresponding independently assembled, validated
and disassembled module. Module 9 supplied the fragment stage of pipeline
19, then 28 after resize. Both bound for vkCmdDraw(3,1,0,0) on command
buffer 7. Both runs submitted and presented 280 times. Two successful
device-idle waits covered swapchain retirement and final teardown. Review
e/{primary,edited}.gfxr, their JSONL decodes and extracted modules,
e/trace-check.log, e/*.live, e/*.exit and e/*pixels.sha256. Direct client
XWD, decoded PNG, cropped desktop PNG and native CPU RGB are all included.

**Package.** Extract tower-fragment-linux-x64.tar.gz and run ./open_fragment.
Run ./open to compare the original desktop default. RUN.md describes editing
color.tower and invoking ./rebuild_fragment with installed SPIRV-Tools.
The package supplies both binaries, grammar resources, original counted
vertex and compiled default fragment. A separate fresh extraction containing
spaces passed its manifest and rebuilt, validated and ran both expressions.
An invalid edit returned 1 and preserved the previous compiled module.
The runnable archive SHA-256 is
c3b61b7356a9682d7521a969b9ca3529ec4c613462bb1fd0135a4c9cb79b0212.

**Review scope.** Apply source.bundle on the retained cbc9894280897400c18101f3e01d0c699c9455b8
Linux desktop revision, then fast-forward private main to its tip. Input
42ae6970 supplied the checksummed compute pilot a1476cd1. Its exact public
d779b775 prerequisite was recovered with a full depth-one tree after the
desktop's filtered history lacked two blob delta bases. The original shared
checkout had an unrelated tracked edit and its opening pull exited 128.
Private main completed the required pulls. All source changes are local.

| Commit | Review |
| --- | --- |
| d5afb717c4c47e661d85e96eabe31c25976883df | Five unchanged checked-emitter and control files from the prerequisite. Omit duplicate imports if the pilot is already integrated. |
| 3b1d8ddc616a3ad703f1ee4d60220d3ffa58585a | Shared checked-expression result and standalone fragment selector. No production compiler CLI change. |
| 0e78d2f24a89570c47c64b40a985e8b07440ac5a | Window, shared raster setup, CPU oracle, edit/rebuild launchers and evidence journal. |

The manager should reconcile counted_pipeline.tower with the compute pilot's
compute-pipeline factoring. The new shared raster path starts after the
compute pipeline is created. Its original counted_shader caller signature
and the retained counted-draw controls are preserved. Slot 11's compiler
driver and Draw's island have no implementation changes in this packet.

**Replay.** Check the outer file manifest with sha256sum -c MANIFEST.sha256.
In a private checkout at cbc98942 use git fetch /path/to/source.bundle main
and git merge --ff-only FETCH_HEAD. Extract the inner runnable archive.
With LLVM 19 opt/llc, GNU x86_64-linux-gnu-ld and SPIRV-Tools in PATH, run

```sh
bash e/replay-build.sh /path/to/checkout /path/to/new-build /path/to/tower-fragment /path/to/debian-x64-sysroot
```

The SDK needs the Linux x64 libc startup object, loader, libatomic and Vulkan
DSO. The checkout's sealed compiler is used with no private override. The
script's three independent one-worker compiles per batch were tested in a
fresh replay. The rebuilt window and fragment matched exactly. The standalone
frontend at a different source path matched after stripping. The rebuilt
window then completed 24 frames on the same hardware. See e/replay-results.log.
The exact original host-12 paths, layer settings, package versions, commands
and process outputs are under env and e/. The code and desktop journal cover
the package's use on Linux. This job qualified X11 on a virtual desktop.

**Controls and limits.** Six entry/operation cases rejected at widths one
and four with status 1 and empty shader output. Three prior compute shaders
matched the retained assembly and binary at each worker width. The 2×2
guarded fixture's files matched their authorized Git identities. Its CPU
checks and GPU readback passed, as did counted-core13 with zero validation
warning/error callbacks. The default castle capture matched 9f88ff3c.
The full journal records the corrected CPU narrowing, XWD decoding and
redundant validation-enablement trials. The compiler's four-worker ASan
and TSan outputs matched. The address-only window check completed. LSan
returned 1 with 9023 bytes in 12 allocations, and the mapping replay locates
the immediate callers in NVIDIA glcore, the validation layer and libstdc++.
The window TSan run returned 66 on a fatal signal after 15 denied startup
attempts. UBSan and physical scanout remain unverified. Production driver
and SDL code were uninstrumented.

On this host the 120-frame median wall was 1.49 s for the original castle,
1.47 s for the candidate castle, 1.49 s for primary and 1.47 s for edited.
These are paced end-to-end timings after pixel checks. The journal and
e/{perf,frames}.tsv report CPU, wall, peak RSS, scheduling and concurrency
with frozen inputs, warm-up and three measured runs. No cross-device timing
or GPU shader latency claim is made.
