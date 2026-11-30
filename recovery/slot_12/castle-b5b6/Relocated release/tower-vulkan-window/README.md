# Tower Vulkan Window for Linux x86-64

From the extracted directory run `./open` for the castle in a resizable window.
Use `./open --list-display-modes` to find the ID of the display you want.
Use `./open --display ID --desktop` for fullscreen on that display. For
exclusive mode, put `./open --display ID` before a complete `--exclusive`
line from that display’s offers. Replace ID with the listed number. The last
two numbers in the offer give the refresh rate as a fraction in Hz. List
again after changing displays. Omit `--display ID` for automatic placement.
Add `--frames 120` for a bounded run.

Alt+Enter toggles fullscreen. In a focused floating window B toggles the border.
Use `./open --desktop` for fullscreen at the desktop timing. The compositor
can scale an exclusive drawable to the native output timing. A refused timing
produces a diagnostic. A Wayland disconnect reports `wayland_display_error`
and exits 1. Close a healthy window to quit normally.

The launcher locates the bundled SDL 3.2.24 relative to itself and selects
Wayland or X11. Keep the extracted files together. Use a Vulkan 1.3 driver
with dynamic rendering and presentation support. See DEPENDENCIES.txt for
the system libraries and licenses/ for notices. Run `sha256sum -c SHA256SUMS`
to verify the extracted files.

[Game source and build instructions](https://github.com/TrevorSundberg/tower/blob/ad2b4b0f93eeb95fabbcd442e1fe715f3e643006/scaffolding/examples/tower_vulkan_window.md)
