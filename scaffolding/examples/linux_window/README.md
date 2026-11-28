# Tower Vulkan Window for Linux x86-64

Extract the archive, open a terminal in the extracted directory and run `./open`. A white castle appears in a resizable window. Its background changes color every 1.6 seconds. Close the window to quit. Use `./open --frames 120` for a bounded run.

The package includes SDL 3.2.24 with native Wayland and X11 support. It uses the desktop's Vulkan loader, installed graphics driver and display libraries. The device must support Vulkan 1.3, dynamic rendering and presentation on the active display. See `DEPENDENCIES.txt` for the Linux ABI and libraries. Run `sha256sum -c SHA256SUMS` to check the extracted files.

On a Wayland desktop the launcher asks SDL to try Wayland first and then X11. On an X11 desktop it tries X11 first. The first line of a successful run names the selected SDL driver. The program also prints the Vulkan surface extension, adapter, driver, mode and frame count. FIFO (2) is the default. SDL's explicit driver hints work normally, including `SDL_VIDEO_DRIVER=x11 ./open` and the older `SDL_VIDEODRIVER` spelling. Display, Vulkan and swapchain errors return a nonzero status.

| Command | Effect |
| --- | --- |
| `./open --desktop` | Fullscreen at the current desktop timing |
| `./open --exclusive 1280 800 60 1` | Request an enumerated 1280×800 timing at 60 Hz. On Wayland the compositor can scale the drawable to its output. |
| `./open --adapter 1` | Select the second enumerated Vulkan adapter |
| `./open --present-mode 2` | Request FIFO explicitly |

An unavailable exclusive timing exits with a diagnostic. An unsupported presentation mode also fails. Third-party notices are in `licenses/`.
