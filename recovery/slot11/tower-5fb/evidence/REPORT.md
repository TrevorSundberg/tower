### Checked binary32 factors for the smooth fragment

Host 11, assignment `5fb59952-ac83-472a-94d1-d2d5baff0b27`. The acceptance
check compares the checked literal word and multiply in both shader profiles
at jobs 1 and 4, then compares a native three-quarter draw before and after
the vertex edit against the exact scaled perspective ratio. The fetched base
was `a01a7d2a81202b13fe0640ad47485f66f40ba751`, a descendant of
`264246fc`. Replaying earlier local commits conflicted at `bebb7951`.
Aborting restored that checkout. Implementation used a separate main checkout.

All 193 indexed files in the retained WebGPU packet verified (outer SHA-256
`7530bae9d0348e1b961193b1ceea7c5092f2ba820a82b8fd8a974b844a9e8057`).
Its half-scale SPIR-V, WGSL, queue readback, and desktop and canvas comparisons
belong to worker `274cf953`. The shader driver already receives the typed
right operand from checked Foundation. The old guard required `0x3f000000`
and emitted decimal 0.5. SPIRV-Tools accepts an immediate word after `!` in
assembly. This lets the synchronous emitter transfer the f32 payload directly
without recovering a decimal literal or evaluating guest arithmetic. The
left operand must resolve to the sole varying load. Ownership and worker
admission are unchanged.

The implementation rebased to `bb8ff1d45efaa8ac37dc4dd78da8fc69dddaf80a`
on `fdc9fd52`. Concurrent changes since `a01a7d2a` affected documentation
and browser workers/tests. Native build and shader inputs were identical.
The earlier 2×2 v1 oracle and row-copy files from `3dd5f11f`, child of
`a580e70a`, matched SHA-256 `eafff14f025e76b67a99b7f8e79a72fb89691d10034f496390b5e2fe4e456b66`
and `18284e64a400afa23f2c8427d3cbdb5223a2a2d073e96960e6ee9d85d2ba763b`.
The retained unequal-w position and scalar streams matched the committed
WebGPU sample inputs.

**Build and CLI.** A clean Linux x64 LLVM 19.1.7 SDK build ran
`bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1` with an
empty cache, one Ninja job and no bootstrap override. Pinned towerc SHA-256
was `45cf8ad49f7f419825f096068183ea3b49ed9b865b6a8373621264d739926f3e`.
The clean driver SHA-256 was
`19878dc2e406d6f1e963df400f7163c77280d3a6acc421116c3667391f0f0dbb`.
An earlier checkout-location build produced a different executable. The
entities object embeds absolute module paths in internal symbols, and
runtime IR contains absolute build paths. Both compilers reproduced the
same shader bytes and images. Setup failures included missing host Scrt1.o,
intermittent parallel proot build command failures, and a fixture-specific
LLVM_CONFIG pointing at a directory without clang++. The clean build used
the SDK root and its own llvm-config. Final Git reconciliation used the
authorized upstream directly after the local partial clone could not serve
an intermediate blob.

For each profile (`vulkan1.1`, `webgpu-spirv`) and job count (1, 4),
`towerc SOURCE --target PROFILE --jobs N --shader-stage fragment --entry ENTRY -o OUT`
produced the following modules. SPIRV-Tools 2023.1 validated them for
Vulkan 1.1. Naga 0.1.0 translated each WebGPU-profile output at jobs 1 to
WGSL and back to validated SPIR-V. Output and depfile hashes survived all
44 inadmissible requests covering operand shape, stage, signature and
numeric policy. The clean and rebased runs are indexed in the evidence.

| Source and entry | Bytes | SPIR-V SHA-256 |
| --- | ---: | --- |
| smooth_fragment, pixel | 348 | `42b2c8e137924f509b020c2133fcd9133a2542c00d205c6ad6179aee269f4094` |
| scaled_fragment, attenuate | 384 | `18f4417fad3cdbed996c24446a2ccfaa09f8b6bc1744e937b2a72a5653f8d286` |
| literal_factors, quarter | 384 | `94d9646d31f52b1c86936afd4f80cb4dfac07e6f9f447327ff5a34cbe5657b0c` |
| literal_factors, three_quarters | 384 | `79d06d1dc93a4795f6d5832af1a864aad3f8874228284072a07027416b8c452c` |

Each new factor differed from the retained 0.5 module only in its one
literal word. A full-module comparison also passed for +0, a rounded 0.1,
a negative normal constant, and the minimum and maximum positive normals.
The emitter diagnoses subnormal, negative-zero, infinity and NaN constants.
Neither profile requests denorm or signed-zero/Inf/NaN preservation.
Normal operands can yield exceptional or subnormal products. The pixel
qualification covers the documented finite color range and device behavior.

**Native pixel check.** Run `scaffolding/examples/shader_vertex_color/check build/factor-check --factors`
with TOWERC set to the clean driver. Discrete Quadro RTX 6000,
10de:1e78, UUID 26f60f6c-ead6-5faf-0253-a959b2e93a2d, proprietary driver
615.71.10, graphics queue 0:0. Five fences signaled before coherent
mapping. The validation layer counted zero warnings/errors. The original
four image pairs matched the base driver. The half-scale pair matched
retained Chromium WebGPU SHA-256
`5cc5f2b694f5f273e04d72ba9403a4c0b6ae0c6dcb6a2505c2e3c151dd6c723c`.
The three-quarter pair was
`6cf49fee01ee80ff63e35234236a6f75d7bc89b259be177febf0453e8994e3f1`.

The independent Tower replay used integer edge functions and applied 3/4
to the rational perspective result before UNORM rounding. Each frame
had 1,888 exact clear pixels and 160 covered pixels with exact GBA. In each
frame, 156 reds were nearest and four were one code low. Maximum absolute
errors were 114240/209920 and 51040/97280 codes, below 5/8. At (13,6),
(17,7), (10,11), (13,13), original red codes were 22, 45, 26, 44 and edited
codes were 29, 61, 28, 51. Substituting the half-scale or pass-through pair,
or changing a clear byte, failed replay. Independently touching the explicit
framebuffer object, runtime object or private loader caused one relink
and a clean second Make query. Runtime changes left the framebuffer object clean.

**Same-host measurements.** Two-socket Xeon E5-2699 v4, Linux 6.8, warm files,
one warm-up and three fresh processes. Jobs 1 used CPU 0, jobs 4 CPUs 0–3.
Driver comparisons used identical source paths and checked outputs. The
larger compilation emitted optimized LLVM for the original framebuffer
source. Each table cell gives median wall seconds / median user+system
seconds / maximum RSS KiB.

| Work | Base jobs 1 | Updated jobs 1 | Base jobs 4 | Updated jobs 4 |
| --- | ---: | ---: | ---: | ---: |
| Pass-through fragment | .45/.45/71796 | .40/.39/72212 | .45/.47/76392 | .52/.55/76332 |
| Half-scale fragment | .37/.36/71124 | .35/.35/71832 | .47/.49/77620 | .49/.52/76120 |
| Three-quarter fragment | — | .34/.34/71992 | — | .53/.56/76468 |
| Framebuffer host IR | 1.32/1.31/142072 | 1.28/1.28/142120 | 1.35/1.51/145596 | 1.39/1.56/146900 |

Four jobs showed no speedup on these files. Updated half-scale compilation
had median 5 voluntary process context switches at jobs 1 and 460 at jobs
4. Per-worker idle time, per-allocation counts and GPU timestamps were
unmeasured. The emitter uses existing per-emission buffers. Four concurrent
jobs-4 compilations all reproduced the three-quarter module. Four-pair
device setup/draw/teardown initially took .38/.35/117520 base and
.49/.38/117500 updated. A nine-pair alternating follow-up gave median
wall .35 and .33 seconds. All captures matched. The updated five-pair
three-sample median was .34 wall / .34 CPU, peak 117528 KiB.

**Instrumentation.** Address and thread CMake builds instrumented
compute_expression. Both executable maps show runtime-allocate.o and
tower_work_host.o in libtower-compiler-memory.a. Instrumented CLI runs
reproduced both new factors on both profiles at jobs 1 and 4. Several TSan
starts failed because the host denied the personality change for ASLR.
The non-PIE TSan build completed all eight cases after 19 pre-main failures.
CPU replay passed ASan/LSan and TSan. The Vulkan address-only five-pair
check passed. Unfiltered device LSan exited 1 with 19,475 bytes in 45
allocations for five pairs and 15,580 in 36 for four. Both figures match
the prior per-pair validation-layer finding. Device TSan aborted at
0x1048 (exit 66). Device race/leak coverage remains open, and Tower lacks
source-level UBSan. The new factors have offline WebGPU validation only.
The existing half-scale hardware WebGPU receipt remains the browser evidence.
