# Host 11 presenter qualification

Assignment 235dc726-a618-4795-a68a-61ae83bc48a1 qualified the six-entry Win64 presenter on the retained Quadro RTX 6000. The ready-to-run package is `portable/tower-presenter-win64.zip`. Its SHA-256 is `01c7c11cd43c9e2442a88ab4b72caf442143c6a8f26bffac13134e57c46659b2`. Extract it before running. The ZIP includes the unchanged old client executable, six-entry client, castle sample, DLL, link library, SDL3, header, licenses, instructions and a SHA-256 manifest. All three executables ran from a fresh extraction in a directory with a space. Run `sha256sum -c SHA256SUMS` from the evidence directory to verify the packet members.

## Revisions and inputs

| Input | Identity |
| --- | --- |
| Retained Win64 source | 58744ad2044a8c74d2da355780cb750a78c4ef7d |
| Accepted four-entry ZIP | SHA-256 6397e2a9756d0e48f2b803acb257e90d7674a3791a3ce9c1aab1ef177b6b6014 |
| Manager's integration reference | f63eb74642fe352cb070ba80619f91ddf1617a63 |
| Rendering patch | rendering.patch.gz, SHA-256 bb202ff505ff9aaa60ee9e62566aafdbe120ed206b1deebd983f6ae4bd3c31ef |
| Actual source compiled | 97d5640497fba92818bf9578705218996f16a384 |
| Local journal and bundle tip | 73043bbff0f54736791fdc242ec6c114fbd181f7 |
| Pinned Linux x64 Tower compiler | SHA-256 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896 |
| SDL Windows development package | Official SDL 3.4.20 VC ZIP, SHA-256 1ec3009655ee37b1f73e52b3b120acc5afd8abaf9532f3303b1bf1dfe91b5969 |
| Vulkan import definition | SDK tag vulkan-sdk-1.4.328.1 at 0a278cc725089cb67bf6027076e5d72f97c04d86, file SHA-256 9ba339b7f5ee2df28487698a6840ecf095fac58b415c2c89ad9f161e9d316378 |
| Generated Win64 loader import library | SHA-256 15e1732dd124fc9e03382f14304f1a6bcb19a90ce348c402b6fbdcc8a64c537c |

The worker received the bounded patch; its repository could not resolve the complete f63eb746 object. All twelve resulting blob IDs match the patch's postimage prefixes. The bundle replays on the retained 58744ad2 prerequisite. Shader pilot 42ae6970 preceded this assignment; its compiler changes were outside the presenter inputs.

## Build and run

Use an isolated local clone of the retained checkout on main. With the evidence directory in `E` and the new build directory in `OUT`, run the following from the source root. Set MINGW_SYSROOT to the x86_64-w64-mingw32 target root, MINGW_GCC_LIB to the matching directory containing libgcc.a and libatomic.a, and SDL3_ROOT to the extracted VC package. Put LLVM 19 tools on PATH and expose libLLVM.so.19.1 to the bootstrap. All directory variables are absolute. The two builders create new output directories.

```bash
set -euo pipefail
test "$(git rev-parse HEAD)" = 58744ad2044a8c74d2da355780cb750a78c4ef7d
mkdir -p "$OUT"
(cd "$E" && sha256sum -c SHA256SUMS)
gzip -dc "$E/rendering.patch.gz" >"$OUT/rendering.patch"
git apply --check "$OUT/rendering.patch"
git apply "$OUT/rendering.patch"
(cd bootstrap/linux-x64 && sha256sum --check --quiet SHA256SUMS)
llvm-dlltool -m i386:x86-64 -d "$E/vulkan-1.def" -l "$OUT/vulkan-1.lib"
export VULKAN_IMPORT_LIB="$OUT/vulkan-1.lib"
bash scaffolding/examples/build_vulkan_window_win64.sh "$OUT/sample"
bash scaffolding/library/graphics/vulkan/build_win64_presenter.sh "$OUT/dll"
llvm-readobj --coff-imports --coff-exports "$OUT/dll/tower_presentation.dll"
llvm-nm "$OUT/dll/tower_presentation.lib"
```

The unedited loader definition was retrieved from [Khronos Vulkan-Loader](https://raw.githubusercontent.com/KhronosGroup/Vulkan-Loader/0a278cc725089cb67bf6027076e5d72f97c04d86/loader/vulkan-1.def). The regenerated library includes vkCreateSemaphore and vkDestroySemaphore. The SDK file supplies 19 names beyond the retained definition. All Vulkan imports exercised here were also present in the retained definition. The raw symbol membership checks are in `logs/sdk-symbol-verification` and `logs/sdk-additions.txt`.

For the independently compiled host, use the Tower invocation in `commands/build-client.sh`. On another machine substitute its source, fixture, SDK and output directories. This client links the new presentation import library and imports both new calls by name. The six-entry client import table can be inspected in `logs/six-imports.txt` (the two presenter names are in its tower_presentation.dll descriptor). The old PE's three named imports and the four-entry probe exercise the compatible surface-owning API. See `logs/old-imports.txt`, `logs/old-exports.txt`, `logs/dll.txt`, `logs/import-lib.txt` and the empty ordinal comparison diff. The SDK package intentionally ships the byte-identical previously accepted win32_owner.exe. The repository build also produced and clean-reproduced a fresh PE from that source.

```bat
tower_vulkan_window.exe --frames 120
SDK\win32_owner.exe
SDK\six_entry_client.exe
```

The observed hardware, exact commands, private host tool paths and flags are in `commands/` and `logs/`. Native builds use `commands/native.sh` then `commands/native-run.sh`, with the host SDL library built from SDL tag release-3.4.20. The latter script links and launches the executables. Under X11 with a window manager the independent repeat commands are:

```bash
native/borrowed --capture
native/borrowed --raw --capture
native/union_latest --capture
native/normal --present-mode 1000361000 --frames 12
gdb -nx -batch -x "$E/commands/chain.gdb" --args native/union_latest
gdb -nx -batch -x "$E/commands/fence.gdb" --args native/borrowed
```

The last debugger script uses offsets from the supplied build recipe's exact native binary. The ELFs for those two traces and the SDL shared library are in `native/`. Set LD_LIBRARY_PATH to that directory and provide the system Vulkan loader, glibc, libatomic, a supported NVIDIA driver and a mapped X11 desktop. The vendor UUID, library selection, per-return GDB traces, X11 geometry, before/after client lists, all PNGs and full-raster checks are in the packet. The Windows and Linux hardware runs used the same physical Quadro on the same slot. There was no software-adapter run.

## Observed contracts

| Path | Display, return and teardown evidence |
| --- | --- |
| Original USER32 executable against both DLLs | 160 successful frames over two attachments on one window. Red and green captures each matched all 424×277 pixels and each other across DLL versions. Missing ICD returned 1. The separate four-entry probe got the same refusal and detach results on both DLLs. |
| Six-entry Win64 client | Entry 5 selected FIFO or immediate and preserved the destination on refusal. Entry 6 borrowed the client's live queue, swapchain, acquired image index and selected binary wait. Twelve red and twelve green frames passed. All 320×200 pixels matched the expected marker. Each pending image was reacquired and its fence waited before semaphore destruction. Missing ICD returned 1. |
| Signed return control | A private recording vulkan-1.dll inspected the one-wait, one-chain argument struct and returned 0, 1000001003, -1000001004, -4 and -1000000000 through the packaged production DLL. The independent Win64 caller checked the sign, value and call count. This control did not induce device loss on hardware. |
| Game window | Both native and Wine displayed both 720×450 castle phases with exactly 34,200 white pixels in each. Full rasters matched the independent bitmap. The original and rebuilt Wine samples matched byte for byte at the pixel level. Unsupported mode exited 1 and bad CLI exited 2. WM close exited 0 and restored the original client list. |
| Native borrowed queue | One VkDevice enabled dynamic rendering, KHR latest-ready and EXT maintenance1. The original ABI path, raw Vulkan control and latest-ready variant each displayed 48 marker frames plus 12 successful fenced retirement presents. Four chain lifetimes, resized/fullscreen/restored draws and every marker pixel matched. In the variant, that same device exercised latest-ready and immediate. `logs/union_latest.trace` records the device-create extensions, pNext flags and the handle used in each creation. |
| CPU v1 oracle | `logs/fixture-parent`, `logs/fixture-source.sha256` and `logs/cpu-rows.stdout` establish source identity, rejected short inputs, offsets 4/16, pitch 12, guard preservation and RGBA 17/34/51/255. |

## Validation coverage

The full journal entry is in `journal.md`. It includes the warm matched measurements and the Draw revision recorded by the existing Tower handoff. Test binaries used Wine 8, discrete Quadro RTX 6000, NVIDIA 615.71.10, queue family 0 and a private TigerVNC X11 desktop. Genuine Windows/WDDM, physical monitor scanout and timing, split-family queues and the private Draw game remain open.

Khronos validation layer 1.4.363.1 with the 1.4.328 loader, synchronization validation and full synchronization checks completed all six final runs with zero validation warnings or errors. `logs/validation363-*` records device layer insertion, exits and application completion. The older 328 layer reported MissingAcquireWait in the one-wait clients. `logs/fence.trace` records acquire, successful fence wait, reset, submission using the same fence, and present consuming the selected semaphore, including each VkResult. The 328 validator checked whether the fence was currently in flight. The 363 validator checks historical acquisition-wait state. Pilot logs are retained, including the 239 and 313 layer limitations, a mixed-settings warning and the failed use of an X11 SDL backend in the Windows guest. The Debian SDL3 binary required glibc 2.38, so the native application used an SDL3 build targeting the host glibc. Private SDK setup trials, Linux header and optional XTEST probes are retained in `logs/build-sdl*`.

Native address-only ASan completed the borrowed sample. Unfiltered LSan reported 22,336 bytes in 12 allocations; both caller PCs resolve to NVIDIA glcore in the same run. TSan first failed at ASLR startup and then faulted in its runtime on the hardware path. The PC mapping, exit statuses and instrumented function bodies are in `logs/`. Native Windows, Win64 sanitizers and source-level UBSan were unavailable here. The 12-frame timings include process startup and WSI waits. No physical scanout latency was measured.
