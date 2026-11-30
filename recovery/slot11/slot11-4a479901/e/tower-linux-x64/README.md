# Tower Linux x64 development compiler

Compiler source 69229ecc5ecfd785ccdf786f0a1524e7effb951a includes the Vulkan input guard at d941d739ff8ad0daf3be24c8b591f80f9fdaf0b3. The build used the Linux x64 bootstrap with SHA-256 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896. Keep this directory together. Run these commands with Bash from its root.

```sh
sha256sum -c --quiet SHA256SUMS
ROOT=$PWD
WORK=$(mktemp -d)
cd "$WORK"
"$ROOT/towerc" "$ROOT/examples/shader_compute/transforms.tower" --target vulkan1.1 --entry mix_word --jobs 4 --depfile mix.d -o mix.spv
cmp mix.spv "$ROOT/verification/mix.spv"
"$ROOT/bin/spirv-val" --target-env vulkan1.1 mix.spv
"$ROOT/towerc" "$ROOT/examples/shader_compute/transforms.tower" --library --jobs 1 -o native.o
"$ROOT/verification/check_driver" "$ROOT/towerc" "$ROOT/examples/shader_compute/transforms.tower" "$ROOT/bin/spirv-val"
```

The launcher selects the adjacent LLVM 19.1.7 shared library, Z3 and SPIRV-Tools 2023.1-2 binaries. The compiler's language and runtime files live under bin/share/tower. Building CPU executables requires a matching Linux target SDK with glibc and CRT inputs. The ordinary compiler accepts that root through --sysroot. The guest host library object for linking C ABI main programs is in lib. The source of check_driver uses additional tool and compiler modules available in the bounded source bundle.

Host tests used Debian 12 x86-64 and glibc 2.36. HOST-LIBRARIES.txt lists the SONAMEs resolved for each executable. Device replay also requires a Vulkan loader, a compute-capable device and its ICD, and VK_LAYER_KHRONOS_validation with synchronization validation. Set VK_ICD_FILENAMES and VK_LAYER_PATH as required by the host. Execute the following in the same shell after compiling mix.spv.

```sh
hex=$(od -An -v -tx1 "$ROOT/verification/mix.expected.bin" | tr -d ' \n')
digest=$(sha256sum mix.spv | cut -d' ' -f1)
"$ROOT/verification/dispatch_words" mix.spv "$digest" "$hex"
```

The renderer records the selected device, queue, driver, fence, readback and validation count. The three little-endian oracle vectors contain eight u32 words each. Evidence records the results for mix_word, its edited implementation and twice_word. This is a compiler-manager review artifact.
