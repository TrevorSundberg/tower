# Host 12 command end handoff

Assignment 74b8d178-60a7-4834-84b5-195e888fe18d. Tested HEAD
`f2d1b9392b52c53fc8a515b26e5a29026abcf632`. The complete focused
`command_end.bundle` requires `163976c1bcd89130e2a9c2f75d4c9cf6659ee8ef`.
For reviewers with the frame-submit source at
`08a30b04956d0443c74ee9a3dbbc1acbeff23ba6`, `from_frame_submit.bundle`
contains only the three new commits. Both advertise the same HEAD.
`3ac509b8` implements the ABI and ordinary callers, `336d9dec` adds
recording and gated controls, and the tip records the contract and results.
The checkout used local main and a local-file rebase. Publication belongs
to the manager. No Draw, compiler, bootstrap or CI edits.

## Native ABI

`frame_submit.h` is the shipped C declaration. `example.c` is compiled
verbatim from the contract and includes the optional binary configuration.
The shared ELF exports tower_vk_command_end_for_submit_v1 and
tower_vk_queue_submit_one_v1. Its only imports are vkEndCommandBuffer
and vkQueueSubmit. See shared.nm, exports-disassembly.txt, abi-checks.run.log,
the objects and the binary and SDK hash manifests.

The end entry borrows the caller's command slot and VkSubmitInfo output.
It calls vkEndCommandBuffer(*slot) exactly once and returns that signed
result. On success every descriptor member is initialized, with sType
VK_STRUCTURE_TYPE_SUBMIT_INFO, commandBufferCount 1, pCommandBuffers equal
to slot, and all extension, semaphore and stage fields zero/null. Any
nonzero result preserves all original destination bytes. The command slot
is never written. Caller-provided semaphore fields are attached later,
and the slot and arrays live through the separate submit. The submit's
in-flight ownership continues through retirement.

Draw reference 30b66f597b33c6f88964779f0ab1b87e847dc839,
draw.c:1862 and :6898. The worker verified Tower's two owner frames and
the separate C ABI. The precise Draw-local signature/fill order and failed
destination have not been independently confirmed here. Ordinary Draw
fence reset precedes recording and guarded clear reset follows end.
Draw integration, displayed WSI, hardware driver loss, Windows, WebGPU and
noncoherent staging were outside this worker execution.

## Observed results

| Lane | Exit and check |
| --- | --- |
| Recording, native raw / Tower / C via DSO | 0. All three paths tested success and −4, one end, an intact sentinel on failure, and later independent submission with the original command and optional binary slots. The native-header oracle checks every success member. |
| Ordinary base / integrated clear and counted | 0 each. Same bytes and complete stdout as the checked prior receipt. All audited runs had one end, one submit of that command, and the matching fence signaled before host access. |
| Layout | 32-byte allocation, offset 4, span 24, pitch 12. Four shaderless and four count-zero pixels of 112233ff. Four count-one pixels of 4080bfff. Both count/indirect records, guards and padding matched. Both short pitch and short span refused by CPU fixture. |
| Raw / shared gated binary | 0 each. Subject returned pending before the host timeline release. Both subject and consumer fences completed and the GPU event was set. |
| Both fixture fault lanes | End −4 / submit OOM / failed wait with real queue retirement / synthetic terminal drain exited 1 / 1 / 1 / 134. No failed end proceeded to submit and no failed wait proceeded to map. Synchronous matrix normal 0 and terminal 134. |
| Device | Discrete RTX 3090, PCI 10de:2204, bus 81:00.0, NVIDIA 565.57.01, Vulkan 1.3.289, family 0 queue 0. Khronos synchronization validation warnings/errors 0 in each positive hardware process. Each nonterminal injected lane reported 0 callbacks before failure. The aborting paths end before a final validation tally. |
| Instrumentation | Recording passed ASan+LSan and one TSan attempt. C transport built with Clang UBSan. Synchronous matrix passed ASan+LSan. GPU address-only clear, counted and shared gate passed. LSan with synchronization validation retained 3511 B/8, 4075 B/14, 3560 B/11 (both gate modes), matching prior controls. GPU and synchronous TSan startup denied personality (139). No source-level Tower UBSan. |

Medians and full samples appear in medians.txt and samples/. Each .time row
is wall ns, child user µs, child system µs, peak KiB. Clear and counted are
whole processes with validated outputs, five paired runs, no overlapping jobs.
Compiler profiles use three samples at one and four workers, comparing object
bytes at one common source path. Environment and hardware are recorded in
environment.log. No verified frame-loop, throughput or GPU-only timing.

## Replay

On this host, extract the archive and run from the manifest directory.

```bash
REPLAY=$(mktemp -d) LOCAL_TOWER=/tmp/frame-1c0e/src bash replay.sh
```

The script verifies the manifest, clones only a local object store, checks both
source anchors, rebuilds both ordinary fixtures, checks stripped products and
the DSO, then runs the deterministic, gated, failure, loader and byte checks.
The prior accepted shader files and expected logs came from verified receipt
1c0ecea2-1128-48e2-ad91-065fce8a468d. prior.sha256 identifies its archive.
The established rendering readback oracle hashes to b74c48a8da072dcd235efbcb06b2fe64f6f9ce588957e3b67d7fa7d1a5465e44.
The original compiler-manager fixture checksum remains unavailable.

For the exact profile and instrumentation commands, use the completed replay
directory and the extracted packet, substituting their absolute paths below.

```bash
export ROOT=/path/to/replay E=/path/to/replay/logs OUT=/path/to/replay/integrated
packet=/path/to/extracted/packet
source "$packet/host.env"
cd "$ROOT/src"
bash "$packet/profile.sh"
bash "$packet/instrument.sh"
bash "$packet/san-external.sh"
bash "$packet/san-controls.sh"
```

The instrumentation scripts each return nonzero when any launched lane fails.
Run them individually to collect their independent per-process statuses.
The link maps name the pinned runtime objects and sanitizer libraries.
The application submits from one host thread. Driver and validation internals
are external to the instrumented Tower code. The code, documentation and
journal are the deliverable. The archive bundles the raw evidence separately.
