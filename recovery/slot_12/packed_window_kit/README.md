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

Edit `triangle.tower` or `color.tower`, rebuild that stage, and reopen the window. To draw a half triangle, change the position multipliers from 4 and 2 to 2 and 1. For different color bands, change `x * 65793` to `x * 197121` and `bands + 3351057` to `bands - 6706500`. The launcher reads both shader files on each launch. Resize the window by dragging a corner. Leave off `--frames` to keep it open until closed. Check the supplied package manifest before editing.

The three ordinary driver commands select exports named vertex, pixel and mix_word. Each compiled SPIR-V module has a Vulkan 1.1 entry named main. The compute example transforms eight unsigned 32-bit words in a storage buffer at set 0, binding 0 using eight workgroups of one invocation. On a machine with a suitable Vulkan device and the Khronos validation layer installed, run the packaged readback control:

```sh
hex=$(od -An -v -tx1 verification/mix.expected.bin | tr -d ' \n')
digest=$(sha256sum mix.spv | cut -d' ' -f1)
./verification/dispatch_words mix.spv "$digest" "$hex"
```

**Host requirements.** Use x86-64 Linux with the ELF interpreter /lib64/ld-linux-x86-64.so.2. The bundled LLVM library requires glibc 2.36 or later. Slot 11 ran Debian 12 with glibc 2.36. See HOST-LIBRARIES.txt for compiler/tool SONAMEs and ELF-VERSIONS.txt for the maximum imported glibc symbol version per shipped ELF. Install the matching host libraries, including libicu72, GNU libstdc++, libxml2, libffi, libedit, zlib, zstd and libtinfo. The kit includes LLVM 19.1.7's shared library, Z3, SPIRV-Tools, and SDL3. The display needs a working X11 or Wayland desktop with the corresponding SDL dependencies in DISPLAY-LIBRARIES.txt, a Vulkan loader and a Vulkan 1.3 ICD with graphics and presentation to a BGRA8/RGBA8 UNORM surface. Verification used X11 and the proprietary NVIDIA driver. The compute verifier additionally needs a compute-capable graphics queue and Khronos synchronization validation. Shader compilation alone runs without a display or a GPU.

**Provenance.** The editable window closure and pinned window runtime come
from rendering cf554cf2245b926e3a9e52c035b03276fd0ffad2 in the original
kit (SHA-256 f50ae27c1689e697283b76d5eba46c06b333fcc61e5eb353118cee8e484451ed).
The companion window.patch updates its two Tower files and its launch and
rebuild scripts. The Linux x64 driver and adjacent resources in this
package were built at 1ca69bf43e3fdc2688320f2bf6ce7f61657b95f2 using the
checked-in Linux bootstrap and LLVM 19. Use the packet's RUN.md to
reconstruct the compiler and this kit. Rebuild the Linux window with
`./rebuild_window` using LLVM 19 opt/llc, GNU binutils and the Linux
development files for libc, Vulkan and SDL's host libraries. The original
kit's checked stage modules, SPIRV-Tools, SDL3, notices and compute
verifier are included. The runnable demo uses the same window binary as
the capture in package-gpu/.


## Draw-time fragment color

For an exported Tower fragment `fn pixel(x: u32, y: u32, color: u32): u32`,
save the source as `color_regions_push.tower` and run
`./rebuild_shader push-fragment` with the accompanying updated driver. Run
`./open_fragment --push-colors 2643169 5941784 --frames 360`.
The window alternates the supplied decimal u32 words every 90 successful
presents. It binds one fragment-visible Vulkan push-constant range at byte
offset zero of size four, then records the selected word before each draw.
The shader reads the low three bytes as RGB when it returns that word.
The fourth output channel is opaque. Resizing can recreate the extent-specific
pipeline. Both module handles and the push layout live through the resize.

For the existing one- and two-coordinate shaders omit `--push-colors`.
The launcher selects `color.spv` by default and `color_regions_push.spv` when
`--push-colors` is present. It forwards the arguments in both cases. The default window creates an empty
pipeline layout. A caller using the third parameter must explicitly request
the matching layout. Shader filenames and digests carry no layout metadata.
