# X11 Vulkan process-exit leaks on the bound-vertex window

**Finding.** The fixed-size and resize reports localize to NVIDIA swapchain destruction, synchronization-validation allocations, and a 448-byte NVIDIA GLX allocation specific to the retained stack. The ordinary flat window before the perspective change has the same behavior. The measurements found no lost Tower allocation or live application-owned Vulkan handle at exit. No production change is proposed.

The acceptance check was whether an unsuppressed stack or an unmatched grant, handle or unfinished submission implicated the application under a matched edit, resize and shutdown schedule. This report covers the successful X11 drawing and teardown paths. It does not establish the internal lifetime contract or root cause inside NVIDIA's closed driver.

## Sources and hardware

Tested ordinary flat at **dfa6f2fdc1bde6eaf9241d8988ebea0183fa2801** and ordinary flat and perspective at **d821b6188bc195895e715e4683810b4eed856647**. Checkout base was 0da7361f87a921eeeb2dd178a5879a04ba5780f9. The registered 93740ad6 archive has SHA-256 c507a48135ee68743b8472069004a0a3c11f7bb03826348acd9e64cc3a0edcf6. Its outer manifest listed one archive and no individually required members. All 191 inner manifest entries passed. The packet includes both fixed slow-unwind logs and loader maps, the shallow resize report, shaders, captures, trace, link maps and incremental source bundle. All 45 window depfile source blobs match between retained implementation 079156ade13a57baad34c1e9f1e9ba2d11999b47 and public d821b618. Rebuilding the release with the published compiler produced the identical window LLVM IR (4a3bca6d776b17267f20b8e432056f2196e15314b35a0885bfde97cfc9d54952). The tests reused the verified runtime object, SPIR-V and RGB references.

| | Original, host 10 | Reproduction, host 2 |
|---|---|---|
| Application-selected GPU | RTX 5060 Ti, 10de:2d04, 02:00.0, driver 570.169 | RTX 3060, 10de:2504, 07:00.0, driver 615.71.09 |
| CPU | AMD EPYC 7302, 32 visible CPUs | Ryzen 5 3600, 12 visible logical CPUs, cgroup quota 11.52 CPUs |
| Presentation | SDL3 X11, VK_KHR_xlib_surface, TigerVNC/Openbox | Same WSI and desktop type, 1440×900, graphics/present family 0, format 44, FIFO 2, three images |
| Loader and layers | Vulkan loader and Khronos validation 1.3.239, synchronization validation enabled | Debian libvulkan1 1.3.239.0-1 and validation 1.3.239.0-2. Same loader and SDL build IDs. Loader insertion, module paths and hashes are recorded. GFXReconstruct added only for the trace. |

Host 2 exposes one GPU. The original PCI/driver combination was available through the registered evidence only.

## Matched experiments

One client at a time, one graphics/present queue, one Tower compile job. Each main experiment starts a fresh instrumented process through the package's ordinary `run --bound-vertex [--perspective] --adapter 0 --frames 300` entry. LLVM 19 ASan used leak detection and slow allocation unwinding, with no suppressions. From the first presented-frame receipt, all cases sampled the desktop at +0.25, +0.95 and +1.65 seconds. The edit, when enabled, sent C at +0.65 s. Resize, when enabled, requested 192×96 from 64×32 at +1.30 s. The process closed after the same number of successful frames. Per-run clocks, actual extents, shaders, buffer handles, full allocation stacks and exit statuses are retained.

All **24** sync-enabled runs gave the following byte/allocation totals, twice per cell. Every process reached 300 frames, passed all three pixel captures, and exited 1 with a completed LSan report.

| Program | Fixed | Edit only, fixed extent | Resize only | Edit and resize |
|---|---:|---:|---:|---:|
| dfa6f2fd flat | 9,319 / 14 | 9,319 / 14 | 14,903 / 17 | 14,903 / 17 |
| d821b618 flat | 9,319 / 14 | 9,319 / 14 | 14,903 / 17 | 14,903 / 17 |
| d821b618 perspective | 9,319 / 14 | 9,319 / 14 | 14,903 / 17 | 14,903 / 17 |

Eight additional perspective runs tested fixed and edit/resize, twice each, with (a) Khronos validation loaded at its defaults and (b) no inserted validation or implicit layers. Both settings yielded **5,584 / 3** fixed and **11,168 / 6** resized. The 3,735-byte, 11-object difference tracks enabling synchronization validation. The loader stayed in the program in all these controls. Startup-only ASan controls using the same SDL video init/quit and then the application's Vulkan-window constructor/destructor without opening an application instance or swapchain both exited 0 twice, without an LSan report on host 2.

For every one of the 16 pairs, sorting the entire unsuppressed allocation stacks after replacing live PCs with module-relative offsets yielded identical multisets, including size, count and direct/indirect designation. `repeat-check`, per-run `stacks` and `signatures` contain the comparisons. Host 2 used the executable VMAs and image bases from the *same live process* before modules unloaded. The original fixed runs used their respective process-specific dynamic link maps.

## Allocation sites and the original totals

- **NVIDIA swapchain teardown.** At 570.169, the two direct 1,376-byte grants have first caller libnvidia-glcore+0xa17061. The indirect 2,768-byte grant has first caller +0xa1731d. At 615.71.09 these become two direct 1,392-byte grants at +0x9e74f1 and one indirect 2,800-byte grant at +0x9e77ad. One destroyed chain accounts for 5,520 or 5,584 bytes respectively. Rebuilding a swapchain adds one such group. On host 2 the slow stacks distinguish destruction during recreation from destruction after the last frame. Both go through present_release. In the released executable, PC +0x10cd04 is inside the call to vkDestroySwapchainKHR. The same driver group survives disabling the validation layer.
- **Synchronization validation.** The 3,735 bytes in 11 indirect allocations go through libstdc++ +0xa958b. The 3,040-byte allocation continues into libVkLayer_khronos_validation+0xb4a289. The other sizes are 104×3, 96×2, 72, 40, 31 and 24×2 bytes. The 31-byte string reaches the layer at +0x8e7520 through two additional libstdc++ frames. The original fixed logs have the same layer offsets. The matched settings controls isolate the group on host 2. The loader appears on some call paths. No residual group with a loader allocator as first non-interceptor caller was identified.
- **Original GLX window setup.** Both original fixed slow-unwind logs contain one direct 448-byte allocation at libGLX_nvidia+0xa0001, through the Vulkan loader and SDL (+0x1546c0 among its frames) during SDL_CreateWindow. This group is absent on the RTX 3060. Its allocation path localizes on 570.169, but the experiment did not vary that ICD independently on the original card.
- **Reconciling the receipts.** At fixed extent the retained 30-frame runs give 5,520 + 3,735 + 448 = 9,703 bytes in 15 allocations. The original resize run reports 5,504 direct bytes in four glcore-sized objects, 5,536 indirect in two, one 448-byte direct grant, and 3,735 indirect bytes through libstdc++. Together those are 15,223 bytes in 18. The fast-unwind resize log lacks its own live module map. Assigning its anonymous frames to the same modules is an inference from sizes, caller PC page offsets, the two fixed process maps and the independent matched resize controls. No same-process 570.169 resize offset is asserted.

## Application ownership and pixels

A separate non-PIE diagnostic link wrapped the real Tower allocator/deallocator and SDL window ownership calls and forwarded each call. In the released perspective edit/resize run it paired **13 grants with 13 frees by address**, 76,152 requested bytes, 74,620 peak simultaneously live, zero left after close. The 74,620-byte device-extension list, queue/device enumeration, surface queries, shader inputs and both pairs of 24-byte image/view arrays are identified by caller PC. Both old arrays freed during recreation and both new arrays freed at final present_release. SDL destroyed the window it created. `provenance/host-ownership.log` includes each pointer and its grant/free caller. The unwrapped matrix supplies the primary leak observations.

In the registered trace, pipeline 23 served all 100 draws. Swapchain 13 presented 38 original and 31 edited frames. Swapchain 24 presented 31 resized frames. The 100 submits, 200 fence waits, 100 presents and both device-idle calls succeeded. The independent host 2 trace with the released window recorded 79 original, 77 edited and 144 resized presents. All 300 acquires, 300 submits, 600 fence waits, 300 presents and two device-idle calls returned VK_SUCCESS. Each device-idle call preceded the matching fence, image views and swapchain destruction. The two traces use trace-local IDs 13/24 for chains, 20/31 for fences and 17–19/28–30 for views. Scene shutdown destroyed buffers 11 and 9 and freed their memory 12 and 10, then destroyed pipeline 23, layout 8, pool 6, device 4, surface 2 and instance 1. Shader modules 21/22 were destroyed after pipeline creation. These sequences exercise swapchain.tower's present_release, window_scene.tower's vertex_color_close, bound_buffer.tower's vk_release_bound_buffer, and the deferred device/surface/window cleanup in tower_vulkan_window.tower. Application log handle values are per-process and are distinct from trace IDs.

All 96 captures from the 32 matched instrumented launches passed the corresponding RGB checks. Flat captured frames at base size matched the pinned PPMs byte for byte. At 192×96 both flat states matched whole-image outputs of the same Tower raster oracle evaluated at the larger extent. The displayed perspective original, edited and resized-after-edit frames matched the retained full PPMs byte for byte. For the resized edited frame this includes 16,992 clear pixels and 1,440 covered reds (1,404 nearest, 36 within one), with exact selected centers. Resize-only used the unedited scalar in the same perspective checker at 3× extent. The three uninstrumented edit/resize controls also returned 0 with verified pixels.

## Measurements and limits

For the 24 primary sync-enabled runs, GNU time recorded 7.07–7.59 s wall, 4.64–5.15 s user+system, and 411,208–464,400 KiB max RSS. The single uninstrumented, pixel-checked 300-frame edit/resize controls took 2.97 s (base flat), 2.90 s (released flat) and 2.91 s (released perspective), with 120,500, 120,624 and 120,552 KiB peak RSS. These are process measurements including frame pacing, startup and teardown. Host caches were reused, without a controlled eviction. Per-process user/system times and all runs are in `runs.tsv`. No GPU-time comparison was made.

The 1.3.239 validation layer on the newer driver reported VUID-VkDeviceCreateInfo-pNext-pNext for unrecognized feature sType 1000361000, which the released device setup enables when advertised. The trace tool 0.9.18 also warned that it omitted that unknown feature from its captured chain, and the layer warned about VK_KHR_present_mode_fifo_latest_ready. These are open validation/tool-coverage limits. The application selected ordinary FIFO. The raw streams support the recorded waits, handle retirement and successful presentation. Replay equivalence for the feature chain was not established.

A preliminary 150-frame fixed run ended during the last desktop capture. XGetImage returned BadDrawable, the capture pipeline failed, and the application still produced its own LSan exit. Both 150-frame pilots are preserved and excluded from the matched comparison. A first allocation observer build rejected an undeclared assert. The first working observer located its own wrapper in the stack and lost a buffered teardown message. The second diagnostic link recorded the application caller, requested bytes and flushed the log, with unchanged LSan totals. The registered TSan launch previously failed on its personality request before presenting a frame. It supplies no leak evidence. No browser, compiler or general hardware qualification was run.

## Reproduction and handoff

The evidence contains the original sealed packet in `provenance/93740ad6.tar.gz`, raw per-run output and the Tower diagnostic sources. `binaries/` contains the instrumented comparison executables and the final allocation observer. `provenance/compare-compiler-inputs.log` and `provenance/host-source.log` record source and binary identities. No production patch or deployment is required. This report is suitable for the rendering manager's project journal.

From the repository root, prepare a private .lsan/input containing the extracted 93740ad6 evidence and .lsan/out containing the supplied scripts and diagnostic Tower sources. In .lsan/work/{base,release}, extract the scaffolding trees with git archive at the two exact revisions above. From d821b618 extract playground/examples/downloads/f623ce4d-linux-x64.tar.gz to .lsan/work/compiler and tower-vulkan-window/lib from tower-vulkan-window-5824adeb-linux-x64.tar.gz to .lsan/work. Use LLVM 19.1.7, clang with compiler-rt, GNU binutils and the Debian packages in packages.uris (checksums included) extracted to .lsan/work/deps. Use an unobscured X11 desktop and its authorized display settings. Use fresh per-run output directories.

```sh
bash .lsan/out/build.sh
bash .lsan/out/oracles.sh
bash .lsan/out/matrix.sh
bash .lsan/out/plain.sh
bash .lsan/out/build_tools.sh
bash .lsan/out/extra.sh
bash .lsan/out/launch.sh observed perspective edit-resize on 2
bash .lsan/out/summarize.sh
bash .lsan/out/audit.sh
```

Run gfxrecon-convert draw.gfxr in the trace directory and bash .lsan/out/ownership.sh from the root. The archive includes the known unsuccessful pilot attempts. Reproduction uses the final observer source and the 300-frame schedule.
