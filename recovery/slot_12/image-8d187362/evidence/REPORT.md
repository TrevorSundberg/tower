# Vulkan raw readback image owner

Slot 12, job `8d187362-5f93-49c2-b912-7b88e4838f2f`. The single local commit in HEAD is based on rendering SDK `e108476fef02ef33f356b451a61aa3088680517f`. PARENT, HEAD and TREE contain the complete Git identities. The bundle and source.patch contain the same six-file change. Rendering owns review and publication. No compiler, runtime, export table, public SDK header, SDK clear client or Draw source was modified.

Raw clear now acquires the image before staging. Common counted capture acquires it after the indirect and index buffers, pipelines and staging. Both use the same private Tower helper and the original `vk_readback_allocate` selection policy. A local variable receives each fallible driver output. Only the complete owner reaches the caller. It holds the original device, image, memory, view and range. The caller retains responsibility for retirement. SDK clear still binds its six public lifecycle operations through the release DSO. SDK counted executes the shared capture.

## Construction and retirement

The Tower recorder checked the complete image and view descriptors, mask-selected allocation type 2, a size above 4 GiB, zero offset, output visibility during clobber, owner identity, order and idempotent release. Its six event strings are in results/readback_image_checks.log. The Linux x64 debugger injected the same failures at Vulkan loader entry points in the actual executables. The create, allocation and view refusals overwrote the output with 0xdecafbad before returning the signed error. A missing type replaced the real requirements mask with zero. The remaining driver calls used the real device.

| Refusal | Raw clear and both counted entries | SDK clear | Image resources released |
| --- | --- | --- | --- |
| Create | vkCreateImage, −1 | create image, −1 | None |
| Memory type | No compatible Vulkan memory type | No compatible image memory | Image |
| Allocate | vkAllocateMemory, −2 | allocate and bind image, −2 | Image |
| Bind | vkBindImageMemory, −3 | allocate and bind image, −3 | Image, allocation |
| View | vkCreateImageView, −5 | create view, −5 | Image, allocation |

Each refusal exited 1 with the original first diagnostic. No command pool, recording, submit, map or counted comparison followed. The clear destination retained all 32 guard bytes. The counted predecessor made one null vkFreeMemory call in each of the first three failures. That Vulkan no-op owned zero bytes. Every live allocation, including memory already acquired at bind failure, was released on both revisions. Each counted process released the matched staging pair, raster and compute pipelines, descriptor pool (and its set), pipeline layout, set layout, index pair and indirect pair in sequence.

For example, in results/after.counted_app.image.5 the driver bound image `0x110000000011` to allocation `0x120000000012` at zero on device `0x5aa1f8815080`. View creation clobbered the output and returned −5. The trace matched image destruction and one free of that allocation on that device, then all previously acquired counted resources.

Each of four applications ran nine image-trace modes per revision. Healthy cycles matched image/range at both barriers, the real view at rendering, the image at each copy, the primary at submit, and the fence at successful wait before mapping and releasing. In results/after.counted_app.image.0 the second copy used the same image as the first. Command `0x61c56546f8a0` completed on queue `0x61c565266580` with fence `0x150000000015`. The owner destroyed view `0x130000000013` before the image and allocation on the creating device. An unsubmitted batch unwound directly. A failed wait recovered on the submitting queue only. If recovery refused, all image resources remained live at SIGABRT. An additional 32 process traces reused the frozen fence-refusal and recovery controls. In 12 trials per revision a second queue stayed pending while queue 0 recovered, then signaled on host release.

## Device, oracle and timings

All four parent applications reproduced the fence packet's Linux executables. All eight healthy processes selected adapter 0, NVIDIA GeForce RTX 3090 (discrete), Vulkan 1.3.289, driver 565.57.01, device UUID cd3d9791fe794e0b3ec29fc16b74d31c, family 0, queue 0. Every stdout and guard record matched the frozen packet, including fence completion and zero validation warnings/errors. The CPU copy and oracle sources matched Tower `3dd5f11fabb4b08cce2a12f2ef8109a277b35380`, child of `a580e70af42e67d5309c4121737fa9e21652a9dd`. The existing Draw reference is `36f61b4b312e41846742985bab4884f99f2c62ed`. Draw was not rebuilt. The independent Tower layout oracle generated both records from the pitch, two colors, count words and command fields.

| Checked output | SHA-256 |
| --- | --- |
| Pitched, guarded clear destination, 32 bytes | 19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374 |
| Two signed-command prefixes and guarded destinations, 112 bytes | a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6 |
| Reused fence packet 4e22a008-d279-4701-894a-d9cd5b4ae820 | f52cb327ab3259acc90d52e085a49bc2db27eb4cd7ea5ed0ef16a412ef6ffe71 |

Measurements followed output verification. Slot 12 ran one application at a time on an AMD EPYC 7282, 16 cores/32 logical CPUs, 15.36-CPU quota. One warmup preceded seven alternating pairs. Separate probe binaries timestamped image construction at the caller with CLOCK_MONOTONIC, including real driver calls. Production binaries supplied elapsed time, user/system CPU and peak RSS. Every timed stdout matched the hardware control.

| Application | Parent acquisition µs, median [min, max] | Candidate acquisition µs, median [min, max] | Median wall s, parent → candidate | Maximum RSS KiB, parent → candidate |
| --- | --- | --- | --- | --- |
| Raw clear | 794.99 [766.56, 997.48] | 788.49 [764.41, 830.46] | 0.30 → 0.30 | 91888 → 91864 |
| SDK clear | 786.79 [758.28, 819.27] | 793.62 [773.95, 833.06] | 0.30 → 0.30 | 91764 → 91796 |
| Raw counted | 668.69 [661.41, 693.68] | 674.79 [650.44, 678.98] | 0.31 → 0.31 | 94928 → 94912 |
| SDK counted | 672.51 [647.96, 681.47] | 671.97 [656.46, 688.38] | 0.31 → 0.31 | 94888 → 94804 |

The hardware reported a 512-byte allocation for the target. Clear allocated 152/152/0 total/peak/final live Tower bytes in two calls. Counted allocated 3376/1752/0 in five. Counts matched across revisions. Construction dispatches no workers. One-worker compile samples reproduced each revision's raw clear object and SDK counted executable. Individual wall/CPU/RSS and interval samples are in profile/. Each ordinary Tower and MinGW CRT Win64 counted executable retained two SDK imports in its control and five in its SDK fixture. The 16-export Linux DSO, release DLL and import library matched the frozen packet. Slot 11 owns Win64 execution.

## Reproduction

From the extracted return, use a Tower reader with the assigned SDK and original CPU fixture objects, the verified fence archive and a fresh work directory. commands/env.sh identifies the slot's Linux x64 bootstrap, LLVM 19, Vulkan loader, validation layer, NVIDIA ICD, debugger and shader tools. The Win64 setup verifies four Debian tool packages before extraction. The shell and GDB files orchestrate the builds, trace the x64 loader ABI and inject errors. The implementation, recorder, timing probes, recovery controls and layout oracle use Tower.

```bash
bash commands/verify.sh
bash commands/replay.sh "$TOWER_READER" "$NEW_WORK_DIRECTORY"
export WORK="$NEW_WORK_DIRECTORY"
cd "$WORK/evidence/commands"
bash oracle.sh
bash win-setup.sh
for tag in before after; do
    bash windows.sh "$tag"
    bash win-control.sh "$tag"
done
bash roots.sh
bash frozen.sh "$FENCE_ARCHIVE" "$TOWER_READER" "$WORK/frozen-check"
for tag in before after; do
    bash image-faults.sh "$tag"
    MODES='4 5 6 9' bash faults.sh "$tag"
    bash two.sh "$tag"
    bash alloc.sh "$tag"
    bash interval.sh "$tag"
done
bash profile.sh
bash compile-profile.sh
```

Run sanitizer checks individually to preserve their failure results and exit codes.

```bash
bash sanitizers.sh
bash thread-start.sh
bash tsan-control.sh
```

The fresh replay rebuilds and compares all eight Linux binaries, their device outputs, the graphics DSO and the focused recorder, and executes the prior buffer, primary, fence, completion and mapping controls. EXECUTABLES.sha256 identifies the parent and candidate binaries. The build/ directory records input hashes, depfiles, exports, import tables and dynamic bindings. results/ includes the individual process transcripts. san/ includes LLVM instrumentation extracts, linker maps and run logs.

## Sanitizers, limits and checkout

LLVM 19 instrumented the optimized Tower IR. The extracts show instrumentation in the code containing image acquisition or in the independent SDK clear path. The link maps identify the runtime allocator and Vulkan loader. The recorder passed ASan with leak checking. All four real applications passed address checking at their ordinary entry points and matched their uninstrumented stdout. Full-process raw-clear leak checking on equally instrumented binaries found 3,511 bytes in eight allocations on each revision, with Khronos validation-layer frames. Both checks exited 1.

TSan initially failed at the denied personality call before main (139). After ordinary restarts the recorder reached main and passed all six cases. On separate debugger trials, both raw clear revisions reached main, then faulted in libclang_rt.tsan with a calloc interceptor frame called from libnvidia-eglcore.so.565.57.01 on thread 2. See san/before.raw.debug.17 and san/raw.debug.6. The hardware TSan check is incomplete. The aggregate sanitizer commands returned nonzero. Tower has no UBSan frontend. Refusals and recovery used injection. Physical device loss, real exhaustion and noncoherent hardware remain unverified.

The initial pull refused the shared checkout's existing edit to readback_v1.md. A local shallow fetch encountered a missing promisor blob. A bounded read-only fetch supplied the pinned rendering ref in an isolated checkout. The focused recorder's first compile required an explicit enum representation. The raw failure validation counter uses its own label, which the final observer checks. A debugger launch through a shell failed during TSan startup. The final debugger probes started the inferior directly and retained both startup and post-main outcomes.

During final validation the SDK advanced twice with concurrent Win64 documentation. An unbounded history fetch was interrupted and reaped. The bounded pull/rebase completed. Git reported missing older history at its shallow boundary. build/rebase-files records the complete tree difference from the pinned candidate. It comprises the journal and two rendering Markdown files. The rebased return is the single commit in rebased-readback-image.bundle on the current rendering SDK. Its commit, parent and tree are in build/rebase-commit-parent-tree. The pinned bundle remains the source of the paired measurements and injections. Rendering owns external publication.

The pinned commit is `6cc78dc438dafd33b0358cbdef540ba9a09bc523`. The rebased commit is `f3e9007eec9b9b5ddd9c5f1fb155ce578ceb64cf` on `d1d6af54279737bb53da1dc9e107b2104750fa80`. A depth-three fetch recovered the shallow-boundary object. The ancestry check confirmed the pinned SDK is an ancestor of the rebased parent. The source comparison and journal-addition comparison passed. A new checkout from the rebased bundle reproduced all four Linux executables, their guard records and stdout, the recorder, four Win64 executables and the SDK libraries byte for byte. It also ran the fence, pool, buffer, completion and mapping controls. The independent pinned and rebased replay transcripts are in logs/replay and logs/rebased-validation. After the Win64 setup above, the following repeats the rebased check.

```bash
bash rebase-check.sh "$TOWER_READER" "$FRESH_REBASED_DIRECTORY" "$WORK/wtools" "$WORK/vulkan-1.lib"
```
