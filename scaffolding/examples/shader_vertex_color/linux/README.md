# Two vertex-colored triangles for Linux x86-64

Run `./open` on an X11 or Wayland desktop. The window requests 64×32 pixels.
Focus it and press **C** to swap the red and blue triangles. Press **C** again
to restore the colors. Resize the window to enlarge the drawing. Close it
to quit. For a bounded run, use `./open --frames 120`. You can run the
launcher by path from another directory. Keep the extracted files together.

Use a glibc 2.34 or newer x86-64 system with Bash, a Vulkan loader
(`libvulkan.so.1`), a Vulkan 1.3 driver with dynamic rendering, swapchain
support and a graphics queue that can present to your desktop. The executable
also links libc and libatomic.so.1. The bundled SDL 3.2.24 links libm,
libgbm.so.1 and libc. Supply the display libraries for the active backend
(X11 or Wayland client, cursor, EGL and xkbcommon with xdg-shell). The first
lines of output identify the selected display driver and adapter. To request
one backend use `SDL_VIDEO_DRIVER=x11 ./open` or `SDL_VIDEO_DRIVER=wayland ./open`.
Run `sha256sum -c SHA256SUMS` in the extracted directory to check every payload.

The executable and checked SPIR-V modules come from the qualified build of
Tower 19f80510 in rendering receipt c532e243-b749-4c7b-bdc7-1d567f4af484.
The vertex and fragment sources are editable Tower. The SDL binary and its
notices come from Tower's 5824adeb Linux desktop archive, built from the
SDL 3.2.24 release (source SHA-256
`81cc0fc17e5bf2c1754eeca9af9c47a76789ac5efdd165b3b91cbbe4b90bfb76`).
See `licenses/` for third-party notices.
[Sample and build instructions](https://github.com/TrevorSundberg/tower/tree/19f80510770a89a29225d3f628df68d80e24c863/scaffolding/examples/shader_vertex_color)
