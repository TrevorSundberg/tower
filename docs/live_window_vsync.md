# Window controls in the desktop Vulkan sample

Run `./open` for the castle or `./open_fragment` for the checked vertex and
fragment shaders. Focus the game window and press **V**. FIFO (VSync) changes
to IMMEDIATE. From IMMEDIATE or another launch mode, V selects FIFO. Holding
the key makes one request. Alt+Enter retains its fullscreen behavior.

Press **B** in the focused, floating window to hide or show its frame. Release
the key before pressing again. On X11 the sample waits up to 120 ms for SDL
to report the requested frame style, then requests the saved client origin
again and restores the client size if it changed. A timeout reports the
ungranted mode and leaves placement to the WM. Wayland uses the size from
the compositor's configure. **Alt+Enter** enters fullscreen and restores the
chosen windowed style. B has no effect while fullscreen, maximized or
minimized. `--undecorated` starts without a frame.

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

## Win64 owner replay

Extract `tower-live-v-win64.zip` and run `"Open Shader.cmd"` from Command
Prompt inside `Tower VSync`. The default draws the packaged Tower shader
bands. Hold V past the keyboard repeat delay, release it, then press it
again. On a surface offering both modes, expect FIFO (2), IMMEDIATE (0)
and FIFO (2). Resize the client, use Alt+Enter twice, and check its restored
position and size. Close the window to read the complete log. A bounded
startup check is `"Open Shader.cmd" --frames 120`.

Host 2 qualified the Win64 PE through Wine 8 on an RTX 3060. Its surface
offered IMMEDIATE. A separately built capability recorder exercised refusal
while the same GPU continued presenting on FIFO. For native Windows signoff,
repeat the focused key and geometry checks on WDDM and retain the Windows
loader, SDL DLL, adapter and driver identities. Capture create-info modes,
successful presents per handle, retirement order and full client pixels
against the packaged evidence oracle. See the
[host 2 journal](temporal-opcode-research-journal.md#win64-focused-v-on-the-integrated-sdl-window).


### Minimize and restore under Wine

The Win64 shader window kept its IMMEDIATE swapchain after a minimize and restore on Wine 8 with an RTX 3060. Five frames finished during each minimize transition. Once the window was hidden, the Vulkan trace showed no acquire, submit, present or fence wait across two intervals of about 2.09 seconds. Restoring the window returned the same 511×293 client to (126, 100). Its pixels matched the frame captured before minimize. Closing the minimized window released the swapchain and exited successfully without restoring it. Native Windows and WDDM still need a run. [Trace and replay details](temporal-opcode-research-journal.md#fractional-wayland-buffers-and-win64-minimize-and-restore)

### Alt+Tab in Win64 fullscreen modes

With Wine 8 on an RTX 3060 Laptop GPU, Alt+Tab moved focus to Notepad.
In SDL exclusive mode at 800×600 and 60 Hz, the game minimized, the
virtual desktop returned to 1280×800, and the Vulkan trace showed no
acquire, submit, present or fence wait for 1.667 seconds. In desktop
fullscreen at 1280×800, the game stayed visible and issued 44 successful
presents during the 1.665-second background sample.

Alt+Tab back resumed on the same window and swapchain in each case.
Releasing V while Notepad held focus left the game on IMMEDIATE. The next
fresh V selected FIFO once. Alt+Enter restored the 511×293 client and
its reference image. Native Windows display behavior still needs a WDDM
run. [Source, GPU traces and pixel checks](temporal-opcode-research-journal.md#win64-exclusive-fullscreen-focus-and-desktop-fullscreen)
