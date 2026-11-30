# Linux castle on a changing private X11 output

Rendering assignment f01b232b-0bed-4136-ba2e-06d899fe821f, host 11, 2026-11-30 UTC.

The unmodified b111f81d Linux release stayed in desktop fullscreen and redrew the centered castle at each current XRandR timing. Four serial launches completed 1,080 frames apiece and exited 0. This review produced no source candidate.

## Inputs and reproduction

Public Tower main 1edfd314f519209498e7d86bd0058bc0e8b26f9e contains archive blob 7a6356399ec622befa5807fa984ffeb7bab8bea4. The game source is b111f81d2c38e57f621a60f6930fabac9701998e. The earlier Wayland journal entry integrated at 3e71fe4b supplied the comparison background. Only native X11 ran here. To obtain these inputs from the Tower repository:

```sh
git show 1edfd314f519209498e7d86bd0058bc0e8b26f9e:playground/examples/downloads/tower-vulkan-window-b111f81d-linux-x64.tar.gz >release.tgz
echo '811fca8f1d3d118c1fd9646460ae22fcb64358e4298e7297cff8aa1a99b4114d  release.tgz' | sha256sum -c
tar -xzf release.tgz
(cd tower-vulkan-window && sha256sum -c SHA256SUMS)
```

All 16 manifest entries passed. The live executable in each /proc/PID/exe matched SHA-256 260958436e72cd134dfe1b92147870cab855ea1d6a375d270286f2f548dbe664. Each process mapped the packaged SDL 3.2.24 at the relocated lib/libSDL3.so.0, SHA-256 a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf. See inputs and each run's game.maps and live.sha256.

The Linux x86-64 host has two Xeon E5-2699 v4 CPUs, 88 visible logical CPUs, 10.56 CPU-equivalents of quota. One game and one private desktop ran at a time. The game reported x11, VK_KHR_xlib_surface, discrete Quadro RTX 6000 hardware, NVIDIA 615.71.10, UUID 26f60f6cead65faf0253a959b2e93a2d. Graphics and presentation used queue family 0. ICD discovery was automatic. The ELF loaded libvulkan.so.1.3.239 and libGLX_nvidia.so.615.71.10. No performance comparison was made.

The harness in cmd/desktop created an authenticated TigerVNC 1.12.0 native X server at :254 with TCP disabled, a private mode-0600 VNC Unix socket and Openbox 3.6.1. VNC-0 was its only output, XID 0x3b, 0×0 mm. Its 13 advertised modes ranged from 640×480 to 1920×1200, all at 60 Hz. The X screen reported allowed dimensions from 32×32 to 32768×32768. The full timing table is desktop/randr.initial. This verifies virtual desktop pixels on a hardware Vulkan renderer. Physical scanout, link timing and refresh pacing are outside this observation.

From a directory outside the extracted package the harness launched its absolute open path with SDL_VIDEO_DRIVER=x11 and arguments `--desktop --present-mode 2 --frames 1080`. With the same running process and mapped client it ran:

```sh
xrandr --output VNC-0 --mode 1280x720 --rate 60
xrandr --output VNC-0 --mode 1024x768 --rate 60
```

The exact harness and per-process environment are under cmd. In run order the commands were `bash cmd/run trace`, `bash cmd/run quiet`, `bash cmd/run ordinary`, then `bash cmd/run-offset trace-offset` with the working paths set by cmd/env. The ordinary repeat omitted the Vulkan capture layer. The quiet control kept GFXReconstruct, replaced each live root capture with a short sleep, and kept the same observations and mode changes. The last traced run shifted the changed-size samples by 650 ms because the first two changed-size images landed on the same orange background. It captured both background colors there. The focused test did not request a game display listing or exclusive mode.

## Results

| State | Active XRandR mode | Root, client at +0+0 and swapchain | Presents with live captures / quiet / offset | White pixels per image |
| --- | --- | --- | --- | --- |
| Before first change | 0x46, 60 Hz | 1024×768 | 257 / 243 / 257 | 98,838 |
| Changed | 0x45, 60 Hz | 1280×720 | 231 / 220 / 291 | 87,552 |
| Restored | 0x46, 60 Hz | 1024×768 | 592 / 617 / 532 | 98,838 |

XRandR reported a 47.186 MHz initial/restored timing and a 55.296 MHz changed timing, with totals equal to the active dimensions. XRandR's event stream briefly reported the virtual CRTC disabled and VNC-0 disconnected before it reconnected on each change. The output XID stayed 0x3b. SDL's reported swapchain display ID changed 1 → 3 → 4. This did not interrupt rendering or change the effective window mode (2) on any of the three swapchains. Openbox kept the same focused, viewable 0x60000e client in _NET_WM_STATE_FULLSCREEN across both changes. The client PID stayed constant within each process. It was 2299289 in trace, 2299625 in quiet, 2299874 in ordinary and 2300511 in trace-offset. Fullscreen cleared as the game window closed. The private X server reused its client XID between independent launches.

Each of the three Vulkan traces contained exactly three successful FIFO swapchain creations and destructions and 1,080 each of successful acquire, queue submit, and present calls. The analysis joined each presentation to the preceding acquired swapchain/image index and submission queue, in call order. All returned VK_SUCCESS, including across the timing changes. The ordinary game also reported three FIFO extents and 1,080 presented frames.

Root captures used xwd -silent -root, xwdtopnm and pnmtopng. The existing Tower checker from rendering packet 235dc726 (inputs/pixel_check.tower, matching that packet's manifest) checked every decoded RGB pixel against the seven-by-nine mask, centered tile geometry and the two background colors of the b111f81d source. The xwd captures include the entire visible fullscreen client. All 18 game images, 14,966,784 pixels in total, passed. White was (255,255,255), cyan (32,159,191) and orange (223,96,32). Both backgrounds were verified at each state across the traced runs. The source, checker, captured PNGs, color counts, per-image results and exact commands are included.

The two live-capture traces flushed every Vulkan call. The harness recorded the file byte offsets before starting xwd and after finishing PNG encoding. cmd/check-trace decoded both prefixes and located the last successful present at or before the first boundary and first successful present beyond the second on the same swapchain. The twelve per-capture bounds are in the trace and trace-offset brackets.tsv files. For example, the changed-mode cyan capture lay between frames 346 and 361 in trace-offset. The ordinary repeat has game-level completion and pixels. Per-call bracketing uses the traced runs. The quiet trace showed the same three extents, successful calls, frame total, fullscreen state and cleanup.

Each bounded process exited 0, removed its window, and left an empty client list. The original 1024×768 timing, full XRandR query and pre-game desktop PNG were byte-identical after each exit. The before/after desktop PNG has SHA-256 060c71b1a0c52f4ae82314cc095ed3915f3339f26e48ed1b4427649f008de39b. The harness then retired its WM and X server. See desktop/cleanup.

## Diagnostics and delivery

GFXReconstruct 0.9.18 warned about the unrecognized device pNext structure 1000361000. The capture qualifies the recorded swapchain and frame calls. The ordinary repeat supplies independent game and pixel results. The auxiliary vulkaninfo surface probe hit X BadMatch. Running its device summary without DISPLAY corroborated the identity the actual game logged on its working Xlib surface. Stock X server and Openbox startup messages and observer termination statuses remain in desktop. Setup initially used an unavailable readelf and a stale checker build-script filename. The evidence uses llvm-readelf-19 and the prior packet's actual build command.

The required initial git pull --rebase fetched public main, then encountered unrelated conflicts replaying bebb7951. The worker aborted its own rebase. Local main returned to a26bba276e1fec13339ffa22aa2edd9e000a95c6 with the pre-existing untracked .kinmen-artifacts directory. There were no tracked checkout edits, commits or deployments in this review. This packet supplies the journal evidence for manager integration. No further X11 caller fix is indicated by these runs.
