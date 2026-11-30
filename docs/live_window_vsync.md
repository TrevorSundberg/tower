# Window controls in the desktop Vulkan sample

Run `./open` for the castle or `./open_fragment` for the checked vertex and
fragment shaders. Focus the game window and press **V**. FIFO (VSync) changes
to IMMEDIATE. From IMMEDIATE or another launch mode, V selects FIFO. Holding
the key makes one request. Alt+Enter retains its fullscreen behavior.

Press **B** in the focused, floating window to hide or show its frame. Release
the key before pressing again. The sample keeps the client size and requests
its previous position if the window manager moves it. **Alt+Enter** enters
fullscreen and restores the chosen windowed style. B has no effect while
fullscreen, maximized or minimized. `--undecorated` starts without a frame.

The game reports `effective_window_mode` (0 decorated, 1 borderless, 2
desktop fullscreen, 3 exclusive). A live border request that
disagrees with the observed style prints `ungranted_window_mode`. If an SDL
call failed but the sampled style matches, the game prints `unconfirmed_window_mode`.
On mapped X11 windows the sample checks the frame insets SDL exposes.
SDL3 reports zero insets while its borderless flag is set, even if the WM
draws its own frame. The game identifies this result as SDL-reported.
Other video backends report SDL's window mode. The WM controls placement.

`--present-mode ID` still selects the initial swapchain mode. For example,
`./open_fragment --undecorated --present-mode 0` starts borderless in
IMMEDIATE when the surface supports it. FIFO is 2 and is the default.
Use `--desktop` for desktop fullscreen or `--exclusive W H HZ_NUM HZ_DEN`
for a particular timing. An unavailable launch mode remains a startup error.
A live request for an absent mode prints `refused_present_mode` and
`retained_present_mode` and continues on the current mode. A successful
swapchain creation prints its `present_mode`. Compositors and displays
control physical scanout.

## Rebuild the package window on Linux x86-64

From the extracted `Tower shaders` directory, with LLVM 19 tools, GNU
x86-64 binutils, libc development objects, libatomic, a Vulkan loader and
the SDL video dependencies in DEPENDENCIES.txt, run

```sh
sha256sum --quiet -c SHA256SUMS
PATH=/usr/lib/llvm-19/bin:$PATH ./rebuild_window
sha256sum --quiet -c SHA256SUMS
./open_fragment --present-mode 2
```

The second checksum check tests byte reproduction with matching tools and
link inputs. The build uses the packaged towerc, resources, window_source,
host runtime IR and SDL library. `SYSROOT` can name a Debian-layout target
root for the link inputs. The window rebuild leaves both shaders in place.
The evidence packet includes the compiler and library identities, raw Vulkan
traces and independent CPU pixel comparisons. Run `./check_vsync` in the
package to exercise the recording fixture without opening a display.
