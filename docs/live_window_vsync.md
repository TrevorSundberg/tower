# VSync in the desktop Vulkan sample

Run `./open` for the castle or `./open_fragment` for the checked vertex and
fragment shaders. Focus the game window and press **V**. FIFO (VSync) changes
to IMMEDIATE. From IMMEDIATE or another launch mode, V selects FIFO. Holding
the key makes one request. Alt+Enter retains its fullscreen behavior.

Press **B** in a focused floating window to toggle the frame. Release the
key before pressing it again. Alt+Enter restores the chosen floating style.
On Wayland, changing the frame can change the configured client size.
The sample fits its drawable to that size. The compositor chooses whether
to draw a title bar. Its policy can leave the window visually frameless
even when SDL reports a decorated window.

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
