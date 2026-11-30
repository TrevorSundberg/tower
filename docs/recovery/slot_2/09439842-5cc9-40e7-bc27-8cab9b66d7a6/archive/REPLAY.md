# Alt+Enter after an explicit secondary-display launch

**Pass on rendering host 2, 30 November 2026.** At Tower 9134c2f896410613009407332657aa5a065600e8 (descends from b63a32f8), the ordinary 5cf8148a executable honored the requested startup display, then followed the output containing its current floating window on both subsequent fullscreen entries. The input executable is the final 85204df4 build, SHA-256 2c52011b3b58b6be344b7d706440dfb3a4eb7119ca48da462971ee046bfd99fe. Both running processes mapped the SDL 3.2.24 library from the b111f81d download (a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf). manifest.json had one archive and zero separately required members. All 294 prior hashes and all 16 published download hashes verified. The contract is in scaffolding/examples/tower_vulkan_window.md, Build and open. This evidence-only run requires no Tower changes.

## What the player saw

Sway 1.7, wlroots 0.15.1, Pixman and two headless outputs. The fullscreen and floating-from-start prerequisites are in the Tower journal and sample documentation. The fresh SDL listing matched the retained one byte for byte. For both launches the initial focus was HEADLESS-1 (1280×800, scale 1, SDL ID 2). The explicit choice was HEADLESS-2 at (1280,0), 1600×1000, scale 2, SDL ID 1. Both advertise the chosen 800×600 timing at 60000/1000 Hz. The Wayland surface entered HEADLESS-1 during startup mapping before entering HEADLESS-2. Each run kept one Sway container, process and xdg toplevel through all three Alt+Enter presses. wtype supplied the Return press/release and Alt modifier via Sway's virtual keyboard protocol. The game received them through wl_keyboard. Only the app requested fullscreen. The driver issued ordinary Sway focus, move, resize and close commands.

| State | Output | Compositor client at global logical x,y | Desktop drawable | Exclusive drawable |
| --- | --- | --- | --- | --- |
| Selected fullscreen startup | 2 | 800×500 at 1280,0 | 1600×1000 | 800×600 |
| First Alt+Enter | 2 | 720×450 at 1320,36 | 1440×900 | 1440×900 |
| Move floating window | 1 | 720×450 at 280,186 | 720×450 | 720×450 |
| Resize floating window | 1 | 507×266 at 386,278 | 507×266 | 507×266 |
| Second Alt+Enter | 1 | 1280×800 at 0,0 | 1280×800 | 800×600 |
| Third Alt+Enter | 1 | 507×266 at 386,278 | 507×266 | 507×266 |

Output numbers in this table are the HEADLESS suffixes. Both output timings remained at 60 Hz throughout. Sway kept the newly floating decorated window on the selected secondary, centered its frame there, and centered it on the primary after the explicit move. Its 511×293 resize command sizes the *outer frame*, including the 25-pixel title bar and borders. Re-entry targeted the primary and returned to the exact resized client position, dimensions and decoration. The protocol trace shows the change in set_fullscreen output arguments. The observed exclusive drawable and SDL timing on both entries were 800×600 at 60 Hz. Wayland's viewport mapped it to the full compositor client. Each phase's settled swapchain dimensions matched the attached and committed buffer. Sway's close sent xdg_toplevel.close, both game processes returned 0, and Sway retired both toplevels. The 1800-frame bound is a guard. The close path exits before that bound.

Each phase has both raw output captures, Sway tree, output state and offsets into the Wayland and game logs. The four fullscreen captures (startup on secondary, re-entry on primary, for both modes) matched the four corresponding prerequisite PNGs **byte for byte**. Floating captures matched the complete 7×9 castle silhouette from paint_tower, sized and positioned independently by Netpbm. Each full client contained exactly two colors, white and either RGB (32,159,191) or (223,96,32). The other output matched its clean capture at every step. After each exit both desktops matched their pre-launch PNGs byte for byte. check.sh permits either game background phase on replay.

Device 0 was Mesa 22.3.6 llvmpipe (LLVM 15.0.6, 256 bits), CPU Vulkan with FIFO, LP_NUM_THREADS=1. Host GPU inventory lists NVIDIA GeForce RTX 3060 driver 615.71.09. Sway could not open /dev/dri/renderD128. The runs used software rendering and virtual output screencopy. Physical scanout and hardware rendering of this sequence remain unverified. No performance comparison or delivery work was part of the check.

## Replay on Debian 12 x86-64

From this Tower revision, use a fresh ignored build/roundtrip directory. Unpack this sealed packet into build/roundtrip/evidence. Use a private runtime directory and an idle display name. The scripts assume the fresh compositor's socket is wayland-1. Adjust env.sh for your private socket if needed. The initial listing failed until the dynamically loaded libwayland-egl1 was added to the private library path. packages.plan, wayland-egl.plan and packages.sha256 identify the final environment. The replay commands below expect the recorded packages to remain available on Debian mirrors.

```bash
set -euo pipefail
D=$PWD/build/roundtrip
E=$D/evidence
(cd "$E" && sha256sum --quiet -c SHA256SUMS)
mkdir -p "$D"/{prereq,published,tools/debs,tools/root}
tar xf "$E/5cf8148a.tar.gz" -C "$D/prereq"
tar xf playground/examples/downloads/tower-vulkan-window-b111f81d-linux-x64.tar.gz -C "$D/published"
(cd "$D/prereq" && sha256sum --quiet -c SHA256SUMS)
(cd "$D/published/tower-vulkan-window" && sha256sum --quiet -c SHA256SUMS)
(
  cd "$D/tools/debs"
  awk '/^\x27http/{print $1, $2}' "$E"/{packages,wayland-egl}.plan |
    sort -u | while read -r quoted fname; do
      url=${quoted//\'/}
      curl -fsSL "${url/http:/https:}" -o "$fname"
    done
  sha256sum --quiet -c "$E/packages.sha256"
  for pkg in *.deb; do dpkg-deb -x "$pkg" ../root; done
)
. "$E/env.sh"
jq --arg so "$lib/libvulkan_lvp.so" '.ICD.library_path=$so' "$root/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" >"$D/lvp.json"
mkdir -m 700 "$XDG_RUNTIME_DIR"
sway --unsupported-gpu -d -c "$E/sway.config" >"$D/replay-sway.log" 2>&1 &
compositor=$!
trap 'kill "$compositor" 2>/dev/null || true; wait "$compositor" || true; rmdir "$XDG_RUNTIME_DIR"' EXIT
for ((i=0;i<100;i++)); do [[ ! -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]] || break; sleep .05; done
"$game" --list-display-modes >"$D/replay-list.txt"
cmp "$D/prereq/list.txt" "$D/replay-list.txt"
for mode in desktop exclusive; do
  bash "$E/observe.sh" "$mode" "replay-$mode"
  bash "$E/check.sh" "$mode" "replay-$mode"
done
```

The two original check.log files contain per-stage outcomes. Each desktop and exclusive directory also contains the unfiltered protocol log, sampled IPC replies and game log. identity.log records the CPU, GPU inventory, affinity, quota and revision. Sway's IPC peer may close before replying to the final exit command. The owned compositor itself exited 0 and released its sockets.
