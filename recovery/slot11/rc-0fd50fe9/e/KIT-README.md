# Tower window shader kit for Linux x86-64

Extract the archive into a writable directory. From the extracted kit, run

```sh
sha256sum -c --quiet SHA256SUMS
./rebuild_shader vertex
./rebuild_shader fragment
./towerc transforms.tower --target vulkan1.1 --shader-stage compute --entry mix_word -o mix.spv --depfile mix.d
./bin/spirv-val --target-env vulkan1.1 mix.spv
./open_fragment --frames 280
```

Edit `triangle.tower` or `color.tower`, rebuild that stage, and reopen the window. To draw a half triangle, change the position multipliers from 4 and 2 to 2 and 1. For different color bands, change `x * 65793` to `x * 197121` and `bands + 3351057` to `bands - 6706500`. The launcher reads both shader files on each launch. Resize the window by dragging a corner. Leave off `--frames` to keep it open until closed. The package manifest describes the factory bytes and should be checked before editing.

The three ordinary driver commands select exports named vertex, pixel and mix_word. Each compiled SPIR-V module has a Vulkan 1.1 entry named main. The compute example transforms eight unsigned 32-bit words in a storage buffer at set 0, binding 0 using eight workgroups of one invocation. On a machine with a suitable Vulkan device and the Khronos validation layer installed, run the packaged readback control:

```sh
hex=$(od -An -v -tx1 verification/mix.expected.bin | tr -d ' \n')
digest=$(sha256sum mix.spv | cut -d' ' -f1)
./verification/dispatch_words mix.spv "$digest" "$hex"
```

**Host requirements.** Use x86-64 Linux with the ELF interpreter /lib64/ld-linux-x86-64.so.2. The bundled LLVM library requires glibc 2.36 or later. Slot 11 ran Debian 12 with glibc 2.36. See HOST-LIBRARIES.txt for compiler/tool SONAMEs and ELF-VERSIONS.txt for the maximum imported glibc symbol version per shipped ELF. Install the matching host libraries, including libicu72, GNU libstdc++, libxml2, libffi, libedit, zlib, zstd and libtinfo. The kit includes LLVM 19.1.7's shared library, Z3, SPIRV-Tools, and SDL3. The display needs a working X11 or Wayland desktop with the corresponding SDL dependencies in DISPLAY-LIBRARIES.txt, a Vulkan loader and a Vulkan 1.3 ICD with graphics and presentation to a BGRA8/RGBA8 UNORM surface. Verification used X11 and the proprietary NVIDIA driver. The compute verifier additionally needs a compute-capable graphics queue and Khronos synchronization validation. Shader compilation alone runs without a display or a GPU.

**Provenance.** The Linux development compiler and its 59 resources come from Tower 4208fcb653ae5131cd5504587c4d00df0613f27d. In the documented LLVM 19 development environment run `TOWER_BUILD_JOBS=1 bash playground/scripts/build-native.sh` with TOWER_BOOTSTRAP_COMPILER unset. The release uses the stripped towerc and normalizes only the generated LLVM ModuleID comments. The window binary, source closure, pinned window runtime, SDL and launcher come from 5117a30e at rendering revision cf554cf2245b926e3a9e52c035b03276fd0ffad2. To rebuild the window, install LLVM 19 opt and llc, GNU x86-64 binutils, Linux x64 C development files, Vulkan and libatomic. Run `./rebuild_window`, setting SYSROOT for a Debian-style target root if needed. The compiler launcher, external tools, accompanying notices and device verifier come from the reviewed 4a479901 distribution. The sealed qualification packet includes the source-bundle chain, tool identities, exact packaging recipe and readback evidence.
