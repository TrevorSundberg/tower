# Win64 fullscreen focus qualification, host 4

**Passed under Wine 8 on the NVIDIA GeForce RTX 3060 Laptop GPU.** Ordinary Alt+Tab moved the foreground from the packaged Tower game to Wine Notepad and back. SDL exclusive 800 × 600 at 60/1 Hz minimized on focus loss and resumed on the same swapchain. SDL desktop fullscreen at 1280 × 800 and 60/1 Hz stayed mapped and kept submitting while Notepad had focus. Both runs restored the same saved 511 × 293 client and its reference pixels. The game exited 0 both times. No Tower fix was indicated.

## Observed focus and rendering

One original CMD launch per column, sequential on the same host with the same input sequence. The observer sampled the file length of a flushed host-side GFXReconstruct stream at each action and decoded each prefix. Times are host wall-clock observations. The SDL event log carries its own timestamps. These are instrumented transition observations. They do not measure scanout latency or peak throughput.

| Observation | SDL exclusive | SDL desktop fullscreen |
| --- | --- | --- |
| Game HWND / Win32 PID / TID | 393338 / 344 / 348 | 655490 / 456 / 460 |
| Game XID / Linux PID | 0x1000007 / 2536494 | 0x1000007 / 2536902 |
| Foreground while away, HWND / Win32 PID / TID | 65630 / 264 / 268 | 65630 / 264 / 268 |
| X foreground while away | Notepad 0xc00001, Linux PID 2536332 | Same Notepad window |
| Game style, focused → away → back | 96020000 → b6020000 → 96020000 (hex) | 96020000 at all three points |
| Window while away | IsIconic=1, client 0 × 0, X unmapped/hidden, SDL FOCUS_LOST then MINIMIZED | IsIconic=0, 1280 × 800, X viewable/normal, SDL FOCUS_LOST |
| Virtual output, before → away → back | 800 × 600 → 1280 × 800 → 800 × 600, all 60 Hz | 1280 × 800 at 60 Hz throughout |
| Successful acquire / submit / present before Alt+Tab | 180 / 180 / 179 | 141 / 141 / 141 |
| When Notepad became active | 189 / 189 / 189 | 147 / 147 / 146 |
| Stabilized background interval | 1.667 s, 189 / 189 / 189 at both ends | 1.665 s, 162 / 162 / 162 → 207 / 207 / 206 |
| Successful fence waits and device idles during that interval | 378 → 378 waits, 4 → 4 idles | 324 → 414 waits, 4 → 4 idles |
| After ordinary Alt+Tab back | SDL RESTORED then FOCUS_GAINED, 221 / 221 / 220 | SDL FOCUS_GAINED, 231 / 231 / 230 |
| Final successful acquire / submit / present / waits / device idles | 305 / 305 / 305 / 610 / 7 | 305 / 305 / 305 / 610 / 7 |

The captured Win32 surface translated to Xlib. Both runs selected the discrete NVIDIA adapter at PCI 01:00.0, 10de:2560, UUID ede38fa8-5d35-9c56-d65f-1daa39181f4c, driver 615.71.09, graphics/presentation family 0. Host 4 ran Debian 12 on a Ryzen 7 5800H, eight cores and sixteen logical CPUs, quota 15.36 CPUs. The private TigerVNC/Openbox display :184 had its own authority and no TCP listener. Its RandR timings were 28.800 MHz for 800 × 600 and 61.440 MHz for 1280 × 800. SDL modes 3, 2 and 0 denote exclusive, desktop fullscreen and decorated. Window mode and refresh come from the game and the active RandR timing. The game logged SDL's Windows backend. Physical scanout and native Windows/WDDM remain open.

Each run first toggled out of fullscreen, moved and resized the decorated client to (126,100), then re-entered fullscreen. A held V selected IMMEDIATE before Alt+Tab. SDL released V on focus loss. The desktop-injected key-up, an additional V and plain Return went to the foreground Notepad window. After switching back, GetAsyncKeyState showed Alt, Tab, Return and V all up, and the driver still presented on IMMEDIATE chain 65. One fresh V selected FIFO once. Alt+Enter then restored the saved client with style 16cf0000 and extended style 00000100. Both runs had exactly the expected mode reports and seven swapchains. No extra VSync/fullscreen toggle, new HWND, duplicate submit or stuck key appeared.

Both raw traces independently pair every acquired image to a single draw, submit and present on queue 23 with two successful waits on the matching fence. A checkpoint may land between submit and present. Chain 65 survived both switches. No device or queue idle occurred across either focus transition. In each trace the last present was call 5037, device idle 5039, fence destruction 5040, views 5041–5043, swapchain 5044, device 5051, surface 5052 and instance 5053. All seven generations retired after device idle. Alt+F4 closed the decorated game and SDL logged CLOSE_REQUESTED, QUIT and DESTROYED. The captures, module hashes, processes, exact command lines, UTC epoch-nanosecond input marks, SDL events, observer state, complete screenshots and per-phase counts are in exclusive/ and desktop/.

Six visible captures per run passed a whole-client RGB comparison to the retained Tower shader CPU oracle. The post-regain fullscreen client matched its pre-loss control in each mode. The restored 149,723 pixels had RGB SHA-256 9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a. Both restored PNGs matched the earlier host 2 restored PNG byte for byte. The host 2 minimized runs held their counts at 234 and 317 respectively. They supply a control for suspension. This packet's OS, SDL and Vulkan observations establish the new focus results.

## Inputs and mode limits

The manifest specified one 9,666,957-byte archive and an empty required-members map. Its SHA-256, all 96 outer manifest entries, all 139 nested entries and all 11 listed launcher files verified. The ZIP digest was 37803be73233a8791720f00a154ff945c389f0ac42c6e9685fe92b87ed93a1b9. A one-job LLVM 19 Win64 cross-build of the supplied 41-file closure matched the extracted PE byte for byte, SHA-256 be3ed9ba1d516c57e4e1f6a4f37f719c661541127f1e558b8c46c62ee54b27f5. All live runs used the original ZIP extraction. The build source is 0496641914a6af19a6b7ec4ad79e298bcab8516c, bundle tip b2c2fb4329784cfd29675e4273ccd9523b4d76a6, base a580e70af42e67d5309c4121737fa9e21652a9dd. input-check.log records the independent checks. The full-size pixel oracle shares the packaged shader's pixel function. The separate 2 × 2 RGBA8 guarded row-copy fixture sources matched their retained digests in the supplied rendering closure at 6d84c61a. Those two source paths are absent at the public base.

The independent modes.exe queried SDL_GetFullscreenDisplayModes in the same Win64 environment before testing. SDL listed 26 entries representing 13 unique resolution/refresh tuples. All 13 received effective mode 3 at the exact requested tuple and completed eight frames, then returned the isolated virtual output to its original dimensions. sweeps/results.tsv lists each tuple. No advertised timing was refused. A separate 800 × 600 at 75/1 Hz request was absent from enumeration, printed “requested exclusive resolution and refresh unavailable,” and exited 1. Only 800 × 600 at 60/1 Hz received the full exclusive focus, driver and pixel qualification.

A standalone vulkaninfo attempt on the VNC display returned X_CreateWindow BadMatch. Headless enumeration succeeded. Device identity for both game runs was independently checked in their driver traces and game logs. Wine prefix initialization logged OLE and 32-bit rundll32 diagnostics before the 64-bit commands ran successfully. The private Notepad helper was terminated after the games and timing sweep exited. The shared display, driver and checkout received no configuration or source changes.

## Replay on host 4

Use Bash, jq, rg, coreutils, python3's zipfile CLI, apt-get download and dpkg-deb on Debian Bookworm. Live replay also uses the installed TigerVNC, Openbox, X tools, the NVIDIA driver and an unused display :184. PACKET is this archive. PRIOR is the original file identified in input-manifest.json. W must be a new private absolute scratch path. These commands verify and audit the saved runs without opening a display.

~~~sh
export W=$(mktemp -d)
mkdir "$W/out"
tar -xf "$PACKET" -C "$W/out"
(cd "$W/out" && sha256sum --quiet -c SHA256SUMS)
export PRIOR
bash "$W/out/commands/prepare.sh"
for tag in exclusive desktop; do
  bash "$W/out/commands/audit.sh" "$tag"
  bash "$W/out/commands/verdict.sh" "$tag"
done
~~~

For live replay, continue in the same scratch directory. The observer saves every key operation in input and passes its original arguments through Open Shader.cmd. Keep the display server and Notepad running until both observers exit. The extended stop conditions are 9,000 frames and a 110-second timeout.

~~~sh
cd "$W"
source out/commands/env.sh
bash out/commands/display.sh & display_job=$!
for i in {1..100}; do [[ -f out/display.pids ]] && xdpyinfo >/dev/null 2>&1 && break; sleep .1; done
"$WINELOADER" cmd /d /c ver
"$WINELOADER" build/modes.exe
"$WINELOADER" notepad.exe & note_job=$!
for i in {1..200}; do xdotool search --onlyvisible --class notepad >/dev/null 2>&1 && break; sleep .1; done
mkdir saved
mv out/{exclusive,desktop,sweeps} saved/
bash out/commands/observe.sh exclusive --exclusive 800 600 60 1
bash out/commands/observe.sh desktop --desktop
for tag in exclusive desktop; do
  bash out/commands/audit.sh "$tag"
  bash out/commands/verdict.sh "$tag"
done
bash out/commands/check_modes.sh
"$WINESERVER" -k
"$WINESERVER" -w
wait "$note_job" || echo "private helper terminated"
kill "$(awk -F= '{print $3}' out/display.pids)"
wait "$display_job"
~~~

To reproduce the application and observer builds, use the accepted archive's commands/rebuild-from-packet.sh at its bundle tip in a disposable checkout with W set to the new absolute build directory "$scratch/rebuild". Then from "$scratch", with the qualification packet at out/, run W="$scratch" bash out/commands/build.sh. The observer uses Win32 foreground, window and keyboard queries, and the separate modes utility uses the packaged SDL DLL. Neither observer submits graphics commands. The original application sources and oracle remain in the verified input archive.
