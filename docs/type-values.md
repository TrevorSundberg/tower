# Type values

Tower can carry a type as an ordinary opaque value. A function can select and
return a type, and Tower can evaluate the function when a static type is required.

```tower
import tower;

fn choose_type(small: bool): type {
    return small ? u8 : i32;
}

var Small: type = choose_type(true);

fn example(): usize {
    var selected = choose_type(false);
    var value: selected;
    return sizeof(decltype(value));
}
print(example()); // 4
```

The conditional evaluates only the selected arm. Emitting Foundation and
reading it back preserves the chosen type's identity, even for two different
records with the same fields. The caller's `selected` must be proved immutable and
compile-time available before it can determine `value`'s static layout. A later
write or address escape prevents that use. This is the same capture contract as
[computed integer type arguments](computed-type-arguments.md), including ordered
module initialization, checked lexical prefixes, helper bodies and query cycles.
Runtime type values cannot change the layout of existing static storage.

Ordinary type names are values in expression position unless a value binding
shadows them. `type_value(T)` explicitly forms a type value; `type_type()` is the
canonical Foundation spelling of the type of those values. Copies, assignment,
internal calls/returns, aggregate fields, `==` and `!=` are supported. Equality
uses the existing type identity rules: transparent aliases compare equal, while
separate nominal struct declarations remain distinct. Arithmetic, numeric casts,
printing a private type number, and a bare zero `default` for a type value are
rejected. Initialize a type value with an actual type, or with `null` for none.
A variable without a first value holds anything, like one of any other type.

Pointer suffixes remain type spelling: `return T*;` is not a value expression.
Use `return type_value(T*);` to return that descriptor, or
`return pointer_type(T);` for ordinary staged construction. Both can define a
type-producing alias used in an explicit specialization. Generic deduction does
not invert these calls: with `p: pointer(T)`, pass `indirect(i64, &value)`.
A structural parameter `p: T*` supports `indirect(&value)`. This is the existing
[inference subset](generic-call-inference.md), not runtime type construction.

Typed declaration attributes and staged aggregate results can contain type
values. These remain metadata until a particular protocol consumer defines and
validates their meaning; an annotation does not itself change arithmetic/layout.

There are still two compatibility distinctions. Module-level `var Name: type`
declares a transparent static alias, while a local declaration supplies ordinary
type-valued storage. A parameter written `T: type` remains a specialization
parameter; use `value: type_type()` for an ordinary value parameter carrying a
type. Existing restricted straight-return/nominal type constructors retain their
early identity publication. General bodies with control flow execute normally.
Unifying those constructor paths and staging policies is further work.

Known numeric forwarding into nominal construction is supported. For example,
`fn wrapped(T: type, size: usize): type { return buffer(T, size); }` used as
`wrapped(i32, 2)` retains the identity of `buffer(i32, 2)`. A chain of single-return
calls to an existing static constructor binds its source-declared numeric
parameters through the ordinary argument queries before its body is
cloned. Nested forwarding uses the same canonical specialization cache, including
numeric-only wrappers such as `fn integers(size: usize): type { return buffer(i32, size); }`.
At a known type-use site, `integers(2)` is the same nominal type as `buffer(i32, 2)`.
The original forwarding declaration retains its ordinary callable identity;
its body is demanded by actual calls/function references, while known type uses
own their bound clones. Undemanded forwarding bodies are omitted from canonical
output. Runtime calls cannot provide a dynamic nominal extent merely because
one caller happens to pass a literal.

Declared `f32` and `f64` parameters use the declared precision. Computed
arguments execute in the ordinary strict interpreter. The nominal specialization
key includes the checked parameter type and its exact bits. Consequently,
positive and negative zero select distinct specializations. Copying a NaN
payload preserves its identity, and arithmetic canonicalizes NaNs according
to the [floating-point contract](floating-point.md). Array extents and primitive
representation widths still require integers. An explicit numeric conversion
in a constructor body can compute an integer extent from a floating argument.

General bodies and ordinary callees still execute normally; nonnumeric or
dependent parameter signatures keep that path. This bounded known-call case
does not make nominal layout dynamic: a runtime-unknown argument, a mutable
capture, or a capture initializer reading a later module initializer cannot
supply its extent. Preparing an immutable binding does not reorder ordinary
module initialization. Ordinary
`array_type(T, size)` construction remains available through staged execution
and does not substitute for a nominal buffer identity.

The portable graph interpreter, cached interpreter, and LLVM native/Wasm output
support type values. Each execution/module uses its own disposable identity
index; no host address or index becomes the public identity of a type. Current
opaque storage occupies four bytes with four-byte alignment, independently of
target pointer width. Canonical Foundation stores `type_value(...)` with the
actual descriptor and nominal binding. Staged captures reconstruct references
in their consuming invocation. Type values introduced semantics version 8 of
[packages](../playground/README.md). Loading rejects packages of another version
and checks their Foundation before execution.

LLVM machine output can optimize type indexes internally. Its scalar return path
cannot reconstruct their type identities, so CLI and browser Foundation/bytecode
requests retain the checked canonical graph with optimization profile 0 when its
runtime roots reach type values. Module effects and exported functions are roots;
bound calls and function references admit private functions. Unused private type
helpers do not force this profile. This read-only query leaves the complete
canonical graph intact. It does not serialize lowered indexes as integer types.
Direct LLVM-to-Foundation import diagnoses this unsupported reconstruction.

Type-valued foreign/exported parameters and returns are rejected, including
metatypes nested in records, arrays, pointer payloads and callback signatures.
The descriptor scan follows recursive records once and checks function results
and parameters. There is no supported foreign representation contract for these
private indexes. The C/BrightScript source emitters diagnose type values as
unsupported. General reflected layouts and the complete source-defined
type/operation protocol remain milestones before fixed vectors.

The current source successor adds ordinary executed representation constructors:
`integer_type`, `float_type`, `pointer_type` and `array_type`. Their operands use
the ordinary interpreter, including mutable locals and executed control flow.
An evaluation-owned component suspends the interpreter on the shared work graph;
the coordinator validates the request and publishes its type identity. Array
layout requests use that same graph. Untaken branches make no construction
request. Numeric widths, signedness, array bounds and element legality remain
checked; this does not make arbitrary layouts or dynamic function signatures
available.

Construction currently requires compile-stage capability. Reaching one at runtime
evaluates its operands in order, preserving earlier effects and operand failures,
then reports the missing capability at the constructor. When running Tower
source, both `--interpret` and `--interpret-fast` use its original location,
including inside an imported function. For example, calling `make` at runtime
reports the error at `integer_type` on line 3, column 24.

```tower
import tower;
fn make(): void {
    var result: type = integer_type(32, 1);
}
make();
```

To construct the type during staging, return it from a type function and
use it in a type binding, as in the `step_type` example below.

Static signature and nominal identity forms retain their existing preparation, with
ordinary callee bindings taking precedence. The frozen `6aa8ffb` successor passes
the complete type suite. Later matched capture integration closes the historical
aggregate failures: compiler `30fd58bd` passes aggregate stages and the defined
initializer-order oracle across graph, cache and native execution. Those are
source-specific receipts in the journal, not validation of subsequent changes.
The pending validation/pin state in those historical L2 receipts is superseded
by the source-bound [current reconciliation](compiler_ecs_reconciliation_7e9c91a0.md)
and [r4 native pin](bootstrap_pin_3c0ccdce.md). Current browser/hosted adoption
remains separate; a source change alone never gives a published artifact a capability.

The Tower fixture is `scaffolding/tests/type_object_values.tower`. The `types`
execution suite checks both interpreter engines, target pointer widths 4/8,
canonical Foundation reconstruction, worker counts 1/2/4/8, captures, shadowing,
and rejected mutable/representation uses. The browser LLVM fixture uses the same
Tower source. Publication and exact bootstrap validation receipts are recorded
in the implementation journal; source adoption must wait for the complete pin.

### Binary arithmetic on numeric types

The optional last argument to `integer_type(width, signedness, allowed)` and
`float_type(width, allowed)` selects the binary arithmetic operators a value
of that type supports. Omitting it enables all four. Import
`library.arithmetic` to combine its named constant bindings with bitwise OR.

```tower
import tower;
import library.arithmetic as op;

var Step: type = integer_type(32, 1, op.Add | op.Subtract);
var Scale: type = float_type(32, op.Multiply | op.Divide);

fn advance(x: Step, delta: Step): Step { return x + delta; }
fn scale_by(x: Scale, factor: Scale): Scale { return x * factor; }
```

The policy can also be computed inside a type-returning function. Each
operand runs once, from left to right. An earlier failure stops evaluation
before the later operands run.

```tower
import tower;
import library.arithmetic as op;

fn step_type(allowed: usize): type {
    return integer_type(32, 1, allowed | op.Subtract);
}

var Step: type = step_type(op.Add);
fn twice(x: Step): Step { return x + x; }
print(twice(21)); // 42
```

Each flag controls the binary operator and its compound assignment. Multiplying
two `Step` values produces a checker diagnostic on the multiplication.
Transparent aliases inherit the selected operations. Two different selections
have distinct type identities and generic specializations. Width, storage
layout and calling convention follow the underlying numeric representation.

The flags have values 1, 2, 4 and 8 for addition, subtraction, multiplication
and division. An explicit zero disables all four. The checker rejects bits
outside this set, including `maxof(u64)`. Remainder, bitwise operators, shifts, comparisons, unary
operators and conversions follow their existing rules.

To migrate an old declaration such as `var Step: type = i32 : 3;`, use the
integer constructor shown above. A standard unrestricted type can omit the
operation argument entirely.
