Tower Vulkan shader demo for Windows x64

Extract the whole ZIP. Double-click Open Shader.cmd to open the default
orange and blue shader. From Command Prompt in the extracted folder run

    "Open Shader.cmd" --push-colors 2643169 5941784
    "Open Shader.cmd" --push-colors 2643169 5941784 --frames 300
    "Open Shader.cmd" --frames 120

The first two commands change the x > y triangle between orange and green
every 90 presented frames using one fragment module. The other triangle
stays blue and the one-pixel diagonal stays ivory. Colors are decimal u32
with red in the low byte, green in the next and blue in the third.
Resize the window, press Alt+Enter for desktop fullscreen, then press it
again to restore the resized window. Close it or supply a frame limit.
The launcher accepts --desktop, --undecorated, and display-specific
--exclusive WIDTH HEIGHT RATE_NUM RATE_DEN. The application requires a
Windows x64 Vulkan driver supporting dynamic rendering and presentation.
The qualification capture used the Windows executable under Wine on Linux.

To edit a shader, use an x86-64 Linux host with glibc 2.36 or later and
the system libraries in linux/HOST-LIBRARIES.txt. The offline Linux
compiler, adjacent resources, LLVM and SPIR-V tools are in linux/.
After extraction restore tool permissions, edit the source, then rebuild
one stage and move its .tower, .spv and .id together to the Windows folder.

    chmod +x linux/towerc linux/bin/towerc linux/bin/spirv-*
    sh rebuild.sh push-fragment
    sh rebuild.sh fragment
    sh rebuild.sh vertex

The edited/ folder contains the earlier coordinate-only green shader.
recipe/REBUILD.md describes compiler source reconstruction.
For the window source and Win64 cross-link requirements see recipe/WINDOW.md.
