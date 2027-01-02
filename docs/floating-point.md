# Scalar floating point

Tower provides `f32` and `f64` values in the shared type registry. They occupy
4/8 bytes, with 4/8-byte alignment under the current target profiles. They work
in locals, pointers, arrays, structs, generic containers, parameters and returns.

```tower
import tower;

fn accelerate(speed: f32, force: f32, dt: f32): f32 {
    return speed + force * dt;
}

var speed: f32 = 1.5;
speed += accelerate(speed, 2, 0.25);
var precise = 1.25e-3; // f64 without another type constraint
var staged = comptime(accelerate(1.0, 2.0, 0.5));
```

Decimal literals use digits on both sides of the point, or an exponent, such as
`1.5`, `1e3` and `2.5E-4`. A sign is a unary operation in Tower. Typed contexts
and peers constrain numeric literals; unconstrained floating literals use f64
and unconstrained integer literals retain i32. Typed values require explicit
conversions between integers and floats, or between f32 and f64. There are no
implicit promotions. Literal parsing rounds directly to the requested precision.
Out-of-range floating literals are errors; very small literals may round to zero.
The parser diagnoses literals exceeding its 4096-significant-digit scratch budget.

Arithmetic supports `+`, `-`, `*`, `/`, comparisons, unary signs, `++`/`--` and
the corresponding arithmetic compound assignments. Remainder, bitwise and shift
operations require integers. Float conditions require a bool comparison or
`convert(bool, value)`; both zeros are false and NaNs are true under that conversion.

Strict arithmetic uses IEEE binary32/binary64 encodings, nearest/ties-to-even
rounding and gradual underflow. Division by zero produces infinity or NaN as
appropriate. Comparisons with NaN are false except `!=`. Arithmetic NaNs have a
canonical positive quiet encoding. Unary minus toggles the sign bit, including
zero and NaNs; copying and `bits` preserve all bits and payloads. There are no
implicit exception flags, rounding-mode state, contraction or reassociation.

Under deterministic semantics, `convert` between floating widths rounds once
and canonicalizes NaNs, including same-width numeric conversion. For ordinary
native output, see [NaN conversions](#nan-conversions). Integer-to-float
conversion rounds normally. Float-to-integer conversion truncates toward zero and traps for NaN, infinity or
an unrepresentable result. A negative fraction truncating to zero is valid for
an unsigned destination. Float-to-float overflow produces infinity. `bits`
requires equal storage widths and is not a numeric conversion. For example,
`bits(f64, 9223372036854775808)` constructs negative zero; an integer literal in
that position takes the destination storage width and accepts its full bit range.

The reference implementation is ordinary Tower integer code in `library/float_bits.tower`,
shared by staged evaluation, both interpreters, and linked native/Wasm runtime
helpers. `library/float_rounding.tower` adds whole numbers, square roots and the smaller of two
floats in the same way. Native and Wasm values use LLVM float/double types and their scalar
calling conventions. Staging always uses this integer implementation, including when the compiled
function uses native arithmetic.

Canonical Foundation spells floating constants with `bits(f32, ...)` or
`bits(f64, ...)`, using signed integer spellings when the sign bit is set.
Reparsing reconstructs the floating operand with its exact bits. This also
preserves NaN payloads, which decimal text cannot express. Optimized LLVM import
reconstructs the same Foundation arithmetic/conversions from strict runtime calls.
The narrow-integer extension introduced semantics version 4 of
[packages](../playground/README.md). Packages of another version are
rejected before execution. Floating conversions also support i8/i16/u16.

`print` uses Tower decimal conversion, with 9/17 significant digits sufficient
for round trips. It uses scientific notation, retains a decimal point and zero's
sign, and writes `inf`, `-inf` or `nan` for non-finite values. This is deterministic
output, not yet a shortest-decimal formatter. Browser JavaScript only transports
the formatted bytes and converts foreign-call bit representations at the host ABI.

LLVM native/Wasm emission and both interpreters support these values. The C and
Roku source emitters currently diagnose floating operations; they do not silently
substitute integer arithmetic or inherit another runtime's floating policy.
Hexadecimal float literals, scalar math-library expansion, fixed vectors,
swizzles and hardware SIMD selection remain follow-up work. See the project
journal for the vector direction and validation/publication receipts.

## Native scalar lowering

The source-built driver accepts `--numeric-semantics native|deterministic`.
The default is `native`. The target triple, provider, execution profile and
output format remain separate request fields. Use `deterministic` for the
reference results of scalar floating-point arithmetic and numeric conversions.
Both choices retain checked float-to-integer conversion. Staging, selector evaluation, interpretation
and bytecode execution use the deterministic evaluator for both requests.
Foundation normalization also uses the reference path.

For ordinary programs the [native backend](../scaffolding/backend/lowering.tower)
uses LLVM arithmetic and conversions directly. It does not insert a canonical
NaN after each arithmetic operation. The [deterministic backend](#qualified-scalar-instructions)
uses qualified instructions or reference helpers. Temporal scalar and frame
profiles use strict helpers. Opcode recording uses automatic deterministic
lowering. The affected-test receipt includes the requested semantics.
Omission and explicit `native` share the same receipt. An external object cache
must include both the effective object target and the requested semantics in
its key, including for `--symbol` selection. The driver emits a fresh selected
object for each invocation.

The compiler in a page gives everybody's programs deterministic floats. Only the units
of the compiler itself get the processor's, when somebody builds the compiler in the
page. So they have the same LLVM text there as from the native compiler.

Shader packages, direct SPIR-V and shader artifacts embedded by the source-built
driver currently accept only native semantics. A deterministic request fails
before the shader is written. The provider identifies the shader interface
and format. Its ABI supplies no bitwise arithmetic guarantee. This scalar
contract does not qualify vector arithmetic, foreign calls, shared memory,
compiler self-targeting or a deterministic GPU profile.

### NaN conversions

| Operation | Ordinary native output (default) | Deterministic output and `comptime` |
| --- | --- | --- |
| Copy or reinterpret with `bits` | Preserve all bits | Preserve all bits |
| Unary minus | Toggle the sign bit | Toggle the sign bit |
| `convert` to the same float type | Preserve sign and payload | Produce the positive quiet NaN |
| `convert` between `f32` and `f64` | Result is a NaN. Its payload can depend on the target. | Produce the destination's positive quiet NaN |

The deterministic encodings are `0x7fc00000` for `f32` and
`0x7ff8000000000000` for `f64`. For example, converting an `f64` with bits
`0xfff8000000000042` to `f64` retains that word in ordinary native code.
Evaluating the very same expression at compile time returns
`0x7ff8000000000000`, including when building with native semantics.

The [floating language fixture](../scaffolding/tests/floating_point.tower)
requires deterministic conversions. When linking it directly, pass
`--numeric-semantics deterministic`. The [shared width checks](../scaffolding/tests/float_width_conversion_test.tower)
test both contracts. With a Linux x64 build configured for driver tests, run

```sh
ctest --test-dir "$TOWER_NATIVE_BUILD" --output-on-failure \
  -R '^tower-driver-(float-width-deterministic|native-values-native)$'
```

### Archived development SDK

The archived compilers retain the command-line interface of their own revision.
The Linux x64 SDK at `87ea23e1` includes probes for ordinary scalar add,
subtract, multiply, divide and unsigned conversion. Its archive SHA-256 is
`3a811474ec5ef2374c75f9a00c05ddac24fc1a9a599c431e046c17db7c7decc1`.
[Download the development SDK](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-linux-x64-87ea23e1.tar.gz).

Extract the archive, enter `tower-linux-x64` and run `sha256sum -c SHA256SUMS`.
Use the operations probe to inspect both float widths.

```sh
./tower examples/operations.tower --library --target wasm32-unknown-unknown --optimized-ir operations.ll -o operations.o
```

Use `--target x86_64-unknown-linux-gnu` for native output. The driver requires
LLVM 19.1 on the Linux host. The earlier add/divide compiler remains available
for reproducing the baseline. [Baseline SDK at 08668176](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-linux-x64-08668176.tar.gz).

### Qualified scalar instructions

For deterministic objects, executables, LLVM output and test executables,
the [target](../scaffolding/backend/target.tower) selects these operations
independently of the compiler host.

| Ordinary Tower operation | x64 and arm64 | Wasm32 |
| --- | --- | --- |
| Numeric conversion between or within `f32` and `f64` | Constrained widening or narrowing on width change, with a canonical NaN at every width | Scalar promote or demote on width change, with the same NaN selection |
| `f32` or `f64` addition, subtraction, multiplication and division | Constrained LLVM scalar operation followed by a canonical quiet NaN on an unordered result | LLVM scalar operation with the same NaN selection |
| Integer-to-float conversions from types other than `u32` whose entire range fits the destination significand | LLVM signed or unsigned conversion | LLVM signed or unsigned conversion |
| `convert(f32, u32)` and `convert(f64, u32)` | Constrained unsigned conversion | LLVM unsigned conversion |
| `==`, `!=`, `<`, `<=`, `>`, `>=` on `f32` or `f64` | Constrained quiet comparison inside the scope | Scalar Wasm comparison |
| Signed i32 to f32, and i64 or u64 to f32 or f64 (current source) | Constrained signed or unsigned conversion | Signed or unsigned conversion directly to the destination width |
| Other scalar operations | Existing reference lowering | Existing reference lowering |

The exact conversions added since the archived compiler include all 8- and 16-bit integers to either float
width, `i32` to `f64`, and 32-bit `usize` to `f64`. They produce the same
bits under every rounding mode.

The targets with a scope are x64 and arm64 Linux with the GNU C library, x64 and arm64 macOS,
`x86_64-pc-windows-msvc` and `x86_64-w64-windows-gnu`
([list](../scaffolding/backend/codegen_types.tower)). For constrained operations, generated code saves the
calling thread's MXCSR, or on arm64 FPCR and FPSR, selects nearest-even rounding with gradual underflow and masked
exceptions, and restores the saved value, including status flags. Adjacent
qualified operations in one basic block share the save and restore. Calls
into foreign code see the incoming environment. A subsequent group saves
the environment again, including changes made by the callee. Wasm32 scalar
instructions supply the rounding and underflow behavior directly. In
`a * b + c` the product rounds to the operand width before the addition.
[LLVM constrained floating-point intrinsics](https://releases.llvm.org/19.1.0/docs/LangRef.html#constrained-floating-point-intrinsics) · [WebAssembly floating-point operations](https://webassembly.github.io/spec/core/exec/numerics.html#floating-point-operations)

[Draw fixture qualification](temporal-opcode-research-journal.md#draw-scalar-default-lowering-on-the-linux-x64-gnu-and-wasm32-targets)

### Historical lowering options

For a compiler from the three-mode driver generation, `--float-lowering auto`
selects the target-specific qualified operations, and `--float-lowering strict`
selects the integer reference. The historical command below applies to
executables that list `--float-lowering hardware` in their help.

Use `--float-lowering hardware`
on x86-64 Linux GNU for six `f32` comparisons (`==`, `!=`, `<`, `<=`, `>`,
`>=`), unsigned `u32` to `f32` conversion, and numeric conversions between
`f32` and `f64`.
For example, compile a library and inspect its optimized IR with
`tower probe.tower --library --target x86_64-linux-gnu --float-lowering hardware --emit llvm-optimized -o probe.ll`.
Dynamic operands produce LLVM `fcmp` for comparisons, `uitofp` for unsigned
conversion, and `fptrunc` or `fpext` for a change in floating width. A NaN
converts to the positive quiet NaN in the destination width, including for
`convert(f32, x)` when `x` already has type `f32`. Narrowing rounds once,
including at the subnormal and overflow boundaries. Widening is exact for
every finite input. These conversions need no strict runtime helper at an
external C link. Operations such as `f64` comparisons and float arithmetic
still use the target's Tower runtime.

Each calling thread must use round-to-nearest/ties-to-even, mask floating-point
exceptions, and disable denormals-are-zero and flush-to-zero. Hardware instructions
can set floating-point status flags. Under these assumptions both signed zeros
compare equal, every ordered comparison with a NaN is false, and `!=` with
a NaN is true. Conversion rounds once, including values above 2²⁴.
The mode enables no fast-math flags, reassociation or contraction.
[LLVM floating-point environment](https://llvm.org/docs/LangRef.html#floating-point-environment)

The option applies to native objects, executables (including additional
`--unit` inputs), emitted LLVM IR, and tests linked with `--test-native-runtime`.
Staged expressions use Tower's strict evaluator. The interpreter, Foundation
and bytecode use the existing strict profile. Include the flag in external
native build-cache keys when sharing outputs across modes.

## Linking strict conversions into a C application

With the Linux x64 bootstrap at `a580e70a`, this library export has a
link-time dependency even though its result is constant.

```tower
import tower;
export fn clear_depth_word(): u32 { return bits(u32, convert(f32, 1.0)); }
```

Compile it with `--library --emit object`. For both Linux x64 and Win64,
optimized IR passes the binary64 encoding of `1.0` and the widths 64 and
32 to `tower_strict_float_convert`. The outer `bits` preserves the resulting
binary32 word. A C executable that links this object must also link a matching
definition of the conversion helper. The object alone leaves the symbol
undefined. A C caller linked with the pinned Linux runtime's conversion
helper verified the expected word.

Draw initializes the Vulkan clear-value union through its 32-bit word
representation. Its fixed depth of 1.0 uses the Tower integer literal `1065353216` (binary32 bits
`0x3f800000`). This literal produced an immediate return with no unresolved
symbols. Spelling the integer as `0x3f800000` in Tower source produced a
parse error on this bootstrap. [Reproducer, object hashes and Draw caller](temporal-opcode-research-journal.md#draw-shadow-clear-depth-word-in-a-c-linked-library)

## Binary32 literals in the bloom quality cutoff

Draw's bloom recorder sets a quality flag when both dimensions meet the
800×450 cutoff. These exports reproduce two ways to express its binary32
word on the strict Linux x64 bootstrap at `a580e70a`.

```tower
import tower;

export fn explicit_quality(w: u32, h: u32): u32 {
    return bits(u32, convert(f32, w >= 800 && h >= 450 ? 1.0 : 0.0));
}

export fn typed_quality(w: u32, h: u32): u32 {
    var q: f32 = w >= 800 && h >= 450 ? 1.0 : 0.0;
    return bits(u32, q);
}
```

Save this as `probe.tower` and run
`bootstrap/linux-x64/tower probe.tower --library --emit llvm-optimized -o probe.ll`.
In `explicit_quality`, the conditional selects binary64 bits for 1.0 or
0.0, then calls `tower_strict_float_convert` with widths 64 and 32.
Linking that export requires the helper. In `typed_quality`, the declared
`f32` supplies the literals' type. The optimized function selects the
32-bit word `1065353216` or `0` directly. Draw uses this form. Both return
`0x3f800000` at 800×450 and zero if either dimension is below its cutoff.
[Object and caller checks](temporal-opcode-research-journal.md#draw-bloom-on-the-strict-scalar-baseline)

## Linux C caller of a strict binary32 comparison

At Tower `a580e70a`, a library export that evaluates `a < b` for two
`f32` parameters references `tower_strict_float_binary`. Tower's own
Linux host-library CMake target supplies strict helpers along with allocation,
output and trap functions. The bootstrap also ships matching LLVM runtime IR.
For a C application with its own runtime symbols, the following Linux x64
recipe was tested using that IR and LLVM/Clang 19.1.7. It creates a local
object exporting only the required comparison helper.

```bash
set -euo pipefail
runtime="$TOWER/bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll"
opt -S '-passes=internalize,globaldce,default<O2>' \
    -internalize-public-api-list=tower_strict_float_binary "$runtime" -o strict-binary.ll
clang --target=x86_64-linux-gnu -O2 -ffreestanding -fno-builtin -fPIC \
    -c strict-binary.ll -o strict-binary.o
llvm-nm -g strict-binary.o
```

Add `strict-binary.o` once to the application's normal C link with libc.
The defined global is `tower_strict_float_binary`. The remaining imports,
`exit` and `write`, come from its retained trap path. Use the runtime
from the same compiler pin. This is a tested integration recipe. The pin
has no documented standalone helper-only C library or support contract
for its compiler-internal operation numbers.
[Comparison fixture and Draw OSD results](temporal-opcode-research-journal.md#draw-osd-validation-and-the-linux-strict-comparison-helper)

## Win64 C caller of a strict binary32 comparison

At `a580e70a`, a C executable can call Tower's strict binary32 less-than
with the Windows runtime shipped in the Linux x64 bootstrap. Save the Tower
export as `osd_less.tower`. In the C application, include `<stdint.h>` and
declare `extern uint32_t osd_less(float a, float b);`. The application
supplies its usual `main`.

```tower
import tower;
export fn osd_less(a: f32, b: f32): u32 { return a < b ? 1 : 0; }
```

The tested cross-link used Debian Clang, LLVM and LLD 19.1.7, MinGW-w64
10.0.0-3 and the GCC 12 POSIX support directory. Set `TOWER` to the pinned
checkout and put the LLVM 19 tools on `PATH`. The defaults below assume
Debian's installed layout. Set `sysroot` and `gccdir` to the corresponding
absolute paths when using extracted packages.

```bash
set -euo pipefail
bootstrap="$TOWER/bootstrap/linux-x64"
sysroot=${sysroot:-/usr/x86_64-w64-mingw32}
gccdir=${gccdir:-/usr/lib/gcc/x86_64-w64-mingw32/12-posix}

"$bootstrap/tower" osd_less.tower --library --jobs 1 \
    --target x86_64-pc-windows-msvc --emit object -o osd_less.obj
opt -S '-passes=internalize,globaldce,default<O2>' \
    -internalize-public-api-list=tower_strict_float_binary \
    "$bootstrap/share/tower/runtime-windows-x64.ll" -o strict.ll
llc -filetype=obj strict.ll -o strict.obj

win=(--target=x86_64-w64-windows-gnu --sysroot="$sysroot")
clang "${win[@]}" -std=c11 -O2 -fno-fast-math -ffp-contract=off \
    -mno-incremental-linker-compatible -c caller.c -o caller.obj
clang "${win[@]}" -fuse-ld=lld -L"$gccdir" -Wl,--no-insert-timestamp \
    caller.obj osd_less.obj strict.obj -lmingwex -lmsvcrt -lntdllcrt -o osd.exe
llvm-nm -g strict.obj
llvm-readobj --coff-imports osd.exe
```

`strict.obj` defines one public symbol, `tower_strict_float_binary`.
Its trap path imports `ExitProcess`, `GetStdHandle` and `WriteFile` from
KERNEL32. The Tower comparison object also references the CRT marker
`_fltused`. Keep the three MinGW libraries in the order shown. The tested
executable resolved `_errno` from MSVCRT and only `_fltused` from NTDLL.
Adding just `-lntdllcrt` after the helper linked successfully, then the C
formatter called an unimplemented NTDLL `_errno` under Wine.

The C-owned executable passed all 144 ordered pairs under Wine 8, including
signed zeros, subnormals, infinities and NaNs. Physical Windows execution
and a Microsoft SDK/UCRT link remain unverified.
[Link controls, ABI and receipt](temporal-opcode-research-journal.md#win64-c-link-for-the-draw-strict-binary32-comparison)

For a Win64 C application that also uses the depth or explicit bloom conversion,
retain both helpers in the same object. In the recipe above, change the
`opt` argument to
`-internalize-public-api-list=tower_strict_float_binary,tower_strict_float_convert`.
Keep the MinGW libraries in the same order. The typed `f32` bloom cutoff
selects its result directly and adds no conversion call.
[Mixed-helper run and link controls](temporal-opcode-research-journal.md#win64-c-link-with-both-strict-float-helpers)
