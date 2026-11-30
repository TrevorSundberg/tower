# Host 12 native presentation handoff

Assignment 65015b16-5f39-463a-88e2-b330677969dc. Deliver to the Tower rendering manager for review. The worker used read-only repository access and an isolated local main. Published SDK parent d5b5de138311d0f222e3c8b21c5d2a23cc76e523. Handoff commit fc64f3ab5515b6629bbfc5b3a371e1d85f6e27bb. Implementation df541f38ce477e2aa2eaa0194eebd1fe07e329d8. The original shared main contained unpublished commits and an edited readback document. It was left intact.

## Open the sample

On host 12 run `./run_linux/open_on_host12`. On a Linux x86-64 X11 desktop with a working Vulkan 1.3 ICD, libvulkan.so.1 and libatomic.so.1, run `./run_linux/open`. The directory contains the native Tower executable, the SDL3 X11 library built on Debian 12 and its license. Close the window to exit. The optional `--frames 120` argument exits after 120 accepted presents. The host-specific launcher selects this machine’s X11 session and shared SDK if corresponding environment overrides are absent. It has a three-frame receipt in packaged-sample.log. The PNG in that directory was captured from the displayed X11 root framebuffer.

## Source and checks

`source.bundle` requires the SDK parent listed in BASE. `first.bundle` seals the initial five-frame implementation. `changed-source.tar` contains final changed files, including the cumulative project journal. The applicable section is "Native SDL3 window and Vulkan presentation on host 12". `README-build.md` gives build commands, presentation semantics and sample options. From a separate local clone with the SDK parent available:

```sh
git bundle verify /path/to/source.bundle
git fetch /path/to/source.bundle refs/heads/main
git show --no-patch --format='%H %P' FETCH_HEAD
```

The clean replay fetched that bundle into a fresh local main, read prerequisite objects from the SDK, verified the checked-in bootstrap manifest and rebuilt the documented example. The resulting ELF matched the displayed test ELF byte-for-byte. See bundle.verify, bundle-replay.log and bundle-replay.sha256. Public changes touch only the sample, SDL3 bindings and policy, the Vulkan library and regression, and their documentation. The sole functional overlap with existing offscreen code is the shared color-attachment clear in readback_clear.tower.

Hardware and software each produced two exact full-frame matches against tower.pbm. The final-hw and final-sw groups include RGB pixel comparisons, scaled PPMs, histograms, PNGs, X11 geometry, application identities and exact capture commands. Loader diagnostics in nvidia-mode-2.log and lavapipe-mode-2.log confirm the validation layer in the instance and device call chains. controls.sh covers six complete alternate-timing transition runs. exclusive.commands records an independent fullscreen observation and Alt+F4 closure. monitors.commands shows the two-output move. wsi-probe.commands distinguishes forced statuses from the real resize receipt. All final results came from native X11. The displayed TigerVNC desktop and the separate Xorg dummy desktop both used virtual outputs.

The separate offscreen runs compare 2×2 active and guarded bytes and invalid inputs. fixtures contains the source files retrieved by Git and their actual digests. The compiler parent predates those files. The Draw revision recorded in Tower's journal was read from that public Tower history. There was no independent fetch of Draw or WebGPU run. Native Windows, macOS/MoltenVK, Wayland, split queue families, physical scanout and real device loss are open.

## Reproduction records

Commands in commands/ preserve the worker's Bash build, run, profiling and capture steps. env names the SDK, public bootstrap, extracted dependencies and display. The programs themselves and the WSI probe are ordinary Tower. build_sdl_release.sh shows the SDL source build on a native development host. SDL source from https://www.libsdl.org/release/SDL3-3.2.24.tar.gz is identified by dependency-digests. The worker built the same release with private Debian development inputs and Clang 19. sdl-cmake-cache.txt and the sdl-build, sdl-retry, sdl-retry2, sdl-final and sdl-link logs preserve failed, corrected and successful steps. SDL 3.4.20 was a second VNC experiment only.

The packaged results retain failed controls, including the initial absent capture utility, alternate timing failure on TigerVNC, early fullscreen teardown error, initial private sysroot problems, TSan failures and raw LSan reports. No secrets or X11 authorization files are included. The auxiliary desktop servers were private test displays; xorg.conf records the dummy configuration. The shared host 12 desktop used TigerVNC :91 and Openbox. Capture and profile commands never ran a browser.

**Sanitizers.** Address-only ASan passed the final ordinary entry. Unfiltered NVIDIA LSan reported 5,456 bytes in three allocations. leak-trace.log resolves the allocations in NVIDIA's glcore library during swapchain retirement. Mesa LSan reported 512 bytes with the ICD unloaded and zero when kept resident. TSan did not complete on either adapter. The NVIDIA run faulted inside the instrumented process, and all 25 llvmpipe attempts stopped at pre-main ASLR setup. There is no Tower source-level UBSan qualification. These open results travel with the passing screen observations.

The rendering manager owns publication and the compiler lead owns integration. This archive contains local commits, executable, source and evidence for those reviews.
