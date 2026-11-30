# Win64 counted readback image qualification on slot 11

At SDK 39f5205b327790b68c5e9ff3fc1a51fd4a43b438 all four optimized applications matched their reviewed PE identities, ran on the Quadro RTX 6000 through Wine and returned the 112-byte oracle. Each created one image, bound its actual allocation at offset zero, used its view in both passes, waited successfully for the submitted fence and retired the view, image and memory exactly once on the creating device. All 20 production construction rejections and all 16 production queue-recovery cases matched their expected outcomes.

Assignment df34ce20-c928-4149-9468-f24b7f61deb3. This packet is the rendering worker's review handoff and journal record. Shared checkout HEAD was 62323bbe30d9674495563e7396a5f8bc22745151, on main one local commit ahead. The tracked checkout was clean before and after. Builds, debugger scripts and the Tower evidence checker lived in private temporary directories. Source publication remains with the rendering manager.

## Inputs and releases

The SDK includes implementation f3e9007eec9b9b5ddd9c5f1fb155ce578ceb64cf. Documentation at 25662b74d2d5a601bf14ed274cd726de768b2247 changes three Markdown files. For the Linux-reviewed identities this worker used the public Git journal entry derived from receipt 8d187362-5f93-49c2-b912-7b88e4838f2f, archive 72ee46f8a83541aafc435d7049df8503fd9cf5a0baf5f3351aa924a94167ef89. The Win64 builds independently reproduced those identities here. Linux device verification belongs to slot 12.

| Win64 entry | SDK imports | Executable in bin/ | SHA-256 |
| --- | ---: | --- | --- |
| Ordinary Tower | 5 | counted.exe | af391eb8ea467047dd07ed505845c25a077ff426dbe8d711de344afbe035c93c |
| MinGW CRT | 5 | caller.exe | f3e46b7fc427fda71731fe2501a1ba6b3a4250f715fd22a3b815cc24010b56f0 |
| Ordinary Tower | 2 | before-ordinary.exe | 1de9ef78bf9803bf70e97e7ae62167f1b36b5e264dbd67974dded8b998198252 |
| MinGW CRT | 2 | before-crt.exe | 4e000ef6831f4ee0c8529f5028dae0f062a7083aa3f72323dd9f56c77c59881c |

The two controls in bin/ use this same release. Their naming follows the existing build harness. The four predecessor PEs in baseline/bin/ come from the accepted fence release at e108476fef02ef33f356b451a61aa3088680517f, receipt 2fe9f493-e2db-4bdd-bf85-7abd21fee679. Its archive SHA-256 was 0ee9a64db018d60c514a65653b3ae88e680741338865c7fa6c80f78f75043b41. All 1,805 manifest entries verified before reuse. The original reference streams for known and unknown retirement are in baseline/reference/. The device traces for the predecessor's five image refusals were newly collected on this host.

The source export SHA-256 is e2ef39b37898d078669499569ef25077968e27dca10ccca4bdfead6aa52cd29f. The control import substitution is in control.diff. Both builds used the packaged Linux-x64 compiler, one compiler job, the distributed Windows GNU runtime, LLVM 19.1.7, frozen MinGW inputs, glslang 12.0.0 and SPIRV-Tools 2023.1. The ordinary executable used lld-link and the CRT link used GNU-flavor ld.lld. All four depfiles include readback_image.tower. The two source exports produced identical release DLLs, import libraries and shaders.

All four called the shader and indexed-count functions in the adjacent tower_graphics.dll, SHA-256 8fc64f24fd5491d129494dc6645be46680b87067e2288ac45f3614f242096ed7. Debugger stops on begin, end-for-submit and queue-submit landed in that DLL for five imports and in the PE for both two-import controls. products/ holds PE imports, exports, disassembly, CRT link maps and executable dependency records. The actual mappings, provider program counters and matching primary/fence are in logs/maps.out and logs/*-command-provider.out. Wine loaded its builtin Vulkan loader and the NVIDIA ICD, with the native SDK DLL beside the PE.

## Hardware and byte comparison

One Wine 8.0 application ran at a time on the assigned NVIDIA Quadro RTX 6000, PCI 0000:89:00.0, 10de:1e78, UUID 26f60f6cead65faf0253a959b2e93a2d. The guest selected physical device 0, graphics family 0, queue 0, NVIDIA 615.71.10 and Vulkan 1.4.351. Host ICD selection and insertion of VK_LAYER_KHRONOS_validation are in original stderr, with synchronization validation requested. Healthy runs reported fence=signaled, coherent staging flags 6, zero warning/error callbacks and exit 0.

The oracle consists of counts 0 and 1 and two little-endian 20-byte indexed records (3,1,0,0,0). For each count the caller copies two rows into a 32-byte destination at offset 4, pitch 12. Four RGBA8 pixels were 112233ff in the first capture and 4080bfff in the second. Both row gaps and the outer guards retained a5. Every healthy launch used the complete 112-byte comparison, including all timed samples. The expected and observed SHA-256 is a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6. scripts/expected.sh constructs the expected bytes independently. The two row-control files matched the authorized Git blobs at 3dd5f11f, child of a580e70a. The CPU test rejected pitch 7, destination span 19 and source length 263 while preserving all guards. See provenance.txt and logs/row-control.log.

## Optimized image ownership

Acquisition was inlined into the optimized callers. Their disassemblies show the zeroed 56-byte caller slot at rbp+0x890 and the publication stores after successful view creation. The named release helper still appears in the CRT maps. The guest probes used PE disassembly and exported loader RVAs from the actual process. The native probes obtained driver function addresses from the NVIDIA vkGetDeviceProcAddr dispatch table. GACQ/GREL and NACQ/NREL are independent acquisition and release streams. The verifier binds handles and devices within each domain and process.

One image creation per healthy run requested 2D RGBA8_UNORM, 2×2×1, one mip, layer and sample, usage 17. The GPU reported 512 allocation bytes, 1024-byte alignment and memory type mask 3. The allocation request used the returned size and a compatible type. For each bind, both device/handle pairs and offset zero matched the acquired objects. Both the successful driver bind and its guest return were checked. View creation used that image, format 37 and the color range (aspect, base mip, level count, base layer, layer count) = (1,0,1,0,1).

Both counted passes used that same view, image and primary command buffer. The four image barriers used the same range in guest and native driver structures, with layout changes 0→2, 2→6, 6→2, 2→6. The two transfers used 2×2×1 regions, the same staging buffer and offsets 24 and 64. Each primary and its fence reached submit. A real successful wait preceded mapping. The verifier matched one destruction per acquired live handle in each domain and the native free of the actual primary by its pool. One illustrative complete trace is logs/counted-image-0-0.out. The guest bound image 0x110000000011 to memory 0x9d2ac2f0 on device 0xfa07c0. In the same run NVIDIA bound image 0x9d2abb30 to memory 0x9d2ac390 on device 0x9ce73290.

| Constructor rejection | First application diagnostic | Partial live image resources retired |
| --- | --- | --- |
| Image creation, poisoned output | vkCreateImage, −1 | None |
| Real requirements returned, type mask set to zero | No compatible Vulkan memory type | Image |
| Allocation, poisoned output | vkAllocateMemory, −2 | Image |
| Bind | vkBindImageMemory, −3 | Image then allocation |
| View creation, poisoned output | vkCreateImageView, −5 | Image then allocation |

Every rejection exited 1. The three driver-output trials wrote 0xfee1deadbad0cafe into the real caller's private output slot before returning the signed failure. Four hardware watchpoints covered the caller's device/image/memory/view fields from image creation to staging-buffer unwind. All 56 bytes were zero at both stops. The guest thunk stream and the registered NVIDIA entry points showed no command-pool acquisition, recording, fence, submission, wait or mapping on rejection. Every refusal also retired the staging, index and indirect buffers and their three actual allocations, both pipelines, descriptor pool, pipeline layout and descriptor set layout exactly once on their respective devices.

Fresh predecessor trials had identical signed diagnostics, child statuses, live guest operations and native dispatch streams. In create/type/allocate failures only, the predecessor additionally called guest vkFreeMemory with a null memory handle. That call produced no NVIDIA free. The 12 extra guest null calls are identified by their arguments in original logs. check/image_retirement.tower requires a nonzero acquired allocation for each real release. Negative controls exercise a null substituted for a live allocation, a missing predecessor no-op, changed device, swapped retirement order, cross-domain handles and early release after failed drain. All six invalid inputs exited 3.

## Completion and recovery

| Guest injection | Physical observation | Child status and ownership |
| --- | --- | --- |
| Submit −2 | No submit, wait, drain or map | 1, all live handles retired |
| Wait −1 | Real submit, same submitting queue drained successfully, no map | 1, all live handles retired |
| Wait −1 then drain −2 | Real submit with retirement unknown | 3, reached abort with ownership intact |
| Submit −4 then drain −2 | No physical submit or successful drain | 3, reached abort with ownership intact |

The two unknown cases checked the published image owner at CRT abort in each PE. The extended inspection also matched the live primary, pool, fence, queue, three buffers and allocations, both pipelines and their descriptor owners to the same frame's acquired values. Both native and guest release streams were empty. These aborts terminate before the fixture's final validation callback count. For mode 0 through 4 the guest queue sequences, signed results and statuses matched the accepted predecessor records. The four failed/recovery mode sequences also matched its native driver observations over the same monitored operations.

The suffixes in logs/ are image-M-0 for the release, image-M-1 for the predecessor. Modes 10–14 exercise the five constructor failures in table order. Modes 0–4 exercise healthy, wait/drain success, submit rejection, wait/drain failure and submit/drain failure. inspect-M-0 provides a second run of modes 0, 3 and 4 with native subresource and frame inspections. Each .argv, .out, .err and .exit is original. Decoded bytes, ordered call records and both handle domains are in verified/. verified-results.txt lists 72 checked runs, and comparisons.txt records the separate matched-control and predecessor comparisons.

## Measurements and instrumentation

The two-socket Xeon E5-2699 v4 host had 88 logical CPUs and a cgroup CPU quota of 10.56 CPUs. Wall times include Wine startup, host validation, both passes, fence completion, guarded comparison and teardown. After one warmup per arm, seven pairs alternated the launch order. Each pair used the same device, shader files and oracle. There were 64 predecessor/current and 32 independent same-release launches including warmups. Each timed launch generated the correct bytes. Intervals overlap for every comparison.

| Entry | Imports | Fence predecessor median s | Image owner median s |
| --- | ---: | ---: | ---: |
| Ordinary | 5 | 0.38 | 0.37 |
| CRT | 5 | 0.41 | 0.36 |
| Ordinary | 2 | 0.39 | 0.36 |
| CRT | 2 | 0.40 | 0.38 |

In the separate same-release comparison, ordinary medians were 0.37 s at two imports and 0.37 s at five. CRT medians were 0.42 s at two and 0.37 s at five. timings.txt and matched-timings.txt retain every wall, user CPU, system CPU and peak child RSS sample. Their summary files include ranges, median combined CPU and maximum RSS in KiB. These samples resolve whole-process costs. Isolated GPU and constructor times were outside the measurement.

The six-case Win64 recording executable exited 0 with traces C, CRI, CRAI, CRABIF, CRABVIF and CRABVDIF. The corresponding native Linux recorder used LLVM ASan instrumentation in both acquire and release, enabled leak detection and exited 0 with empty sanitizer stderr. Its link map and instrumented IR are in asan/. Linux TSan instrumented both helpers, linked successfully, and failed at startup on its personality(ADDR_NO_RANDOMIZE) request. The first run and three unchanged repeats exited 139 before tests. The prepared Clang runtime distribution supplies Linux libraries. Instrumentation of the released Win64 executables, native Windows/WDDM, physical device loss or OOM, noncoherent staging and GPU-race instrumentation remain open.

Two initial debugger probes failed. The first used GDB's reserved gs register name for the staging handle. The second left watchpoints active after the constructor had unwound and observed unrelated stack reuse. The final script uses a distinct convenience variable and disarms the owner watches at the first staging release. initial/ contains the exact probes and results. The first comparison filter expected GDB's '(nil)' spelling in Wine's raw thunk text. Wine prints '0x0' for its null memory argument. The corrected filter compares all other guest calls while the Tower checker verifies the exact null call in its original release position.

## Reproduction

Verify the packet's external archive digest and then its complete internal SHA256SUMS. From the authorized Tower clone the original source export can be regenerated with the following command.

```bash
git archive 39f5205b327790b68c5e9ff3fc1a51fd4a43b438 bootstrap/linux-x64 scaffolding | gzip -n > sdk.tar.gz
```

On the prepared slot, from the unpacked packet, run the following commands. Use fresh output directories for each run. Replay sets up a private Wine prefix and Xvfb display, and stops its own servers after the suite. The bootstrap, inputs and compiler flags are captured in logs/export.build.log and logs/base.build.log. Exact device and debugger invocations are in logs/*.argv.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
export PREPARED_SDK=/tmp/finish-cce07bd9/sdk
export EXTRA_TOOLS=/tmp/win64-4c63ff5e/tools
bash scripts/replay.sh "$(mktemp -d)/image" full
```

For a fresh rebuild, all four healthy guarded checks, provider probes and the Linux ASan recorder, use smoke as the last argument. An independent smoke replay ran on slot 11 with fresh output directories and a new prefix. Its original logs, import and link records are under replay/. The full original verification ran the same scripts individually. To reproduce the TSan limitation separately after either build, export D to the replay output directory and run bash "$D/e/scripts/tsan.sh". The script returns its recorder's status. Command-line tools, mapped binaries, shader inputs and the host runtime inventory are identified by toolchain.sha256, loaded.sha256, versions.txt, fixtures/, products.sha256 and host.txt.
