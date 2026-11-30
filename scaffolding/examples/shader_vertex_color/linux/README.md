# Vertex-color sample for Linux x86-64

Extract the archive and keep the `tower-vertex-color` directory together.
From its parent directory, run one of these commands. An absolute path to
`open` works from any directory.

```sh
./tower-vertex-color/open                 # Two triangles. C swaps red and blue.
./tower-vertex-color/open --three-quarter # Perspective triangle, red scaled by 3/4.
./tower-vertex-color/open --perspective   # Same triangle, unscaled red.
```

The window starts at 64×32. In either perspective mode, focus the window
and press **C** to change the middle vertex value from 0.5 to 0.75. Resize
to see the edited triangle at the new extent. Press **C** again to restore
the original values. Close to quit, or add `--frames 120` for a bounded run.

The launcher selects `--bound-vertex` and starts `tower_vulkan_window` with
the packaged `lib/libSDL3.so.0`. The two-triangle scene uses `vertex.spv`
and `fragment.spv`. The perspective scenes share `perspective_vertex.spv`
and select `three_quarter_fragment.spv` or `smooth_fragment.spv`.

Use a glibc 2.34 or newer x86-64 system with Bash, libatomic, GBM, a Vulkan
loader and a Vulkan 1.3 driver with dynamic rendering and a queue that can
present to your desktop. Supply the client libraries for the active desktop
(X11 or Wayland with xdg-shell). Startup prints the SDL display driver,
adapter and selected shader digests. To request X11 or Wayland, set
`SDL_VIDEO_DRIVER=x11` or `SDL_VIDEO_DRIVER=wayland` when launching.

Run `(cd tower-vertex-color && sha256sum -c SHA256SUMS)` to check the files.
The Linux executable and shaders were built from Tower b4f16158 with the
published bb8ff1d4 compiler. SDL 3.2.24 and its notices come from the
5824adeb Linux desktop archive. See `licenses/` for third-party notices.
[Sample source and build instructions](https://github.com/TrevorSundberg/tower/tree/b4f161586d2125fa63d0b701e6999244a645bd7e/scaffolding/examples/shader_vertex_color)
