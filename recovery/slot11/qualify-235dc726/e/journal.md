### Six-entry presenter qualification on host 11

Assignment 235dc726-a618-4795-a68a-61ae83bc48a1 used the retained package
source at 58744ad2044a8c74d2da355780cb750a78c4ef7d. The manager identified
f63eb74642fe352cb070ba80619f91ddf1617a63 as the integration. This build used
its supplied 12-file patch. Gzip SHA-256 was
bb202ff505ff9aaa60ee9e62566aafdbe120ed206b1deebd983f6ae4bd3c31ef.
Decompression, git apply --check, git apply and git diff --cached --check
succeeded in an isolated main clone. The worker could not independently
resolve the full integration commit. The compiler and game entry came from
the retained checkout. Both repository Win64 build scripts verified the
bootstrap manifest. LLVM 19 llvm-dlltool used Khronos Vulkan-Loader's
loader/vulkan-1.def from tag vulkan-sdk-1.4.328.1.

Source 97d5640497fba92818bf9578705218996f16a384 matched all 12 supplied
postimage blob prefixes. The export table preserved attach, create instance,
detach and clear at ordinals 1–4. A separately compiled PE imported
tower_vk_choose_present_mode_v1 and tower_vk_present_wait_one_v1 by name.
The accepted ZIP (6397e2a9756d0e48f2b803acb257e90d7674a3791a3ce9c1aab1ef177b6b6014)
supplied the byte-identical old USER32 client in the new ZIP. Fresh builds
reproduced the sample, SDL3, license, DLL, import library and old-source
test PE. The packet contains the SDK definition, generated loader import
library and both real build scripts' execution logs.

On Quadro RTX 6000, discrete NVIDIA 615.71.10, UUID
26f60f6cead65faf0253a959b2e93a2d, graphics and present queue family 0,
Wine 8 used the Windows SDL3 or USER32 backend on TigerVNC/Openbox. Both
the original and successor DLLs displayed 80 red then 80 green frames with
the packaged owner. Every one of the 117,448 pixels per captured phase matched.
The new client owned its window, surface, logical device, queue, swapchains
and per-image semaphores. It presented 12 FIFO red markers followed by 12
IMMEDIATE green markers. Each 320×200 capture matched the white 32×20 marker
at (8,12) and all background pixels. The client explicitly reacquired and
waited on each previously presented image before destroying its semaphore.
Both 720×450 castle phases matched the previous packaged sample pixel for
pixel. The EWMH client lists returned to baseline. Missing-driver controls
returned 1, unavailable mode returned 1, and invalid arguments returned 2.
A four-entry import client compared create/attach refusal, clear failure and
null detach on both DLLs. A separate Win64 control checked seven selection
cases and five signed return values through the production DLL and a recording
loader. The on-device presentations returned success.

Native SDL3 3.4.20 on the same GPU completed the unmodified borrowed and raw
samples. Each completed 48 marked frames and retired four swapchains. A
separate fixture requested latest-ready for its two vsync phases. GDB at the
Vulkan loader call boundary observed one vkCreateDevice enabling VK_KHR_swapchain,
VK_EXT_swapchain_maintenance1 and VK_KHR_present_mode_fifo_latest_ready.
Dynamic rendering, latest-ready and maintenance1 appeared in that order in
pNext, each enabled. The same device created the four chains at 320×200 latest,
384×224 immediate, 1280×800 latest and 384×224 immediate. Twelve fenced
retirement presentations completed per run. Every pixel across the four
phases matched in all three runs. The normal sample displayed both castle
phases under FIFO and latest-ready. Its device enabled dynamic rendering
and latest-ready. The Win64 qualification used FIFO and immediate.

The older 1.3.239 and 1.4.313 validation layers lacked full knowledge of the
KHR latest-ready token or extension. A Win64 validation pilot inherited the
Linux SDL video selection; setting the guest backend to windows restored it.
Layer 1.4.328.1 reported MissingAcquireWait in the single-wait paths. Its
cc_wsi.cpp tests the fence's current in-flight state. A debugger trace of
all 60 borrowed acquisitions shows successful wait and reset before the
fence is reused for submit. The signaled semaphore matches the next present
wait. Layer 1.4.363.1 records the acquisition wait independently. Its first
run warned about mixing deprecated and current settings. With validate_sync
and syncval_full_validation alone, the unchanged owner, six-entry client,
Win64 sample, native borrowed and latest fixture, and native normal latest
sample all completed with zero validation messages. Each log confirms the
selected layer at device creation. See the respective
[older validator](https://github.com/KhronosGroup/Vulkan-ValidationLayers/blob/vulkan-sdk-1.4.328.1/layers/core_checks/cc_wsi.cpp#L773)
and [newer validator](https://github.com/KhronosGroup/Vulkan-ValidationLayers/blob/vulkan-sdk-1.4.363.1/layers/core_checks/cc_wsi.cpp#L851).

The Win64 guarded CPU fixture reproduced (17,34,51,255) at offsets 4 and
16, pitch 12, including padding, both guards and three rejection controls.
Its two sources matched 3dd5f11fabb4b08cce2a12f2ef8109a277b35380, the
child of the requested a580e70a base. The base lacks these file paths.
The Draw revision from the existing Tower handoff is
7be8d020b07454789195427588712c72ee465637. Draw remained outside this run.

Three interleaved warm-Wine-prefix, 12-frame FIFO process launches per
binary ran after correct captures on Xeon E5-2699 v4 and the same Quadro.
One active application, one Tower compile worker, same desktop and arguments.
Old wall/user/system s and peak KiB were 2.66/0.90/1.50/194024,
2.41/0.93/1.30/194604 and 2.19/0.80/1.21/192396. New values were
2.38/0.96/1.29/193764, 2.38/0.92/1.29/192760 and 2.48/0.85/1.44/194412.
Stdout matched pairwise. These include startup and WSI waits. The two new
entry points use stack or borrowed data, with no heap allocation. No GPU
latency, allocator traffic or parallel scaling measurement was made.

Native address instrumentation completed all phases. Unfiltered LSan
reported 22,336 bytes in 12 allocations. A same-run live map identifies
both allocation PCs in libnvidia-glcore.so.615.71.10. TSan first failed
during ASLR setup, then faulted inside libclang_rt.tsan-x86_64.so. The
hardware TSan run remains incomplete. The published Tower instrumentation
supports Linux x64 address/thread checks. Win64 instrumentation and
source-level UBSan remain open. Genuine Windows/WDDM, physical monitor
scanout, split queues and private Draw integration remain unverified.
