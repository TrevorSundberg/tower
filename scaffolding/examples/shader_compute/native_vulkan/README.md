# Link the guarded word transform into a Linux Vulkan application

On Linux x86-64, install LLVM/Clang 19, GNU make 4.3 or later, GNU binutils,
SPIRV-Tools, the Vulkan loader and Khronos validation layer. Select the ICD
for a Vulkan 1.3 compute device. From the repository root run

```sh
rules=$PWD/scaffolding/examples/shader_compute/native_vulkan/Makefile
out=$PWD/build/linked_words
mkdir -p "$out"
make -C "$out" -f "$rules" -j2
(cd "$out" && ./linked)
make -C "$out" -f "$rules" check
```

Only the executable and ordinary system libraries, driver and validation
layer are needed at launch. The process writes the completed 304-byte packet
to `readback.bin`. Set `SDK` if the SPIRV-Tools installation prefix differs
from `/usr`. The build extracts and verifies the published 0323b8ae shader
compiler. An installed copy can be selected with `SHADER_TOWERC`.
`TOWERC` selects the application compiler and its adjacent runtime.
`HOST_SYSROOT` selects the Linux sysroot for linking the build-time verifier.

[The selector](select.tower) returns the imported function value
`kernels.mix_word`. The build uses the symbol-request interface for that
selector. The guest uses the same declaration in its ordinary CPU loop.
A build-time Tower verifier reconstructs the complete canonical receipt for
the scalar Linux Vulkan word package from the actual code. This checks the
target, format, source and device entries, stage, workgroup, storage layout
and payload digest before embedding. The ELF accessor borrows the aligned
bytes and their length from a read-only load segment. The Vulkan provider
checks the supplied span and the SPIR-V execution model and entry name,
creates a frame-owned module from that address and uses it in the compute
pipeline. The frame releases its pipelines and module after completion.

The native guest is derived from the portable command sequence at build
time. Its shader constructor takes the linked code in place of the portable
asset lookup. The storage binding covers nine u32s at offset 256, and both
the copy and the CPU expectation cover all 304 bytes. The package compiler
selects a statically returned function through the separate build request.
This example has no general Tower expression for compiling a function into
a Vulkan module during ordinary application compilation.

For an incremental check in a disposable checkout, edit only the multiplier
in `../transforms.tower` from 17 to 19. Repeat the same make and launch
commands in the same output directory. The compiler must regenerate both
the CPU guest and the SPIR-V. For the 19 case pass the edited 304-byte oracle
as `EXPECTED=/absolute/path/to/expected.bin` to the check target. Restore 17
and repeat. After each successful build `make -C "$out" -q -f "$rules" linked`
must exit zero. The expected packet SHA-256s are
`d8c1664cce6b95e98a467528ee35cd26581f3a7272985190d45204df8869215b`,
`000ce322b2ba7f428bf261af3fa0bbedd84c5b636d70e579912f2dc9f69099de`,
and the first digest again. The check target also extracts the linked bytes,
compares them to the compiler output and runs a short-range refusal through
the real provider.
