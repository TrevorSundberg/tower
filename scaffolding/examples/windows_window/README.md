# Checking startup monitor selection on Windows

From a checkout containing this suite, run the following on an interactive
Windows x64 console with PowerShell 7.4 or later. The report directory must
be new. The default renderer uses the pinned SwiftShader download. An
installed Vulkan driver can be exercised with `-Renderer installed`.
Both configurations use Vulkan adapter index 0.

```powershell
./scaffolding/examples/windows_window/check_placement.ps1 -Report display-report -Renderer swiftshader
```

The Windows Server 2022 console reported one Hyper-V display using WDDM 1.3.
With SwiftShader, the game presented 480 frames in each of the windowed,
desktop fullscreen and 800×600 exclusive cases, then restored the original
1024×768 desktop. [Native run and observations](https://github.com/TrevorSundberg/tower/actions/runs/46426576693)

The workflow runs on relevant pushes and accepts the following manual inputs.
It uploads `windows-display-modes`, including partial reports on failure.

```sh
gh workflow run windows_display_modes.yml --repo TrevorSundberg/tower --ref main \
  -f suite=monitor-selection -f renderer=swiftshader
```

| Case | Launch and required observation |
| --- | --- |
| Desktop fullscreen | Select the first listed non-primary device, or the sole primary device. Launch with `--desktop --display ID`. The granted SDL ID, swapchain, foreground HWND's Win32 device, client extent and active timing must agree. |
| Exclusive fullscreen | Copy a timing from that ID's list. The observer prefers a different, smaller resolution when offered. Verify the rational SDL timing, Win32 integer Hz, geometry and HWND on that output. A desktop-only offer exercises same-timing fullscreen. |
| Missing ID | Choose an ID absent from the baseline. Require exit 1, the missing-ID diagnostic, and zero presentation receipts. |
| Default placement | Omit display and window-mode arguments. Check the decorated HWND, its observed output, the swapchain's SDL ID and the desktop timing. |

For each positive launch the observer checks the expected white castle tile
boundary and both alternating background colors on the visible desktop.
The game must finish its 480 presented frames and exit 0. Each case compares
all restored native output settings and all SDL list rows with the baseline.
The `*-before`, `*-during`, `*-hwnd` and `*-after` files record the
game HWND (or its absence), PID, HMONITOR, SDL device and Win32 mode as
applicable. Keep `commands.txt`, `status.txt`, driver/OS inventories, app
stdout/stderr, mode listings and module receipts with the workflow revision
and artifact checksum. dxdiag identifies the display driver model, and
the game, loader log and mapped modules identify the rendering driver.

The existing `docs/evidence/windows-display-modes.zip` supplies the SDL DLL,
mode oracle and pinned renderer staging script. The placement ZIP supplies
two reproducible PEs. Build them using the Linux x64 prerequisites for
`build_vulkan_window_win64.sh` (LLVM 19, Win64 MinGW, SDL 3.4.20 and the
Vulkan import library). Use the checked-in bootstrap with one job. The handoff
contains a tested rebuild script, exact Debian package digests and import
libraries. To compare a fresh output with the workflow inputs, run from the
repository root.

```sh
bash scaffolding/examples/build_vulkan_window_win64.sh "$PWD/placement-build" --display-probe
for pe in tower_vulkan_window.exe window_probe.exe; do
  unzip -p docs/evidence/windows-display-placement.zip "$pe" | cmp - "placement-build/$pe" || exit 1
done
```
