# 128-bit SIMD vectors

`library.simd128` gives Tower the WebAssembly SIMD128 operation set, under the names of
clang's `wasm_simd128.h` without the `wasm_` prefix (the names Rust's `core::arch::wasm32` uses
too). `library.sse2` is a facade with the SSE2 intrinsics that minih264 uses, each a one-to-one
semantic match of an `_mm_*` function. Both are ordinary Tower libraries: every operation is a
function whose body is a portable reference implementation, so the interpreters, `comptime`, the
formatter and the C and shader emitters need nothing new. When the LLVM backend emits target
code, it replaces those bodies with vector IR.

```tower
import tower;
import library.simd128;

// Sum of absolute differences of 16 bytes, as a C kernel would write it.
fn sad16(a: u8*, b: u8*): u32 {
    var x = v128_load(a);
    var y = v128_load(b);
    var d = v128_or(u8x16_sub_sat(x, y), u8x16_sub_sat(y, x));
    var s = u32x4_extadd_pairwise_u16x8(u16x8_extadd_pairwise_u8x16(d));
    return u32x4_extract_lane(s, 0) + u32x4_extract_lane(s, 1) + u32x4_extract_lane(s, 2) + u32x4_extract_lane(s, 3);
}
```

## Modules

| Import | Contents |
|---|---|
| `library.simd128` | `v128` and every SIMD128 operation: loads and stores (splat, extend, zero, lane), make, const, splat, extract/replace lane, shuffle, swizzle, bitwise, `any_true`/`all_true`/`bitmask`, comparisons, integer arithmetic (wrapping, saturating, min/max, `avgr`, `q15mulr_sat`, `dot`, `extmul`, `extadd_pairwise`, shifts), float arithmetic and rounding, conversions, narrowing and widening |
| `library.sse2` | `m128i` (= `v128`) and the minih264 subset of SSE2: `mm_add_epi16`, `mm_sad_epu8`, `mm_shuffle_epi32`, `mm_srli_si128`, `mm_packus_epi16`, `mm_madd_epi16`, ... with SSE's results for every shift count |
| `library.simd_vectors` | `to_v128`/`from_v128` for the 16-byte `vec` types and vector operators on `i8_16`, `u8_16`, `i16_8`, `u16_8` that lower like the simd128 operations |
| `library.simd_operations` | The attribute that names the lowering of each operation (used by the libraries above) |

`v128` is a record of four 32-bit words with 16-byte alignment. It has no lane type: every
operation takes and returns `v128`, as in C, so viewing the same bits as other lanes costs
nothing. Lanes are little-endian. Copy, pass and return it like any record.

Tower narrows integers with a range check, so C's `wasm_i8x16_splat(200)` corresponds to
`u8x16_splat(200)`; `i8x16_splat(200)` traps. Lane indices are `usize` and shift counts `u32`.
A lane or shuffle index out of range traps with "SIMD lane index out of range", where wasm would
reject the module.

## Semantics

Results are those of WebAssembly SIMD128, in every engine: integer lanes wrap, shift counts are
taken modulo the lane width, saturating operations clamp, `min`/`max` on floats propagate NaN
and order -0 before +0, `pmin`/`pmax` select bit-exactly, `nearest` rounds half to even and the
`trunc_sat` conversions send NaN to zero. Float NaN payloads follow Tower's scalar rule: the
interpreters produce the canonical quiet NaN, compiled code the target's NaN. Under
`--numeric-semantics deterministic` the float operations keep their reference bodies.

The SSE2 facade reproduces SSE's results for shift counts past the lane width (zero or sign
fill), which `wasm_sse2.h`-style headers leave to constants in range.

## Choosing vector or plain code

`simd128_enabled()` is a compile-time constant: true when this compilation lowers library.simd128
to vector instructions (tower for x86-64 or AArch64, or for wasm32 with
`--target-features +simd128`), false for wasm32 without simd128, under `--interpret`, for
temporal profiles and in hosts that do not compile for a target. It works in `comptime if`, in
module initializers and in array lengths, so one source can choose layouts and tables per flavor:

```tower
var HME_SIMD: bool = simd128_enabled();
struct Table { values: i32[HME_SIMD ? 4 : 2]; }
fn sad16(a: u8*, b: u8*): u32 {
    comptime if HME_SIMD { return sad16_vector(a, b); } else { return sad16_plain(a, b); }
}
```

Both kernels must compute the same results. The compile-time interpreter answers
`tower_target_simd128_v1`, which has no run-time definition; call `simd128_enabled()` instead.

## Lowering

The backend reads each operation's attribute and chooses one of four modes for the module:

| Target | Mode | Code |
|---|---|---|
| interpreters, temporal profiles | off | the reference bodies |
| `wasm32` with `--target-features +simd128` | wasm | the IR clang emits for `wasm_simd128.h`, including `llvm.wasm.*` intrinsics |
| `x86_64` (SSE2) and `aarch64` (NEON) | generic | target-independent vector IR |
| `wasm32` without simd128 | scalar | the generic IR, which LLVM scalarizes as it does C vector extensions there |

Every operation and every SSE2 wrapper is always inlined. A shuffle with constant lanes is one
`i8x16.shuffle` on wasm, made with `@llvm.wasm.shuffle` as clang does, so LLVM does not merge
neighbouring shuffles into one irregular mask. Lanes that are constants only after inlining
(the immediates of `mm_srli_si128` and friends) get the same, and run-time lanes become two
swizzles. An interleave with a zero vector (`mm_unpacklo_epi8(v, zero)`) becomes an unsigned
extension (`i16x8.extend_low_i8x16_u`), which needs no zero vector.

Each vector local stays one SSA vector, so a loop carries it in a register. Foundation copies a
record field by field; the backend turns those field copies back into whole-vector copies before
SROA, so a 64-bit lane load (`v128.load64_lane`) survives being copied. Without vector registers
(wasm without simd128), a vector whose uses all read float lanes is kept as floats.

The optimized IR (`--emit llvm-optimized`) uses only intrinsics that LLVM 23 also has: saturating
subtraction is the generic `llvm.usub.sat`/`llvm.ssub.sat`, which tower's own object output
(LLVM 19) turns into `llvm.wasm.sub.sat.*` just before emission.

`--target-features` takes LLVM's comma-separated list, such as
`+simd128,+bulk-memory,+nontrapping-fptoint,+sign-ext`, and rejects names it does not know for
the target. It recreates the target machine with those features; an empty list keeps the
default machine, so ordinary output does not change.

On x86-64 without SSE4.1, `f32x4`/`f64x2` `ceil`, `floor`, `trunc` and `nearest` call a software
rounding helper, because SSE2 has no vector rounding and LLVM would otherwise call libm. With
`--target-features +sse4.1` they are single instructions.

## Tests

`library/simd128_test.tower` applies every operation to 23 edge-case vectors and compares one FNV-1a
digest per operation with the digests of an independent C program that uses clang's `wasm_simd128.h`
(wasmtime and V8 agree). `library/sse2_test.tower` does the same for the facade against a C program
calling the real SSE2 intrinsics on x86-64. The check runs both as machine code, where the operations
are vector code, and in the fast interpreter, where they are the reference bodies. The graph
interpreter, which also runs what a program does while it compiles, gets every 22nd case
(`--define simd128_test.FewVectors=true`), because all of them take it a minute.

## Limits

- Relaxed SIMD and the deprecated `wasm_*` aliases are not provided.
- The constant offset of a lane load or store is not folded into the instruction by LLVM 19's
  wasm backend (`v128.load32_lane offset=12`); it costs one `i32.add`.
