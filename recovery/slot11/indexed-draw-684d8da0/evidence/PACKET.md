# Host 11 indexed draw handoff

Candidate 88821d95b29ecf1fd4d757e64572bf90d7fa060f, tree
5dcd063d2acd30fe95d95c541f05d84a94c75ef9. The registered main remains
62323bbe30d9674495563e7396a5f8bc22745151. Use the named HEAD from source.bundle.
The bundle requires Tower a580e70af42e67d5309c4121737fa9e21652a9dd.
tower-source.tar.gz is the standalone candidate source snapshot.
REPRODUCE.md includes the build, link and run commands for both platforms.

The primary receipts are linux_final, elf_dump, loader-bindings.txt, coff_dump,
qualified-imports, qualified-wine and the two final_cb disassemblies.
Each numbered or named command receipt has .cmd, .exit, .out and .err where
captured. The directory also retains early failures and intermediate binaries'
logs. The qualified binaries live in artifacts. On native Linux the successful
ELF checks layouts, exercises actual indirect Tower callback dispatch, opens
the instance and logical device and resolves the core entry through the
external loader. The Wine PE exercises the same sequence. It loads Wine's
implementation of vulkan-1.dll and selects the physical NVIDIA device. Neither
executes a Vulkan draw. Checks return 3 for mismatched layouts, 1 for failed
recording observations and 2 for loader/device failure. Success returns 0.

The compiler and SDK setup used Debian package payloads extracted with
dpkg-deb -x after checking the SHA-256 in deb-urls, extra-urls, zlib-urls and
xvfb-urls. The local SDK used the host /lib and /lib64 symlinks for glibc.
env.sh contains the exact build paths, binary search path, dynamic library
path and NVIDIA ICD. The DEF file is the unmodified Khronos Vulkan-Loader
v1.3.239 loader/vulkan-1.def. Clang read the installed Khronos header with
-ffreestanding and -idirafter. Its reference layout dumps are included.

Wine 8.0 used a dedicated win64 prefix and Xvfb with a private display.
For the extracted Debian distribution, the SDK's usr/lib/wine/wineserver
was linked to its adjacent wineserver64 and the x86-64 MinGW zlib1.dll was
copied into the prefix's drive_c/windows/system32. With env.sh loaded:

```bash
export WINEPREFIX=$D/wineprefix2 WINEARCH=win64 WINEDLLPATH=$LIB/wine
export PATH=$SDK/usr/lib/wine:$PATH DISPLAY=:113 XAUTHORITY=$D/xauth
export WINEDEBUG=fixme-all
# Use a private, authenticated X server on DISPLAY. This worker used Xvfb.
timeout 90 wine64 "$B/qualified.exe"
wineserver64 -w
```

Early attempts lacked a working wineserver path, zlib1.dll, or access to an
X display. The final run used Xvfb and exited 0. Wine logged an unrelated USB
service load error. No Wine prefixes or X credentials are distributed.

The reference input lacked libLLVM in the base container and the ordinary
initial invocation exited 127. With the SDK available the compiler diagnosed
the import and exited 1. The source Foundation allowed a successful original
build. The repaired module uses the parent-relative import. The benchmark
reuses explicit source Foundation for both input and repaired module.
Executable stdout compared equal across all four variant/job combinations.

ASan used the repo instrumentation tool on unoptimized Tower IR, LLVM's code
generator, and LLD for the instrumented executable. The ordinary Tower ELF
linker rejected the sanitizer object's relocation. ASan included leak
detection and ran through the hardware lookup. The TSan link needed
libgcc_s and the linked runtime failed its ASLR check before main. The trap
support object and external driver/loader were uninstrumented. The probe
has one calling thread and dispatches no GPU work.
