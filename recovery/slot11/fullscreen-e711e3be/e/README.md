# Tower SDL3 fullscreen toggle on host 11

**Acceptance passed on Linux x64/X11 and Win64/Wine.** Real Alt+Enter in the shipping game switched between the original window and verified fullscreen. The same client, surface and device survived repeated transitions. The retained game left the same chord unhandled. The control is documented beside the launch command in scaffolding/examples/tower_vulkan_window.md.

## Source and packages

The bounded source.bundle carries private main at 2f47f9a767523484da2c522c0cd055f208c518a9. Its prerequisite is 73043bbff0f54736791fdc242ec6c114fbd181f7 from the verified 235dc726 host11.bundle. That bundle requires the retained 9915644a source 58744ad2044a8c74d2da355780cb750a78c4ef7d. The supplied da69417c startup delta was recorded at 21fe28a421622af45ec9278b4d392d0b57fca9e1. The production change is dd734c550ddeca7a1eb54c65b8cbd1971916bc7c. For review on the manager's integrated startup source, live-toggle.patch includes only the subsequent code and sample guide changes. The only overlapping source files are the ordinary sample and shared SDL window module. Review those hunks when integrating another example edit. The source bundle also carries the full journal entry.

Extract the appropriate archive from packages and run the sample in its extracted directory. Press Alt+Enter to switch fullscreen, and close the game normally. All CLI options remain available.

| Package | Launch | SHA-256 |
| --- | --- | --- |
| tower-window-linux-x64.tar.gz | ./tower_vulkan_window | e84b47ae5b32adac0d09f2f923e3ba0b8ac13149afcf64d67719ced2950d3ad5 |
| tower-window-win64.zip | tower_vulkan_window.exe | 31b8b8bb8ca6de3a1ca2dc111c7afb2e3ee13e3ca4fd7d2059ea643413c5dedf |

The Linux archive includes SDL3 with X11 support and uses the system Vulkan loader and GPU driver. The Windows archive includes SDL3.dll and the retained presenter SDK. Every extracted member passed its SHA256SUMS check. Both executables were exercised from a directory with a space. Both rebuilt byte for byte after replaying the bundle on its retained prerequisite. The private commits and evidence are for manager publication.

## What ran

* Host 11, one active game on a private TigerVNC/Openbox X11 desktop, 1280×800 at 60 Hz. Actual adapter 0 was the discrete NVIDIA Quadro RTX 6000, driver 615.71.10, Vulkan graphics and present queue family 0. The PE used Wine 8's Windows SDL backend. The ELF used SDL3 X11. SDL3 was 3.4.20 on each path.
* Four startup modes per platform. The tests moved and resized the client to 866×502, sent plain Return, held Alt+Return through the 660 ms keyboard repeat delay, released it, checked repeated switches and closed from fullscreen. The observed SDL mode reports contained exactly one change per deliberate chord. Alt+right-button pointer drags also resized both borderless clients to 810×508. Alt+keypad Enter and Alt+Return restored their geometry and decorations, and those runs stopped at exactly 480 frames.
* The 178 root-window crops cover the retained controls, candidate, instrumented builds and extracted packages. The Tower oracle checked every drawable pixel of each crop. Retained 720×450 images also compared byte for byte by color phase. Images, X window IDs, positions, frame hints, actual output timing, client lists, shader-free castle geometry and exit status are recorded by phase under images and logs.
* Wine exclusive toggled to 1024×768 at 60/1 and restored the 1280×800 desktop. Native X11 granted 1280×800 at 61440000/1024000 and refused a different TigerVNC timing by the existing restoration rule. Both also passed preferred-rate startup and return. Denied user/driver selections returned 1 and bad CLI returned 2. In the GDB control SDL accepted a deliberately changed request on the second exclusive entry. The shared effective-mode check caught the ungranted mode and the process exited 1. The native latest-ready and Wine immediate runs retained their selected mode. Wine still refused latest-ready without the device feature.
* The API dumps compare a moved and resized retained window with the repeating live transition path in the shipping binaries. Each retained process successfully idled and destroyed both chains. Each candidate process did so for all nine chains in order on the same device and surface. Khronos validation 1.4.363.1 with synchronization checks reported zero validation warnings and errors on all four runs. The full API dumps, loader insertion and assertion output are under logs.
* On the same Xeon E5-2699 v4, medians of three 120-frame FIFO process runs were 1.57 s retained and 1.48 s candidate on Linux, and 3.64 s and 3.62 s on Wine. Peak RSS medians were 89,120/89,284 KiB and 194,240/192,900 KiB respectively. The journal and logs include user and system CPU, warmup and all samples, the 12-frame measurements and ten order-balanced native pairs. These process timings include startup and frame pacing.
* Native address-only ASan passed the real-key matrix. Unfiltered LSan found 61,424 bytes in 33 allocations for both the retained manual-resize and new toggle paths at eleven matched chain lifetimes. The allocation caller addresses map to NVIDIA glcore in each live process. TSan failed ASLR startup, then encountered a fatal signal. Win64 sanitizer coverage and Tower source-level UBSan remain open. Native Windows/WDDM, Wayland live toggling, macOS, physical scanout timing, split-family queues and multi-display/DPI transitions were untested.

## Reproduction

From the extracted evidence root run `sha256sum -c SHA256SUMS`. In a private Tower checkout with the retained prerequisite, use `git bundle verify /absolute/path/to/source.bundle` and `git pull --ff-only /absolute/path/to/source.bundle main`. The sample guide contains the normal build commands. The bundle replay and hashes of the rebuilt executables are in logs/bundle-verify.txt and logs/rebuild-hashes.

The scripts in commands record the host harness. Their absolute paths identify this slot's retained toolchain, SDL, frozen pixel oracle and packages. To replay elsewhere, supply the dependencies described by the 235dc726 evidence and adjust those paths. Use one active foreground application and a private authenticated X11 desktop with working XTEST, Openbox and the modes under test. Do not use another session's DISPLAY or Wine prefix. On the host the principal commands were

```bash
bash e/commands/abi.sh
bash e/commands/build.sh
bash e/commands/matrix.sh
bash e/commands/negative.sh
bash e/commands/deny.sh
bash e/commands/wsi.sh
bash e/commands/check.sh
bash e/commands/package.sh
bash e/commands/packed.sh
bash e/commands/drag.sh
bash e/commands/perf.sh
bash e/commands/short-repeat.sh
bash e/commands/sanitize.sh
bash e/commands/san-run.sh
bash e/commands/leak-compare.sh
```

For an offline WSI audit, expand each logs/PLATFORM-wsi-ARM.dump.gz to PLATFORM-ARM.dump.txt in the harness working directory and run commands/check.sh there with the packet at e/. See journal.md for input provenance, build and validation limits. The existing CPU oracle and row sources matched their retained checksums and Git blobs. Draw code and compiler sources were outside this assignment.
