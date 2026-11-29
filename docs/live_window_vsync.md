# Window controls in the desktop Vulkan sample

Run `./open` for the castle or `./open_fragment` for the checked vertex and
fragment shaders. Focus the game window and press **V**. FIFO (VSync) changes
to IMMEDIATE. From IMMEDIATE or another launch mode, V selects FIFO. Holding
the key makes one request. Alt+Enter retains its fullscreen behavior.

On an Apple silicon macOS 15.8.2 guest, the decorated game window started
in FIFO, switched to IMMEDIATE on the first **V** press, and returned to
FIFO on the next fresh press. SDL recorded a repeat while the key was
held. The game kept presenting in IMMEDIATE through that repeat and the
release. All ten compositor captures showed the expected shader colors
in the same 720×450 drawable. The run used MoltenVK 1.4.2 and the Apple
Paravirtual display. Physical scanout and variable refresh were unmeasured.
[Native Mac run and captures](https://github.com/TrevorSundberg/tower/actions/runs/46307578393/job/141486349087)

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

### Native Windows transition check

The sealed Tower game passed all six phases on Windows Server 2022 with
SwiftShader and a 1024×768 Hyper-V display. A single foreground window
kept presenting through both border changes and desktop fullscreen.
Leaving fullscreen restored the decorated 511×293 client at (80, 90).
Exclusive display-mode changes and vendor GPU presentation have separate
qualification requirements. [Native run and raw measurements](https://github.com/TrevorSundberg/tower/actions/runs/46286239497)

The check runs when its inputs change on main. To repeat it manually,
dispatch `windows_transitions.yml` on the reviewed main revision, or run
the following in native x64 PowerShell 7.4+ on a visible desktop. Use a
fresh report path and allow the game to keep keyboard focus.

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -Report windows-transitions
```

The job checks the sealed game archive and stages the existing process-local
SwiftShader distribution. It starts the ordinary castle, resizes its client
to 511×293, sends B twice and Alt+Enter twice, then requests WM_CLOSE.
Each step must reach its native style and rectangle and show a newly
presented castle background within ten seconds. A changed color beside a
white tile at the expected physical coordinates distinguishes a fresh frame
from one left on screen during a stalled resize. The observer has an
80-second deadline. The game also has a frame cap.

Read `windows-swiftshader-window-transitions` for both exits, raw streams,
DLL paths and hashes, selected adapter, session metadata and the six
client/swapchain pairs in `drawables.stdout`. In `probe.stdout` phases 0–5
are initial, resized, borderless, decorated, desktop fullscreen and
restored. Rectangles use exclusive right/bottom edges in physical screen
coordinates. The foreground HWND must be the game. WTS client protocol
2 means RDP and 0 means console. The pixel samples cover the Windows
desktop available to the runner. Physical scanout and exclusive mode
ownership need separate evidence.

The same job then runs the exclusive check on its leased desktop. The observer
joins SDL's primary display to its Win32 device name through the HMONITOR and
checks the game HWND against that device. It saves the original DEVMODE and
enumerates the native and SDL mode lists before starting the game. It prefers
an offered smaller resolution, then a refresh change at the desktop resolution,
then a larger or mixed-dimension mode. When SDL offers only the desktop timing,
the report identifies that limit. A request for 1×1 at 60/1 Hz must be absent
from the offers and exit 1 with the game's unavailable-timing diagnostic.

In the artifact, read `exclusive/modes.stdout` for the offers and the exact
`request=W H HZ_NUM HZ_DEN`. Read `exclusive/probe.stdout` for the same HWND
in exclusive, decorated and exclusive modes, its changing castle pixels, and
a fresh `EnumDisplaySettingsExA(ENUM_CURRENT_SETTINGS)` query at each phase.
`exclusive/drawables.stdout` compares the game's SDL rational timing and its
Vulkan swapchain extent with the request and physical client measurements.
`exclusive/after-close.stdout` checks restoration after WM_CLOSE in exclusive
mode. The unsupported command, streams and exit are in `exclusive/unsupported/`.

Run this check only on an isolated, leased Windows desktop. After reaping the
game, cleanup restores a changed mode with the saved device-specific DEVMODE,
using a dynamic change. A fresh process verifies the result. Any required
repair fails the test. GDI reports refresh in whole Hz. If the requested timing
equals the desktop throughout, the evidence covers SDL exclusive window
behavior at that timing. A native timing change requires different observed
values. The check does not exercise `VK_EXT_full_screen_exclusive` ownership
or measure physical scanout. [Win32 mode enumeration](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-enumdisplaysettingsexa)
and [SDL 3.4.20 Windows refresh conversion](https://github.com/libsdl-org/SDL/blob/release-3.4.20/src/video/windows/SDL_windowsmodes.c).

On Windows Server 2022, the Hyper-V console offered 13 resolutions at 64 Hz.
The sealed Tower game selected 800×600 exclusive from a 1024×768 desktop.
Alt+Enter restored a 720×450 decorated client, and a second Alt+Enter returned
the same HWND to 800×600. Closing it while exclusive restored 1024×768.
All three swapchain extents matched the client, and SwiftShader produced fresh
desktop pixels in each mode. [Native Windows run and artifact](https://github.com/TrevorSundberg/tower/actions/runs/46294668947)

The focus case requires a local Windows console. Its report lives in
`exclusive/focus/`. The observer shows its own unowned, overlapped window
on the selected display. If showing it leaves another window in front, it
checks the unobscured helper client and input queue before clicking, verifies
both button messages and restores the cursor. The supervisor waits for
`focus.ready`, starts the sealed game, then publishes the launched PID in
`game.pid`. The observer keeps its helper alive throughout the trial.

Read `prelaunch_helper_foreground` and `launched_game_foreground` in
`probe.stdout` for the initial task order. With the exclusive game in front,
the observer samples its changing colors and takes a baseline of its SDL log.
It checks both top-level windows and their owners, the source input queue and
held modifiers before sending Alt+Tab. Each `alt_tab_inserted` records the
expected destination. Compare the timestamped `switch_foreground` samples
and `after_alt_tab` with that HWND. Short input insertion attempts to release
each key the observer pressed and fails the trial.
[Windows shortcuts](https://support.microsoft.com/en-us/accessibility/windows/keyboard-shortcuts-in-windows) · [SendInput](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-sendinput)

The game must log a fresh focus loss on the original SDL window. The second
helper foreground sample follows a 1.2-second hold. Both samples include
the game's iconic state, rectangles, monitor association and a fresh
Win32 timing query. The second Alt+Tab must return the foreground to the
same game HWND. The observer posts `SC_RESTORE` if it is still iconic.

Earlier native trials created the helper after exclusive entry. In the last
one the helper's foreground request returned zero and its intended click
point still hit the game 500 ms later. SDL saw no loss. Both cleanup reads
confirmed the original 1024×768 at 64 Hz.
[Earlier native trial](https://github.com/TrevorSundberg/tower/actions/runs/46301438383/job/141467022069) · [Native hit test](https://github.com/TrevorSundberg/tower/actions/runs/46306517857/job/141482991530)

With the helper in the foreground before game launch, Alt+Tab switched away
and back on the Windows Server 2022 console. While the helper held focus,
the game minimized and the desktop returned to 1024×768 at 64 Hz. The
same game window regained the full 800×600 output at 64 Hz and drew both
expected colors. Closing the game restored the desktop without intervention.
The run used SwiftShader and Microsoft Hyper-V Video.
[Native task-switch run](https://github.com/TrevorSundberg/tower/actions/runs/46309030167/job/141490940454)

On return the observer samples two new castle colors at the actual client
coordinates, measures coverage of the output, and posts WM_CLOSE. `app.stderr` records SDL focus
and display events. The report checks loss, regain and the exclusive close
on the same SDL window ID. Each `flushed_swapchains` line describes the
latest complete extent visible in game stdout at that checkpoint. Compare
the counts with every creation in the completed `app.stdout` before
drawing conclusions about a recreation. These observations do not count
present calls while the game is obscured.

Read `exclusive/after-focus-close.stdout` for the independent restoration
check and `exclusive/cleanup*.stdout` for the fail-on-repair finalizer.
An offset fullscreen client fails the post-close drawable check even if
both colors changed and the original desktop returned. The supervisor allows
15 seconds for the helper to become ready and waits up to 80 seconds for
the running probe after runtime module verification. The job limit is eight minutes.

The small Win64 observer ships beside the sealed archive so the Windows
job can run on one machine. Rebuild it on Linux x64 from the repository
root using the checked-in bootstrap with LLVM/LLD 19 on PATH and the SDL 3.4.20 VC development archive
(`SDL3_ROOT` names its extracted SDL3-3.4.20 directory) and the GNU
Win64 target libraries from the [window build](../scaffolding/examples/build_vulkan_window_win64.sh).

```bash
(cd bootstrap/linux-x64 && sha256sum --quiet -c SHA256SUMS)
LINK=/timestamp:0 bootstrap/linux-x64/towerc \
  scaffolding/examples/vulkan_generated_draw/window_probe.tower \
  --foundation scaffolding/foundation.tower --target x86_64-w64-windows-gnu \
  --emit exe --linker lld-link --sysroot "$MINGW_SYSROOT" --jobs 1 \
  --link "$SDL3_ROOT/lib/x64/SDL3.lib" \
  --link "$MINGW_SYSROOT/lib/libwtsapi32.a" --link "$MINGW_SYSROOT/lib/libuser32.a" \
  --link "$MINGW_SYSROOT/lib/libgdi32.a" --link "$MINGW_SYSROOT/lib/libmsvcrt.a" \
  --link "$MINGW_SYSROOT/lib/libkernel32.a" --link "$MINGW_GCC_LIB/libatomic.a" \
  -o window_probe.exe
cmp window_probe.exe docs/evidence/win64_window_probe.exe
```

#### Ordinary V on the Windows console

To run just the V case on the accepted revision, use the same workflow or
the native PowerShell entry point. A push that matches the workflow paths
runs the ordinary, exclusive and focus checks before the V case.

```sh
gh workflow run windows_transitions.yml --repo TrevorSundberg/tower --ref main -f vsync_only=true
```

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -VSyncOnly -Report windows-vsync
```

The V case launches the sealed executable in a decorated window with its
packaged triangle and push-color fragment shaders. The game prints
`presented_push_color` after a draw returns `FrameStatus.Presented`. This
also flushes the preceding swapchain decision to the observer. Each of two
unmodified V down/up pairs must reach the focused SDL window. Each phase
gets 20 seconds for the decision, a successful presentation and both
shader colors at physical client pixel (8,2). The observer also checks
the fixed shader colors at (2,8) and (8,8), the monitor, foreground HWND,
PID and full client rectangle. Coordinates are relative to the client.

In the uploaded artifact, read `vsync/decisions.stdout` with
`vsync/app.stdout` for the surface enumeration and result of each request.
Press 0 is the initial FIFO selection. With IMMEDIATE available, the two
presses must select IMMEDIATE and then FIFO. With FIFO and MAILBOX alone,
each press must report refused mode 0 and retained mode 2 and continue
drawing. Read `vsync/app.stderr` for the key events and the SDL close,
quit and window destruction. `vsync/probe.stdout` records the corresponding
pixels and rectangles. `vsync/status.txt` must give zero for the probe,
game and post-exit checker. The game's quit exit propagates its live
swapchain retirement result. Individual successful Vulkan calls have no
numeric trace in this launch. `inputs.csv`, `runtime.csv` and the root
`host.txt` identify the executables, sources, mapped DLLs and console
display. This workflow qualifies the pinned SwiftShader CPU driver.

On the Windows Server 2022 console, SwiftShader offered FIFO and MAILBOX.
Both V presses requested IMMEDIATE. The game reported each refusal, kept
the original FIFO swapchain and continued drawing. The foreground window
kept its 720×450 client at (152,139). Its alternating orange and green
pixels matched the shader output before input and after each press.
The game, observer and post-exit checker all exited 0. Switching to
IMMEDIATE on a native hardware driver remains open.
[Native Windows VSync run](https://github.com/TrevorSundberg/tower/actions/runs/46313528582/job/141505095229)

#### Decorated minimize on the Windows console

Run the focused case on the Windows x64 input desktop with PowerShell 7.4
or later. The existing `windows_transitions.yml` workflow accepts the
boolean dispatch input `minimize_only=true`.

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -MinimizeOnly -Report windows-minimize
```

The case reuses the game, shaders and SwiftShader distribution from run
46313528582. It adds LunarG's x64 API Dump layer to this game process.
The supervisor checks the SDK archive range, layer manifest, DLL and
mapped modules. The probe obtains the minimize button rectangle from
the focused decorated HWND and clicks its center. After Win32 reports
the HWND iconic and the game logs SDL minimize and focus loss on the
original SDL ID, it samples those states for at least 2.5 seconds. It
posts the standard Restore window-menu command to that HWND. The result
must have the saved outer and client rectangles, monitor, decorated
style and focus. Both fresh shader color pulses must match the desktop
along with the two fixed reference pixels. [Win32 title-bar elements](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-titlebarinfoex)
· [Window-menu commands](https://learn.microsoft.com/en-us/windows/win32/menurc/wm-syscommand)

Read `minimize/probe.stdout` for the HWND, SDL ID, physical client pixels,
monotonic dwell, and before-click, hidden-begin, hidden-end and restored
counters. Each counter covers complete return records for
`vkAcquireNextImageKHR`, `vkQueueSubmit` and `vkQueuePresentKHR` in the
given byte prefix of `minimize/vulkan.txt`. The drained checker recounts
those prefixes. A pass requires all three totals to hold during the dwell
and advance after restore. Work between the click and hidden acknowledgement
appears separately. An in-flight call with no return, physical scanout and
GPU completion time are outside this measurement. [LunarG API Dump](https://github.com/LunarG/VulkanTools/blob/vulkan-sdk-1.4.363.0/layersvt/api_dump_layer.md)

The artifact includes `host.txt`, the game streams, input and mapped-DLL
hashes, the saved native timing and the independent post-close mode check.
The game, live probe and drained checker must exit 0. The missing-trace
replay must exit 1 with the missing API dump diagnosis.

On Windows Server 2022 with SwiftShader and Microsoft Hyper-V Video, one
title-bar click minimized the decorated window. During 2.532 seconds of
confirmed minimize, the trace stayed at 108 returned acquisitions, 108
submits and 108 presents. Restoring the same window brought its 720×450
client back to (152, 139). Both fresh shader colors matched the sampled
desktop pixels. All three counts reached 283 and the game closed normally.
The desktop returned to 1024×768 at 64 Hz. This result covers a software
Vulkan driver and a virtual display. [Native Windows run](https://github.com/TrevorSundberg/tower/actions/runs/46324873821/job/141541229107)
