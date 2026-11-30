# Host 12 • blocking finish • b820dd37-38b4-4fae-8a65-01effba2cd0f

The callable entry is `VkResult tower_vk_command_finish_v1(VkQueue queue, VkCommandBuffer cmd)`. Implementation and regression fixtures are at d1f468c33a81f22769fae235fdb151438bbc331f. Documentation and clean-replay source tip are at 44f2cdf6d29e20f00b8d0ead7c1bfec721c46933. The source parent is the rendering documentation commit 960c855a0a34475bb6228bdb4b810fbd600c4687 over the tested 06d47a5d287d4f44e71b5b61a15841f18938b113. The handoff in draw-contract.txt identifies Draw 30b66f597b33c6f88964779f0ab1b87e847dc839 and the staged buffer_upload at draw.c:1892. Comparison used that supplied contract. Draw's actual executable and peer reader were outside the worker's assignment.

## Build and integration

Use frame_submit.h and the additive bin/finish_only.o with the previous command_end.o, or link bin/libtower_frame_submit.so. The 1,144-byte additive object defines only finish and imports the two existing helpers and vkQueueWaitIdle. The 13,968-byte DSO also provides the previous begin/end/submit exports. An ordinary single-invocation Tower compile is supplied as bin/command_finish.o for callers that prefer the aggregate object. It already supplies end and submit. See command_finish_v1.md and build.sh for the exact Linux SDK, standalone compile, direct executable and DSO invocations. The source changes are confined to the Vulkan command library/header, tests, link guide and project journal. All commits are local.

The source bundle from the reviewed documentation tip is source.bundle. The sibling assignment-ID bundle is the same file as from_tested_base.bundle and includes the documentation change since 06d47a5d. Replay uses that latter bundle and complete local objects for 06d47a5d. Full-history clones and any affected peer reader are unnecessary. File hashes are in SHA256SUMS, source.sha256, binaries.sha256 and clean-hashes.sha256. The replay compares the exact object and DSO bytes. Path-dependent local fixture symbols require stripping for cross-directory executable byte comparisons. Both unstripped sets also have recorded hashes.

## Outcome and failure boundary

* Linux x86-64, AMD EPYC 7282, one process and one externally synchronized Vulkan queue at a time. The discrete RTX 3090 ran NVIDIA 565.57.01, Vulkan 1.3.289, device UUID cd3d9791fe794e0b3ec29fc16b74d31c. See environment.txt and results/shared-trace.log for device selection.
* The external Vulkan-header raw control and C-through-Tower each ended, submitted one primary with no fence or semaphores, and waited on the original queue. A separate GNU ld direct-object caller passed the same upload fixture. Each path completed 64 guarded transfers with changing payloads, exiting 0 with zero synchronization-validation warnings/errors. The trace reads the borrowed command slot only inside submit. Both handle identity and queue identity matched throughout the traces.
* On both recording lanes the first nonzero result returned unchanged. The nine faults per lane used −4, −1 and +1 across E, ES and ESI. Each isolated Draw-style fatal C check exited 1. Its log identifies the raw Vulkan expression or the single linked helper expression. Results under fatal-* and gpu-* have separate exit files. GPU-* are returning-fault transfers on a healthy driver, with the fixture's extra owner drain visible in each trace. The two Vulkan objects and every in-flight resource remained live. An injected idle error left the first transfer observable only after that separate drain. No helper retry, teardown or device-loss conclusion follows from the return value.
* The previous recording entries passed and the raw/shared async gate returned VK_NOT_READY, later producing two signaled fences and a set GPU event. The ordinary guarded clear and counted raster reproduced their frozen logs, including all CPU and GPU guard bytes. The early shader log mismatch was due solely to path spelling. The exact original relative invocation passed. The original compiler-manager CPU fixture checksum remains unverified.
* The journal contains before/after tables and the measurements' limits. Five alternating fresh-device samples per lane each checked 64 transfers. Median per-process mean finish times were 92.30 µs raw and 89.91 µs linked. The second invocation medians were 100.71 and 98.74 µs. These measurements include queue idle and are specific to this test. Profile files include wall ns, user/system µs and peak KiB. Both compiler widths produced identical per-entry objects.
* Tower's LLVM address instrumentation and C UBSan passed the full recording matrix. Address-only GPU runs passed. LSan with synchronization validation reported 3,432 bytes in seven allocations in each caller. The same two LSan runs with sync validation omitted passed. Eight TSan attempts failed its personality check with 139. One linked GPU process instead returned 66 with a read SEGV at 0x1048 and a nested TSan failure. Its PC is unattributed. There is no completed TSan run or Tower source UBSan result. Original outputs and nonzero statuses are preserved. diagnose.sh records outcomes per process. The instrumented finish and its actual link maps are in results/.

## Verification

Start in the extracted packet on the SDK host. Set LOCAL_TOWER to a checkout containing the full 06d47a5d tree. The worker's verified source is /tmp/begin-confirmed-e576/src.

```bash
sha256sum -c --quiet SHA256SUMS
export LOCAL_TOWER=/tmp/begin-confirmed-e576/src REPLAY=$(mktemp -d)
bash replay.sh
```

To repeat instrumentation, from the resulting source checkout set OUT to the absolute replay build directory and run the packet's sanitize.sh address, sanitize.sh thread, and diagnose.sh with Bash. The first two propagate instrumentation failures. The diagnostic run records its control runs separately. No push, deployment, peer repository access or fleet action was performed.
