# Tower Vulkan u32 compute pilot v1

Select an ordinary exported Tower function taking and returning one scalar
`u32`. The pilot compiles the file with Tower's regular module lookup,
grammar installation and semantic frontend, selects the named definition,
and emits SPIR-V assembly on stdout. Assemble and validate with SPIRV-Tools.
Each module has one compute entry named `main`. The installed Tower driver
continues to provide its existing targets.

## Compiler and shader contract

The pilot opens an owned `DriverRequest` and calls
`execution_session_compile_sources_world` with its snapshots, world and
module environment. The frontend uses an eight-byte address profile on this
host. Address-typed values and pointers cannot cross the shader interface.
Rendering reads `SemanticProgram.functions` and `sem_get` on live checked
entities. Selection requires a unique, exported, non-foreign definition.
The visitor follows ordered blocks, initialized u32 declarations, constant
operands, bound reads, binary expressions and one return. It accepts
`OMul`, `OAdd`, `OSub` and `OXor`. Each operand is read before its parent
operation. Arithmetic on shader words wraps modulo 2³². An unsupported
reached expression, statement, operator or signature rejects the whole
selected entry. Other exported functions are independently selectable.
Width one and width four produce identical target text and rejection messages.

The target is Vulkan 1.1, SPIR-V 1.3, Shader capability, Logical addressing,
GLSL450 memory model and GLCompute execution. The shader reads
`GlobalInvocationId.x`. Set 0 binding 0 is one read/write storage buffer.
Its block has one runtime array of 32-bit unsigned integers at offset 0,
stride 4. There are no push constants. For N words, bind exactly 4N bytes
on the tested little-endian host and dispatch (N,1,1) with local size (1,1,1).
The host must grant one word per x invocation within device range and
dispatch limits. The wrapper loads that word once, evaluates the selected
function and writes to the same address. See the
[Vulkan SPIR-V environment](https://docs.vulkan.org/spec/latest/appendices/spirvenv.html).

## Submission, completion and readback

The Linux x64 fixture borrows the validated graphics/compute queue from
the existing counted-draw fixture. This particular host path consequently
requires Vulkan 1.3, dynamic rendering and indirect-count support in addition
to the shader's requirements. The resource provider checks the supplied
SPIR-V digest and uses `vk_create_shader_module`. Host shader bytes may be
released once module creation returns. A completed pipeline has its own
lifetime. The submission owns the pipeline, exclusive queue access, descriptor
set and its bound buffer, command pool and fence until GPU retirement.

The fixture updates eight words in a host-visible storage buffer, records
a transfer-write to compute-read/write barrier, binds the pipeline and
descriptor, dispatches eight workgroups, and records a shader-write to
host-read barrier. It submits once, waits on the fence, maps the allocation
and invalidates the whole mapping if the memory lacks host coherence.
The readback borrows the mapping only through comparison. A failed wait
requires a device-idle drain or device loss before resource release.
See the [Vulkan synchronization examples](https://docs.vulkan.org/guide/latest/synchronization_examples.html).

## Reproduce on host 11

Use public rendering baseline `d779b775ddf6434b976e6214670507446a707f13`
over Tower main `a580e70af42e67d5309c4121737fa9e21652a9dd`.
The review packet contains `source.bundle` over that prerequisite and the
exact build, measurement and test commands. Extract its top-level `e/`
directory under a working directory containing the bounded checkout at
`src/`. Set `D` to that directory. `SDK` selects the extracted Debian x64
LLVM 19, SPIRV-Tools, Vulkan loader, Khronos validation layer and libc startup
objects. The host must expose an NVIDIA ICD at the path in `env.sh`. The
normal replay verifies the checked-in bootstrap, builds the standalone
programs from source, and tests modified source, secondary entry, rejections
and the prior rendering controls. No cached compiler override is needed.

```bash
export D="$PWD"
bash "$D/e/rebuild.sh"
bash "$D/e/check.sh"
bash "$D/e/entry-check.sh"
```

Run one dispatch from the same directory after building.

```bash
source "$D/e/env.sh"
file="$s/examples/shader_compute/transforms.tower"
"$b/emit_compute" "$s" "$file" mix_word 1 > mix.spvasm
spirv-as --target-env vulkan1.1 mix.spvasm -o mix.spv
spirv-val --target-env vulkan1.1 mix.spv
spirv-dis mix.spv -o mix.dis
"$b/cpu_words" mix_word > cpu.bin
"$b/dispatch_words" mix.spv "$(sha256sum mix.spv | cut -d' ' -f1)" \
    "$(od -An -v -tx1 cpu.bin | tr -d ' \n')"
```

## Observations

Physical device 0 was an NVIDIA Quadro RTX 6000, discrete, UUID
`26f60f6cead65faf0253a959b2e93a2d`, driver 615.71.10, queue family 0,
index 0. All three modules passed validation and reached a signaled fence.
Every row below is a 32-byte little-endian sequence independently compared
as literal test data, native Tower output and device readback. The memory
flags were 6 (host visible and coherent). Each run reported zero validation
warnings/errors. Inputs were 0, 1, 7, 256, 0x7fffffff, 0x80000000,
0xfffffffe and 0xffffffff.

| Entry | Literal, CPU and GPU bytes |
| --- | --- |
| `(x * 17 + 34) ^ 51` | `1100000000000000aa0000001111000022000080110000803300000022000000` |
| Edited `(x * 19 - 34) ^ 51` | `edffffffc2ffffff50000000ed120000f8ffff7fedffff7f8bfffffff8ffffff` |
| `twice_word(x) = x + x` | `00000000020000000e00000000020000feffffff00000000fcfffffffeffffff` |

The edit changes `OpConstant 17` to 19 and `OpIAdd` to `OpISub`. Division
exits 1 with `Vulkan u32 compute cannot lower entry: /` and zero assembly
bytes. The native and Vulkan executables are separate processes, with the
native oracle linked against the original or edited function as appropriate.

The rendering RGBA8 fixture traces to Tower `3dd5f11f` over the specified
public main. This worker checked both Tower source hashes against that Git
object and replayed the positive and short-pitch, short-source and short-span
controls. The guarded 2×2 GPU clear returned
`a5a5a5a5112233ff112233ffa5a5a5a5112233ff112233ffa5a5a5a5a5a5a5a5`.
The Draw CPU reference revision recorded in the published
[RGBA8 contract](../../library/graphics/vulkan/readback_v1.md) is
`36f61b4b312e41846742985bab4884f99f2c62ed`. This run exercised Tower's
copy and oracle. The counted control also returned `4080bfff` at all four
pixels on its raster pass.

## Handoff

Rendering owns the entry ABI, SPIR-V mapping, Vulkan submission and fixtures.
For driver adoption, the compiler manager can supply the already-checked
`SemanticProgram` and requested export to `compute_shader` before any LLVM
normalization. Its result buffer must be fresh and caller-owned. Driver work
includes target/entry option handling, a versioned target identity, SPIR-V
assembly or encoding, error propagation, and package-level tests.
The graph tags used here are private to the pinned compiler revision.
Scope remains scalar integer compute on one Linux device. Floating point,
other stages, other Vulkan implementations, noncoherent memory and WebGPU
require separate tests.

## Build the pilot without the packet

On the tested Linux x86-64 glibc host, set `SDK` to the tool/sysroot above,
or `/` for a matching system installation. Run from the Tower checkout.
The per-function sections let the ELF linker drop unused host entry points.
The library and runtime on the final link line are explicit. These commands
build the compiler-side pilot independently of the Vulkan fixture.

```bash
set -euo pipefail
SDK=${SDK:-/}
s="$PWD/scaffolding"
tc="$PWD/bootstrap/linux-x64/towerc"
lib="$SDK/usr/lib/x86_64-linux-gnu"
export PATH="$SDK/usr/lib/llvm-19/bin:$SDK/usr/bin:$PATH"
export LD_LIBRARY_PATH="$lib"
b=$(mktemp -d)
(cd bootstrap/linux-x64 && sha256sum -c --status SHA256SUMS)
rt="$PWD/bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll"
opt -passes=internalize,globaldce \
  -internalize-public-api-list=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer \
  "$rt" -o "$b/runtime.bc"
llc -relocation-model=pic -function-sections -data-sections -filetype=obj \
  "$b/runtime.bc" -o "$b/runtime.o"
objects=()
for unit in compiler/units/{semantics,parser,entities,host_linux_driver} \
    compiler/{parser_presentation,parser_integration,units/template_build,utf8,frontend_units} \
    library/{bytes,graph_components} host/{syntax_baseline,work_linux,work_dispatch,entity_lifecycle} \
    examples/shader_compute/{compile_services,emit_compute}; do
  name=${unit##*/}
  "$tc" "$s/$unit.tower" --library --jobs 1 --target x86_64-unknown-linux-gnu \
    --bedrock "$s/bedrock.tower" --foundation "$s/foundation.tower" \
    --emit llvm-optimized -o "$b/$name.ll"
  llc -relocation-model=pic -function-sections -data-sections -filetype=obj \
    "$b/$name.ll" -o "$b/$name.o"
  objects+=("$b/$name.o")
done
ld.lld -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 --gc-sections \
  --export-dynamic-symbol=work_thread_entry "$lib/Scrt1.o" "${objects[@]}" \
  "$b/runtime.o" "$lib/libatomic.so.1" /usr/lib/x86_64-linux-gnu/libc.so.6 -o "$b/emit_compute"
"$b/emit_compute" "$s" "$s/examples/shader_compute/transforms.tower" mix_word 1 > "$b/mix.spvasm"
spirv-as --target-env vulkan1.1 "$b/mix.spvasm" -o "$b/mix.spv"
spirv-val --target-env vulkan1.1 "$b/mix.spv"
```
