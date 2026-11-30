# Windows exclusive foreground trial

Assignment 64d2168c-a271-44c6-af93-a846aaa7ec9b, host 2. Public failure at d9903786eeb8d9f46c401ea5784e490e3c9c58ab, assignment base 30d8c465352f20a513433c28d63536cac8f65f1e. Local implementation 99696c08656015b267397adb6d8a372f504a882a and handoff f4be24e043b71a7ea835dc4ac6ee57cc4da74881 are based on public main ef3e060c19780b817b6092179cf22b8cb1a7d5bc.

The native ZIP is an exact copy of artifact 15327937586 from job 141482991530 of run 46306517857. The 16,788 bytes match SHA-256 3d2b9a5d98ec998f159a58ac420024d9a6519a2760826b95d4ecf7f3e21b599f. The observer saw the exclusive game at the helper client point (58,77) through the 500 ms post-denial wait. There was no injected click or SDL loss. The original 1024×768 64 Hz desktop returned without intervention. The previous-native and exclusive-native ZIPs are verified artifacts from runs 46301438383 and 46294668947.

## Review and reproduce

On a Tower clone with the prerequisite in bundle-verify.txt, use the following commands. The manager owns publication and the normal windows-2022 run.

```sh
git bundle verify /path/to/source.bundle
git fetch /path/to/source.bundle refs/heads/rendering/win32-exclusive-task-switch
git diff ef3e060c19780b817b6092179cf22b8cb1a7d5bc FETCH_HEAD
```

For a Linux rebuild, extract the packet to a separate directory named by PACKET. Run at the review checkout with LLVM 19.1.7 and create a fresh .trial directory.

```sh
mkdir -p .trial/tools
cp -r "$PACKET/link-inputs/." .trial/tools/
(cd bootstrap/linux-x64 && sha256sum --quiet -c SHA256SUMS)
bash "$PACKET/commands/build-observer.sh" .trial/rebuild.exe
cmp .trial/rebuild.exe docs/evidence/win64_window_probe.exe
PATH=/usr/lib/llvm-19/bin:$PATH bootstrap/linux-x64/towerc --test scaffolding/examples/vulkan_generated_draw/transition_report.tower --foundation scaffolding/foundation.tower --jobs 1 --test-details
```

Native command on an isolated interactive x64 console with PowerShell 7.4 or later:

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -Report windows-transitions
```

The observer's prelaunch helper holds the foreground until the supervisor publishes the launched game's PID. The observer checks the game and helper before injecting Alt+Tab. Trace the expected HWND in alt_tab_inserted and the observed HWND in switch_foreground and after_alt_tab. See the SDL counters while held and after return, both color pairs and the exact game, client and display rectangles. The existing supervisor verifies runtime mappings and fails any desktop repair.

## Local evidence

Use wine/wm-accepted, wine/unassisted-accepted, wine/held-accepted and wine/pid-accepted for the final observer. The assisted capture used two additional X11 Alt+Tab chords sent to Openbox, gated on the foreground title in each direction. The real SDL loss, 1.2-second helper hold, iconic state, original HWND return at (0,0) to (800,600), two new colors, graceful close and restoration all passed. The sole swapchain was 800×600 BGRA8 FIFO. SwiftShader was CPU 1ae0:c0de, driver 10/version 20971520 with queue family 0. No hardware timing was taken. Win32 SendInput alone sent the four real key transitions to SDL under Wine and timed out without a foreground change. Held Shift and a mismatched game PID stopped before sending a chord. The live observer, final report and cleanup exit codes are in each status file; these shell harnesses collect the individual statuses after failures.

The earlier wm-switch trial exercised the same host assist and exposed an omitted close receipt. wm-frozen fixed that. The later change limited mouse-capture checking to mouse input and checked for a busy mouse before moving the cursor. Earlier malformed/missing PID controls rejected both inputs. The pilot system required a local zlib1.dll; its initial wineboot -u returned 53. Starting the game through console.cmd retained the SwiftShader manifest setting inside Wine. The helper used the sealed archive. Wine/wm-frozen, switch, pilot and the loader logs are retained for these intermediate stages.

The accepted replay/results file lists 22 cases, each through the prior Win64 PE, the final PE and a Linux ASan reporter. Six original positive reports matched their native output bytes. Both authentic native focus failures retained exit 1. The host-assisted report passed. Unassisted, held Shift and eleven edited traces were rejected. The edits in replay-inputs are synthetic. Replays use no input injection. Eight injected-count prefixes were also checked with the production send_keys function and a deterministic Tower replacement for the system input call. The test includes a failed Tab release and checks that Alt release is still attempted. Only the report and that key-sender control ran under ASan. Win64 process sanitization, source-level UBSan and native Windows shell behavior remain open on this Linux host.

The included commands are the harnesses used. For a replay, arrange the three expanded ZIPs as .trial/native, .trial/previous-native, and .trial/exclusive-native, the two PEs as .trial/baseline.exe and .trial/package/probe.exe, and copy wine/ to .trial/evidence/wine. The PE needs the sealed SDL3.dll in its package directory. Set up commands/env for a private Wine 8 loader and prefix. For Linux ASan with clang/opt/llc 19 and compiler-rt installed:

```sh
cp "$PACKET/commands/"{report_asan.tower,key_prefix.tower,env} .trial/
bash "$PACKET/commands/asan-build.sh" report_asan
library_flag='' bash "$PACKET/commands/asan-build.sh" key_prefix
.trial/key_prefix
bash "$PACKET/commands/replay.sh"
```

The isolated live controls used 1024×768 24-bit TigerVNC, Openbox, Wine 8 and SDL_EVENT_LOGGING=1. The Chrome for Testing and SDL inputs and their digests are in tool-archives.sha256 and runtime.sha256. The shell harness discovers Wine's guest PID using winedbg. The normal Windows workflow obtains it from Start-Process. Win32 native testing is pending the manager's accepted push; this worker has read-only origin access.
