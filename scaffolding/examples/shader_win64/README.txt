Tower shader window for Windows x64

Extract the entire ZIP. Double-click Open Shader.cmd to draw the color bands.
Drag a corner to resize. Alt+Enter switches to fullscreen and back. Close the
window to quit. Use a Windows x64 Vulkan driver that supports Vulkan 1.3,
dynamic rendering and presentation.

For a short on-device check, open Command Prompt in this folder and run

    "Open Shader.cmd" --frames 120

Expect the bands, both shader hashes, "first frame presented" and
"presented_frames=120". Run echo %errorlevel% afterward. Success returns 0.
The launcher also forwards --undecorated, --desktop and
--exclusive WIDTH HEIGHT RATE_NUM RATE_DEN. Use a supported display mode.

Edit and rebuild on x86-64 Linux, using this same folder. The included Linux
Tower driver targets Vulkan 1.1. It needs glibc 2.36+ and the host libraries
listed in linux/HOST-LIBRARIES.txt. If the transfer dropped executable bits,
run chmod +x linux/towerc linux/bin/towerc linux/bin/spirv-* first.

    sh rebuild.sh vertex
    sh rebuild.sh fragment

Edit triangle.tower for geometry or color.tower for the fragment color. For
a half triangle, change the two position multipliers from 4 and 2 to 2 and 1.
Rebuild the edited stage. Copy its .spv and matching .id back beside the PE
if using separate computers, then reopen Open Shader.cmd. The PE checks the
byte count and SHA-256 for each stage before loading it. SHA256SUMS describes
the original distribution. Linux tool notices are in linux/licenses.
