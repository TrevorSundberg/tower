# Compiling Tower u32 compute shaders on Linux

Build the Linux development driver with the checked-in bootstrap and LLVM 19.
The build copies the executable and its resource tree to `build/native/`.
Move that directory as a unit. Install SPIRV-Tools on the host and put
`spirv-as` and `spirv-val` on PATH. The qualified assembler is Debian amd64 `spirv-tools
2023.1-2` (SPIRV-Tools v2023.1, executable SHA-256
`ba58866237b6c7b281eb7c71fe07dd05291c9c051c02e805782c80f444eba90b`).
The compiler runs both tools before publishing the shader. The disassembler is
used for inspecting the resulting interface.

```sh
bash playground/scripts/build-native.sh
TC="$PWD/build/native/towerc"
EX="$PWD/scaffolding/examples/shader_compute"
"$TC" "$EX/transforms.tower" --target vulkan1.1 --entry mix_word -o mix.spv
spirv-val --target-env vulkan1.1 mix.spv
spirv-dis mix.spv
"$TC" "$EX/transforms.tower" --library -o native.o
```

The shader target defaults to SPIR-V output (`--emit spirv`), written to
`tower.spv` unless `-o` selects a path. `--depfile FILE` records the checked
source and its imports. The frontend uses the pilot's eight-byte address
profile, then lowers the selected checked definition before LLVM
optimization. The compute ABI supports an exported `fn(u32): u32` with
initialized u32 locals, reads, constants, multiply, add, subtract, xor and
one return. The default compute module contains a GLCompute entry named `main`,
a 1×1×1 workgroup, and a read/write storage buffer at set 0 binding 0.
Each invocation uses its global x index to transform one four-byte word.
Bind one word per invocation. The module uses SPIR-V 1.3 logical addressing.
The [checked 2D grid](grid/README.md) also supports 8×8×1 workgroups.

Run the CPU-only driver regression from a temporary directory with the same
development environment. The test builds and validates two word transforms
and [a shader that copies a pixel](indexed_frame/copies.tower). A saved
`.bg` swizzle must emit the same SPIR-V as the two field reads. An invalid
selector into that pair must identify the call. The test also checks
that rejected divisions and unsupported indexed locals leave the previous
binary intact, and checks the source locations of declarations and temporary
records created by the compiler. Keep `indexed_frame` beside `transforms.tower`
so the driver can find the copy examples.

```sh
S="$PWD/scaffolding"
work=$(mktemp -d)
"$TC" "$EX/check_driver.tower" --library --bedrock "$S/bedrock.tower" \
  --foundation "$S/foundation.tower" -o "$work/check_driver.o"
"$TC" --link-executable "$work/check_driver.o" \
  "${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}/guest-host-library.o" -o "$work/check_driver"
(cd "$work" && ./check_driver "$TC" "$EX/transforms.tower" "$(command -v spirv-val)")
```

Compute is the default shader stage for vulkan1.1. The same Linux x64 driver also accepts
`--shader-stage compute|vertex|fragment`. The [window shaders](../shader_fragment/README.md)
give the graphics entry contracts and editable examples.

For WebGPU select `--target webgpu-spirv --shader-stage compute --entry mix_word`.
Both targets use the same checked Foundation function, workgroup profile
and set-zero, binding-zero storage layout. The [browser example](webgpu/README.md)
packages the editable Tower application and stage for the Playground. It also supplies guarded native reference bytes and a headless Vulkan replay.

### Checking shader helpers

The [compute parameter module](../../library/graphics/compute_parameters.tower)
checks direct calls reachable from a function marked with `ComputeParameters`
or `WordStoragePair`. Several branches may call the same helper. A call back
to a function already on the active path reports `recursive shader helper`
at the call that closes the cycle. A recursive CPU function outside the
shader's call graph can live in the same module.

A grammar can use [the same check](../../library/graphics/shader_checks.tower)
from its own `check` block. The [kernel_entry example](../../tests/check_hooks_cases/alt_stage.tower)
passes `checked_output()` to `check_shader_no_recursion`. The
[smooth_band example](../../tests/check_hooks_cases/check_hooks.tower)
shows how the check sees expressions after a rule expands its input.

### Editing the shader in Tower

Edit `mix_word` in [transforms.tower](transforms.tower). For example, changing
`(x * 17 + 34) ^ 51` to `(x * 19 + 34) ^ 51` changes the GPU result for
input `1` from `0` to `6`. The same function can run on the CPU as an oracle.
The Vulkan compiler supplies the storage-buffer load and store around that
function. In the disassembly above, look for `OpConstant` with value `19`
as the multiplier used by `OpIMul`.

The [browser compiler entry](../../host/llvm_worker.tower) also accepts
`mix_word` as a checked compute stage. Its WGSL reads and writes
`words_main[gid.x]` and uses the edited multiplier. This output is what
WebGPU's `createShaderModule` consumes. Open the standalone source ZIP in the
Playground, edit `transforms.tower`, and execute. The ordinary Tower application
dispatches nine workgroups and checks the complete guarded buffer. The native
runner compiles the same function to Vulkan SPIR-V and runs the same application.
[Source ZIP, native build and hardware checks](webgpu/README.md)

The [indexed storage fixture](indexed/README.md) uses the offline provider-selected
driver to compile an exported `fn(u32*): void` with explicit word accesses.
