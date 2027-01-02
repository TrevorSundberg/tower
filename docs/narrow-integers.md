# Byte and short integers

Tower provides signed `i8`/`i16` and unsigned `u8`/`u16`, alongside the existing
32/64-bit integers and target-sized `usize`. These are ordinary type names in
the shared registry; no new grammar or reserved keywords are needed.

| Type | Size/alignment | Range |
| --- | --- | --- |
| i8 | 1 byte | -128 through 127 |
| u8 | 1 byte | 0 through 255 |
| i16 | 2 bytes | -32768 through 32767 |
| u16 | 2 bytes | 0 through 65535 |

```tower
import tower;

struct Sample { channel: u8; delta: i16; }
var sample: Sample = { channel: 3, delta: -32768 };
var total = convert(i32, sample.delta);
var encoded = bits(u16, sample.delta);
var mask: u16 = 65535;
mask += 1; // zero: arithmetic wraps at the declared width
```

There are no C-style integer promotions: where nothing asks for a type, an
operation keeps its operands' type. With two `u8` of 200 and 100,
`var sum = a + b;` is 44. Where a type is asked for, the operands become that
type first, so `var sum: u32 = a + b;` is 300. [Tower's guide](tower.md#the-type-that-an-operation-computes-in)
says where that stops.
A value does convert implicitly where it keeps every value, as `u8` to `u32`
or `u16` to `i32`, through the conversions the type prelude declares (see
[implicit conversions](tower.md#implicit-conversions)); a mixed-width operation
computes in the wider type. Narrowing and sign changes convert implicitly only
where a value is stored, passed or returned, with `convert`'s range check, and
never inside an operation. Unconstrained integer literals still
default to i32, while declarations, parameters and typed peers constrain literals.
`convert` checks the destination's range, including signedness; `bits` reinterprets
equal-width storage. Floating conversions use the existing strict runtime and
truncate toward zero before checking the integer range.

Unary minus remains an ordinary operation. Signed minimum literals use an exact
unsigned magnitude before negation; parentheses do not change that behavior.
`-0` is zero for integers. Add/subtract/multiply/negate wrap at the declared width;
division truncates toward zero and traps for zero or signed-minimum divided by
minus one, including remainder. `>>` is arithmetic for signed values, `>>>` is
logical, and shift counts are masked to the operand width as for wider integers.

The types work in arrays, raw pointers, structs, by-value Tower calls, generic
containers and staged evaluation. Two-byte memory operations read/write exactly
two bytes, including unaligned addresses. Layout and arithmetic are shared by
the graph interpreter, private execution cache, formatter and LLVM lowering.
Independent compiler workers use their existing isolated queries and deterministic
publication. No new constant evaluator or shared mutable type table is introduced.

Public scalar LLVM signatures carry matching signed/unsigned extension attributes
at declarations, definitions and calls. Browser foreign transport decodes the
declared narrow signedness. This does not establish every foreign platform ABI.
The C and Roku emitters support these integer widths as well. The scalar
Foundation reconstruction profile prevents implicit SIMD; native target emission
retains its normal optimizer and can vectorize eligible loops.

Narrow integers introduced semantics version 4 of [packages](../playground/README.md).
Packages of another version need regeneration. Canonical Foundation
remains the semantic format.
