# An imported nine-word Metal kernel in a Mach-O executable

This example requires the resident Metal loader from Tower PR 14,
`ce822325b14b10e0271d9054ca8114f4037c3190`. The application imports
`linked_words`. That module returns the checked `transforms.mix_word`
declaration. The CPU reference calls it directly. The Linux package driver
resolves the same selector from the application's imports and emits one
compute stage with device entry `main`, local size 1 and one read/write
storage binding at group 0, binding 0.

## Build

Use the source-built Linux x64 driver with symbol selection, LLVM/Clang 19,
SPIRV-Tools and the SPIRV-Cross shared library pinned by the native Metal
examples. From the Tower root on Linux:

```sh
playground/scripts/build_linux_x64.sh build/linux_x64
mkdir -p build/static_metal
make -C build/static_metal -f "$PWD/scaffolding/examples/shader_compute/static_metal/Makefile" TARGET=arm64-apple-macos11
make -C build/static_metal -f "$PWD/scaffolding/examples/shader_compute/static_metal/sdk.mk" check-prepared
tar -C build/static_metal -czf build/static_metal_inputs.tar.gz words.metal words.metal.manifest app.o runtime.o section.o
```

The Linux recipe (GNU Make 4.3 or later) passes the application triple and
Metal provider to the shared shader command. It runs the pinned translator
on validated intermediate SPIR-V. The resulting `tower.shader.prepare.v1`
receipt identifies the selected Tower entry, MSL digest, SDK profile and
expected final artifact `words.metallib`. Requesting final library bytes on
Linux reports the missing Apple finalizer. The module depfiles on both the guest and shader
include the selected Tower source. After an edit, repeat the make command.
Transfer the five outputs from the same build to the Mac. Preserve unchanged
file timestamps for incremental builds. On the SDK host with Xcode's Metal
tools and the same Tower checkout:

```sh
mkdir -p build/static_metal
tar -C build/static_metal -xzf build/static_metal_inputs.tar.gz
make -C build/static_metal -f "$PWD/scaffolding/examples/shader_compute/static_metal/sdk.mk" TARGET=arm64-apple-macos11
```

The macOS producer verifies the receipt against the target and MSL, compiles the generated MSL as macOS Metal 2.2 and links
the AIR into a metallib. The application linker puts that whole file in
`__TEXT,__tower_metallib`. The Darwin section-boundary symbols supply the
address and length to `metal_shader_from_memory`. The image mapping lasts
for the process lifetime. The loader copies the range and the frame owns
the resulting library and pipeline through completion. Pipeline creation
checks the function's kernel type before creating a compute pipeline state.

## Reproduce the byte and device checks

Assignment `ec6830c8-cc49-402c-bc66-4c4354ed11bd` contains the three
cross-linked executables, extracted spans, SDK inputs for relinking and CPU
oracles. To regenerate the Linux controls, supply PR 14's evidence archive
from assignment `7f3410a2-5cba-4563-9acf-25be2cc9dfd4`. Use fresh output
directories. For a private Debian toolchain, export `TOWERC` (source-built
driver), `SPIRV_SDK` (prefix containing bin/spirv-as and bin/spirv-val),
`SYSROOT` and `CROSS_LIBDIR`, and put the LLVM 19 tools on PATH.

```sh
scaffolding/tests/metal_frame/static_words/check.sh "$PR14_ARCHIVE" build/static_word_cases
# On the approved arm64 Metal device with the cases transferred:
scaffolding/tests/metal_frame/static_words/check_apple.sh build/static_word_cases build/static_word_results
```

Only the Linux fixture makefile consumes archived libraries. It pairs the
generated MSL digest with the digest from Apple's SDK build. Its TAPI files
describe the external symbols for LLD to bind to Darwin; the binary needs
the actual system libraries at execution. The Linux checks compare the bytes
at the Mach-O file offset, the LLVM section dump and the SDK library, and
check the resolved addresses in the start/end getters. Each shader edit
must rebuild the executable once and the next make query must report clean.

The Apple check runs a copy of each executable from a fresh directory,
with `TOWER_WORD_METALLIB` unset. Nine workgroups transform 36 bytes at
offset 256. After command-buffer completion the provider checks the whole
allocation. The script compares the saved 304-byte staging copy with the
separately linked CPU oracle, then checks the 256-byte prefix and 12-byte
suffix against the input. Device name, registry ID, OS build and display
driver inventory accompany the result. The named-loader and mutable-copy
lifetime checks from PR 14 still run through `metal_frame/check_words.sh`.
