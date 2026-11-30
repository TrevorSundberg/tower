#!/bin/bash
set -euo pipefail
D="$W/stage/Tower VSync"
L="$W/linux/Tower shaders"
mkdir -p "$D"
cp "$W/old/Tower shader demo/Open Shader.cmd" "$D"
cp "$W/result/"{tower_vulkan_window.exe,SDL3.dll,SDL3-LICENSE.txt} "$D"
cp "$L"/{color,triangle}.{tower,spv} "$D"
cd "$D"
for stage in color triangle; do
    printf '%d %s\r\n' "$(stat -c%s "$stage.spv")" "$(sha256sum < "$stage.spv" | cut -d' ' -f1)" > "$stage.id"
done
cat > README.txt <<'END'
Tower VSync | Win64 SDL3 / Vulkan
Extract the entire ZIP. With a Vulkan-capable driver installed, double-click
Open Shader.cmd. To keep the log visible, open Command Prompt in this folder
and run "Open Shader.cmd". The default draws the checked Tower shader bands.

Focus the window. Hold V, release it, then press V again. Default FIFO is
present_mode=2. When the surface offers IMMEDIATE (0), the first press selects
0 and the second selects 2. A held key makes one request. For an unavailable
mode, watch for refused_present_mode=0 and retained_present_mode=2 while the
same window keeps drawing. Resize and use Alt+Enter twice to return. Use the
window close button to finish and inspect the complete log.

For a bounded run use "Open Shader.cmd" --frames 120. To save output use
"Open Shader.cmd" --frames 120 > run.txt 2>&1. SHA256SUMS records each file.
Under PowerShell use Get-FileHash -Algorithm SHA256 to check file identities.
The included SDL DLL is 3.4.20. The machine supplies the Vulkan loader and
driver. Native Windows WDDM display, compositor and physical output require
separate observation. No timing or physical scanout qualification is implied.
END
find . -maxdepth 1 -type f ! -name SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum > SHA256SUMS
cd "$W/stage"
python3 -m zipfile -c "$E/tower-live-v-win64.zip" 'Tower VSync'
python3 -m zipfile -e "$E/tower-live-v-win64.zip" "$W/replay"
(cd "$P" && sha256sum -c SHA256SUMS)
