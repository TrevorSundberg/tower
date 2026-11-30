# Win64 explicit monitor selection handoff

Native Windows acceptance is pending. Host 2 has Linux and a read-only
Tower remote. The public Windows listing job at 46404290429 used the
previous executable. Stage this reviewed change on main before manual
dispatch. No native dispatch, Jenkins publication or Pages publication
was performed by this worker.

Source commit 1494a80e3c4fd2c49245d64353492763245df9ed is based on
public f63d51fe94b0e204ba61bf298d14c7691a2053bf. The starting revision
was 9ad1d03fbf8491a1dc2c7dc4ada0b93b2368ac90, containing b63a32f8.
After the ordinary game entry changed on main, the integrated build and
the four-case rehearsal were repeated. The final base update changed
only the journal. All 64 depfile input hashes still matched.

| Frozen deliverable | SHA-256 |
| --- | --- |
| Ordinary Win64 game | faa8c583edd404d3a7c5c137ffab319ae9e5e2a99420243c834d294e369eda40 |
| Win32 placement observer | 7ade40a0af5661747b464362a0568ba799b1e748a5b8592bc8d54b0d476a2598 |
| New ZIP with both PEs | bba967df2435a0894e7c717a793b12017582f912569f86c7d3521dad66f01356 |
| Existing listing/SDL/oracle/recipe ZIP | ee2066dc0abd062f47437a30b85e54f767d0f5bc88b048c30f6ed430077b4c91 |

## Replay from Git

Verify the handoff with `sha256sum -c SHA256SUMS` in the extracted
directory. From a Tower clone containing the published base, use the
absolute path of that directory as PACKET. The shell below imports the
work for detached local review in a new directory.

```sh
git bundle verify "$PACKET/source.bundle"
git fetch "$PACKET/source.bundle" refs/heads/rendering/win64-explicit-monitor-qualification
git worktree add --detach ../tower-placement-review FETCH_HEAD
cd ../tower-placement-review
bash "$PACKET/rebuild.sh" "$PWD/clean-build"
```

The script verifies the two Debian archive hashes, extracts only the
required target libraries, reuses the sealed SDL DLL and invokes the
checked-in bootstrap. LLVM 19 tools and libLLVM are required. Its final
two cmp checks reproduce the ZIP's PEs. The actual run is in clean-replay.txt.
The patched build recipe uses one compiler job for each target. Command
traces, time/RSS, imports, depfiles, and hashes accompany the source.

## Native dispatch

After manager publication, run the following against the public revision.
Verify the run's head SHA and the two ZIP digests before attributing the result.

```sh
gh workflow run windows_display_modes.yml --repo TrevorSundberg/tower --ref main \
  -f suite=monitor-selection -f renderer=swiftshader
```

Download the windows-display-modes artifact from that run. Record its SHA-256,
run URL and attempt, actual OS and WDDM model (dxdiag-display.csv), selected
ICD/device (app stdout, loader stderr and modules.csv per case), baseline,
before/during/HWND/after samples, frames, pixels and exit statuses. The
expected results and direct PowerShell invocation are in
scaffolding/examples/windows_window/README.md. The registered-driver trial
on Wine used only its own disposable prefix. The native console recipe
uses the sealed Windows SwiftShader staging procedure.

## What ran

Host 2, Ryzen 5 3600, Wine 8 / TigerVNC 1.12 / Openbox. One output,
VNC-0 at (0,0), SDL ID 1 Display1, 28 listed offers with duplicates,
Win32 `\\.\DISPLAY1`, HMONITOR 1, 32 bpp, 1440×900 at 60/1 Hz. Each
before and after snapshot reported no game HWND. No second monitor was
present. Compare merged-wine (RTX 3060, NVIDIA Linux 615.71.09, PCI
10de:2504) with software-registry-wine (Windows SwiftShader CPU, PCI
1ae0:c0de, driver ID 10). These are two Wine runs with the same PE pair.

| Case | Foreground client and timing | Result on each driver |
| --- | --- | --- |
| --desktop --display 1 | 1440×900, 60 Hz | 480 frames, white tile edge and both background colors |
| --exclusive 1360 768 60 1 --display 1 | 1360×768, 60 Hz | 480 frames, same pixel checks |
| --desktop --display 4294967295 | No game window recorded before/after | Exit 1, requested display ID unavailable, no presentation receipt |
| Default, no placement arguments | 720×450 decorated window, 1440×900 at 60 Hz | 480 frames, same pixel checks |

All four cases restored the full XRandR, native output and SDL list
snapshots. For the hardware run the three live HWND values were E0050,
C005E and 1E004E respectively (desktop, exclusive, default). Raw stdout,
stderr, device maps, native timing/geometry, process table, commands and
exits are in the two run directories. The desktop COLORREF samples were
bf9f20 and 2060df. The Tower observer additionally required the adjacent
white tile edge. Run check_receipts.ps1 with the checked-in PS recipe,
the chosen raw report directory and either installed or swiftshader.

The Wine shell replays preserve the exact host layout. From the review
checkout with .qual as scratch, rehearse.sh expects .qual/merged with
the two PEs and SDL3.dll, .qual/prior/windows with mode_oracle.exe and
SDL3.dll from the original ZIP, and .qual/wine as a Debian Wine 8 package
root. Wine packages/digests are in wine-packages.txt and wine-additions.txt.
The host-local loader package was Debian libvulkan1 1.3.239.0-1.
Use a fresh private win64 prefix and copy Debian's x86_64 zlib1.dll to its
system32. The captured commands use an authenticated private Xvnc display
:175, Unix RFB socket and the NVIDIA Linux ICD. Use a new report name
under .qual/report. profile.sh additionally uses the original frame_probe.exe.
software-registry.sh uses the merged pair, SDL DLL and Windows driver
files staged under .qual/prefix/drive_c/placement. Its reg command affects
only that private prefix. The Windows PowerShell recipe can be replayed
directly without Wine or these host-specific paths.

wine-1 through wine-5 retain setup failures. wine-6 used the first
placement observer. wine-final added the before/during/after HWND record.
merged-wine is the hardware integration run. software-wine and
software-dll-wine preserve the unsuccessful environment-only software
attempts. software-registry-wine is the completed CPU control. Both local
PowerShell receipt checks, the synthetic secondary preference, and the
software staging checks are retained. No new Windows WDDM, physical
scanout, native secondary-output or sanitizer result is claimed.
