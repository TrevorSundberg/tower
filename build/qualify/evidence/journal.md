### Wine desktop qualification of the integrated Win32 row checker at 1edfd314

Assignment `9d6401e7` on rendering host 10 built published
`1edfd314f519209498e7d86bd0058bc0e8b26f9e`. The qualification branch
starts at `a72f142d`, which already contains a later native client-size
change. A Git archive of the requested revision supplied the entire bootstrap
and scaffolding trees. The sealed `043f6792` control came from receipt
`8afc933d`, SHA-256 `b3bbb16fc79c3a2d5ad4651aa552e290760e299c245327f706f6b7eefe3e8a0e`.
All 181 indexed files verified. The CPU readback oracle and row fixture in
that receipt matched both Git `3dd5f11f` and the integration tree.

The ordinary `scaffolding/examples/build_vulkan_window_win64.sh` ran with
`--perspective` and `--bound-vertex` in separate empty output directories.
Both invocations reproduced the same two Win64 executables. The PE compiler
was the checked-in Linux x64 bootstrap `45cf8ad4`, with LLD 19.1.7,
MinGW-w64, SDL 3.4.20, one job and timestamp zero. The published
`f623ce4d` compiler built the four Vulkan 1.1 modules. All passed
`spirv-val`. These are the build and launch SHA-256 values.

| File | SHA-256 |
| --- | --- |
| tower_vulkan_window.exe | `9ca17e17c381f47193c55df86d21303f6d9e3312fa9dc190bdf54d88a615d9cb` |
| vertex_window_probe.exe | `de6c3fbc89c4adbf96259ec4fce72be24bf4cff867074f333f1648f740809991` |
| perspective_vertex.spv | `fc6e7255aec78c1d23dd93e13ae3cacd6e9cb5eac28a314650df3fee690f8ad7` |
| smooth_fragment.spv | `42b2c8e137924f509b020c2133fcd9133a2542c00d205c6ad6179aee269f4094` |
| vertex.spv | `5bcb21a74b862fe326274d4e22037deb10767225887ad22cae506354981adef7` |
| fragment.spv | `cd6708d5765719ac37ee7e2b838c243b1fc0ac23f5c6f453481e686059b6e447` |

Wine 8.0 on X11 selected adapter 0, NVIDIA GeForce RTX 5060 Ti, driver
570.169, UUID `062a2b33f7a538ecb3373c28e610449d`, graphics and present
family 0. The perspective run kept foreground HWND `0x40050`, PID 292.
The independent comparison used `cmp` on all four bytes per pixel, then
extracted channels 2, 1, 0 and ran the retained Linux fixture. Direct
offset reads from the DIB files checked the four centers separately. The
clear sample began `33 22 11 ff` (hex). All three files exactly matched
the sealed Quadro captures, including the X byte. The extracted RGBs also
matched the Linux PPMs and both available offscreen base frames.

| Perspective phase | Client | Clear / nearest / adjacent | Four observed reds |
| --- | --- | --- | --- |
| Original | 64×32 | 1888 / 154 / 6 | 29, 60, 34, 58 |
| After C | 64×32 | 1888 / 156 / 4 | 39, 81, 38, 68 |
| Resized | 192×96 | 16992 / 1404 / 36 | 39, 81, 38, 68 |

The retained SwiftShader captures matched the fixed probes. Their full RGBs
differed from host 10 at 6, 4 and 36 red bytes respectively. The flat run
kept HWND `0x5004c`, PID 332, and reproduced all three sealed flat files.
Both games and both observers exited 0 after the observer posted WM_CLOSE.
In each run the trace joined 51 draws to 51 successful submissions and
presents, with 102 successful fence waits. Extracted modules 39 and 40
matched the corresponding files above and pipeline 41 selected them. The
flat trace used six vertices per draw and the perspective trace used three.

For the negative control, an X11 override-redirect window displayed the
retained 64×32 affine fixture exactly over the running game. The integrated
probe captured the substituted red 52 at (13,6), saved RGB identical to
the complete fixture, and exited 1. Removing the overlay let the same game
(PID 32) complete the ordinary perspective sequence. All three recovered
crops matched the positive run. The recovered probe and game exited 0.

Evidence archive `9d6401e7-5eef-45aa-a55e-7acf2cdeef06.tar.gz` contains
the executable package, both traces, run and build commands, input hashes,
reference captures and comparisons. The first private Wine prefix lacked
zlib1.dll and wineboot exited 53. Restoring the staged x64 DLL and updating
the prefix succeeded before the test launches. The existing native workflow
46467707953 exercised the sealed pair. Native Windows execution of the
two PE hashes above remains unverified. This evidence-only change adds no
runtime work and makes no performance comparison.
