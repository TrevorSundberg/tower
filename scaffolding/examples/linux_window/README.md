# Tower Vulkan Window for Linux x86-64

[Download the Linux x86-64 castle with the selected-display desktop fullscreen repair (1.3 MB)](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-vulkan-window-f1b0892a-linux-x64.tar.gz)

Extract the archive, open a terminal in the extracted directory and run `./open`. A white castle appears in a resizable window. Its background changes color every 1.6 seconds. Close the window to quit. Use `./open --frames 120` for a bounded run.

Press **Alt+Enter** to toggle fullscreen. In a focused floating window,
press **B** to toggle its border. The download requires glibc 2.34 or
later, GBM and libatomic. The packaged launcher returned exit status 1 when Weston
disconnected after presentation.

The package includes SDL 3.2.24 with native Wayland and X11 support. It uses the desktop's Vulkan loader, installed graphics driver and display libraries. The device must support Vulkan 1.3, dynamic rendering and presentation on the active display. See `DEPENDENCIES.txt` for the Linux ABI and libraries. Run `sha256sum -c SHA256SUMS` to check the extracted files.

On a Wayland desktop the launcher asks SDL to try Wayland first and then X11. On an X11 desktop it tries X11 first. The first line of a successful run names the selected SDL driver. The program also prints the Vulkan surface extension, adapter, driver, mode and frame count. FIFO (2) is the default. SDL's explicit driver hints work normally, including `SDL_VIDEO_DRIVER=x11 ./open` and the older `SDL_VIDEODRIVER` spelling.

| Command | Effect |
| --- | --- |
| `./open --desktop` | Fullscreen at the current desktop timing |
| `./open --list-display-modes` | Print each display's current timing, desktop timing and available exclusive timings, then exit. |
| `./open --adapter 1` | Select the second enumerated Vulkan adapter |
| `./open --present-mode 2` | Request FIFO explicitly |

An unavailable exclusive timing exits with a diagnostic. An unsupported presentation mode also fails. Third-party notices are in `licenses/`.

Run `./open --list-display-modes` on its own. Find the output you want and copy its `display_id`. For example, if ID 2 offers the timing below, either command starts the game on that display. Omit `--display ID` for automatic placement. List again after changing displays.

```sh
./open --display 2 --desktop --frames 120
./open --display 2 --exclusive 800 600 60000 1000 --frames 120
```

The last two numbers give the refresh rate as a fraction in Hz. Omit `--frames 120` to play until you close the window. On Wayland the compositor can scale the drawable to its output. On TigerVNC, choose the current desktop timing because switching to another cannot reliably restore that desktop.

On an NVIDIA-backed Sway virtual output, the earlier `b111f81d` package listed one timing,
640×400 at 60 Hz. The exclusive window covered that output, and the desktop
returned after the game exited. [Capture and timing checks](../../../docs/temporal-opcode-research-journal.md#exclusive-timing-of-the-packaged-castle-on-nvidia-wayland)

In desktop fullscreen (`./open --desktop`), the same `b111f81d` window
kept presenting as Sway changed its virtual output from 640×400 to
912×517 and back at 60 Hz. The castle recentered at each size and the
original desktop returned after exit.
[Live resolution-change evidence](../../../docs/temporal-opcode-research-journal.md#live-resolution-changes-on-a-fullscreen-wayland-output)

### Reproduce the Linux game archive

Use `./bin/tower_vulkan_window` from rendering job
`747b14c9-c6fd-4b3c-9f04-85df8d069f2a` (receipt SHA-256
`9ea3df7ed22fc3ab22386d0ef561cf21b1f1218f7dbb9bb182a4663d3a2e128c`).
The producer built the ordinary game at `f1b0892a` with the checked-in
x86-64 bootstrap, LLVM 19 and SDL 3.2.24. The previous archive supplies the
launcher, SDL, ABI notes and licenses. From the repository root, use Bash,
GNU tar, gzip, findutils and coreutils, and supply a fresh output filename.
[Recover the previous archive](../../../docs/archived-inputs.md#recover-a-single-file) first.
[Game build and link commands](https://github.com/TrevorSundberg/tower/blob/f1b0892a07d806876cc478d816f89ec5e6181fa5/scaffolding/examples/tower_vulkan_window.md#build-and-open)

```sh
scaffolding/examples/linux_window/package_display_modes.sh \
    /path/to/bin/tower_vulkan_window \
    distributions/tower-vulkan-window-b63a32f8-linux-x64.tar.gz \
    ./tower-vulkan-window-f1b0892a-linux-x64.tar.gz
```

| File | SHA-256 |
| --- | --- |
| `tower-vulkan-window-f1b0892a-linux-x64.tar.gz` (1,297,978 bytes) | `e4e4a86d2802a367eb1537ec57c003a2f54d01f2bff499cb38abfe0e182ca3a4` |
| `tower_vulkan_window` | `9f3e1f2b5034ad8539f98a23d593b2bae79b3e0f13db30e0b917c93ddad1816c` |
| `lib/libSDL3.so.0` | `a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf` |

On two virtual Sway outputs, the first visible frame from `./open --display 1
--desktop` matched the settled 1600×1000 castle on the selected output.
The focused primary kept its desktop throughout the capture.
[Extracted-package captures](../../../docs/temporal-opcode-research-journal.md#desktop-fullscreen-from-the-relocated-linux-castle)

[Previous archive and ad2b4b0f recipe](https://github.com/TrevorSundberg/tower/blob/c79d00c96d55c7c80b8328c464ce927307883404/scaffolding/examples/linux_window/README.md#reproduce-the-linux-game-archive)

### Reproduce the earlier 5824adeb archive

Use the rendering evidence packets from jobs `191ce3a0-08fa-4f20-adc5-8d8142bcf152`
and `9f88ff3c-82fe-4393-bf9d-2b31ef6ca3f2`, in that order. From the Tower
repository root on Linux, supply their paths and a new output filename.

```sh
scaffolding/examples/linux_window/package_game.sh \
    /path/to/191ce3a0-evidence.tar.gz /path/to/9f88ff3c-evidence.tar.gz \
    ./tower-vulkan-window-linux-x64.tar.gz
```

The recipe uses Bash, GNU tar, gzip, findutils and coreutils. It checks the
sealed game and historical archive hashes, retains the launcher, dual-backend
SDL and notices, and regenerates the extracted file manifest. The archive
for published game sources at `5824adeb` has SHA-256
`b6ea92cce51b12a91f20e74f3f84d36283c25564ac6009deb7c943945b03b5f5`.
The [commit-pinned archive](https://raw.githubusercontent.com/TrevorSundberg/tower/6c6b5e80bb2d364323cd10c2c24c30c2442ab0ae/downloads/tower-vulkan-window-5824adeb-linux-x64.tar.gz) has the same digest.

### Returning from fullscreen on Weston

On Weston 10.0.1 with the libdecor 0.1.1 Cairo plugin, leaving fullscreen
can close a previously maximized game window. The plugin includes the
24-pixel title bar twice in the restored geometry. Weston reports
`xdg_wm_base` error 4 and disconnects the client. The repaired game
prints `wayland_display_error=71` for this protocol error and exits 1.
Earlier builds could exit 0 before their requested frame count. Closing a
healthy window normally still exits 0. [Wayland disconnect fix](https://github.com/TrevorSundberg/tower/commit/4ef73f5673af3bc1e2051b97f231644ee928965e)

On this configuration, launch with `SDL_VIDEO_WAYLAND_ALLOW_LIBDECOR=0 ./open`
to use SDL's direct xdg-shell path without the Cairo title bar. On Mesa
llvmpipe the same window returned to its maximized 1280×768 drawable and
then recovered its earlier 511×293 floating size when unmaximized.

To keep Cairo decorations on this Weston desktop, the tested x86-64 pair
is Ubuntu Jammy's `libdecor-0-0` and `libdecor-0-plugin-1-cairo`, both
`0.1.0-3build1`. With the original Linux archive (SHA-256 starts with
`aa2721be`), focus the maximized window and press Weston's **Super+Shift+F**
once to enter fullscreen and again to leave. On a 1280×800 output this
restored the 1280×744 client and its 24-pixel title bar. Unmaximizing
restored the earlier 511×293 client size. Weston chose its position.

The original game handles only the quit event. A later executable
(SHA-256 starts with `d55aa7e9`) also handled **Alt+Enter** for the same
round trip with the original launcher and packaged Wayland/X11 SDL.
Both runs used Mesa llvmpipe and loaded the Jammy pair from a private
directory. The upstream 0.1.0 Cairo plugin
uses the incoming window state when subtracting the title height.
[Upstream source](https://gitlab.freedesktop.org/libdecor/libdecor/-/blob/3ec3fadd59a21835079fbb3046d2bec6c649d6fa/src/plugins/cairo/libdecor-cairo.c)

With the downloadable game's executable and the same Jammy pair, **B**
removed and restored the 24-pixel Cairo title bar and shadow on a floating
511×293 client. The client kept its size and position. With the border
off, **Alt+Enter** entered 1280×800 fullscreen. Pressing it again restored
the borderless 511×293 client. A final **B** restored the original title.

For a process-local trial on a compatible Linux desktop, extract the two
amd64 packages into the same private directory. From the game directory
run the following, substituting the absolute path to that extraction.

```sh
decor=/absolute/path/to/extraction/usr/lib/x86_64-linux-gnu
LD_LIBRARY_PATH="$decor${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
LIBDECOR_PLUGIN_DIR="$decor/libdecor/plugins-1" ./open
```

The Jammy core package requires glibc 2.34 and Wayland client 1.20 or
later. The plugin also uses Wayland cursor, Cairo, GLib, Pango/PangoCairo
and D-Bus. An earlier run also verified the pair at their normal install
paths using a Wayland-only build of SDL 3.2.24.
[Ubuntu package files](https://archive.ubuntu.com/ubuntu/pool/main/libd/libdecor-0/)
