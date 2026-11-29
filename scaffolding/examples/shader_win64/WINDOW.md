# Rebuild the Windows executable

Use x86-64 Linux with Bash, coreutils, Git and tar. Put the LLVM 19
executables clang, llvm-dlltool and lld-link on PATH. The checked host used LLVM 19.1.7,
glibc 2.36 and Wine 8. Wine is only needed for replay on Linux.
The closure contains the pinned Tower Linux bootstrap, Win64 runtime,
CRT and GCC target libraries, Vulkan and SDL3 x64 import libraries,
the ordinary CRT argument entry and all imported Tower sources.
The SDL DLL and its license come from the extracted demo.

Run from the extracted demo in Bash. Use a new directory for each build.

    set -eu
    package=$PWD
    root=$(mktemp -d)
    tar xf recipe/pe-build-files.tar.gz -C "$root"
    (cd "$root/source" && git apply "$package/recipe/window-scaffolding.patch")
    export SDL3_ROOT="$root/sdl3" VULKAN_IMPORT_LIB="$root/vulkan/vulkan-1.lib"
    export MINGW_SYSROOT="$root/sdk/usr/x86_64-w64-mingw32"
    export MINGW_GCC_LIB="$root/sdk/usr/lib/gcc/x86_64-w64-mingw32/12-posix"
    export LD_LIBRARY_PATH="$package/linux/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    cp SDL3.dll "$SDL3_ROOT/lib/x64/"
    cp SDL3-LICENSE.txt "$SDL3_ROOT/LICENSE.txt"
    bash "$root/source/scaffolding/examples/build_vulkan_window_win64.sh" "$root/result"
    cmp tower_vulkan_window.exe "$root/result/tower_vulkan_window.exe"

The target is x86_64-w64-windows-gnu. Windows only needs the extracted
distribution and a capable Vulkan driver to launch the built PE.
