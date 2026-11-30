# Verify or repeat the host-12 run

The archive root contains REPORT.md, source.bundle, two raw GPU traces, 26 whole-screen and 26 client PNGs, per-phase Win32/X11 observations, the checked sample under assets/, and original inputs under inputs/ and upstream/. The two producer archive receipts are in inputs/manifest.json. Both receipts, all 139 Win64 packet digests and 308 Linux packet digests passed. The exact input recipe is in commands/build.sh. The additional Win32 observer in commands/hwnd.tower is a separate process.

## Verify the evidence offline

Supply GFXReconstruct 0.9.18, jq, ripgrep, coreutils, Bash and Netpbm on PATH. On host 12, sourcing commands/env sets tool and library paths. Use an x86-64 Linux host to run the retained CPU oracle. From the extracted packet run

~~~sh
sha256sum --quiet -c SHA256SUMS
bash commands/check.sh > /tmp/aa3d-checked.log
cmp checked.log /tmp/aa3d-checked.log
~~~

The offline check starts from the complete GFXReconstruct streams. Each trace prefix is identified by the byte position taken after its capture. Equality is checked for the full-screen crop, retained client and CPU image. The full trace also verifies shader bytes and retirement order. A new live recording will have different frame counts and handles. checked.log is the receipt for these two sealed recordings.

## Rebuild both Win64 executables

Provide Git with the public Tower prerequisite a580e70af42e67d5309c4121737fa9e21652a9dd, Bash, Python's zipfile CLI, LLVM 19.1.7, lld-link, llvm-dlltool and libLLVM.so.19.1. The packet includes the Tower bootstrap and target libraries. On another Linux host adjust L and LLD_BIN to its LLVM sysroot and linker directory. From the extracted packet, use a new absolute scratch path.

~~~sh
export BASE_REPO=/path/to/tower
export W=/absolute/path/to/new-scratch
bash commands/unpack.sh
~~~

This extracts the supplied kits, checks 41 kit entries, overlays the exact integrated source files and uses the original build_vulkan_window_win64.sh. It compares the result with assets/tower_vulkan_window.exe. The second executable is the independent HWND observer. Use inputs/tower-live-v-win64.zip for the 8e36aceb baseline. upstream/8e36aceb.bundle preserves its original b2c2fb43 tip. The local journal tip and bounded prerequisite are in bundle.log.

## Observe the mapped PE

On the assigned Debian 12 Wine/GPU host, use a new private desktop and Wine prefix. Supply NVIDIA's ICD, X11 tools, TigerVNC, Openbox, GFXReconstruct, jq, Netpbm, xdotool, xmessage, GNU time and the runtime libraries for these tools. G in commands/env names the extracted capture tools, L the LLVM/Vulkan SDK, and T the private Wine installation. Both observer and launcher use the same prefix. Inspect and adapt the tool paths and display number to the host. The software versions and original local paths are recorded in host.txt, commands/env, modules.maps and the logs. The Wine preparation script uses Debian packages whose file hashes are pinned. If package revisions no longer resolve by name, provide the exact .deb files listed in inputs/wine-debs.sha256.

From the rebuilt scratch tree, with W exported, run

~~~sh
cd "$W/evidence"
bash commands/display.sh & display_job=$!
# Once the private desktop is ready, install Wine in W/tools and start its server.
bash commands/prepare-wine.sh
bash commands/live.sh decorated
bash commands/live.sh borderless --undecorated
bash commands/ordinary.sh
bash commands/timing.sh
bash commands/validation.sh
bash commands/guards.sh
source commands/env
"$WINESERVER" -k
"$WINESERVER" -w
touch "$W/run/stop"
wait "$display_job"
~~~

For a manual Windows follow-up, extract assets/ together on the assigned Windows machine and start "Open Shader.cmd", then "Open Shader.cmd" --undecorated. Supply the machine's native Vulkan loader and driver. Use the same odd-client geometry, input sequence, Win32 observer and full-client comparison. Record the native adapter, driver, DWM frame bounds, completed presents and client RGB before extending the evidence to Windows/WDDM.
