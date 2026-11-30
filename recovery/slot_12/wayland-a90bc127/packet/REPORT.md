# Tower native Wayland presentation on host 12

The fix is local commit `f76bdb477ad95b79923136144d80ae5a794f429f`, parent
`415fb1c616225da5449bf7ff455daf90cde26fe5` from assignment 65015b16.
`wayland.bundle` is the four-file delta for review. `source.bundle` includes
the earlier rendering history above public SDK
`d5b5de138311d0f222e3c8b21c5d2a23cc76e523`. The Draw reference recorded
in that handoff is 7be8d020b07454789195427588712c72ee465637. This assignment
exercised the ordinary Tower executable. Publication and integration belong to
the managers. The shared checkout and the 65015b16 source and package were
preserved.

## What ran

The original 65015b16 executable matched the handoff SHA-256
7216fa1b725966cc610bc6b19dfc42c05551dcab712ef35cda9b42f9d7ff05d3.
Its packaged X11 SDL 3.2.24 refused a forced Wayland run even with a live
compositor. Rebuilding that same SDL release with Wayland enabled isolated a
second failure in the ordinary executable. Both initial desktop and enumerated
exclusive fullscreen exited 1 with `window manager did not grant requested mode`.
The client trace shows set_fullscreen, a configure and destruction without a
buffer attachment. The fixed sample preselects the requested timing, maps the
toplevel with one uncounted buffer, enters fullscreen and validates the grant.
SDL3's Wayland mode emulation needs the drawable dimensions for this check.
The current display still supplies the observed refresh and display identity.

| Run | Observation |
| --- | --- |
| Sway 1.7, wlroots 0.15.1, headless Pixman | Xwayland disabled. Tower printed SDL driver wayland and VK_KHR_wayland_surface. The client created an xdg_toplevel on wl_surface, attached and committed wl_shm buffers. |
| Vulkan on Wayland | Mesa 22.3.6 llvmpipe LLVM 15.0.6, CPU, Vulkan 1.3.230, family 0 for graphics/present, FIFO, five images. |
| Resizable and undecorated | Both 720×450 at scale 1. Sway identified an xdg-shell client with normal server decorations in the first run and zero decoration size in the second. Both rasters matched every RGB byte of the castle oracle. |
| Desktop | Sway fullscreen, 1600×1000 drawable on the 1600×1000 virtual output at 60 Hz. The complete output image matched. |
| Exclusive | SDL enumerated 1280×800 at 60000/1000. A 60/1 request produced 1280×800 Vulkan buffers. The viewport settled at 1600×1000 and the complete 1.25× image matched. Sway retained 1600×1000 at 60000 mHz before, during and after. |
| Resize and restore | At output scale 2 the logical client/drawable pairs were 720×450/1440×900, 476×273/952×546 after resize, 800×500/1600×1000 in fullscreen, and 476×273/952×546 after restore. Both resized captures matched the same reference bytes. |
| Unavailable refresh | `--exclusive 1280 800 60000 1001 --frames 1` exited 1. The exact message was `requested exclusive resolution and refresh unavailable`. Original and patched stdout matched and the patched trace contained no presentation buffer. |
| X11 control | Original SDL, TigerVNC/Openbox, NVIDIA RTX 3090, driver 565.57.01, hardware, Vulkan 1.3.289, graphics/present family 0, FIFO, three images. Windowed 720×450 and desktop 1440×900 captures matched. Desktop, undecorated and current-timing exclusive stdout matched the parent. The existing transition suite passed. |

All five final positive Wayland launches completed 220 counted frames. The
final validation layer loaded, and twelve additional launches of each fullscreen
mode completed without validation errors. The short startup trials and
failed hypotheses are retained alongside the successful runs. These tests
observed a virtual compositor output. No physical display was attached to the
test output.

## Pixel evidence and limitations

`evidence/fixed.png` is the compositor's whole decorated output. Its client PPM
hash matches the X11 reference a99548d578bd4ab7184a9297e1edec79f2b18770eba6814bf106fccffa055410.
`fixed-exclusive.png` is the exclusive compositor capture with PPM hash
1a950a14afb61410a74876917bc9d461c7c7c6dd6c231fe1429db5a57566e879. The
capture script uses grim on the compositor output. The reference script crops
by reported Sway geometry, expands the handoff PBM, and checks every RGB byte.
The exclusive reference samples the native bitmap at destination pixel centers.
An initial Netpbm nomix resize differed at tile edges. Both checks are retained.
`*.tree.json`, `*.output.json`, `*.protocol`, histograms and PPM digests
accompany the screenshots. `fixtures/` under `evidence/` contains the two
original CPU oracle files verified against the published checksums from
3dd5f11fabb4b08cce2a12f2ef8109a277b35380, child of a580e70a.
The offscreen oracle was outside this window-system run.

The NVIDIA ICD returned `vkCreateWaylandSurfaceKHR failed: VK_ERROR_OUT_OF_HOST_MEMORY`
on Pixman. A separate headless GLES compositor initialized NVIDIA EGL and the
3090, then failed to allocate its output buffer with
`DRM_IOCTL_MODE_CREATE_DUMB failed: Permission denied`. Hardware Wayland
pixels, hardware Wayland timings and physical scanout remain unverified.
ASan address and TSan runs completed on software Vulkan. Unfiltered LSan exited
1 with 512 bytes during physical-device enumeration in an unloaded module.
Preloading the Mesa ICD through exit yielded 0. Source-level UBSan was
unavailable. The journal and `perf.*` files give the checked 30-frame
parent/candidate process measurements, hardware, concurrency and sample counts.

## Open or reproduce

On an equipped Linux x86-64 Wayland desktop, run
`./run_linux/open_wayland --frames 220`. `./run_linux/open_x11 --frames 220`
selects the original X11 library. The packet includes the exact SDL binaries used
in the tests. The Wayland library requires libgbm, libwayland-client,
libwayland-cursor, libwayland-egl, libxkbcommon, and a Vulkan-capable Linux runtime.
The two launchers passed from the staging packet on host 12. The Linux ELF SHA-256
is e0e4c6066e01dbd636e7da5a89a31103ef7629a4a526d2d2ae0fd227745638eb.

The archived scripts use Bash and the worker's original absolute paths. For a
fresh replay on host 12, use a new directory or adjust the common prefix before
running the following steps. The local inputs are /tmp/tower12/sysroot,
the 65015b16 src/ and owner/ directories, and the time tool in
/tmp/sdk-app-de888912/tools/usr/bin. Keep existing checkouts and evidence intact.

1. Place the contents of commands/ under /tmp/wayland-a90bc127. Create private
   debs/, sys/, runtime/ and evidence/ directories there. Run `bash deps.sh`,
   `bash sdl-inputs.sh` and `bash build.sh`. These extract Debian packages
   in the private root, verify the SDL source archive and build SDL. The build
   script includes the linker-name symlink needed by this sysroot.
2. Clone /tmp/present-65015b16/src on local main into src/. Fetch wayland.bundle
   and merge FETCH_HEAD with --ff-only. Run `bash towerbuild.sh`,
   `bash checks-build.sh` and `bash oracle-build.sh`. `evidence/replay.log`
   records an independent bundle replay, fresh build, ELF byte comparison and
   successful exclusive run.
3. In a separate shell run `bash compositor.sh`. Wait for runtime/wayland-1.
   Run `bash enum-build.sh`. For parent
   captures run `bash cases.sh resize` and `bash cases.sh undecorated --undecorated`
   with TEST_APP unset. For the original negative receipt, source client.env and run
   `"$app" --exclusive 1280 800 60000 1001 --frames 1 >evidence/refusal.stdout`
   and check for exit 1. Then run `bash final-cases.sh`, which compares this stdout.
4. On the existing host 12 X11 desktop run `bash x11.sh` and
   `bash x11-desktop.sh`, then `bash pixels.sh`, `bash measure.sh`,
   `bash stress.sh`, `bash san-build.sh` and `bash san-run.sh`. The returned
   statuses and raw logs distinguish normal completion, sanitizer findings and
   host capability failures. Stop the private compositor after collection.
