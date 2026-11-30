# Tower Vulkan Window

This Linux x86-64 sample opens a resizable 720×450 window, draws a white castle and changes its background every 1.6 seconds. Close the window to quit. The sample records rectangle clears inside a Vulkan dynamic rendering pass. It needs SDL 3.2+, a Vulkan loader, a Vulkan 1.3 device with dynamic rendering, and a native display that supports presentation. [Sample source](tower_vulkan_window.tower)

The macOS package builds the same sample for Intel and Apple silicon with SDL3 and MoltenVK. [Mac app, launch instructions and native checks](macos_window/README.md)

## Run the Linux package

Extract the Linux x86-64 archive, enter `tower-vulkan-window` and run `./open`.
The bundled SDL library supports Wayland and X11. The launcher selects the
desktop backend and respects an explicit SDL driver choice. The package requires
a Vulkan 1.3 display driver with dynamic rendering. [Desktop package instructions](linux_window/README.md)

The [vertex-color sample](shader_vertex_color/README.md#display-the-two-configurations-on-linux)
has a separate Linux download. It draws two triangles and swaps their colors
when you press **C**.

## Run a Tower fragment shader

The Linux fragment example draws vertical bands from an exported Tower function.
From its extracted package run `./open_fragment`. Edit `color.tower` and run
`./rebuild_fragment` to see the new colors. [Source, commands and shader interface](shader_fragment/README.md)

## Build and open

Run in Bash from the repository root with LLVM 19, glibc development files, libatomic, SDL3 and the Vulkan loader installed. The executable exports an ordinary OS main that accepts command-line arguments. Link that entry with the public bootstrap's host runtime. Set `SDL3_LIBRARY` to an absolute path when using a private SDL build. On a host with an extracted system SDK, set `TOWER_SDK_ROOT` and put its tools and libraries on the search paths.

```bash
set -euo pipefail
sdk=${TOWER_SDK_ROOT:-/}
lib=${sdk%/}/usr/lib/x86_64-linux-gnu
tc=$PWD/bootstrap/linux-x64/towerc
out=$PWD/build/native_window
mkdir -p "$out"
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
opt-19 -passes=internalize,globaldce \
  -internalize-public-api-list=tower_allocate,tower_deallocate,tower_strict_float_binary,tower_strict_float_from_integer,tower_trap \
  bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$out/runtime.bc"
llc-19 -relocation-model=pic -filetype=obj "$out/runtime.bc" -o "$out/runtime.o"
build_entry() {
    "$tc" "$1" --emit object --jobs 1 --target x86_64-linux-gnu \
      --foundation "$PWD/scaffolding/foundation.tower" -o "$out/$2.o"
    "$tc" --link-executable "$out/$2.o" --link "$out/runtime.o" \
      --link "$lib/libvulkan.so.1" --link "$lib/libatomic.so.1" \
      --link "${SDL3_LIBRARY:-$lib/libSDL3.so.0}" --sysroot "$sdk" -o "$out/$2"
}
build_entry scaffolding/examples/tower_vulkan_window.tower tower_vulkan_window
"$out/tower_vulkan_window"
```

Press Alt+Enter to switch between the current window and desktop fullscreen. With `--exclusive W H HZ_NUM HZ_DEN`, Alt+Enter returns to the granted exclusive timing. Returning to windowed mode restores its position, size and decoration.

Press **V** in the focused SDL window to toggle between FIFO and IMMEDIATE presentation. If the surface lacks the requested mode, the sample reports it and keeps presenting in the current mode. [VSync controls and recording test](../../docs/live_window_vsync.md)

For a bounded run, use `--frames 120`. Select an enumerated physical device with `--adapter INDEX`. FIFO is the default. `--present-mode ID` requests a specific Vulkan mode. The program prints every advertised ID and exits 1 if the request is unavailable. Immediate, mailbox, FIFO and relaxed FIFO have IDs 0 through 3 respectively.

To request FIFO latest-ready, use `--present-mode 1000361000`. The surface must offer that mode and the device must expose its KHR or EXT extension and feature. On a Linux Quadro RTX 6000 with driver 615.71.10, the X11 perspective window presented 300 frames in this mode across a resize. The desktop captures matched the FIFO reference before and after the vertex edit and after resizing. [Quadro trace and captures](../../docs/temporal-opcode-research-journal.md#fifo-latest-ready-presentation-on-the-quadro-x11-surface)

On an RTX 5060 Ti with driver 570.169, the tested X11 surface offered FIFO and immediate. The explicit latest-ready request printed `requested present mode unavailable` and exited before swapchain creation. Default FIFO presented the perspective triangle through resize. [Refusal trace and pixel checks](../../docs/temporal-opcode-research-journal.md#fifo-and-latest-ready-refusal-in-the-linux-perspective-window)

| Command-line option | Requested window state |
| --- | --- |
| Default | Decorated, resizable window |
| `--undecorated` | Resizable window with decorations removed |
| `--desktop` | Borderless fullscreen at the desktop timing |
| `--display ID` | Start `--desktop` or `--exclusive` on this listed SDL display |
| `--exclusive W H NUM DEN` | Fullscreen at an enumerated resolution and rational refresh in Hz, e.g. `--exclusive 1920 1080 60000 1001` on a display advertising that timing |

To find a timing, run the source-built executable with `--list-display-modes` as its sole argument. It prints the SDL driver and each display's ID, name, current and desktop timings, and fullscreen offers in SDL order. Choose a `display_id` and copy an entire `--exclusive` line from that display’s offers. For example, if display 2 lists the timing below, either command targets that output:

```sh
"$out/tower_vulkan_window" --display 2 --desktop --frames 120
"$out/tower_vulkan_window" --display 2 --exclusive 800 600 60000 1000 --frames 120
```

Omit `--display` to let SDL choose the startup display. Supply it once, with a nonzero decimal ID. Windowed starts use normal window-manager placement. SDL assigns IDs during video initialization. After a display or session change, list again and check the name and offers. The game checks whether the ID exists at launch. Vulkan adapter indices are independent, so either command can also take `--adapter INDEX`.

Exclusive offer dimensions are pixels. The last two integers preserve SDL's refresh fraction in Hz. An unspecified refresh prints as `0 0`. A display with no fullscreen offers reports `mode_count=0`. Listing opens no window and exits before setting a mode or starting Vulkan. On Windows use `tower_vulkan_window.exe --list-display-modes`. From a rebuilt macOS bundle run `"./Tower Vulkan Window.app/Contents/MacOS/TowerVulkanWindow" --list-display-modes` in Terminal.

Use `--exclusive 1920 1080 0 0` to take the first 1920×1080 timing in SDL's preferred order on the selected display, or on the window's current display with no explicit ID. A specified refresh must match exactly as a fraction. Either both rate fields are zero or both are positive. The selector retains the chosen display ID and timing and checks them after SDL synchronizes the window. SDL or window-manager refusal exits 1. [Display-mode matching policy](../library/graphics/display_mode.tower)

An explicit launch reports `requested_display_id`, the granted `display_id`, effective mode, logical window size, drawable pixels and SDL's current output mode and refresh. For `--display ID --exclusive` on Wayland, the source-built game requests the selected output before presenting its first buffer. On two virtual Sway outputs the first visible castle filled the secondary in six launches, and the primary kept its desktop pixels throughout. Placement and keyboard focus are compositor decisions. The `b63a32f8` Linux download shows the earlier one-frame flash. [Startup comparison](../../docs/temporal-opcode-research-journal.md#placing-the-first-exclusive-wayland-frame-on-the-selected-output)

SDL uses the requested position for desktop fullscreen even when the compositor refuses floating placement. After mapping, the game allows two seconds for presentation feedback and output association when confirming a selected Wayland display. An unavailable ID or timing, a rejected mode or a different granted display exits 1. Alt+Enter continues to use the window's current output after startup.

On a two-output Sway desktop, moving the floating window from the 2× display to the 1× display and pressing Alt+Enter moved fullscreen to the 1× display. A second press restored the resized client to the same position and size. Both desktop fullscreen and a shared 800×600 exclusive timing passed on software Vulkan. [Wayland captures and restore checks](../../docs/temporal-opcode-research-journal.md#returning-to-a-floating-window-after-a-selected-display-fullscreen-launch)

If the window moves to a display that lacks the requested exclusive timing, pressing Alt+Enter closes the game with status 1 and prints `requested exclusive resolution and refresh unavailable`. For example, the secondary display offered 1600×900 at 60 Hz and the primary did not. After the move to the primary, the game refused re-entry before requesting fullscreen. Both desktops returned to their pre-launch state. [Wayland refusal trace](../../docs/temporal-opcode-research-journal.md#exclusive-fullscreen-re-entry-after-moving-to-an-output-without-the-requested-timing)

At scale 2 a 1600×1000 compositor output can give an 800×500 logical desktop and a 1600×1000 drawable. An 800×600 exclusive drawable can be scaled to that same output. The SDL and compositor observations describe software-visible state. Physical scanout timing requires separate measurement.

`window_state` returns the current display ID, logical geometry, drawable pixel size, minimized flag, decorations through the effective mode, and current and desktop timing. `window_set_mode` checks the effective state after SDL synchronizes with the window manager. The caller can save the floating window mode and request it again when leaving fullscreen. SDL restores the floating geometry. On X11 outputs named `VNC-*`, Tower refuses a different exclusive timing before requesting the transition. This backend lost the SDL display identity and original desktop timing on TigerVNC with SDL 3.2.24 and 3.4.20. Exclusive mode at the current timing works. [Native window operations](../library/graphics/native_window.tower)

## Presentation contract v1

1. The SDL3 sample initializes video, creates one window with `native_vulkan_window` and uses `sdl_open_surface` to create the instance and surface for that window. The Vulkan library borrows the pair with `present_attach_surface(instance, surface, adapter, &device)`. An existing native window owner can supply its own pair. [SDL-independent entry and C ABI](../library/graphics/vulkan/presentation_c.md) The device enables swapchain support and the advertised portability subset. When SDL requests portability enumeration the instance sets its enumeration flag.
2. Give one owner exclusive use of the returned graphics and present queues and the primary command buffer. Both queues use index zero. When the families differ, create both queues and share the swapchain images concurrently between these two families. Start with an empty `WindowSwapchain`. Its image handles are borrowed from the driver. The owner creates the views, two pointer tables and one reusable fence.
3. The window owner polls events and supplies a `PresentDrawable` containing physical pixels and a display token. The SDL3 adapter derives it from the effective window state. Call `present_frame` for a clear or `present_frame_with` to record additional commands. The typed callback borrows its command buffer within an open color rendering pass. Keep callback resources live through submission completion or failure cleanup. Tower checks surface usage, format/color-space pair, extent, image counts, composite alpha and presentation mode. A display or drawable change rebuilds the swapchain.
4. One frame proceeds at a time. A finite acquisition timeout returns control to the event loop. On acquisition the host waits for the acquire fence, discards the old color contents, transitions to color attachment, runs CLEAR/STORE and the callback, then transitions to presentation layout. The host waits for the graphics submit fence before issuing present. No pending render command or presentation semaphore is reused. A successful present means the driver accepted the request. Screen pixels require observation from the window system.
5. `Presented` counts a frame. `Retry` requests another event-loop iteration after setup, timeout or an out-of-date chain. A suboptimal acquisition still consumes its image and a suboptimal presentation schedules replacement. `Suspended` stops acquisition on minimize or zero drawable extent. `Failed` is terminal for that owner until release. Release the swapchain first, including after a partial acquisition of resources. The owner drains the device before destroying views, fence and swapchain. Then call `present_close_device`. The sample next calls `sdl_close_surface`, restores the floating window as needed, destroys the window and releases SDL video. An external owner controls the lifetime of its own surface, instance and window. [Swapchain implementation](../library/graphics/vulkan/swapchain.tower)

### Repeat the checks

Run the shared policy tests from the repository root.

```bash
bootstrap/linux-x64/towerc --test scaffolding/library/graphics/display_mode.tower --jobs 1
```

Using the build function above, run the following on an X11 desktop with a window manager. The test exercises an alternate resolution when supported, so the display must offer one for that case.

```bash
build_entry scaffolding/library/graphics/vulkan/presentation_checks.tower presentation_checks
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation \
VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT \
  "$out/presentation_checks"
"$out/tower_vulkan_window" --present-mode 512 --frames 1
```

The first command exits zero with `window transitions, presentation and restoration passed`. The final command is a negative control and exits 1 with `requested present mode unavailable` on the recorded drivers. The check observes actual SDL minimize and resume. It supplies zero width separately. Both GPU runs exercised real resize invalidation. The host packet also records a live move between two logical outputs, an independent window-manager close and four single-result WSI injections.

Host 12 used Linux X11, Openbox and TigerVNC for the displayed captures. On each adapter the sample presented 370 frames. Each 720×450 screen capture contained 34,200 white castle pixels and 289,800 background pixels. Every RGB channel matched a separately scaled and padded bitmap in both color phases. No physical monitor scanout was measured.

| Adapter | Driver, Vulkan API | Images in FIFO | Background phases (RGB) |
| --- | --- | ---: | --- |
| NVIDIA GeForce RTX 3090, discrete hardware | NVIDIA 565.57.01, 1.3.289 | 3 | (32,159,191), (223,96,32) |
| Mesa llvmpipe, CPU software | Mesa 22.3.6, 1.3.230 | 4 | Same two pixel captures |

The SDK base is Tower `d5b5de138311d0f222e3c8b21c5d2a23cc76e523`. Its journal records the Draw contract at `7be8d020b07454789195427588712c72ee465637`. This worker verified the Tower fixture source at `3dd5f11fabb4b08cce2a12f2ef8109a277b35380`, the direct child of compiler base `a580e70af42e67d5309c4121737fa9e21652a9dd`. The base itself lacks those two fixture files. The existing offscreen path still clears 2×2 RGBA8 to (17,34,51,255), waits for its fence and reads the two top-to-bottom rows at offsets 4 and 16 of a 32-byte guarded destination. With pitch 12 and a 20-byte span it preserves the guards and rejects short pitch, span and source. The active-byte SHA-256 remains `f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88`. Display RGB and offscreen RGBA readback are separate observations. [Offscreen contract and commands](../library/graphics/vulkan/readback_v1.md)

The Linux evidence covers a single graphics/present queue family. Native Windows, macOS/MoltenVK, physical multi-monitor and split-family presentation remain unverified. Other graphics backends and the Draw application were outside this run. [Worker measurements and sanitizer results](../../docs/temporal-opcode-research-journal.md#native-sdl3-window-and-vulkan-presentation-on-host-12)

### Native Wayland

Record the screenshot schedule when investigating repeated fullscreen swapchain replacements. On a headless Sway output using an RTX 3060 Laptop GPU, four live `grim` captures triggered four `VK_SUBOPTIMAL_KHR` presents at a fixed resolution. The same happened when the output changed resolution and returned. Each suboptimal present led to a replacement at the same extent on the next frame. Both matched runs without live screenshots had zero such replacements. [Capture and quiet controls](../../docs/temporal-opcode-research-journal.md#matched-screencopy-and-quiet-runs-on-the-wayland-fullscreen-output)

Use an SDL3 build with the Wayland driver. The original host 12 Linux package bundled an X11-only SDL 3.2.24. On a Wayland session with a 1600×1000, 60 Hz output advertising the 1280×800 emulated mode, run the ordinary executable with each mode.

```bash
export SDL_VIDEO_DRIVER=wayland
"$out/tower_vulkan_window" --frames 220
"$out/tower_vulkan_window" --undecorated --frames 220
"$out/tower_vulkan_window" --desktop --frames 220
"$out/tower_vulkan_window" --exclusive 1280 800 60 1 --frames 220
"$out/tower_vulkan_window" --exclusive 1280 800 60000 1001 --frames 1
```

On host 12 the first four runs reported `wayland`, `VK_KHR_wayland_surface`, llvmpipe and `presented_frames=220`. The last returned 1 with `requested exclusive resolution and refresh unavailable` before creating a swapchain. Initial fullscreen uses one uncounted mapping frame. For an exclusive grant the drawable dimensions and output refresh identify the accepted SDL mode. The compositor's output query supplies the actual output timing. Sway scaled the 1280×800 buffer to 1600×1000 while retaining its 60 Hz output mode. Screencopy matched the castle reference across the full output. These observations cover a headless compositor and software Vulkan. Hardware Wayland presentation and physical monitor scanout remain open. [Geometry, pixel checks and driver results](../../docs/temporal-opcode-research-journal.md#mapping-the-native-wayland-window-before-fullscreen)

### Moving between Wayland outputs with different scales

The Tower window keeps its logical size across displays. The SDL3 presenter reads the drawable size in pixels to size the Vulkan swapchain. In the Linux shader kit at `dfa8a01a`, a 511×293 window moved between Sway outputs as follows.

| Window state | Logical size | Vulkan extent in pixels |
| --- | ---: | ---: |
| Windowed on the 1× output | 511×293 | 511×293 |
| Moved to the 2× output | 511×293 | 1022×586 |
| Alt+Enter on the 2× output | 1280×720 | 2560×1440 |
| Restored on the 2× output | 511×293 | 1022×586 |
| Moved back to the 1× output | 511×293 | 511×293 |

Each fullscreen exit restored the floating position on that output. All 405 Vulkan presentations matched the committed Wayland buffer dimensions, and all 9,007,076 client pixels across ten captures matched the shader at drawable resolution. Receipt `e4f5c409` used Sway virtual outputs and Mesa llvmpipe. A second run of this kit moved the same window from 1× to 150% and back. SDL received a fractional scale of 180/120. The 511×293 window acquired a 767×440 swapchain. After resizing to 613×347, the drawable was 920×521. Sway rounded the two edges of the client rectangle independently and displayed it in a 919×520 crop. Use the SDL drawable dimensions for rendering and the compositor rectangle for screenshot comparisons. All 477,880 pixels in that crop matched bilinear sampling of the rendered buffer.

Alt+Enter used the full 2160×1440 output and restored the 613×347 window at its original position. The final move back to the 1× output restored a 511×293 drawable. This test used Sway 1.10.1, Mesa software Vulkan and two virtual outputs. Hardware Wayland presentation and physical scanout remain open. [Fractional-scale and minimize verification](../../docs/temporal-opcode-research-journal.md#fractional-wayland-buffers-and-win64-minimize-and-restore)

### Window decorations

Press **B** in the focused, floating game window to toggle its frame. Holding
the key changes the style once. **Alt+Enter** restores the selected style
when you leave fullscreen. The Linux X11 test preserved the 511×293 client
and its position in both directions. Openbox also exercised a refused
decoration request while the game continued presenting. The window manager
controls the visible frame and placement. If its output was just removed,
press B again after the window appears on a surviving display. [Window controls and reported modes](../../docs/live_window_vsync.md)

### Removing the fullscreen output

When SDL reports that the window's display was removed, the game keeps
rendering from its current drawable dimensions while it waits for SDL to
associate the window with a surviving display. During that interval the
log prints `waiting for window display association`. In the two-output
Sway run, the next frame used the old 1.5× density and the following frame
used the new 1× density. Both matched the displayed pixel reference.

If the saved floating window’s output disappears while the game is
fullscreen, leaving fullscreen asks the compositor to place that window
again. The game releases its swapchain and hides and shows the same SDL
window. Sway restored the 511×293 client on the surviving output.
Removing an unrelated output preserved the original placement.

On Wayland, FIFO presentation requests a frame callback on the game's
surface before committing each buffer. While that callback is pending,
the event loop handles input, resize and close. A new swapchain can still
present its first buffer. The Wayland client library supplies the callback
and Vulkan fences still govern image and command completion. With Sway
configured to place the window wholly offscreen, the game processed Close
and exited within 43 ms on all four untraced trials. These runs used
virtual outputs and software Vulkan. [Reproduction and frame checks](../../docs/temporal-opcode-research-journal.md#wayland-window-placement-and-fifo-close-after-output-removal)

## Windows x64

[Download the Windows x64 castle (1.25 MB ZIP)](https://raw.githubusercontent.com/TrevorSundberg/tower/421c19a2b20c3a3b72533494fa5f19d31a6e6ed4/playground/examples/downloads/tower-vulkan-window-60c00e53-win64.zip)

Choose **Extract All**, open the `tower-vulkan-window` folder and launch `tower_vulkan_window.exe`. Keep `SDL3.dll` beside the game. This executable shares the Linux sample’s Tower castle and SDL3 window code. The display driver must supply the 64-bit Windows Vulkan loader and a Vulkan 1.3 device with dynamic rendering and presentation support. Press Alt+Enter to toggle fullscreen. Close the window or press Alt+F4 to exit.

The [Win64 display-mode package](https://raw.githubusercontent.com/TrevorSundberg/tower/cdc38cf95cbd091a9b3c2896ed1f82a00af8594c/docs/evidence/windows-display-modes.zip)
includes the castle game built from `a4586805`. From its extracted
`windows` directory, run `tower_vulkan_window.exe --list-display-modes`.
Copy one complete `--exclusive W H NUM DEN` line after the executable name
to launch at that timing.

On the Windows Server 2022 Hyper-V console, the game listed all 13 Win32
resolutions at 64 Hz. Using SwiftShader, it presented 480 frames at the
listed 800×600 timing and restored the 1024×768 desktop on exit. The
console observer verified the foreground client size and both castle colors.
[Native Windows run](https://github.com/TrevorSundberg/tower/actions/runs/46404290429)

Run these commands in Command Prompt from the extracted directory to save diagnostics. Each bounded run prints the adapter, driver, graphics and present queue families, surface modes, drawable dimensions, image count and completed frame count.

```bat
tower_vulkan_window.exe --frames 120 > fifo.txt 2>&1
echo %ERRORLEVEL%
tower_vulkan_window.exe --undecorated --frames 120
tower_vulkan_window.exe --desktop --frames 120
tower_vulkan_window.exe --exclusive 1024 768 0 0 --frames 120
tower_vulkan_window.exe --present-mode 0 --frames 120
```

Use a resolution offered by the current display for exclusive fullscreen. A rate of `0 0` picks the preferred timing for that resolution. Supply, for example, `60 1` for exactly 60 Hz. The sample reports unavailable modes and adapters and exits 1. Invalid arguments exit 2. For a missing SDL3.dll, extract the entire package together. For a missing vulkan-1.dll or unsupported Vulkan device, check the installed display driver and the adapter printed in the console. FIFO (2) is the default. Mode 1000361000 needs both the surface mode and the enabled FIFO latest-ready device feature. A compatibility loader can enumerate that mode while withholding the device extension. [Vulkan swapchain requirements](https://docs.vulkan.org/refpages/latest/refpages/source/VkSwapchainCreateInfoKHR.html)

For the Linux x64 cross-build, put LLVM 19 tools on PATH and set `MINGW_SYSROOT`, `MINGW_GCC_LIB`, `VULKAN_IMPORT_LIB` and `SDL3_ROOT` to absolute paths. `VULKAN_IMPORT_LIB` is the Win64 loader import library. `SDL3_ROOT` is the directory inside the official VC development ZIP containing `lib/x64/SDL3.lib`, `lib/x64/SDL3.dll` and `LICENSE.txt`. The build uses the published Tower Windows x64 runtime. Supply a fresh output directory to each build.

```bash
scaffolding/examples/build_vulkan_window_win64.sh "$PWD/build_win64_window"
scaffolding/library/graphics/vulkan/build_win64_presenter.sh "$PWD/build_win64_presenter"
```

Host 11 ran the PEs on Wine 8.0 with a Quadro RTX 6000 and driver 615.71.10. It observed the real mapped client on a private virtual desktop, checked all captured pixels, restored fullscreen timing and window geometry, and closed through the window manager. Native Windows/WDDM, physical scanout, mixed-DPI moves and different adapters remain open. [Host 11 results](../../docs/temporal-opcode-research-journal.md#win64-window-and-caller-owned-vulkan-surface-on-host-11)

### Caller-owned Win64 presentation

Extract the six-entry package and run `tower_vulkan_window.exe` for the castle.
`SDK/win32_owner.exe` presents red and green on one HWND and surface.
`SDK/six_entry_client.exe` presents a white marker on a swapchain supplied by
the client. It tries FIFO and then IMMEDIATE and requires both surface modes.
The DLL exports the selector at ordinal 5 and the one-wait present call at
ordinal 6. The caller supplies the queue, acquired index and the selected
image's ready semaphore. It retains these resources until presentation consumes
the wait. The example reacquires the image and waits on its acquire fence
before reusing the semaphore. [Win64 qualification](../../docs/temporal-opcode-research-journal.md#six-entry-win64-presenter-qualification)
