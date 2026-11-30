
Use `./bin/tower_vulkan_window` from rendering job
`5a81305c-def7-4c09-8ad2-2b1b53acae93` (receipt SHA-256
`db955f45ae12e78526fb3865f6e5c2b82d1b110905a7eb3764043a630c30c8b1`).
The producer built the ordinary game at `ad2b4b0f` with the checked-in
x86-64 bootstrap, LLVM 19 and SDL 3.2.24. The previous archive supplies the
launcher, SDL, ABI notes and licenses. From the repository root, use Bash,
GNU tar, gzip, findutils and coreutils, and supply a fresh output filename.
[Game build and link commands](https://github.com/TrevorSundberg/tower/blob/ad2b4b0f93eeb95fabbcd442e1fe715f3e643006/scaffolding/examples/tower_vulkan_window.md#build-and-open)

```sh
scaffolding/examples/linux_window/package_display_modes.sh \
    /path/to/bin/tower_vulkan_window \
    playground/examples/downloads/tower-vulkan-window-b63a32f8-linux-x64.tar.gz \
    ./tower-vulkan-window-ad2b4b0f-linux-x64.tar.gz
```

| File | SHA-256 |
| --- | --- |
| `tower-vulkan-window-ad2b4b0f-linux-x64.tar.gz` (1,298,305 bytes) | `d8f6b937095c1863dcd9948394d6e15b3f85f3140a14c9ca11e32d98978cd51b` |
| `tower_vulkan_window` | `d35a2ba0871e30ba318e4b2d7f7c852587f9ac320d2f71c2dd45fcc058e804cf` |
| `lib/libSDL3.so.0` | `a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf` |

On two virtual Sway outputs, the first exclusive castle in this archive filled
the selected output. Alt+Enter restored a floating 720×450 client at both
output scales. [Package tests and compositor captures](../../../docs/temporal-opcode-research-journal.md#selected-output-startup-in-the-relocatable-linux-castle)

[Previous archive and b63a32f8 recipe](https://github.com/TrevorSundberg/tower/blob/1edfd314f519209498e7d86bd0058bc0e8b26f9e/scaffolding/examples/linux_window/README.md#reproduce-the-linux-game-archive)
