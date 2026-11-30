# Tower release validation for 7f421589

The reconstructed source matches the requested commit and tree. Two clean Linux x64 builds produced the same compiler. Native scalar checks, shader export and refusal checks, and hardware Vulkan and WebGPU output checks passed. On NVIDIA/X11, two border toggles repeatedly moved the restored client origin. That position check failed. The result covers this host and compositor.

## Source and replay

| Item | Measured value |
| --- | --- |
| Canonical binary-delta base | 56aef33715973a0c058d4f8e71d382bd9721640b |
| Detached HEAD | 7f421589145ff205ae80707d810edf8859607b73 |
| Git tree | 34d499fc41243c0fe1004f0168bd1ec513e5c977 |
| Archived immediate parent | f07968304d33166ab47ae7dba538ffbc4decdd5b |
| Compressed delta | 547680 bytes, SHA-256 d28cb2ab76803d1377799fbb3b330c0aa62112e959ac52ba9500c58ca2021dc5 |
| Reusable source packet | 573440 bytes, SHA-256 1f6b2a657f6f09a0a714d5dab38ce3371ee54b4a53bb6976595a3ed88aca7e0e |

The numbered receipts cover contiguous offsets from zero. All 100 decoded lengths and SHA-256 digests matched, including the 3180-byte final fragment. The short probe was excluded. XZ Utils 5.4.1 passed the integrity check. An initial standalone recheck encountered a missing xz executable on the default PATH. The completed recheck used the SDK binary and repeated every fragment comparison.

In a disposable clone sourced from the local canonical mirror, git read-tree loaded the base. Piped xz decompression and git apply --cached --binary --whitespace=nowarn completed with pipefail. git write-tree returned the requested tree. The original 276 commit bytes reproduced the requested commit ID and matched git cat-file. The immediate parent was absent. The clone retained the base shallow boundary and added the candidate on a separate line. The detached checkout stayed clean through the last recheck. Extract tower-7f421589-source.tar and run its reconstruct.sh with a new clone path to replay. See log/reconstruction.log and log/final-source.log.

## Build and reproducibility

The normal entry point was playground/scripts/build-native.sh with driver tests enabled, Release, one Ninja build lane and one compiler job. The environment wrapper cleared the private bootstrap override before selecting the checked-in Linux x64 compiler. Its manifest verified and its executable SHA-256 was 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896. The Debian 12 PRoot SDK used Clang/LLVM 19.1.7, CMake 3.25.1 and Ninja. The SDK package hashes and source URLs accompany the command traces. The host had two Xeon E5-2699 v4 CPUs and 88 logical CPUs. The frozen driver's SHA-256 is a55094281eee64288fbca10b2b10c85ac0205a9122f069e7f99f1c7a308c95b7.

| Clean build | Wall s | Peak RSS KiB |
| --- | ---: | ---: |
| Public scalar baseline 56aef337 | 123.86 | 790624 |
| Candidate, normal entry | 127.46 | 789248 |
| Candidate, independent cache | 134.09 | 785316 |

The normal build used 109.25 s user and 17.39 s system CPU. It took 3.60 s longer than the clean public scalar baseline and used 1376 KiB less peak RSS. The independent candidate builds each performed 51 actions, then reported no work. All 59 installed resource paths agreed. Fifty files matched byte for byte. The only differences in nine runtime LLVM files were the first ModuleID comment containing the build path. Both compiler executables matched byte for byte. The earlier scalar compiler SHA-256 is 6ee543ed02138fc17f25a316868b8f34b3f87c0d63f030247a70083e798dc4ad. The public base and the available archived rendering driver are the comparison inputs. Historical attribution to the missing immediate parent remains open.

## Driver and GPU checks

- All seven registered native float CTests passed. Both guest fixtures passed with default, strict and hardware lowering at one and four frontend jobs. Default and strict emitted identical objects and optimized LLVM. Hardware output was distinct from strict, and job width preserved the bytes within each mode. The hardware width-conversion object had zero undefined symbols. A standalone strict guest and hardware guest each printed zero and exited successfully.
- Six unsupported hardware-float scalar request combinations gave the expected diagnostics and retained prefilled output and depfiles. Coverage includes the AArch64, Wasm, Windows, interpreted, Foundation and guest discovery paths. The two shader target profiles and three stages also refused hardware float at both widths. All 12 stage refusal calls exited 1 and preserved the previous files.
- The same release compiler exported Vulkan 1.1 and WebGPU SPIR-V for compute, vertex and fragment at one and four jobs. Each passed spirv-val --target-env vulkan1.1 and matched independently archived reference bytes. Depfiles were stable across job counts. The candidate's Tower driver checks exercised malformed signatures, unsupported control flow, missing return, division restrictions, imports and aliases involving source, output and depfile paths. Exact arguments and diagnostics are in log/stage-checks.log and log/shaders.log.
- NVIDIA Quadro RTX 6000, PCI 10de:1e78, UUID 26f60f6cead65faf0253a959b2e93a2d, driver 615.71.10 executed the native GPU checks. The guarded Vulkan readback returned two exact 112233ff112233ff rows, and preserved padding and guards. The active bytes hashed to f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88. The fence signaled on queue family 0, queue 0. The compute dispatch returned all eight expected words. The validation layer reported zero warnings or errors during these operations.
- Chromium 156.0.8078.108 selected the discrete NVIDIA adapter through Vulkan. All three WebGPU SPIR-V and freshly translated WGSL stages matched the frozen example assets. The initial Naga WASI path failed. Running in the directory containing the emitted modules succeeded. Nine compute workgroups reproduced the reference, including guards in the 304-byte buffer. Both colors agreed with the Tower oracle at 720×450, 511×293 and 1440×844 fullscreen. Escape restored the windowed canvas. The browser also exercised invalid binding, policy refusal and queue/resource retirement.
- The candidate compiler rebuilt the native window executable (13924fb4f1c15884e3e93289c06029ba6df2429501902013a62a606129aa689b). Two PRoot host-link attempts failed on unresolved indirect GBM/DRM imports from SDL. The final host link allowed shared-library references to resolve at runtime. The full host ldd -r resolution and actual presentation results are retained. The basic X11 resize test rendered 300 frames and restored the original 720×450 pixels.

## Frame restoration

| NVIDIA/X11 step | Client origin | Client size |
| --- | --- | --- |
| Before pressing B | (121, 110) | 511×293 |
| Frame removed | (120, 90) | 511×293 |
| Frame restored | (120, 90) | 511×293 |
| Fullscreen | (0, 0) | 1440×900 |
| After fullscreen | (120, 90) | 511×293 |

Every capture in the final X11 run matched the CPU oracle. Openbox restored the frame extents, and fullscreen restored the post-toggle position. The before/after border position assertion returned 1 after all 2400 frames presented. Slowing the keystrokes and waiting one second per state reproduced the same shift of one pixel left and twenty pixels up. The first full run showed the same discrepancy. A shorter confirmation also captured the mismatch before its frame limit expired. This differs from the historical X11 result in scaffolding/examples/tower_vulkan_window.md. Window-manager placement policy and the SDL/window transition are both relevant. This run does not establish when the behavior began. The manager received the initial finding before sealing evidence. The first 2400-frame harness set the wrong mode on its temporary Xauthority file. A fresh display with mode 0600 reproduced the same position failure after 2400 frames. See log/x11-final.log and log/candidate-x11-final.positions for the assertion and per-state positions.

On Sway 1.10.1 headless at 1× with Mesa llvmpipe, the occupied frame remained at (542,328), 515×320. Removing the decoration changed the client from 511×293 to 515×320, which the swapchain adopted. Restoring the decoration returned the original client position, size and pixels. A fullscreen round trip to 1600×1000 also restored the original geometry. All six captures matched the CPU oracle, and 900 frames presented. The successful run kept the virtual keyboard present and the game focused. Earlier transient keyboard runs and a failed fractional-scale capture comparison remain in the packet. At 1.5× the initial capture used logical dimensions against a 1080×675 drawable. This is a limitation of that comparison. The physical NVIDIA device had no eligible graphics/present queue pair on the headless Wayland surface. Physical Wayland presentation and fractional-scale qualification remain open on this setup.

## Instrumentation and measurements

The stock address and thread configurations built distinct instrumented compilers. Their build times and process peaks were 339.96 s and 822408 KiB for ASan/LSan, and 185.21 s and 825104 KiB for TSan. The linker maps identify the production allocator and native worker transport. Disassembly in outputs/ identifies instrumented accesses in the driver, float lowering and shader emitter. In each configuration, eight scalar object compilations, two native guest builds and six shader exports completed with clean diagnostics and matched release outputs. Guest executables themselves ran without instrumentation. TSan also had 143 pre-main address-layout/personality startup failures across those three groups (75, 39, 29). Each failed attempt's status and stderr are retained. Source-level UBSan and sanitized GPU presentation were outside the exercised instrumentation.

Each row reports median wall and CPU time across three measured driver invocations after one warmup, plus the highest peak RSS in those measured invocations. Output bytes were compared for every sample. The scalar reference is 56aef337. The archived shader reference is 7852defc1f425e8879a0d4549e9eda081fe7be2c. Both use the same host and CPU affinity 4–7. Other jobs were active. Variation across these small samples limits conclusions about speed or scaling. The raw TSV files retain per-sample wall, user, system, peak RSS and context switches. These runs did not measure allocator call counts, retained bytes or lock contention.

| Fixture or stage, mode and jobs | Reference wall s | Candidate wall s | Reference CPU s | Candidate CPU s | Reference peak KiB | Candidate peak KiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| f32_lowering 1 strict | 0.36 | 0.41 | 0.35 | 0.40 | 90336 | 88528 |
| f32_lowering 1 hardware | 0.36 | 0.39 | 0.36 | 0.38 | 89972 | 88564 |
| f32_lowering 4 strict | 0.46 | 0.47 | 0.48 | 0.50 | 93760 | 94276 |
| f32_lowering 4 hardware | 0.44 | 0.46 | 0.46 | 0.49 | 94536 | 93604 |
| float_width_conversion 1 strict | 0.37 | 0.40 | 0.36 | 0.39 | 87212 | 87944 |
| float_width_conversion 1 hardware | 0.36 | 0.37 | 0.36 | 0.36 | 87888 | 89236 |
| float_width_conversion 4 strict | 0.43 | 0.42 | 0.45 | 0.45 | 92700 | 92624 |
| float_width_conversion 4 hardware | 0.41 | 0.44 | 0.42 | 0.46 | 92976 | 93836 |
| compute vulkan1.1 1 | 0.36 | 0.37 | 0.36 | 0.36 | 71976 | 71856 |
| compute vulkan1.1 4 | 0.44 | 0.51 | 0.46 | 0.53 | 76360 | 76688 |
| compute webgpu-spirv 1 | 0.40 | 0.35 | 0.40 | 0.34 | 71928 | 71584 |
| compute webgpu-spirv 4 | 0.47 | 0.45 | 0.49 | 0.48 | 77288 | 77224 |
| vertex vulkan1.1 1 | 0.38 | 0.39 | 0.38 | 0.38 | 71768 | 71832 |
| vertex vulkan1.1 4 | 0.42 | 0.51 | 0.44 | 0.54 | 76044 | 76196 |
| vertex webgpu-spirv 1 | 0.37 | 0.40 | 0.36 | 0.39 | 71952 | 71828 |
| vertex webgpu-spirv 4 | 0.45 | 0.47 | 0.47 | 0.50 | 76656 | 76900 |
| fragment vulkan1.1 1 | 0.36 | 0.39 | 0.36 | 0.38 | 72204 | 72256 |
| fragment vulkan1.1 4 | 0.43 | 0.44 | 0.45 | 0.46 | 75640 | 76176 |
| fragment webgpu-spirv 1 | 0.37 | 0.39 | 0.37 | 0.39 | 71676 | 71908 |
| fragment webgpu-spirv 4 | 0.43 | 0.48 | 0.45 | 0.51 | 77100 | 75856 |


The evidence includes the exact checked source packet, the rebuilt release compiler and resources, raw traces, driver outputs, pixel captures, instrumentation evidence, replay commands, external tool identities and the earlier baseline evidence. All repository operations for qualification used disposable local checkouts. The packet is validation evidence for this Linux host.
