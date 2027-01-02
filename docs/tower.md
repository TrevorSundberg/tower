# The Tower language layer

*New to Tower? Start with [the tour](tour.md). This page is a reference.*

Use `import tower;` for the language above Foundation. Compiler code can use the
same layer. The [development plan](tower-language-plan.md) distinguishes shipped
features and implementation work from upcoming overloads, general compile-time
values, result types and ownership rules.

## Module tests

A module importing Tower can declare a test with an empty parameter list.

```tower
import tower;
fn answer(): i32 { return 42; }
test() { print(answer()); }
```

Ordinary compilation parses the block and excludes it from semantic binding and
execution. A test request uses the same module resolver, lexical scopes and body
checker. It retains module declarations and global initializers and executes the
selected bodies after initialization, in dependency order and then source order.
Each body is a private zero-argument function returning `void`. A `return;`
finishes that test. An interpreter failure stops the request at the first failure.
The ordinary module script and its exported `main` keep their own entry behavior
when compiled normally.

The native host can call `execution_session_compile_tests(execution, text, length,
width, modules)` with an import-only entry naming the owners and sidecar modules.
After a successful compile, `execution.program.test_count` gives the number of
selected bodies. Start and step that same session through the ordinary interpreter.
An adjacent `owner_test.tower` can import `owner` and declare its own helpers.
Test selection follows the supplied entry's import closure.

The native command `tower --test module.tower` also discovers adjacent test
modules using the request's filename rule. Selecting a companion directly runs
only that file's tests. Its helpers, imports and module-level initializers follow
ordinary module rules. Executable top-level statements in a selected companion
form one implicit test, ordered at its first statement among the explicit tests.
The implicit test runs its statements in source order and `return;` ends that
test. A block can declare lexical locals. A companion containing only helpers
or declarations adds zero tests. The configured alternate suffix follows the
same rules. `--test-details` locates an implicit test at its first statement.

From a native source build, run `build/native/tower --test module.tower
--test-details` to see each passing block's file, line and column. Guest output
goes to stdout and the test report goes to stderr. `-o LIST` records results
relative to the list's folder. A reused `--test-affected DIR` result says
`test skipped`. Read `LIST` only after the command exits successfully. A failure
can leave an earlier run's list in place. Use separate paths for concurrent runs.

With `-o LIST`, `--depfile FILE` tracks compiler inputs and test discovery.
Declare other files a native test opens, such as `numbers.bin` in the example
below, separately in the build. To pair `module.tower` with
`module_spec.tower`, add `--test-suffix _spec.tower`. This changes discovery
for that request. An ordinary build does not probe either companion.

The graph interpreter runs the tests. With `--interpret-fast` it is the fast
interpreter, for tests that compute for long. With `--test-native-runtime OBJECT`
they are compiled to machine code for this computer. There, `--no-optimize` leaves
LLVM's optimizer out: the tests start sooner and run slower.

A test can import `selected_provider` directly or through `library.program`.
Give both `--list-test-files` and `--test` the same `--providers catalog.tower`
and optional `--api name`. The host selects the provider before looking for
companions. A catalog filename such as `choices_test.tower` names the catalog
itself. Its declarations are checked separately from the tests. Both depfiles
include the catalog, its imports and the selected provider. Changing a catalog
input invalidates a cached `--test-affected` result. Native tests always run.

The selected module can supply pure Tower code to either interpreter.
For a provider that calls system functions, see the
[installed native test example](platform-modules.md#run-a-test-against-the-installed-file-provider).

Import `library.testing` for source-located assertions. The condition runs once.
A failed assertion stops execution at the start of the assertion in its owning
file. An optional message expression runs only on failure. The default message
is `Assertion failed`.

```tower
import library.testing;

test() {
    var order: usize[4] = {1, 3, 4, 2};
    assert(order[2] == 4, "Expected 4 at index 2");
}
```

The library expands an assertion to ordinary conditional control flow and
`trap(message, source_offset())`. The compiler resolves `source_offset()` to
the invocation's `u32` byte offset in the compilation's module source map.

## Conditional module declarations

In a compiler built with this feature, `comptime if` evaluates a boolean
expression and contributes the selected block's declarations to the enclosing
module in source order. The `else` block is optional, and `else if` selects
from the next condition when the earlier ones are false.

```tower
import tower;
comptime if (sizeof(decltype(null)) == 8) {
    fn address_bytes(): i32 { return 8; }
    test() { print(address_bytes()); }
} else {
    fn address_bytes(): i32 { return 4; }
}
print(address_bytes());
```

Here the explicit compilation target determines the result. Both blocks must
parse. Only the selected declarations participate in name lookup, binding
proofs, test discovery within the module, and Foundation output. A selected
`test()` still runs only for a test request.

Selection precedes module binding. This first case supports closed expressions
such as literal arithmetic, comparisons and target layout queries over
`decltype` of literals. Module variables, user functions and named types are
unavailable in the condition. The ordinary staged interpreter enforces its
effect policy. Selected members can be ordinary variable, function, struct,
enum or test declarations, including existing attribute and linkage forms.
Module selection cannot introduce imports, activate grammar or nest another
declaration group.

## Selecting statements inside a function

Inside a function, `comptime if` chooses a scoped block of statements. The
condition can use the function's type arguments, known local values and
calls that the staged interpreter can evaluate. It must produce a known
`bool`. A run-time parameter can supply a type through `decltype`, but
reading its value in the condition is an error.

```tower
import tower;
struct Pair { x: i32; y: i32; }

fn first(T: type, value: T): i32 {
    comptime if type_value(T) == type_value(Pair) {
        return value.x;
    } else {
        return value;
    }
}

var pair: Pair = {7, 8};
print(first(Pair, pair));  // 7
print(first(i32, 9));      // 9
```

Both blocks must parse. Tower checks only the chosen block, so the scalar
case never needs an `x` field. Conditions in an `else if` chain stop at the
first true result. A false condition without an `else` contributes no
statements. Selections can nest. Locals stay inside their block, and
`return`, `break`, `continue` and `defer` behave as in an ordinary block.

## Function values

Use `function(Result, Parameters...)` for typed noncapturing callbacks. They work
in locals, fields, arrays, arguments and results, including struct copies/returns.
Function names and `&name` produce values; `callback(x)`, `factory()(x)` and
`(*slot)(x)` invoke them. Nullable callbacks support `??` and `??=`. Callees are
evaluated once before arguments. See [function values](function-values.md) for
staging, exact typing, target/foreign contracts and the remaining limitations.

## Method calls

`receiver.name(arguments)` calls the function `Type_name` with the receiver as
its first argument. The function is looked up in the module that declares the
receiver's nominal type, and otherwise among the names visible at the call,
which covers a type such as `work_vector` whose functions live beside a
separate `work_vector_types` module:

```tower
import tower;
import library.vector;

struct Point {
    x: i32;
    y: i32;
}

fn Point_sum(point: Point*): i32 {
    return point.x + point.y;
}

fn total(): i32 {
    var values: vector(i32) = default;
    defer values.dispose();              // vector_dispose(&values)
    values.push(3);                      // vector_push(&values, 3)
    var point: Point = {x: 1, y: 2};
    var at = &point;
    return values.data[0] + at.sum();    // Point_sum(at)
}
```

`total()` returns 6.

A variable, field or element is passed by address when the function takes a
pointer. A pointer receiver is passed as it is. A plain function whose
first parameter is the type itself receives the value. So does a generic
method with an explicit receiver such as `lanes2(T)`. A bare type parameter
continues to receive the address of a variable. For a generic type
such as `vector(i32)`, the methods are the template's generic functions, and
the receiver's type supplies their type arguments. A field of the same name
keeps its meaning, so `counter.step(x)` still calls a function stored in
`step`.

The diagnostics say which function was looked for:

- `Unknown field or method 'grow' in 'Point'; a method is a function
  'Point_grow' in the type's module or in scope`
- `A method receiver passed by address must be a variable, field or element`
- `The receiver does not match the first parameter of 'Point_grow'`

The method name follows the type's own name, not an alias: `vector(u8)`'s
methods are `vector_*` functions. A type declared in a companion module
named `NAME_types` may also take functions named `NAME_*`: `ByteBuffer`, from
`library/bytes_types.tower`, calls `bytes_append` as `buffer.append(text,
count)` and `bytes_dispose` as `buffer.dispose()`. A
method whose name is a reserved word, such as `vector_init`, keeps its
ordinary call because `values.init()` does not parse.

Method calls belong to Tower. A Foundation-only module still reports `Unknown
field`. The editor completes method names after `receiver.`, after its fields.

## Operators on structs

A struct type defines an operator by declaring a function named after the
type, as it declares methods. C++'s `operator+`, Rust's `Add` and Python's
`__add__` work the same way:

```tower
struct Point { x: i32; y: i32; }
fn Point_add(left: Point, right: Point): Point { return {x: left.x + right.x, y: left.y + right.y}; }
fn Point_multiply_scalar(value: Point, scale: i32): Point { return {x: value.x * scale, y: value.y * scale}; }
fn Point_equal(left: Point, right: Point): bool { return left.x == right.x && left.y == right.y; }

var a: Point = {x: 1, y: 2};
var b = (a + a) * 3;     // Point_multiply_scalar(Point_add(a, a), 3)
print(a != b);           // !Point_equal(a, b)
```

`+`, `-`, `*`, `/` and `%` call `T_add`, `T_subtract`, `T_multiply`,
`T_divide` and `T_remainder` for a struct or brace initializer on the right.
For a numeric literal or another non-struct right operand they call the same name
with `_scalar`, as Rust's `Mul<Vec3>` and `Mul<f32>` differ by the right
operand. The function's second parameter gives that operand its type. `==`
calls `T_equal`, which returns bool, and `!=` negates it.

The two parameters and the result can all have different types. For example,
a matrix times a vector returns a vector. An explicit type on `point` checks
the product. If the left operand has an implicit conversion to the expected
type, that conversion still takes precedence over looking up its operator.
If the expected type has no such operator, the whole result converts. So
`show(name + 2)` passes the text after the second byte to a `ByteSpan`
parameter.

```tower
import tower;
import library.float_vectors;

struct Basis { x: f32_2; y: f32_2; }
fn Basis_multiply(m: Basis, v: f32_2): f32_2 {
    return m.x * v.x + m.y * v.y;
}

var m: Basis = {{0, 2}, {-1, 0}};
var v: f32_2 = {3, 4};
var point: f32_2 = m * v;
print(point.x == -4 && point.y == 6);
```

A type returned by a generic function takes that function's name.
For instance, `vec(f32, 3)` uses `lanes3_add`. The float vector library
declares lane-wise `+`, `-`, `*` and `/`, scaling by an f32, and exact
`==` for its 2-, 3- and 4-lane f32 vectors.

For `+`, `-`, `*`, `/` and `%` with a struct on the left, a plain function
with the matching first parameter has priority. If no plain function is
visible, Tower looks for a generic function of the same name. If a plain
two-parameter function takes a different left operand, its own module can
supply a generic fallback by prefixing the name with `generic_`. A mismatch
on the right never selects a fallback. Ordinary calls and function values
still use the function named in the source.

A generic operator takes two value parameters. The left operand alone
must determine every type parameter. The resulting signature gives the
right operand its expected type. Each operand runs once, left to right.

The vector library supports addition and subtraction of integer pairs
and multiplication and division by a scalar on the right. For example,
`lanes2_divide_scalar` takes an f32 pair. For a u32 pair, `/` selects
`generic_lanes2_divide_scalar`, so the divisor `8` below is a u32.
Integer division on each lane truncates toward zero. Division by zero
traps as it would for the scalar type.

```tower
import tower;
import library.float_vectors;

var group: vec(u32, 2) = {16, 8};
var local: vec(u32, 2) = {2, 3};
var pixel = group * 8 + local;
var cell = (pixel - local) / 8;
print(pixel.x); // 130
print(pixel.y); // 67
print(cell.x);  // 16
print(cell.y);  // 8
```

`<`, `<=`, `>` and `>=` call `T_compare(a, b)`, which returns a signed
integer, negative, zero or positive, as C's `strcmp` and Rust's `cmp` do:
`a < b` is `T_compare(a, b) < 0`, and both operands keep source order.
`a <=> b` is the call `T_compare(a, b)` itself.
With `T_add_scalar` for `+ 1`, such a type joins `range(T)` from
library/range.tower: with `var week = range_of(Day, monday, friday);`,
`foreach (var &day in &week)` visits each day.

Unary minus calls `T_negate(v)`. A scalar on the left of `*` calls
`T_scalar_multiply(s, v)`, so `2.0 * v` keeps its operands in source order;
only simple operands (literals, names, fields, elements, calls and loads)
take this form. When no plain `T_scalar_multiply` takes the vector, a generic
one (or `generic_T_scalar_multiply` beside the plain one) is instantiated from
the vector on the right, so `2 * v` works for an `i32_2` as for an `f32_2`.

Compound assignment calls the same functions: `a += b` stores `T_add(a, b)`
into `a`, `f *= 2.0` stores `T_multiply_scalar(f, 2.0)`, and `&=`, `|=`,
`^=`, `<<=`, `>>=` and `>>>=` work alike. The target's address is evaluated
once, before the right operand, so `cells[i++] += v` advances `i` once. The
function must return the target's type.

Use `a = default;` to reset a struct. For a variable `a` of type `A`,
`a += default;` calls `A_add_scalar` with the default value of its second
parameter. An explicit `a += default(A);` calls `A_add` with a default `A`.

`&`, `|` and `^` call `T_bit_and`, `T_bit_or` and `T_bit_xor`, with the same `_scalar`
rule as `+`, and `~v` calls `T_bit_not(v)`. `v << n`, `v >> n` and `v >>> n` call
`T_shift_left_scalar`, `T_shift_right_scalar` and `T_shift_right_unsigned_scalar` for a
scalar count, and `T_shift_left` and so on for a struct of counts. These operators, unary
minus and `==` find a `generic_` fallback in the same way as `+`. The vector library declares
them lane-wise for integer and bool vectors: `>>` is arithmetic on signed lanes, `>>>`
logical, a count is taken modulo the lane width, and on bool lanes `&`, `|`, `^` and `~` are
logical.

Without a function, the error names the one to declare: "Binary operators
require scalar or pointer operands; to define this one for Pair, declare a
function 'Pair_add'".

## Vector lanes and swizzles

A struct with two to four fields of one scalar type, named `x y z w` or
`r g b a` in order, is vector-like. Its lanes answer to either naming, so
`color.x` is `color.r` and `uv.g` is `uv.y`, for reading and writing.
Several letters select lanes in any order, as in GLSL and HLSL:

```tower
var color: f32_4 = {r: 1.0, g: 2.0, b: 3.0, a: 4.0};
var reversed = color.bgr;     // lanes4_swizzle3(color, 2, 1, 0)
var point: f32_2 = {x: 3.0, y: -2.0};
point.xy = point.yx;          // lanes2_swizzle2_store(&point, point.yx, 0, 1)
```

A read of two to four lanes calls `T_swizzle2` to `T_swizzle4` with the
vector and one usize per lane, evaluating the receiver once. A write calls
`T_swizzle2_store` to `T_swizzle4_store` with a pointer to the vector, the
value and the lanes. The destination is evaluated before the right side,
which is passed whole, so overlapping writes such as `v.xy = v.yx` read both
lanes first. One selector uses one naming. A write names each lane once
("A swizzle destination writes each lane once; 'yy' repeats one"), and a
lane must exist ("Lane 'z' is outside Cell, which has two lanes").

`vec(T, N)` from library/float_vectors.tower takes N = 2, 3, 4, 8 or 16. The 8- and 16-lane
records have one array field, `lanes`. Besides `f32_2` to `f32_4` there are the aliases
`i32_2` to `i32_4`, `u32_2` to `u32_4`, `i8_16`, `u8_16`, `i16_8`, `u16_8`, `i64_2`, `u64_2` and
`f64_2`. library/vector_lanes.tower adds, for every such vector: `lane(v, i)` and
`set_lane(&v, i, x)` with a run-time index (WGSL's `v[i]`; an index past the last lane traps),
`equal_lanes`, `not_equal_lanes`, `less_lanes`, `less_equal_lanes`, `greater_lanes` and
`greater_equal_lanes`, which return `vec(bool, N)` like GLSL's `lessThan`, and `and_lanes`,
`or_lanes` and `not_lanes` on bool vectors. `==` on a vector stays true only when every lane
is equal. The 16-byte vectors convert to library.simd128's `v128` for free; see
[128-bit SIMD vectors](simd128.md).

### Reading a vector without changing its element type

An import of `library.float_vectors` lets you read two to four components
of a `vec(T, N)` in either naming. The result keeps the element type,
including integers and Boolean masks. A read may repeat a lane.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes;

var offset: vec(i32, 2) = {16777217, -2};
var point = prepend_lane(7, offset);
var restored: vec(i32, 2) = point.yz;
print(restored.x == offset.x && restored.y == offset.y);
```

Here `point.gb` selects the same pair. `point.zyx` reverses the triple
and `point.xyyz` produces a four-lane integer vector.

### Assigning multiple lanes

The destination determines the element type and the selector determines
the number of source lanes. A brace initializer gets both from the
assignment. Unselected lanes keep their values.

```tower
import tower;
import library.float_vectors;
var point: vec(i32, 3) = {16777217, -2, 7};
point.xy = point.yx;
print(point.x == -2 && point.y == 16777217 && point.z == 7);
var enabled: vec(bool, 4) = default;
enabled.ag = {true, true};
print(enabled.a && enabled.g && !enabled.r && !enabled.b);
```

A module can define a generic `T_swizzleN` for reads or `T_swizzleN_store`
for writes. The checker infers the type arguments from the vector or its
pointer, respectively. A matching ordinary function takes precedence.
When its receiver type differs, only the module that declares it can
supply a fallback named with the `generic_` prefix. For example,
`lanes3_swizzle2` and `lanes3_swizzle2_store` still name the original
float functions when passed as callbacks. Every index parameter must
have type `usize`.

### Updating multiple lanes

Use `+=`, `-=`, `*=`, `/=` or `%=` when the selected value supports the
corresponding arithmetic operation. The receiver is evaluated once. Tower
reads the selected lanes before evaluating the right operand, then writes
the result in selector order. The same lane cannot occur twice on the left.

```tower
import tower;
import library.float_vectors;
var transmission: f32_4 = {3, -0.0, -9, 1};
transmission.rgb *= 0.5;
print(transmission.r == 1.5 && transmission.b == -4.5 && transmission.a == 1);
var point: vec(i32, 2) = {5, 7};
point.yx += {1, 2};
print(point.x == 7 && point.y == 8);
```

The first update scales three lanes by a scalar. The second adds a pair
to the old `y, x` values. Braces on the right of a binary or compound
arithmetic operator take their type from the record operator's second
parameter. A module can supply the read, operator and store functions
for its own record. The operator result must fit the store's value parameter.

### Counting vector lanes

Import `library.vector_lanes` for `lanesof`. An alias also works. It accepts
a type or a value and returns a compile-time `usize`. A scalar contributes
one lane. A vector made by `vec(T, N)` contributes `N` lanes for `N` equal
to 2, 3 or 4. Supported scalar types are `f32`, `i32`, `u32` and `bool`.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes;

var points: f32_3[2] = default;
var i = 0;
var flags: vec(bool, lanesof(points[i++])) = default;
print(lanesof(flags));          // 3
print(i);                       // 0
print(lanesof(vec(u32, 4)));    // 4
```

The query checks the operand without evaluating it. Type aliases preserve
the vector's identity. A separate record with the same fields or byte size
does not qualify. Use `countof(points)` to count elements in the array
and `lanesof(points[0])` to count components in one element.

### Selecting the type of one lane

The same module provides `lane_type(V)`, an ordinary function that takes
a type and returns a type. It accepts the same scalar and vector families
as `lanesof`. A scalar is its own lane type. For a value, pass
`decltype(value)` to inspect its type without evaluating it. A qualified
import works with the function.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes as vectors;

var Pixel: type = vec(u32, 4);
var channel: vectors.lane_type(Pixel) = 17;
var colors: f32_3[2] = default;
var i = 0;
var intensity: vectors.lane_type(decltype(colors[i++])) = 0.5;
print(channel);    // 17
print(i);          // 0
```

When a type function calls `trap` to reject an argument, the diagnostic
identifies the call that requested the type. For a generic function's
parameter or return type, this is the call that instantiated the function.
A type check inside the function body keeps its own source location.
If the interpreter encounters an error while computing a type, such as an
uninitialized read or division by zero, the diagnostic points to the failing
expression when it has a source span. For example, the checker points to
the read of [`ready`](../scaffolding/tests/semantic_invalid/generic_type_read.tower#L5)
inside `result_type`. If an update reads an uninitialized value, the
diagnostic points to the target, as in
[`++second`](../scaffolding/tests/semantic_invalid/generic_type_increment.tower#L5).
If the arithmetic fails, it points to the start of the
[compound assignment](../scaffolding/tests/semantic_invalid/generic_type_update.tower#L6).
An explicit `comptime(e)` keeps its stage location for interpreter errors.

### Comparing vector lanes

Use `less_lanes(a, b)` to compare corresponding lanes of two vectors.
The result has one Boolean per lane. To name its type, pass the input
vector type to `lane_mask_type`. For example, `lane_mask_type(f32_3)`
returns `vec(bool, 3)`.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes as lanes;

var a: f32_3 = {1, 5, 6};
var b: f32_3 = {3, 5, 4};
var mask: lanes.lane_mask_type(f32_3) = lanes.less_lanes(a, b);
print(mask.x);  // true
print(mask.y);  // false
print(mask.z);  // false
```

`lane_mask_type` accepts vectors of 2, 3, 4, 8 or 16 lanes with Boolean,
integer (`i8` through `i64` or `u8` through `u64`) or floating-point
(`f32` or `f64`) elements. A scalar is an error. Use `mask.lanes[i]`
to read a lane of an 8- or 16-lane mask.

### Reducing Boolean masks

`library.vector_lanes` provides two ordinary functions. `any(mask)` returns
true if at least one lane is true. `all(mask)` returns true if every lane
is true. Both evaluate the argument once and accept a `bool` or a vector
of two, three or four Boolean lanes. For a scalar, both return its value.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes as masks;

var visible: vec(bool, 3) = {false, true, false};
print(masks.any(visible));  // true
print(masks.all(visible));  // false
print(masks.all(true));     // true
```

The functions check the declared type. A numeric vector or a record with
three Boolean fields triggers an error at the call, even when the record
has the same layout as `vec(bool, 3)`.

### Selecting lanes

`select_lanes(a, b, mask)` chooses `b` where the mask is true and `a`
where it is false. A single Boolean chooses the whole value. A vector
mask needs one Boolean per lane. Both values must have the same type,
either `f32`, `i32`, `u32`, `bool` or a two-, three- or four-lane vector
of one of those types.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes;

var previous: f32_3 = {1, 2, 3};
var current: f32_3 = {4, 5, 6};
var changed: vec(bool, 3) = {true, false, true};
var pixel = select_lanes(previous, current, changed);
print(pixel.x == 4 && pixel.y == 2 && pixel.z == 6);  // true
print(select_lanes(10, 20, false));                  // 10
```

Like other function calls, this evaluates all three arguments once,
left to right. Use `condition ? b : a` when only one expression should run.
Selection copies the chosen bits directly. A selected negative zero keeps
its sign, and an unselected NaN cannot affect the result.

### Converting and broadcasting lanes

Import `library.vector_lanes` to use `convert_lanes(Target, value)`.
The value is evaluated once. A scalar fills every destination lane.
For a vector, the source and destination must have the same number of
lanes. Each component follows the scalar `convert` rules.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes;

var p: f32_2 = {3.75, -2.5};
var cell = convert_lanes(vec(i32, 2), p);
var bound = convert_lanes(vec(i32, 2), 12);
var weights = convert_lanes(f32_3, 1);
print(cell.x);             // 3
print(cell.y);             // -2
print(bound.y);            // 12
print(weights.z == 1.0);   // true
```

Both types can be `f32`, `i32`, `u32`, `bool` or a two-, three- or
four-lane `vec` of those types. A scalar input can also be `f64`, so a
decimal literal such as `0.5` works directly. A vector cannot be reduced
to a scalar or silently padded.

### Reading the bits of each lane

Import `library.vector_bits` for `bits_lanes(Target, value)`. It evaluates
the value once and applies scalar `bits` to each corresponding lane.
This preserves the sign of zero and the payload of a stored NaN. Use
`convert_lanes` when you want the numeric value converted instead.

```tower
import tower;
import library.float_vectors;
import library.vector_bits as patterns;

var words: vec(u32, 2) = {0x80000000, 0x3f800000};
var pair = bits_lanes(f32_2, words);
var reversed = bits_lanes(vec(u32, 2), pair.yx);
print(pair.y == 1.0);                // true
print(reversed.y == 0x80000000);     // true
```

Both types must be vectors of two, three or four `f32`, `i32` or `u32`
components with equal lane counts. A matching byte size alone is
insufficient. Use `bits` directly for a scalar. The
[indexed compute example](../scaffolding/examples/shader_compute/indexed_frame/README.md#saving-selected-components)
uses the `f32` and `u32` subset for local vectors.

### Adding a lane to a pair

Use `append_lane(pair, last)` or `prepend_lane(first, pair)` to build a
three-lane vector with the same element type as the pair. Both functions
evaluate their arguments once, from left to right. The pair supplies the
expected type for the scalar. Here the byte widens to `i32` and the large
coordinate stays exact.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes;

var offset: vec(i32, 2) = {16777217, -2};
var layer: u8 = 7;
var xyz = append_lane(offset, layer);
var zxy = prepend_lane(layer, offset);
print(xyz.x == 16777217 && xyz.y == -2 && xyz.z == 7);
print(zxy.x == 7 && zxy.y == 16777217 && zxy.z == -2);
```

### Adding a lane to a triple

The same functions take a three-lane vector and produce four lanes.
You can chain the calls without copying individual fields. Each call
keeps the element type and uses it to check the new component.

```tower
import tower;
import library.float_vectors;
import library.vector_lanes;

var xy: vec(u32, 2) = {16777217, 4294967295};
var layer: u8 = 7;
var xyz = append_lane(xy, 3);
var point = prepend_lane(layer, xyz);
print(point.r == 7 && point.g == 16777217 && point.b == 4294967295 && point.a == 3);
```

Use a `vec(T, 2)` or `vec(T, 3)` with `T` equal to `i32`, `u32`, `f32` or
`bool`. A four-lane vector is already full. Use `convert_lanes` first to
change the element type. For floats you can also use `f32_3(uv, z)` and
`f32_4(rgb, alpha)` from the next section.

### Joining two pairs

Use `join_lanes` from `library.vector_lanes` to put two pairs of the same
type into a four-lane vector. The first pair supplies `r, g` and the second
supplies `b, a`. Each argument runs once, from left to right.

```tower
import tower;
import library.float_vectors;
import library.float_constructors;
import library.vector_lanes;

var tail = convert_lanes(vec(u32, 2), f32_3(2.99, 3.01, 6.0).xy);
var texel = join_lanes({4, 9}, tail);
print(texel.r == 4 && texel.g == 9 && texel.b == 2 && texel.a == 3);
```

Either `vec(T, 2)` argument gives a braced initializer on the other side
its type. Use `i32`, `u32`, `f32` or `bool` for `T`. If the element types
differ, convert one pair explicitly before joining. The example selects
two components with `.xy` and converts them to unsigned integers.

### Constructing float vectors

Import `library.float_constructors` to call the existing vector types by
name. An alias keeps the library's helper names out of scope. Import
`library.float_vectors` for type annotations such as `rgb: f32_3`. A
single scalar fills every lane. Multiple arguments supply exactly the
requested number of components in order.

```tower
import tower;
import library.float_vectors;
import library.float_constructors as constructors;

var uv = f32_2(1, 2);
var rgb: f32_3 = f32_3(uv.yx, 3);
var pixel = f32_4(rgb, 1);
print(pixel == f32_4(2, 1, 3, 1));
var alpha: u8 = 255;
print(f32_4(rgb, alpha) == f32_4(2, 1, 3, 255));
print(f32_3(2, uv) == f32_3(2, 1, 2));
print(f32_2(0.5) == f32_2(0.5, 0.5));
```

Each argument runs once, left to right. A pair can come before or after a
scalar in `f32_3`. A four-lane call accepts two pairs, a triple and a scalar,
or a pair and two scalars in any order. All three calls accept scalar lists
and work in `comptime`. Scalar arguments follow the usual `f32` rules.
Numeric literals take the `f32` context and small integers such as `u8` and
`i16` convert exactly. A byte value of 255 becomes 255.0. For a typed `u32`
or `f64` value, write `convert(f32, alpha)` explicitly. The earlier `float4`
spelling still works.

The [scene-plane image helper](../scaffolding/examples/shader_compute/temporal_halo/scene_planes/value_widths.tower)
uses `f32_3(xy, pixel.b)` and `f32_4(offset, pixel.a)`. The constructor
chooses fields by type at compile time. Each input value is evaluated once,
including when another argument modifies the original variable.

## Module shaders

Ordinary Tower code can be a shader whose resources are module variables.
`library.graphics.shader_modules` declares entries and resources with attributes
such as `[compute(64, 1, 1)]`, `[storage(0, 1)]` and `[override]`, and
`tower shaders.tower --emit wgsl-module` (or `--emit glsl-module`) writes WGSL
or GLSL ES 3.00 for every entry, with a manifest of its bindings and pipeline
constants or a generated Tower module. The same functions run on the CPU, where
the shader intrinsics follow the WGSL definitions. This interim path stands
beside the shader entries of `library.graphics.shader` until the shader IR has
what it needs. See [Module shaders](module-shaders.md).

## Type queries and compile-time execution

Tower defines `decltype(expression)` and `comptime(expression)` above Foundation.

```tower
import tower;
fn twice(value: u64): decltype(value) { return value * 2; }
var answer: decltype(twice(21)) = comptime(twice(21));
```

`decltype` checks an expression's ordinary type without executing it. It supports
locations, pointers, fields, calls and concrete type arguments. Module declarations
and function signatures resolve through dependency queries, including forward
references. Signature parameter names shadow module names; return annotations can
inspect parameter types and fields. Cycles are reported as dependency paths.
Block locals retain their ordinary lexical scope.

You can select a field or index directly after `comptime(e)`. Only `e`
runs in the requested stage. The caller evaluates the rest of the
expression, including the index, exactly once.

```tower
import tower;

struct Color { name: u8*; }
fn red(): Color { return {"red"}; }

var i = 1;
print(comptime(red()).name[0]); // 114, the byte for r
print(comptime("red")[i++]);    // 101, the byte for e
print(i);                       // 2
```

As with `(comptime(e)).field`, the field of a temporary record cannot
be assigned to. If the stage returns a pointer, ordinary access through
that pointer still refers to the relocated storage.

`comptime` runs the Foundation interpreter with explicit target data. Results can
include numbers, booleans, typed null pointers, noncapturing function references
and fixed-layout aggregates. A function returning `i32*` can return null across
this boundary. An address of heap storage or of a string literal relocates that
storage into the program, as described under [compile-time value goals](#compile-time-value-goals).
Returning the address of a local produces a compile-time diagnostic. Evaluation may suspend on a
pending staged value; nested values are demanded only when execution reaches them.
An explicit stage can use loops, local storage and private heap allocations.
The evaluator checks heap access bounds and initialization and enforces an
execution budget. It diagnoses runtime captures, global storage, output and
foreign calls.

Canonical Foundation contains the checked types, evaluated scalar constants and
bound function references;
it needs no `decltype` or `comptime` syntax. Declaration dependency discovery,
layout, eligible body checking, expression lowering, evaluation and dependent
return-path validation use Tower ECS queries and worker pools. Deferred cleanup
copies retain their staged-value dependencies. Generic/type construction,
legacy session adapters and remaining parser/backend phases still need work;
these features do not imply a completely threaded compiler yet.

### Compile-time assertions

Import `library.assertions` to check a condition at module scope or inside
a function. The condition must be a `bool` that `comptime` can evaluate
for the compilation target. An optional string literal explains the failure.
You can import the module under an alias and still write `static_assert`.

```tower
import tower;
import library.assertions as checks;

struct Packet { tag: u8; payload: u8*; }
static_assert(offsetof(Packet, payload) == sizeof(u8*), "aligned packet payload");
static_assert(sizeof(Packet) == 2 * sizeof(usize));
```

This checks an eight-byte packet on a target with four-byte pointers and
a sixteen-byte packet on a target with eight-byte pointers. A false condition
stops compilation at the assertion, including in an imported module. The
default diagnostic is `static assertion failed`. Names in the condition
resolve in the caller's scope. Defining a function called
`static_assert_holds` there cannot change how the rule checks the result.
A condition that depends on a run-time parameter gets the usual
`comptime` capture diagnostic.
Successful assertions add no run-time check. For a condition that depends on
input, use an ordinary branch or the `assert` statement from `library.testing`.

### Inferred array length

Import `library.inferred_arrays` with or without an alias. Its declaration
rule calls its own length helper. Use `[_]` to infer the last
bound of a local or module variable from its initializer. The result is an
ordinary fixed array. Changing the list also changes bounds that use `countof`.

```tower
import tower;
import library.inferred_arrays as sizes;

var offsets: i32[2][_] = {{-1, 0}, {0, 0}, {1, 0},};
var weights: u8[countof(offsets)] = {1, 2, 1};
print(countof(offsets));  // 3
print(offsets[2][0]);     // 1
```

Each outer entry contributes one element. A trailing comma, a nested list
or a comma inside parentheses adds no extra element. The imported rule
counts the entries at compile time by following the initializer's syntax
tree. The usual initializer checks each entry against the element type
and evaluates it once, in order.

Write a nonempty positional list directly after `=`. A missing initializer,
`{}`, named fields, `..base`, `default` and other expressions such as
`init(u8[2]){1, 2}` report `An inferred array length needs a nonempty
positional initializer`. Use an explicit bound for these other expressions.
The placeholder applies only to the last dimension in a `var` declaration.

### Field alignment and array stride

Use `align(N)` after a field type to request a minimum alignment in bytes.
The argument is a decimal literal of 1, 2, 4, 8 or 16. A smaller request
keeps the type's natural alignment. The field starts at the next offset
that satisfies both requirements. The record takes its strongest field
alignment and rounds its size up to a multiple of that alignment, so
nested records and successive array elements also satisfy it. The name
`align` remains available for ordinary fields, variables and functions.

Use `import library.stride;` to space successive elements a fixed number
of bytes apart in an external buffer. The type `strided(T, bytes)` is a
record with `.value` of type `T` at offset zero. Its size is exactly
`bytes`, even when no padding is needed. This is an ordinary type function.
An aliased import such as `import library.stride as layout;` also works
with `layout.strided(RGB, 16)`.

```tower
import tower;
import library.stride;
import library.assertions;

struct RGB { r: f32; g: f32; b: f32; }
var Pixel: type = strided(RGB, 16);
struct Table { count: u32; pixels: Pixel[2] align(16); guard: u32; }
static_assert(offsetof(Table, pixels) == 16);
static_assert(offsetof(Table, guard) == 48);
static_assert(alignof(Table) == 16 && sizeof(Table) == 64);
var table: Table = default;
table.pixels[1].value = {1.0, 0.5, 0.25};
```

The stride is checked at compile time for the selected target.
It must be at least `sizeof(T)` and a multiple of `alignof(T)`.
The slot retains the alignment of `T`. Here `align(16)` places the first
pixel at byte 16 and `strided` places the second at byte 32. Ordinary
`RGB[2]` still occupies 24 bytes. When viewing an external buffer through
a `Table*`, the caller must supply a 16-byte-aligned base address.

Padding uses an array of whole words when the element alignment permits
it and the remaining byte count is a multiple of four. Otherwise it uses
bytes. Padding can contain up to 1,048,576 of these units. The usual
record size limits apply. Treat the padding as reserved space and
initialize with `default` when it must be zero.

## Compile-time value goals

The Tower prelude defines `sizeof`, `alignof`, `countof`, `offsetof`,
`decltype`, `comptime(e)` and `default` with parse rules and replacements, and
`maxof` and `minof` as ordinary functions.
Imported modules can use the same operations. For example, this rule gives
the caller the static type of an expression in a type annotation.

```tower
parse CoreType |= 'caller_type' '(' $operand:TowerExpression ')'
    => replace { inspect_operand($operand).static_type };
```

If a replacement fails in every candidate category, Tower reports the token
where parsing got furthest. A tie keeps the first category tried. For example,
misspelling `$operand` as `$opernad` in the body above highlights the whole
capture, including the dollar sign. When the list of expected tokens is too
long to show in full, valid capture names appear first at a `$` error.

`inspect_operand(e).static_type` checks the expression in its lexical scope.
`inspect_operand(e).staged_value` requests execution through the staged
interpreter. Layout queries use the target's pointer width, field offsets and
padding. The language module supplies the operator precedence, operand
grammar and choice of query. The checker provides the shared queries and
records their dependencies.

When `comptime` reads an outer binding, Tower needs a fixed initializer.
For example, keep the initial size separate from a changing counter.

```tower
var initial = 7;
var limit = comptime(initial);
var counter = initial;
counter++;
print(limit); // 7
```

Change `counter++;` to `initial++;` and Tower marks the write to `initial`
even though it follows the staged read. Taking
`&initial` also prevents capture, and the diagnostic points to the address
expression. This check includes an [address taken through an inline array
index](../scaffolding/tests/semantic_invalid/module_loop_capture_causes.tower).
For a pointer returned by an explicit stage, see [writes through a
staged pointer](#writes-through-a-staged-pointer).
A run-time parameter and a declaration without an initializer have separate
diagnostics at their declarations.

An imported grammar can extend `CoreRequiredValue` with an expression
captured as `value`. For example, the [recipe module](../scaffolding/tests/syntax_recipe_dsl.tower)
defines this spelling.

```tower
parse CoreRequiredValue |= 'prepare' '(' $value:TowerExpression ')';
```

Given a captured recipe `r`, `prepare(r).name` selects the same named
parser child as `comptime(r).name`. An index also works after
`inspect_operand(e).staged_value`.

Import `library.operand_type` for `inspect_operand(e).resolved_type`.
It uses the same lexical lookup as `sizeof`. A type name or an explicit
`type_value(T)` denotes the represented type. For an ordinary value the
query returns its static type without running the expression. The
`library.vector_lanes` module uses this projection to implement `lanesof`.

```tower
import tower;
import library.operand_type;

var T = type_value(u16);
print(sizeof(T));                                        // 2
print(sizeof(type_value(u16)));                          // 2
print(sizeof(inspect_operand(type_value(u16)).resolved_type)); // 2
print(bytesof(type_value(u16)));                         // 4
```

Here `inspect_operand(type_value(u16)).static_type` and
`decltype(type_value(u16))` both give `type`. Its descriptor occupies
four bytes. A captured expression and the same expression selected as a
child both report the represented layout through `syntax_info`.

A replacement keeps the identifier rule used to read its definition.
If a caller changes that rule, names written inside the replacement and
its `$operand` still have their original spelling. The caller's argument
and subsequent declarations use the caller's current identifier rule.

### Calling a helper from a replacement

In a static replacement, write `rule_module.name` to select a declaration
of the module that defined the rule. An unqualified helper call still
looks up the name at the use of the rule. For example, put this in
`twice.tower`.

```tower
import tower;
fn transform(n: i32): i32 { return n * 2; }
parse TowerExpression |= 'double_value' '(' $value:TowerExpression ')'
    => replace { rule_module.transform($value) };
```

The caller can give the import any alias and define its own `transform`.

```tower
import tower;
import twice as rules;
fn transform(n: i32): i32 { return n + 9; }
var count = 3;
print(double_value(count++)); // 6
print(count);                 // 4
print(transform(3));          // 12
```

The two names in `rule_module.transform` must come from the same template.
Spliced names keep their original scope. Outside that position,
`rule_module` is an ordinary identifier. Inside the template, quote it
as `` `rule_module` `` to use an ordinary alias of that name.

Only the defining module's own declarations are available through this
qualifier. A helper can use its own imports in its body. The caller
still needs an ordinary import to call that helper directly. See the
[rule definitions](../scaffolding/tests/hygiene_rules.tower) and
[caller](../scaffolding/tests/hygiene.tower).

### Parsing a replacement

For a static replacement, Tower first tries to parse the template as the
rule that declares it. It then tries successively more distant rules whose
alternatives consist of that rule alone. If two rules at the nearest
successful distance accept the template, the diagnostic names both.
For example, if `Rows` and `Columns` each accept a number or a `Preset`,
put each replacement on the alternative whose rule should receive it.

```tower
parse Preset = 'standard';
parse Rows = Number;
parse Rows |= Preset => replace { 9 };
parse Columns = Number;
parse Columns |= Preset => replace { 12 };
```

When a declaration or import activates an invalid replacement from another
source, the primary location points to that declaration or import. The
diagnostic also gives the file, line and column in the replacement source.

### Computed statement rules and expression replacements

Template-introduced local variables and labels belong to one expansion.
Names passed through holes keep their original bindings. A statement rule can
also compute its output at compile time with `=> run { … }`. Its captures are
typed `syntax` values. A `replace { … };` statement returns syntax, and the
compiler checks the selected result in the caller's lexical scope. For example:

```tower
parse Statement |= 'when_guard' $condition:CoreOperand $body:CoreBlock
    => run { replace { { var guard: bool = $condition; if guard $body } }; };
```

A rule that declares a module variable must use `=> replace` so that
the compiler sees the variable when it collects module storage. A
computed `=> run` rule can still declare a local inside a function.

A copied operand retains the type parameters of the function that supplied
it. This applies when a rule builds another statement and when the checker
needs a private copy of a captured expression to expand a replacement.

```tower
import tower;
parse Statement |= 'show' '(' $value:TowerExpression ')' ';'
    => run { replace { print($value); }; };

fn show_width(T: type): void {
    show(sizeof(T));
}
show_width(u32); // 4
show_width(u16); // 2
```

Here `T` comes from the argument to `show`. Writing `sizeof(T)` directly
inside the rule's computed output would leave `T` unbound. A diagnostic
inside the supplied expression keeps the caller's source location.

For an expression rule, use a direct replacement. For example, the
argument below appears once in the replacement, even when it has a side
effect.

```tower
import tower;
fn double_value(n: i32): i32 { return n + n; }
parse TowerExpression |= 'twice' '(' $value:TowerExpression ')'
    => replace { double_value($value) };
var i = 3;
print(twice(i++));  // 6
print(i);           // 4
```

If an expression requires a computed `=> run` rule, the checker reports
the invocation. This also applies to a call whose result is discarded.
An unused operand of a rewrite and the body of an uninstantiated generic
do not require an expression result.

`$name` inserts an existing syntax value; `$(expression)` evaluates a Tower
expression to obtain one. Ordinary helpers called by the run can build compound
`syntax(Rule, …)` values the same way. A whole-hole quotation just forwards a
handle. Constructing a new tree requires the compiler snapshot of a grammar
run. Selected syntax is checked before it is used, including hooks attached to
an emitted replacement. A `check { … }` after the run inspects its checked
output, and `report(site, text)` can reject it. Neither hook produces a proof.
See [the nested rule fixture](../scaffolding/tests/run_rules.tower).

A rule can take one element of a list after the other. Its output is then a
statement of the same rule with the elements that are left. `match` in
`tower.tower` goes through its arms like this. A capture that stands once in
the output of a run moves into the next one, so nothing is copied on the way.

In a statement `run`, `fresh_identifier(hint)` takes a `syntax(Identifier)`
and returns a new identifier with the same spelling. Splicing that handle
twice gives a declaration and a use of the same name. Calling
`fresh_identifier` twice gives two distinct names, even in one block.
An unused operand capture is not checked. `syntax_info(e).static_type`
asks for its type in the caller's scope; `checked_operand(e, T)` checks it
with expected type `T` and returns a `checked_node`. For example, a rule
can read `checked_info(node).constant` and `.bits` to compare integer
patterns without executing the caller's runtime expression. If the operand
explicitly requests `comptime`, reading its bits waits for that stage.

After `checked_info(node).`, the editor offers the properties of a
`checked_node` and shows each result type. In a grammar's `check` block,
type `checked_info(checked_output()).para` to complete `parameter_count`
with type `usize`. A helper can take the same node as a parameter.
Use `checked_info(node).item_count` to find the number of items and
`checked_item(node, i)` to read one. The indexed operation takes an
argument, so it is a separate call.

In a program with a `check`, each read, each operation and each write of a
function is a statement of its own, so a rule can follow them one by one.
The same goes for `--profile stronghold` and for the text of `--emit foundation`.
Everywhere else a statement does all that nothing can change in between.

Run [checked_successor.tower](../scaffolding/examples/checked_successor.tower)
to see `checked_operand`, `report` and a syntax hole together. The example
prints `2` and `255`. Change the last input to `255` and the rule rejects
the increment at the input's source location. This checks one known byte.
It cannot establish a bound on arbitrary runtime inputs.

A statement rule at module scope can inspect the first call to a generic
function. For example, in the successor program replace `print_successor 254;`
with these lines.

```tower
fn supplied(T: type, n: T): T { return n; }
print_successor comptime(supplied(u8, 254));
```

The rule still prints `255`. With an argument of `255`, the rule reports
that the successor would overflow. With `256`, checking the call itself
rejects the argument because it does not fit in `u8`.

A `check` on a generic function or a statement in its body sees the
checked output of each specialization. For example, put
[word_rules.tower](../scaffolding/tests/check_hooks_cases/word_rules.tower)
beside this program. Its rule reads the constant condition of the
`if` it emits.

```tower
import tower;
import word_rules as rules;

fn width(T: type): usize {
    require_word(sizeof(T));
    return sizeof(T);
}

print(width(u32));  // 4
print(width(f32));  // 4
```

Change the second call to `width(u16)`. The rule reports
`Word must be four bytes` at `sizeof(T)` and names the call that
instantiated the failing body. The trace gives a filename for calls
outside the file containing the error. Calls that share a specialization
share its check and the trace shows one caller.

Only the selected arm of a `comptime if` runs its checks in a concrete
body. In an unused template a check can still reject a spelling in
the source. The first request for `checked_output()` stops that check
because there is no typed body to inspect.

[checked_capacity.tower](../scaffolding/examples/checked_capacity.tower)
uses a `run` rule to decrement a local counter. The program prints `1` for
the counter and `2` for the outer array capacity. The two variables have
the same spelling. The compiler checks which declaration the expansion
writes to. Uncomment the last line to see it reject a write to the capacity
already used in a type. Taking that variable's address also prevents capture.

`syntax(Rule)` is a value type indexed by a grammar rule visible at the
declaration. A local initializer, argument, field initializer or return with
an expected syntax type can capture the corresponding subtree. An inferred
binding such as `var n = ++i;` evaluates its initializer. A syntax value
can be assigned, passed and returned while retaining the original capture.

```tower
struct Captured { tree: syntax(Expression); }
fn keep(e: syntax(Expression)): syntax(Expression) { return e; }
var i: u16 = 0;
var leaf: syntax(TowerExpression) = ++i;
var saved: Captured = { tree: leaf };
var forwarded = keep(saved.tree);
```

Here `i` stays zero and `forwarded == leaf`. Applying
`syntax_info(forwarded).size` gives two bytes. The same projection on a
captured type name gives the size of the denoted type. The `static_type`
projection answers a different question. For the expression `u8`, the
static type is `type` and the denoted type is `u8`. The `source_start` and
`source_end` projections identify the original byte range in the source
snapshot. Compiler-owned handles have an internal ABI and belong to that
snapshot.

A child of a typed capture can also have a type. For example, the comparison
below has type `bool`, and its left operand has type `usize` in the scope
where the comparison was captured.

```tower
import tower;
var level: usize = 7;
var test = syntax(TowerExpression, (level++) == 9);
var operand = comptime(test.left);
print(operand == test[0]);                        // true
print(syntax_info(operand).size == sizeof(usize)); // true
print(level);                                     // 7
```

The checker reads an existing result for the original `TowerExpression`
child, following parentheses and transparent grammar rules. The named edge,
index and staged value identify the same parser entity. Its source range
includes the parentheses. Passing that handle to another function preserves
the checked type even when a local name has a different meaning there.

An imported grammar can rewrite part of an expression before checking
it. When exactly one checked use of a child survives on the private
checking tree, the original handle can read that use's type and layout.
For example, the constructor below combines a pair and a scalar. It
contributes a three-component vector to the multiplication.

```tower
import tower;
import library.float_constructors;
var uv = f32_2(1, 2);
var z: f32 = 3;
var factor: f32 = 2;
var product = syntax(TowerExpression, f32_3(uv, z) * factor);
var vector = comptime(product.left);
print(vector == product[0]);                    // true
print(syntax_info(vector).size);                // 12
print(syntax_info(product.right).size);         // 4
```

The checker follows copies and replacements of that specific entity.
Two occurrences of `default` can have different expected types. If a
replacement discards one operand or uses it more than once, there is
no unique checked use for that operand, even when the types agree.
Its name, source and children remain available. See the [imported
interval and vector examples](../scaffolding/tests/syntax_retained_uses.tower),
[one value in two contexts](../scaffolding/tests/semantic_invalid/syntax_child_context.tower)
and [two uses of the same type](../scaffolding/tests/semantic_invalid/syntax_repeated_use.tower).

A captured token has a source span but may have no expression type. Given
`var h = syntax(Identifier, height);`, `syntax_info(h).size` traps because
the identifier was captured as a token. Read
`syntax_info(h).source_end - syntax_info(h).source_start` for its byte
length. The `extent` property requires an array. At run time these errors
point to the property name. During `comptime` they point to the staging
expression.

After `syntax_info(node).`, the editor offers `source_start`, `source_end`,
`child_count`, `text`, `name` and `rule`. For a typed capture or a handle
declared with an expression rule, it also offers type and layout queries.
For example, `syntax_info(syntax(Expression, data)).ex` completes to
`extent` when `data` is a fixed array. A stored handle can change before
the query runs, so the editor leaves `extent` out of that menu.

`import library.reflection as reflection;` makes `reflection.layout_of(T)` available as
an ordinary function returning a `Layout` with `size` and `alignment`
fields. `reflection.expression_layout(e)` accepts a syntax handle and
returns the same struct. `reflection.expression_type(e)` returns a type
value. Their definitions use the same projections available in any
imported module.

Assignment widens a handle when the destination rule includes the supplied
category through single-rule alternatives. Tower's `Statement` includes
`TowerExpressionStatement`, so a handle for the complete statement `i++;`
can be used as `syntax(Statement)`. Its child `i++` is an expression. The
semicolon belongs to the enclosing statement. Assigning a general statement
handle to an expression slot produces a compile-time diagnostic such as
`Expected syntax(Expression), got syntax(Statement)`. Invalid tokens produce
a parser diagnostic. Writing `syntax(u32)` in a type annotation looks up
a grammar rule named `u32`.

`syntax(Rule, operand)` parses its operand with any grammar rule visible in
the module and returns a handle to that parser entity. The rule can be one
of Tower's own, such as `Statement` or `Expression`, or one that the module
or an import declares. For this single-member JSON grammar the span covers
the twelve source bytes from the opening through the closing brace.

```tower
import library.reflection;
parse JsonMember = '{' $key:String ':' $value:String '}';
var doc = syntax(JsonMember, {"a": "foo"});
var edges = syntax_info(doc).child_count; // 5
var body = syntax(Statement, return 42;);
var grouped = syntax(Expression, (1 + 2) * 3);
```

The operand is the longest text that the rule accepts before the closing
parenthesis. Its parse uses a table rooted at the rule, which inherits the
module grammar's productions and tokens, so the text reads as it would where
the rule is expected. Use the call as a complete initializer, argument,
field value, positional array or struct element, return value or right
side of `=`. You can also give the capture directly to `syntax_info`.
The destination checks the handle type. To use a whole capture in a
comparison, bind it to a local first. An unknown rule or
invalid operand is reported at the call. The formatter lays out the
operand's tokens.

Import `library.syntax_selectors` to select a child directly from an
explicit capture. Use a field for a capture name and a zero-based index
for a child in parser order. Here `items[1]` is the second quantity, while
`[1]` on the recipe itself follows the literal `recipe` to its name.

```tower
import tower;
import library.syntax_selectors;
parse Quantity = $amount:Number $unit:Identifier;
parse Recipe = 'recipe' $name:Identifier '{' $items:Quantity* '}';
var unit = syntax(Recipe, recipe lentils { 12 oz 20 g }).items[1].unit;
var name = comptime(syntax(Recipe, recipe soup {})[1]);
print(syntax_info(unit).text[0] == b'g');
print(syntax_info(name).text[0] == b's');
```

Selection returns a handle to the original parser child, with its source
span and owning snapshot. The index runs once. Selecting a child of an
expression does not evaluate the captured expression. A handle already
bound to a variable supports the same selections without this import.

The editor suggests capture names after a dot on a typed handle. For
example, after `.items[1].` it offers `amount` and `unit`. A repeated
capture needs an index before you can select a field of its element.
The suggestions preserve backticks and omit names whose alternatives
disagree on the child rule or on whether the child is a list. A generic
`syntax()` handle has no statically known fields.

When an expression uses a grammar replacement, its type and layout come
from checking the replacement in the surrounding scope. The handle still
refers to the original parser entity. Its named children and source span
describe what you wrote. Checking the expression does not execute it.

```tower
import tower;
import library.float_constructors;
var uv = f32_2(1, 2);
var z: f32 = 3;
var call = syntax(CoreCall, f32_3(uv, z));
print(syntax_info(syntax(Expression, f32_3(uv, z))).size == 12);
print(syntax_info(call.a).text[0] == b'u' && syntax_info(call.b).text[0] == b'z');
```

If you capture the query itself as `syntax(CoreSyntaxProperty)`, use
`.operand` for the expression in `syntax_info(call)` and `.capture` for
the explicit capture in `syntax_info(syntax(Expression, f32_3(uv, z)))`.
The latter keeps its original `rule` and `tree` children in source order.

A plain assignment can replace a handle in a variable, field or array
element. Chained assignments store the same handle. The target index
is evaluated once, and the captured text remains unevaluated.

```tower
import tower;
parse Pair = '<' $left:Number ',' $right:Number '>';
var p = syntax(Pair, <1, 2>);
var history: syntax()[2] = {p, p};
var i = 1;
history[i++] = p = syntax(Pair, <3, 4>);
print(i == 2 && history[0] != p && history[1] == p);
print(syntax_info(p.right).text[0] == b'4');
```

Each positional capture fills one slot, even when the selected rule reads
commas. The slot's type checks the handle. Ordinary elements run in order,
while the captured text stays unevaluated. Storing an existing handle keeps
its identity. Capturing the same spelling again identifies a different token.

```tower
import tower;
import library.inferred_arrays;
var first = syntax(Identifier, red);
var words: syntax()[_] = {first, syntax(Identifier, green), syntax(Identifier, red)};
print(countof(words) == 3 && words[0] == first && words[2] != first);
print(syntax_info(words[1]).text[0] == b'g');
```

A token can be the operand's rule too. `syntax(String, "abc")`,
`syntax(Number, 1234)` and `syntax(Identifier, word)` read exactly one token
with the module's own lexer and return a handle to it, typed by that token;
another token is reported as `Expected a String token in the operand of
syntax(String, ...)`. A token capture has text and a source span but no
expression type, so an identifier need not name anything in scope. A declared
token handle can also take its initializer directly:

```tower
token Hex = /#[0-9a-f]+/;
parse Color = $value:Hex;
var color: syntax(Hex) = #ff00aa;    // read as the Hex token
var text: syntax(String) = "plain";  // a Tower string, captured as a token
```

A token that Tower expressions do not produce, such as `Hex`, is read with the
token, like a rule outside the expression grammar. `String`, `Number` and
`Identifier` initializers are read as Tower expressions, and the token at the
end of their unit productions is captured.

A module can also declare its own capture spelling. The parser produces the
named `tree` child under the selected rule and the expression returns a
handle to that child.

```tower
parse CoreSyntaxCapture |= 'json_tree' '(' $tree:JsonMember ')';
var same_shape = json_tree({"a": "foo"});
```

`child_count` returns a `usize` for any captured grammar rule. It counts the
parser entity's direct ECS edges in its owning snapshot. In this grammar
the five children are the opening brace, key, colon, value and closing
brace. An empty-object production consisting of two braces has two children.
A staged function or a running program can query a handle it received as an
argument. Standalone programs use a generated lookup for this scalar property.

A capture name in the grammar is also a member of the handle. `h.key` follows
the ECS edge named `key` to the child parser entity and has the type of the
rule that the productions capture there. `syntax_info(h).text` returns the
source text of any handle as a zero-terminated `u8*`. Index it directly to
read a byte. For example, `syntax_info(syntax(Identifier, beta)).text[1]`
reads `b'e'` both at run time and in `comptime`. The string properties
`rule` and `name` support the same indexing.

If a rule has no capture named `key`, the checker reports the name in
`entry.key`. When only some alternatives capture `key`, the lookup can
succeed on one entry and trap on another. At run time the trap points to
the member name in the access that failed, including accesses through
`syntax()`. If `comptime` evaluates the failing lookup, the diagnostic
points to the staging expression.

```tower
parse JsonText = String | Number;
parse JsonEntry = '{' $key:JsonText ':' $value:JsonText '}' | '{' '}';
fn value_text(entry: syntax(JsonEntry)): u8* { return syntax_info(entry.value).text; }
var text = value_text(syntax(JsonEntry, {"w": 42})); // "42"
var entry = syntax(JsonEntry, {"ab": 1});
var key: syntax(JsonText) = entry.key;
```

`syntax_info(h).name` returns the capture name on the edge from the entity's
parent, and `syntax_info(h).rule` returns the rule or named token that
produced the entity, both as zero-terminated `u8*`. The capture's own root has
no name inside the capture. A literal token such as `'{'` has no rule, and
neither has a production the parser generates for a repetition or group. These
answers are empty strings. A walk over `syntax()` children can copy names and
rules with the text, so code that reads the copy needs no handle to find a
member or test a rule.

```tower
var name = syntax_info(entry.key).name;    // "key"
var rule = syntax_info(entry.key).rule;    // "JsonText"
var inner = syntax_info(entry.key[0]).rule; // "String"
var brace = syntax_info(entry[0]).rule;    // ""
```

Member results answer `child_count`, `source_start`, `source_end`, `text`,
`name`, `rule` and their own members, during `comptime` and at run time.
A typed projection such as `size` also works when the checker has a result
for the original expression child or for its single surviving checked use.
A token alone has no expression type.

Productions that name the same member must agree on its rule and whether
it is a list. A required and an optional capture of the same rule both
yield one child when present.
`*` and `+` both yield a list. If the alternatives have different member
types, widen the receiver before reading the named child.

```tower
parse EntryShape = '{' $item:Identifier '}' | '[' $item:Identifier* ']';
fn entry_item(entry: syntax(EntryShape)): syntax() {
    var receiver: syntax() = entry;
    return receiver.item;
}
```

A production without the member, such as `{}` in `JsonEntry`, traps when
the member is read. A repeated capture is one parser
node whose ordered children are its items. Its member has a list type, such as
`syntax(JsonText*)`. `syntax_info(list).child_count` counts the items, and
`list[i]` reads one with the element type. An index past the last item traps.

```tower
parse JsonList = '[' $items:JsonText* ']';
fn widths(list: syntax(JsonList)): usize {
    var items: syntax(JsonText*) = list.items;
    var total: usize = 0;
    for (var i: usize = 0 .. syntax_info(items).child_count) {
        total += syntax_info(items[i]).source_end - syntax_info(items[i]).source_start;
    }
    return total;
}
```

An empty repetition still has its list node, with no items. When an importer
extends the rule for a child, a typed read in the original module checks the
selected production at the field or list index. For example, if an importer
adds a production to `JsonText`, `widths` accepts an item parsed by a shared
production and traps at `i` for an item parsed by the added production.
Widen the receiver to `syntax()` to inspect that child without a typed read.

`syntax()` is a handle to any parser entity. Every syntax type widens to it,
and `is` and an expected `syntax(Rule)` narrow it back. Indexing any handle
that is not a list reads its ordered ECS children, including tokens and
children that no capture names, as `syntax()`. A named edge read on
`syntax()` is also `syntax()`, and reading one the entity lacks traps. An
index past the last child traps with `Syntax child index is out of range`.
For a run-time read such as `node[position]`, the diagnostic points to
`position` in the failing call. A failed `comptime` read points to the stage.

```tower
fn tokens(node: syntax()): usize {
    var count = syntax_info(node).child_count;
    if count == 0 { return 1; }
    var total: usize = 0;
    for (var i: usize = 0 .. count) { total += tokens(node[i]); }
    return total;
}
var doc: syntax(JsonObject) = {"a": {"bcd": 7}};
var brace = doc[0];                         // the '{' token
var count = tokens(doc);                    // 9
var inner = doc.value[0];                   // the nested object's entity
var object = inner is syntax(JsonObject);   // true
```

During `comptime`, each step follows an edge in the parser's entity store.
A returned handle still identifies the selected entity at run time. Here
the `key` edge leads to a `JsonText` rule. Its first child is the `String`
token. They cover the same bytes but have different identities.

```tower
import tower;
parse JsonText = String | Number;
parse JsonEntry = '{' $key:JsonText ':' $value:JsonText '}' | '{' '}';
var entry = syntax(JsonEntry, {"ab": 1});
var field = comptime(entry.key);
var key_token = comptime(entry.key[0]);
print(field != key_token);                     // true
print(syntax_info(field).child_count);         // 1
print(syntax_info(key_token).child_count);     // 0
print(syntax_info(field).source_start == syntax_info(key_token).source_start); // true
print(syntax_info(field).source_end == syntax_info(key_token).source_end);     // true
```

A handle also keeps its identity in an array or record returned in relocated
storage. The [staged storage example](../scaffolding/tests/comptime_storage_syntax.tower)
saves two tokens in an allocated array and reads their rules and text at run
time without walking the tree again.

Run-time queries use generated lookup functions. Indexing a non-list handle
at run time can reach every descendant of the captures. A property such as
`child_count` needs a row per reachable entity, while an indexed read needs
a row per child edge. Eligible lookups with at least 256 rows use binary
search over a sorted table of hexadecimal records in one string literal.
Text, name and rule lookups keep branches for the individual strings.
If the estimated cost of the lookups exceeds the compiler's node budget,
the diagnostic points to the capture contributing the most entities.

Queries reachable only during `comptime` add no lookup rows of their own.
They trap if a compiler client runs the function after compilation. A
run-time query on a returned handle still gets rows for that handle.

To copy a tree into ordinary storage, import `library.syntax_snapshot`.
The expression `comptime(syntax_snapshot(h))`
returns a `SyntaxSnapshot*` tree with one record per parser entity. Each
record holds its handle, capture name, rule, leaf token text, source span and
ordered children. Relocation keeps the tree in the program's static storage,
so run-time code reads it with no parser and no generated lookups. Stored
handles still compare equal to the program's captures.

`syntax_snapshot_find(copy, h)` searches the copied subtree by handle and
returns a pointer to the matching record or `null`. Two tokens can have
the same spelling, and a rule and its only child can span the same bytes.
Each has its own handle in the program's snapshot.
`syntax_snapshot_member` finds a child by capture name. `syntax_snapshot_is`
and `syntax_snapshot_narrow` follow unit productions, one child with the
same span, as `is` and an expected `syntax(Rule)` do. Each address in the
copy becomes a store when the program starts, so a list of a few thousand
items reaches the compiler's Foundation memory budget, reported at the stage.

```tower
import library.syntax_snapshot;
var doc: syntax(JsonObject) = {"a": {"bcd": 7}};
var copy = comptime(syntax_snapshot(doc));
var value = syntax_snapshot_member(copy, "value");       // the JsonTree record
var inner = syntax_snapshot_narrow(value, "JsonObject"); // its nested object
var key = syntax_snapshot_member(inner, "key").text;     // "\"bcd\""
var tree = syntax_snapshot_is(value, "JsonTree");        // true
var same = syntax_snapshot_find(copy, comptime(doc.value[0])) == inner; // true
```

A token capture such as
`$key:String` gives the member the token's type, `syntax(String)`. A token
handle widens to a rule whose production is that token, such as `JsonText`,
and narrows back to the token, below.
A staged result can return the text; it relocates like other literal storage.

A handle narrows to a rule that its rule's unit productions select.
`h is syntax(Rule)` is true when the parser selected that rule for the
handle's entity, directly or through other unit productions. Assigning,
passing or returning the handle where `syntax(Rule)` is expected narrows it.
The narrowed handle identifies the parser entity of that production, the
entity a capture with that rule would select. Narrowing a handle that parsed
another alternative traps with `Captured syntax is not a syntax(Rule)`.
At run time the diagnostic points to the expression being narrowed, including
when several functions narrow handles to the same rule.
Narrowing a widened handle gives back the same entity. When an importer adds
an alternative with `parse Rule |= ...`, a test in the original module accepts
a shared production and rejects the added production. A typed function
parameter in the original module makes the same check on a forwarded handle.

For `==` and `!=`, two existing handles compare by parser entity. Either
handle can widen to the other's type, including `syntax()`. The comparison
never narrows a handle to select a child. A wrapper and its child can cover
exactly the same text and still compare unequal.

```tower
import tower;
parse Item = Number | Identifier;
var root = syntax(Item, 42);
var number: syntax(Number) = root;
var saved: syntax() = number;
print(number != root && root != number);  // true
print(number == root[0] && saved == number);  // true
```

The two handle types must be related by widening. To compare a
`syntax(Number)` with a `syntax(Identifier)`, first store either handle
as `syntax()`. Assignments, arguments and returns still check a requested
narrower type.

Calls to the same specialization share the parser entity for a capture
in its body. Different specializations have distinct entities at the
same source location. The type of each operand belongs to its own body.

```tower
import tower;

fn left_operand(T: type): syntax() {
    var value: T = 1;
    var expression = syntax(TowerExpression, value++ == 1);
    return expression.left;
}

var narrow = comptime(left_operand(u16));
var wide = left_operand(u32);
print(narrow == left_operand(u16));  // true
print(narrow != wide);  // true
print(syntax_info(narrow).size);  // 2
print(syntax_info(wide).size);  // 4
```

These comparisons are local to the program's snapshot. Recompiling the
same text creates a new snapshot with its own parser entities.

For a directly written capture the parser has already selected the production.
An imported module can declare a rule and read its named child.

```tower
parse Mark = '{' $item:Identifier '}';
fn item(mark: syntax(Mark)): syntax(Identifier) { return mark.item; }
```

An importer can add `parse Mark |= '[' $items:Identifier* ']';` and call
`item(syntax(Mark, {alpha}))` directly. The argument retains the original
`Mark` entity. Writing `item(syntax(Mark, [alpha beta]))` reports the added
production at its operand during checking. A contextual capture of a shared
rule also retains that rule's entity, including when its only child is a token.

```tower
parse JsonTree = String | Number | JsonObject;
parse JsonObject = '{' $key:String ':' $value:JsonTree '}' | '{' '}';
fn inner_key(object: syntax(JsonObject)): u8* {
    var value = object.value;                      // syntax(JsonTree)
    if !(value is syntax(JsonObject)) { return null; }
    var inner: syntax(JsonObject) = value;         // the nested object
    return syntax_info(inner.key).text;
}
```

The rule must be reachable through unit productions. A test that can only be
true or only be false is a compile-time error, such as `Every syntax(JsonObject)
is a syntax(JsonTree); the test is always true`. Tokens narrow the same way:
a parsed token's terminal names the token that matched it, in the grammar
that parsed its tree, so `text is syntax(String)` and
`var quoted: syntax(String) = text;` select the `String` alternative of a
`JsonText`. Write a negated test as `!(h is syntax(Rule))`.

A runtime snapshot of captured syntax is an ordinary graph that a stage builds
and returns. This one copies nested JSON objects into linked nodes. The program
keeps the nodes, the edges between them and the token text after the stage.

```tower
struct JsonNode { key: u8*; text: u8*; child: JsonNode*; }
fn json_snapshot(object: syntax(JsonObject)): JsonNode* {
    if syntax_info(object).child_count == 2 { return null; }
    var node = alloc(JsonNode, 1);
    var value = object.value;
    node[0] = { key: syntax_info(object.key).text, text: syntax_info(value).text, child: null };
    if value is syntax(JsonObject) { node[0].child = json_snapshot(value); }
    return node;
}
var snapshot = comptime(json_snapshot(syntax(JsonObject, {"outer": {"inner": 42}})));
```

The snapshot holds only what the stage copied; it has no link back to the
compiler's parser entities.

`syntax(JsonMember, {"a": "foo"})` names its rule, so it selects the JSON
grammar even if another imported grammar also accepts braces.

A capture rule can offer both a DSL form and an expression. For example,
`parse DataOrExpression = JsonMember | Expression;` lets the same introducer
accept either branch. Capturing the JSON member preserves its source span.
Capturing `++i` through the expression branch also supplies its static type
and leaves `i` untouched. In both cases the handle identifies the outer
`DataOrExpression` entity.

A declaration with a syntax type reads its initializer with that rule, so
`var first: syntax(JsonMember) = {"a": "foo"};` captures the JSON member.
An initializer that does not start as the rule, such as an existing handle
in `var key: syntax(JsonText) = entry.key;`, is an ordinary value. So is rule
text not followed by the declaration's `;`: a `Statement` rule would read
`f(x);` and leave no terminator, so `var s: syntax(Statement) = f(x);` calls
`f`, while `var s: syntax(Statement) = return 42;;` captures. Rules that a
Tower expression already parses as, such as `Expression`, keep the ordinary
initializer, so `var e: syntax(Expression) = i++;` reads as before. Text that
starts as the rule and then breaks reports the rule's error, such as
`Unexpected Number in this syntax(Pair) initializer`. When the rule accepts
a lone name, `var m: syntax(Name) = n;` captures the name `n`; write
`var m = n;` or `(n)` to copy an existing handle.

The same module supplies `statement_tree(return 42;)`, whose type is
`syntax(Statement)`. Each production selects one rule for its operand.
See the [compile-time plan](tower-language-plan.md#grammar-directed-capture-and-persistent-data)
for contextual JSON initializers and runtime ECS traversal.

A compiler client can resolve a handle returned by a Tower function to the
original parser entity. Before disposing of the invocation, pass the same
checked program and its completed invocation to `syntax_result_entity` in
`compiler.syntax_reflection`. The result is a borrowed `Entity*` for the
captured root or descendant. It returns `null` for a different program, an
unfinished or failed invocation, or an invalid result type or identity.

For example, a JSON rule can name its two children `key` and `value`.
Look up `"value"` with `entity_member_index` and pass the index to
`entity_child_at`. The result is the parser entity for the value.
`entity_parent` leads back to the JSON member. Each entity's `children`
field points to ordered `EntityChild` records, and `child_count` gives the
number of live edges. A client can read parser match components for the
original source spans. The checked program and its owning tree must remain
live for these reads. Invocation scratch can be released after resolving the
handle. The [imported JSON grammar](../scaffolding/tests/syntax_snapshot_member.tower)
and [compiler client](../scaffolding/tests/execution_syntax_snapshot.tower)
exercise this interface on four- and eight-byte target pointer widths.

A staged function can read a string literal through an ordinary `u8*`
parameter. The bytes, including the terminating zero, remain readable across
nested calls in the same evaluation. A validation function can pass all or
part of that string to `trap` to report an error at the `comptime` call.

```tower
fn decimal_digit(text: u8*): u32 {
    var c = text[0];
    if c < 48 || c > 57 { trap("Expected a decimal digit", 0); }
    return convert(u32, c) - 48;
}
var seven = comptime(decimal_digit("7"));
```

Use `copy` into a local buffer when staged code needs to change those bytes.
A literal address in the result relocates the literal's bytes, as described below.

During compile-time evaluation a fixed array access requires an index from
zero through the element count minus one. The check runs when the expression
executes, before scaling the index by the element size. An explicit address
may also point just past the last element.

```tower
fn last_digit(index: usize): u8 {
    var digits: u8[2] = {3, 7};
    if index < countof(digits) { return digits[index]; }
    var end = &digits[index];
    return end[-1];
}
print(comptime(last_digit(2))); // 7
```

Here `&digits[2]` forms the end pointer. Reading or assigning `digits[2]`
during evaluation reports `Compile-time array index is out of bounds`.
Raw pointers carry no array length.

Run-time indexing defaults to `--array-bounds unchecked`. Pass
`--array-bounds checked` to check fixed-array indices in LLVM, object or
executable output. The same option works with `--interpret` and with
`--interpret-fast --backend tower`. The native driver rejects checked
indexing in `--test` mode.

With checks enabled, an index outside the array traps with
`Array index is out of bounds`, even if the access lands in the next field
of the same record. An explicit address may still point just past the last
element. Indexing through a raw pointer stays unchecked.

For example, `tower main.tower --unit math.tower --array-bounds checked`
checks fixed-array accesses in both files. The setting applies to every
`--unit` even with `--no-optimize`. Objects supplied with `--link` keep the
checks they were compiled with.

Inside an explicit stage, ordinary `alloc`, `realloc` and `free` operate on
the invocation's heap. A helper can build a graph, follow its shared or cyclic
edges and return a scalar or inline record. For example, this stage grows a
buffer containing a digit and returns its numeric value.

```tower
fn digit_from_buffer(): u32 {
    var p = alloc(u8, 2);
    copy(p, "7", 2);
    p = realloc(u8, p, 64);
    defer free(p);
    return decimal_digit(p);
}
var digit = comptime(digit_from_buffer());
```

New allocation bytes require initialization before a read. Growing a buffer
preserves the initialization state of the retained bytes.

A stage can also return an address. Each live allocation or string literal
that the result reaches through typed pointer fields becomes program storage
with the allocation's element type and length. Its initialized bytes are
copied there. Every address keeps its allocation and byte offset, including
interior and one-past addresses, so shared edges and cycles survive.

```tower
struct Node { value: i32; left: Node*; right: Node*; }
fn graph(): Node* {
    var a = alloc(Node, 2);
    var b = alloc(Node, 1);
    a[0] = { value: 9, left: null, right: null };
    a[1] = { value: 2, left: b, right: b };
    b[0] = { value: 31, left: &a[1], right: &a[0] };
    return &a[1];
}
var root = comptime(graph());
```

Here `root.left == root.right`, `root.left.left == root` and
`root.left.right + 1 == root`. The storage lives for the whole program and
the program may write to it. Do not pass it to `free` or `realloc`.
A `comptime` inside a function body yields the same storage on every call.
Function values and captured syntax handles inside the storage keep their
bindings.

A staged `vector` can retain a child selected by capture name even though it
allocates its elements as bytes. This example prints the first letter of
the saved name as a byte value (97).

```tower
import tower;
import library.vector;
parse Label = '{' $word:Identifier '}';
struct Slot { item: syntax(); }

fn save(label: syntax(Label)): vector(Slot)* {
    var slots = alloc(vector(Slot), 1);
    vector_init(Slot, slots);
    var slot: Slot = { item: label.word };
    if !vector_push(Slot, slots, slot) { trap("Cannot save name", 1); }
    return slots;
}

var saved = comptime(save(syntax(Label, {apple})));
print(syntax_info(saved.data[0].item).text[0]);
```

A typed store into byte storage records the syntax handle. A `copy` that
moves the whole handle preserves it, even at an unaligned byte offset.
A scalar byte overwrite or assembling separate fragments loses that record.
An integer with the same bits does not by itself make a child available for
run-time queries. Declared syntax fields retain their existing layout rules.
Pointers still require typed pointer fields for relocation.

A fixed array of `u8` also preserves a whole handle when a function returns
its containing struct by value. This example prints 98, the first byte of
`berry`. The child is selected only during compilation.

```tower
import tower;
parse Label = '{' $word:Identifier '}';
struct Slot { item: syntax(); }
struct Packet { bytes: u8[sizeof(Slot)]; }

fn pack(label: syntax(Label)): Packet {
    var slot: Slot = { item: label.word };
    var packet: Packet;
    copy(&packet.bytes[0], bits(u8*, &slot), sizeof(Slot));
    return packet;
}

var saved = comptime(pack(syntax(Label, {berry})));
var slot: Slot;
copy(bits(u8*, &slot), &saved.bytes[0], sizeof(Slot));
print(syntax_info(slot.item).text[0]);
```

Staging just the array with
`comptime(pack(syntax(Label, {berry})).bytes)` preserves the same child.
The handle must fit inside one array. Two adjacent fields cannot each
carry half of it. Passing the result into another stage or reading it
in a `defer` block keeps the original capture and source location.

An ordinary pointer needs a typed field in the result so the compiler
can relocate it. A stage may use a byte array temporarily. This example
restores the pointer before returning and prints `true` and `42`.

```tower
import tower;
struct Pair { first: i32*; second: i32*; }

fn make(): Pair {
    var item = alloc(i32, 1);
    *item = 42;
    var bytes: u8[sizeof(i32*)];
    copy(&bytes[0], bits(u8*, &item), sizeof(item));
    var pair: Pair = { first: item, second: null };
    var out = bits(u8*, &pair.second);
    copy(out + 1, &bytes[1], sizeof(item) - 1);
    copy(out, bits(u8*, &item), 1);
    return pair;
}

var saved = comptime(make());
print(saved.first == saved.second);
print(*saved.second);
```

Returning `bytes` itself or keeping it in a returned struct would leave
an address in non-pointer data. The compiler reports this at `comptime`
even if only one byte from the `copy` remains. Replacing all those bytes
with ordinary data clears the marks. A null pointer contributes only zeros
and needs no relocation. A non-null pointer, function or type field must
keep its complete reference. A scalar byte assignment breaks the reference
even when the byte's value is unchanged.

As the example shows, separate `copy` calls can restore a pointer in
either order. Each byte must come from the same position in the same
pointer value. Copies of that value can be in different variables. For
example, taking the last byte from `item + 1` would mix two addresses
even if their last bytes were equal. The compiler checks this when the
stage reads the typed value or returns it in storage. The same rule
applies to function and type values.

Returning one field reads the reference just as returning the whole
record does. For example, inserting these lines before `return pair;`
in `make` strips the pointer information from `pair.second`.

```tower
var word = bits(usize*, &pair.second);
*word = *word;
```

The numeric value is unchanged. The stage reports an incomplete
address at `comptime`, even if `make` returns only `pair.second` as an
`i32*`. Assigning `pair.second = item;` before reading it restores
the pointer. A zero word can still clear a pointer or callback to
`null`. A syntax handle in byte storage still requires a single
complete copy as described above.

A library built from Tower source can keep this storage in its object
file. For example, use the `Node` and `graph` definitions above and put
the stage inside the exported function.

```tower
export fn next_value(): i32 {
    var n = comptime(graph());
    var before = n.left.value;
    n.right.value++;
    return before;
}
```

Compile the library with `--library --emit object` and link a separate
client with `--link`. The first two calls return 31 and 32. The object
contains the initial bytes and target addresses, so the client needs
no startup call. Each separately compiled copy owns its storage.
User-written top-level executable statements still fail in a library.
Recompiling a printed Foundation listing loses the distinction between
generated initialization and user-written statements.

#### Linking a WebAssembly library

Use `--emit wasm-module` to link a library directly into a WebAssembly
module. For example, save this library as `api.tower`.

```tower
import tower;

export fn twice(value: i32): i32 { return value * 2; }
```

```sh
tower api.tower --target wasm32-unknown-unknown --emit wasm-module \
    --no-tower-imports --export twice --wasm-stack-bytes 65536 -o api.wasm
```

The host can call `twice` as soon as it instantiates the module. The
module exports its memory and has no program entry point. This output
implies `--library`, which still produces an object by itself. Ordinary
library initialization rules apply. The target must be
`wasm32-unknown-unknown`. The driver links the selected runtime and
any `--link` inputs and records them in the optional `--depfile`.

By default the function exports are the `export fn` definitions in
`api.tower`. Use one `--export` per function to select an explicit list
instead. A name must match a defined exported function's link name,
including a `link_name` override. This list can include definitions
from imported Tower modules. An undeclared name is an error.

For a separate wasm object or LLVM IR build, use `--wasm-linker-exports`
to retain public link names without automatically exporting them. Select
the public interface at the final link, for example with `wasm-ld --export=twice`.
Without that option, an object given to `--link` can force its own exports
regardless of the entry module's selection.

The stack defaults to 4 MiB. `--wasm-stack-bytes` takes a positive
multiple of 16 below 4 GiB. The stack and data must fit within
`--wasm-memory-bytes`, which defaults to 256 MiB. `--import-memory`
uses and re-exports the host's `env.memory`. `--export-table` exposes
a growable `__indirect_function_table` for callbacks. Explicit
`extern fn` declarations can still require host imports when using
`--no-tower-imports`.

#### Module variables in a library

A library has no startup code, so each module variable starts from bytes
in the object file. A variable without an initializer starts as zero
bytes. A scalar or pointer variable whose initializer is a literal, a
string literal, `null`, a function or type value or a `comptime` result
starts from that value. An array or struct variable starts from the value
its initializer computes: the compiler runs the initializer in an optional
stage with the ordinary interpreter and keeps the resulting bytes.

```tower
import tower;

struct Step { delta: i16; weight: u8; }
fn pick(index: u32): u32 { return index * 2 + 1; }
var Limit: u32 = 4;
var Table: u8[4] = {1, 2, 3, 250};
var Steps: Step[2] = {{delta: -1, weight: 2}, {delta: 300, weight: 4}};
var Derived: u32[2] = {Limit * 2, pick(Limit)};
var Counter: u32 = 0;
var Scratch: u32[16];

export fn lookup(i: u32): u32 { return convert(u32, Table[i & 3]) + Derived[i & 1]; }
export fn next(): u32 { Counter += 1; return Counter; }
```

These remain ordinary variables. `Counter` and `Scratch` can change at run
time; the object holds only their initial bytes. A table that no function
writes and whose address stays private becomes read-only data in optimized
output, and loads at constant indexes fold. Function values in a table keep
their bindings, so calls through a fixed table can become direct calls.

Like an inferred scalar, the initializer may read fixed scalar module
variables and call ordinary functions. It must not allocate, read another
array or struct variable, change module storage, print or call a foreign
function. A record or array with pointer fields can start from
`default`. For example, `var Buffer: ByteBuffer = default;` starts with
a null data pointer and zero length and capacity. The zero fill needs no
addresses to relocate. Other implicit initializers for aggregates that
contain pointers still require run-time initialization.

When the initializer needs run-time code, a library reports
`Library source cannot contain top-level executable statements` at its
declaration. Write `comptime(...)` around an initializer that allocates
while it computes the value, for example `var Table: Steps = comptime(build());`.
A function can return relocated pointer data instead, for example
`fn names(): u8** { return comptime(make_names()); }`.

The entry program and the interpreter execute each initializer where it
is declared, preserving startup order. The compiler stores initial bytes
when compiling with `--library` and for additional sources passed with
`--unit` in ordinary builds. Stronghold keeps its existing restrictions
on staged storage.

The stage expression reports an address that cannot be relocated. That
includes a local of the finished evaluation, freed storage, an address
stored in non-pointer data, pointer bytes not written as an address, an
address inside a scalar or padding, and storage whose address the stage
converted to an integer. A result integer that is itself such an address,
as `bits(usize, p)` for a stage allocation or literal, is also reported:
`Compile-time result holds an address converted to an integer; return the
pointer, or an offset from it, instead`. The difference of two addresses
and other integers keep their values.

A later stage can read relocated storage. It sees the storage's initial
contents, because every stage runs before any run-time code. Addresses
and function values stored in the storage keep their meaning, so the stage
can follow the same edges and cycles. An address that the
stage returns or stores refers to the original storage, not a copy.

```tower
fn walk(n: Node*): i32 {
    var total = 0;
    var at = n;
    for (var i = 0; i < 3; i++) {
        total += at.value;
        at = at.left;
    }
    return total;
}
fn same(n: Node*): Node* { return n; }
var walked = comptime(walk(root));
var again = comptime(same(root.left));
```

Here `walked == 35` and `again == root.left`. The stage cannot write, `free`
or `realloc` that storage, or access bytes outside it.

#### Writes through a staged pointer

When an explicit stage initializes a pointer into relocated storage, a
later stage can capture that pointer even if run-time code changes the
object. For example, continue the graph above with these statements.

```tower
var link = comptime(&root.left);
var original = comptime(*link);
root.left.value = 5;
*link = root;
print(root.left == root && root.right == original); // true
*link = original;
print(walk(root)); // 9
print(walked);     // 35
```

The address in `root` stays fixed. Field updates, indexing and explicit
dereferences can change the object. [Replacing the pointer](../scaffolding/tests/semantic_invalid/staged_pointer_rebind.tower)
or [taking its address](../scaffolding/tests/semantic_invalid/staged_pointer_escape.tower)
still prevents capture.

A pointer can also be a field of a record returned by the stage. Using
the same `Node` and `graph` definitions, store two roots by value.

```tower
struct Roots { spare: Node; active: Node; }
fn roots(): Roots { return { spare: default, active: *graph() }; }
var pair = comptime(roots());
var before = comptime(pair.active.left.value);
pair.active.left.value += 4;
print(pair.active.right.value); // 35
print(before);                  // 31
```

The [two links](../scaffolding/tests/comptime_storage_stages.tower) in
`active` share one allocated node. Updating its value leaves both links
and the [inline fields](../scaffolding/tests/semantic_invalid/staged_record_write.tower)
of the record fixed. [Replacing a link](../scaffolding/tests/semantic_invalid/staged_record_slot.tower)
or taking its address still changes or exposes the record itself.

An inline array can hold the records or the pointers themselves. Here
the first index selects a record in the staged value. After following
`left` into the allocation, the program can compute the second index at
run time.

```tower
struct Forest { roots: Node[4]; }
fn forest(): Forest {
    var result: Forest = default;
    result.roots[1] = *graph();
    result.roots[3] = *graph();
    return result;
}
var trees = comptime(forest());
var initial = comptime(trees.roots[1].left.value);
var offset: usize = 0;
trees.roots[1].left[offset++].value += 4;
print(trees.roots[1].right.value); // 35
print(initial);                    // 31
print(offset);                     // 1

var pick: usize = 0;
trees.roots[pick++ == 0 ? 3 : 1].left.value += 2;
print(trees.roots[3].right.value); // 33
print(trees.roots[1].right.value); // 35
print(pick);                       // 1
```

Within the captured value, an index can be a nonnegative integer literal
such as `1`, `(0x1)` or `0b1`, or an explicit stage such as `comptime(column())`.
Either can also be an arm of a conditional. The compiler checks both
choices. Here rows 1 and 3 both lead through `left` to relocated storage,
so row 2 can stay empty. The condition runs once at the write. Only the
selected node changes.

A staged index reads the original contents of an allocation. Continue
the example with a second forest.

```tower
var grove = comptime(forest());
trees.roots[comptime(grove.roots[1].left.value - 30)].left.value += 2;
var target = &grove.roots[comptime(trees.roots[1].left.value - 28)].right.value;
*target += 5;
print(trees.roots[1].right.value); // 37
print(grove.roots[3].left.value);  // 36
```

Both stages read 31, so the indices are 1 and 3. The second stage still
reads 31 even though the first tree's run-time value has reached 37.
The [empty slot](../scaffolding/tests/semantic_invalid/staged_array_index.tower)
in a staged array has no allocation to update.

Inside a function, a local initialized by `comptime` can name the row.
The initializer still reads 31. The write follows the pointer in row 1
and updates the same allocation seen through `right`.

```tower
fn update_row(): void {
    var row = comptime(trees.roots[1].right.value - 30);
    trees.roots[row].left.value += 2;
}
update_row();
print(trees.roots[1].right.value); // 39
```

The index must keep its original integer value. [Assigning to the local](../scaffolding/tests/semantic_invalid/staged_array_local_write.tower)
or [taking its address](../scaffolding/tests/semantic_invalid/staged_array_local_escape.tower)
prevents this use, even if the assignment comes later. Each arm of a
conditional can use a different local. A [deferred write](../scaffolding/tests/comptime_storage_stages.tower)
uses the declaration in scope where the index appears.

A module variable initialized by `comptime` can also name a row. The
index is read when the write runs. A call before the initializer sees
zero, so both row zero and the initialized row must lead to storage.
Continue the example with two pointers into the same forest.

```tower
struct Branches { slots: Node*[2]; }
var branches = comptime(init(Branches) { slots: { trees.roots[1].left, trees.roots[3].left } });
var saved_branch = comptime(branches.slots[1].value);
fn grow(): void { branches.slots[branch].value += 2; }
grow();                          // row 0
var branch: usize = comptime(1);
grow();                          // row 1
print(trees.roots[1].right.value); // 41
print(trees.roots[3].right.value); // 35
print(saved_branch);               // 31
```

The same rule applies to a [qualified name](../scaffolding/tests/syntax_staged_children.tower)
such as `cookbook.entry`. The checker includes [row zero](../scaffolding/tests/semantic_invalid/staged_array_initial_zero.tower)
even when all calls appear after initialization. To select only the
staged value, write `branches.slots[comptime(branch)]` or use a fixed
local. A conditional must cover [both arms](../scaffolding/tests/semantic_invalid/staged_array_module_choice.tower)
as well as any initial zero.

If the extra check reaches a null pointer, the diagnostic
explains why element zero needs storage. It points to the write or the
[address expression](../scaffolding/tests/semantic_invalid/staged_array_initial_address.tower).
Give element zero storage to keep the live choice. Use a staged index
only when every call should select the same element.

Every possible path must cross a relocated pointer before the write or
address operation. A [null field](../scaffolding/tests/semantic_invalid/staged_record_null.tower)
or [null element](../scaffolding/tests/semantic_invalid/staged_array_null.tower)
has no target. Even an [unused arm](../scaffolding/tests/semantic_invalid/staged_array_choice.tower)
must satisfy this check. Replacing an inline element still changes the
captured value. An ordinary [run-time call as the index](../scaffolding/tests/semantic_invalid/staged_array_dynamic.tower)
before the pointer still prevents capture, even if it always returns the same number.

Automatic constant inference never reads relocated storage, since run-time
code can change it first. The [staged reads fixture](../scaffolding/tests/comptime_storage_stages.tower)
covers chained stages, interior addresses, copied records, string literals
and function values.

Relocated storage shares the 4 MiB module storage limit, and one allocation
can hold at most 1,048,576 elements. Generated module statements initialize
it at startup. An object of 256 bytes or more starts from its bytes, spelled
in hexadecimal string literals of a fill table. When a stage allocated at
least 16 KiB, every object it relocates starts that way, and a patch table
names each stored address by the object and offset of its slot and of its
target. A smaller stage keeps one store per initialized scalar and per
address, which costs fewer interpreter steps at startup than decoding.
Function and type values always need one store each. A 1 MiB byte buffer
compiles and runs on either interpreter, and a parse-tree snapshot of 5,000
list items relocates in about 3 s. The
[byte run fixture](../scaffolding/tests/comptime_storage_runs.tower) covers a
buffer across chunk boundaries and a ring of records with callbacks.

The intended compile-time model accepts arbitrary Tower values: structs, buffers,
containers, trees and parse trees, shared compiler entities/graphs, functions and
function pointers, as well as types and scalar values. Any of these can be an
argument or result of ordinary staged code, including a type-producing function.
They remain usable at runtime too. The templates example currently uses type and
integer arguments because general value staging is still a bootstrap milestone.

The intended default also infers available compile-time values without requiring
a constant annotation. Results must come from ordinary execution through the
shared interpreter, including literal and arithmetic operations, rather than a
separate pre-LLVM folding pass. `comptime` requires evaluation at that stage;
inferred execution preserves work and effects that must occur at runtime. This
general inferred-execution facility is not yet implemented.

### Proposed separation of staging and specialization

The desired general specialization facility is adjacent to compile-time
evaluation. These are separate, composable contracts; this section is design
direction, not a claim that the APIs or general residualizer are implemented.

| Concept | Requested result |
| --- | --- |
| Evaluation | Execute ordinary code with available inputs and obtain its value/effects. |
| `comptime(expression)` | Require the expression's value at the current compilation stage, subject to its effect and dependency contract. Diagnose unavailable required inputs/capabilities. |
| Specialization | Given ordinary code and known bindings, produce residual code accepting the remaining inputs. Bindings may include whole aggregates or known fields; preserve dynamic fields, aliases, ownership and effects. |
| Compilation | Translate a program to an executable artifact for an explicit target/profile, whether or not the program was specialized first. |
| Pre-initialization / snapshot | Preserve an executed prefix's state and a valid remaining entry/continuation, with explicit state ownership and effect replay rules. |
| Optimization policy | Control profitable inlining, unrolling, vectorization, code/data growth and compilation effort without changing defined program behavior. |

Evaluating a grammar builder with `comptime` produces its grammar/table value;
it does not request a new parser implementation specialized to that value.
Known results may enable ordinary optimization in consumers, but neither
`comptime` nor specialization promises branch-free code or complete unrolling.
Specialization's semantic obligation is equivalence under its fixed bindings;
how aggressively to transform the residual code is a separate bounded policy.
Uniform values shared by workers or shader invocations are not automatically
compile-stage-known values.

Prefer a typed compiler/library specialization API before adding syntax.
A specialization request can itself be evaluated with `comptime`, or executed
later when runtime inputs become known and compilation capability is available.
Its result is an owned program/artifact, not an implicitly immortal function
pointer capturing arbitrary storage. Scheduling it asynchronously uses the
shared dependency/work system; scheduling is independent of what it computes.
Optional optimization fallback and required staging failures remain distinct.
Any eventual syntax for capture selection or a lexical continuation boundary
should express those operations explicitly, not overload `comptime` with them.

Files and explicitly enabled network capabilities, including opening a socket
and awaiting a response, can supply tracked compile-time inputs. Recorded inputs
support dependency invalidation, deterministic evaluation and offline replay.
Persisting values into generated code requires defined ownership, canonical
Foundation construction and target relocations; host addresses and live handles
cannot simply be copied into an executable. The
[staging contract](tower-language-plan.md#arbitrary-values-at-compile-time)
describes these goals and their validation. This general capability is not yet
implemented.

## Byte literals

`b'a'` is the byte value of one character: an integer literal spelled as
text. Either quote delimits a string in Tower, so the `b` prefix marks a byte.
The body uses the string escapes `\n`, `\r`, `\t`, `\\`, `\'` and `\"`,
plus `\0`. A byte literal takes the integer type its context expects, such
as the other operand of a comparison, and is `u8` otherwise. It folds to
a constant, so Foundation spells the number.

```tower
fn digit(c: u8): bool { return c >= b'0' && c <= b'9'; }
fn value(text: u8*): u32 {
    var total: u32 = 0;
    for (var i: usize = 0; digit(text[i]); i++) { total = total * 10 + convert(u32, text[i] - b'0'); }
    return total;
}
var newline = b'\n';      // 10, a u8
var letter: u32 = b'A';   // 65
var parsed = value("42"); // 42
```

The checker rejects a body that is not exactly one byte:
`A byte literal holds one byte, not 2; use a string for longer text` for
`b'ab'` or for a two-byte UTF-8 character, and `A byte literal holds one byte;
this one is empty` for `b''`. A context that is not an integer reports
`A byte literal needs an integer type, not f32`.

## C library functions

`import library.libc;` declares the C library functions Tower modules call
most: `puts`, `strlen`, `strcmp`, `strncmp`, `strstr`, `memcmp`, `atoi`,
`getenv`, `exit` and `abort`. Importing it keeps every module's view of
those symbols identical, where separate declarations that differ fail with
`Incompatible declarations of foreign symbol`. A module may keep an
identical declaration of its own. `printf` and `snprintf` are variadic in
C and a Tower declaration has a fixed parameter list, so each module still
declares the shape it calls. These functions run in native programs; the
interpreters bind none of them.

Use [`getenv_or(name, fallback)`](../scaffolding/library/libc.tower) when
both an absent variable and an empty string should select a default.
Pass a NUL-terminated name. The fallback may be null. A nonempty value
is returned unchanged, including whitespace and `"0"`. The result borrows
storage from the environment or the caller. Do not free or modify it.
Copy a value you need to keep across further environment calls.

```tower
import tower;
import library.libc;

var jobs = getenv_or("TOWER_BUILD_JOBS", "4");
puts(jobs);
```

Use `getenv(name)` directly for a presence check or when an empty
string has a distinct meaning.

## Counting bits

`import library.integer_bits;` provides `leading_zeros(value)`,
`trailing_zeros(value)` and `population_count(value)` for an integer of 8,
16, 32 or 64 bits, read as unsigned. Each returns a `u32`; zero has as many
leading and trailing zeros as its type has bits. Machine code and WebAssembly
have the target's instruction for each count, such as Wasm `i32.clz`, `i32.ctz`
and `i32.popcnt` or x86-64 `LZCNT`, `TZCNT` and `POPCNT` (or a short
sequence where the target has none). Bytecode has one instruction, too.
Compile-time evaluation, shaders and the other emitters run a loop with
the same result. The per-width functions carry `bit_count(...)`, a library
attribute that tells this.

```tower
import tower;
import library.integer_bits;

var word: u32 = 1000;
print(leading_zeros(word));     // 22
print(trailing_zeros(word));    // 3
print(population_count(word));  // 6
```

## Reading a seekable binary file

On a native POSIX host with 64-bit `off_t` and `ssize_t`, use
[`file_read_bytes(path, limit, out)`](../scaffolding/library/file_posix.tower)
for a stable file whose length is available by seeking to the end.
The path is NUL-terminated. The byte limit is inclusive and checked
before allocating. The result contains exactly the measured bytes,
including embedded zeros, without an added terminator.

```tower
import tower;
import library.bytes;
import library.bytes_types;
import library.file_posix;

fn has_elf_magic(path: u8*): bool {
    var data: ByteBuffer = default;
    defer bytes_dispose(&data);
    return file_read_bytes(path, 536870912, &data) && data.length >= 4
        && data.data[0] == 127 && bytes_compare(data.data + 1, 3, "ELF", 3) == 0;
}
```

The caller owns the buffer and can reuse its capacity across reads.
Opening, seeking, size or allocation failures leave it unchanged. The
reader completes short transfers in a loop. A read error or early EOF
returns `false` and clears the length while retaining the allocation.
An empty file succeeds even with a limit of zero. Use a streaming reader
for pipes or files that generate their contents on demand.

## Hexadecimal, binary and grouped literals

`0xff` and `0b1010` are integer literals in base 16 and base 2, and `_` may
separate digit groups in any of them, as in `1_000_000` or `0xff00_ff00`.
Like a decimal literal, each takes the integer type its context expects and
is `i32` otherwise, and Foundation spells the value in decimal.

An `e` or `E` after a hexadecimal prefix is a digit. For example, `0x1e2`
is the integer 482, while `1e2` is a decimal floating literal equal to
100. A capture keeps that distinction. With no other type context,
`syntax_info(syntax(Expression, 0x1e2)).size` is 4 and
`syntax_info(syntax(Expression, 1e2)).size` is 8.

```tower
var mask: u32 = 0xff00_ff00;
var flags: u8 = 0b1010_0101;
var quiet_nan: u32 = 0x7fc0_0000;   // bits(f32, quiet_nan) is a NaN
var scale: f64 = 1_000;             // a grouped decimal suits floats too
```

A value too large for its type reports `Integer literal out of range for u8`, and a
floating context reports `A hexadecimal or binary literal needs an integer
type, not f32`.

## Implicit conversions

A value whose type differs from the type its use expects converts through a
function marked `[implicit]` that takes exactly the value's type and returns
the expected one. The uses are initializers and assignments, arguments,
returned values, and the operands of an operator. A binary operator's
narrower operand converts to its peer's type, on either side, so `small <
large` and `large < small` both compare in the wider type. A conversion is
one step: there is no chain such as `f32` to `f64` to a user type.

The type prelude (`types.tower`) declares the primitive conversions, each of
which keeps every value on every target, where `usize` is 32 or 64 bits:

| From | To |
| --- | --- |
| `u8` | `u16`, `u32`, `u64`, `usize`, `i16`, `i32`, `i64`, `f32`, `f64` |
| `u16` | `u32`, `u64`, `usize`, `i32`, `i64`, `f32`, `f64` |
| `u32` | `u64`, `usize`, `i64`, `f64` |
| `usize` | `u64` |
| `i8` | `i16`, `i32`, `i64`, `f32`, `f64` |
| `i16` | `i32`, `i64`, `f32`, `f64` |
| `i32` | `i64`, `f64` |
| `f32` | `f64` |

An object pointer also converts to `void*`, as in C, so a function taking an
opaque pointer accepts `&value` directly. A `void*` becomes a typed pointer
only through `bits(T*, p)`.

Two families follow from that table and `convert` without a function each:

- An enum converts to its representation and to the **integer** destinations
  in that representation's row. A function taking the underlying integer
  cannot add or override an enum conversion. To define a conversion for the
  enum, declare a function taking the enum itself. Enum arithmetic and
  integer-to-enum conversion stay explicit.
- An integer converts to any other integer where a value is stored, passed,
  returned or assigned with `=`, with `convert`'s range check: a value out
  of range traps with `Numeric conversion out of range`. An operand of an
  operator never narrows; when an operation's operands are wider than the
  integer type expected of it, it computes in their type and its result
  narrows, so `var sum: u8 = a + b;` adds two `u32` values and checks the
  sum.

Floating values still spell `convert` to become integers, as do `u64` and
`usize` to become `f64`; the diagnostic is
`Expected i64, got f64; use an explicit conversion`.

```tower
fn total(count: u64): u64 { return count * 2; }
var byte: u8 = 250;
var index: usize = byte;        // u8 to usize
var doubled = total(byte);      // the argument widens to u64
var narrow: u32 = 7;
var limit: usize = 9;
var fits = narrow < limit;      // narrow widens to usize
var back = convert(u32, limit); // narrowing stays explicit
```

### The type that an operation computes in

Where a type is asked for, the operands become that type first, and then the
operation computes in it. A declaration with a type, an assignment, an
argument, a returned value and a field each ask for theirs.

```tower
import tower;
var a: u8 = 200;
var b: u8 = 100;
var sum: u32 = a + b;   // 300: both bytes become u32 before they are added
var own = a + b;        // 44: nothing asks for a type, so the sum wraps as a u8
```

The same goes for the parts of such an operation: what stands in brackets, the
operand of `-` and `~`, both arms of `? :`, the value behind a comma and the
left operand of a shift. Operands that don't convert to the type by
themselves, as two `i8` for a `u32`, compute in their own, and the result
narrows as described above.

It stops in these places, where the operands keep their own type:

- The second operand of a shift. The sum in `wide << (a + b) / 100` is 44. A
  count can have any integer type, and only its low bits matter.
- A comparison, and every other operation that isn't asked for a type. The
  left operand computes in its own type and asks the right one for that type.
  So with a `u32` of 1000, `wide + (a + b)` is 1300 and `(a + b) + wide` is
  1044, and `wide > a + b` compares with 300.
- An argument that tells a generic function its type, as in `id(a + b)`. In
  `id(u32, a + b)` the function asks for a `u32`.
- The value of `convert` and `bits`, an index, and the value that a `match` or
  a `switch` looks at.
- The right operand of an operator that a struct has.

[This program](../scaffolding/tests/asked_types.tower) has a line for each.

### Enums and conversions of your own

For example, a byte-backed enum can supply an array index. To get a floating
value, convert explicitly or supply a conversion for the enum.

```tower
import tower;
enum Coverage: u8 { Empty, Opaque = 255 }
var index: usize = Coverage.Opaque;
var alpha: f32 = convert(f32, Coverage.Opaque);
print(index == 255 && alpha == 255.0);
```

A module can mark a function that takes one value and returns one as
`[implicit]`. The conversion is visible through direct and transitive
imports without an alias.

```tower
import tower;
struct Meters { value: f64; }
[implicit] fn meters(value: f64): Meters { return { value: value }; }
var half: f64 = 0.5;
var span: Meters = half;
print(span.value == 0.5);
```

If two visible functions convert the same pair of types, Tower reports the
ambiguity at the value being converted. In the [two-module example](../scaffolding/compiler/semantic_module_cases/conversions/ambiguous.tower),
`Ambiguous implicit conversion from f64 to Meters` points to `half` and
lists the names and declaration sites of `meters` and `also_meters`.
Call the intended function directly or change `import units.extra;` to
`import units.extra as extra;`. The latter keeps `meters` implicit and
leaves `extra.also_meters(half)` available explicitly.

A conversion is an ordinary call of the marked function, so canonical
Foundation spells it as a call, such as `implicit_u8_u64(...)`, and a
program carries only the conversion functions it calls. The marker is a
value of the prelude's `ImplicitConversion` struct: in Tower, `implicit` is
a reserved word for `init(ImplicitConversion) { lossless: true }`, and the
Foundation-level prelude spells it as the metadata
`[init(ImplicitConversion, { lossless: true })]`. A struct of that name in
another module is a different type and marks nothing. The checker consumes
the marker, so canonical Foundation carries plain functions, every
conversion in it already a call.

An ordinary attribute by itself does not mark a function as a conversion.
In [this example](../scaffolding/tests/implicit_conversions.tower), Tower
can determine `Row` before it knows the signature of `last`. The call
`row(width)` needs only the conversion declared by `columns`.

```tower
import tower;

struct Width { count: u32; }
fn row(n: u32): type { return i32[n]; }
fn row_type(): type {
    var width: Width = {3};
    return row(width);
}
var Row: type = row_type();

struct Inspect {}
[init(Inspect){}]
fn last(values: Row*): i32 { return (*values)[2]; }
[implicit] fn columns(width: Width): u32 { return width.count; }

fn check_row(): i32 {
    var values: Row = {11, 22, 33};
    return last(&values);
}
print(check_row());
print(comptime(check_row()));
```

Both calls print `33`.

An implicit conversion can take or return a type built by another
type function. Here `payload` can call `box` before `unpack` has a
parameter type. Once `Packet` is known, returning `packet` from
`read` calls `unpack`. Both calls to `example` return `42`.

```tower
import tower;
fn box(T: type): type {
    struct Box { value: T; }
    return Box;
}
fn payload(T: type): type { return box(T); }
var Packet: type = payload(i32);
[implicit] fn unpack(p: Packet): i32 { return p.value; }
fn read(packet: Packet): i32 { return packet; }

fn example(): i32 {
    var packet: Packet = {42};
    return read(packet);
}
print(example());
print(comptime(example()));
```

The [array example](../scaffolding/tests/implicit_conversions.tower)
uses one conversion to determine a length and two more to construct and
read the resulting value. A constructor that [explicitly calls a function
that needs its own result](../scaffolding/tests/semantic_invalid/implicit_recursive_size.tower)
still has a dependency cycle.

## Ambiguous imports

When two open imports supply the same name, Tower points to the use and
lists the first two conflicting declarations. For example, if
[`left/tools.tower`](../scaffolding/compiler/semantic_module_cases/twins/left/tools.tower)
and [`right/tools.tower`](../scaffolding/compiler/semantic_module_cases/twins/right/tools.tower)
both define `helper`, the [unqualified call](../scaffolding/compiler/semantic_module_cases/twins/open_ambiguous.tower)
reports both paths and the position of each function name.

```text
Ambiguous imported name 'helper'; use an import alias
  helper in left/tools.tower at line 3, column 4
  helper in right/tools.tower at line 3, column 4
```

Give one import an alias to choose each function explicitly where needed.

```tower
import tower;
import left.tools;
import right.tools as right;

print(helper());       // 1
print(right.helper()); // 2
```

An indirect type conflict names the files that define the types. Two
imports of the same declaration still refer to a single binding.

## Unknown names

A name that resolves to nothing is reported with the closest visible
spelling, when one is close enough to be a likely typo. Visible means a
local in scope, a declaration of this module or of an unaliased import,
or for types one reached through the import preludes. The suggestion is at
most two edits away and differs in no more than a third of the name, where
swapping two adjacent characters is one edit, so short names get none. Ties
go to the alphabetically first spelling.
When no spelling is close but an import with an alias binds the exact
name, the suggestion is its qualified spelling, as `left.helper` after
`import left.tools as left;`.

```text
Unknown function 'compute_totl'; did you mean 'compute_total'?
Unknown local 'countr'; did you mean 'counter'?
Unknown type 'usise'; did you mean 'usize'?
Unknown field 'hieght' in 'Box'; did you mean 'height'?
Unknown checked_info property 'parmeter_count'; did you mean 'parameter_count'?
Unknown syntax property 'extnt'; did you mean 'extent'?
```

Property suggestions use the same names as editor completion. For example,
`checked_info(checked_output()).parmeter_count` points to `parmeter_count`.
For `syntax_info(syntax(Expression, pixels)).extnt`, a fixed array named
`pixels` makes `extent` available. A scalar gives no such suggestion.

A missing record field or method points to its name. For example,
`offsetof(Box, hieght)` points to `hieght`, as does `sizeof box.hieght`.
A replacement that forwards the field name preserves its location in the
caller. If the replacement supplies the missing name itself, the error
points to the use of the replacement.

An imported module can make a grammar available without bringing its
helpers into the caller's scope. For example, a wrapper may already load
the vector constructor grammar. Import the constructors directly to use
their helpers here.

```tower
import library.float_constructors;
var uv = f32_2(1, 2);
var z: f32 = 3;
var position = f32_3(uv, z);
print(position.z); // 3.0
```

When no visible spelling or alias fits, Tower looks for a loaded module
that declares the missing name. If an import list omits the name, the
diagnostic suggests adding it to that list. Otherwise Tower can reuse an
import from a file in the same directory, including a quoted filename, or
derive a relative import. Several possible providers require an explicit
choice. A configured module needs its property and alias. A standard
library container named without any import says which file declares it.

```text
Unknown type constructor 'vector'; 'vector' is declared in a module this one does not import; add `import ..library.vector;`
Unknown type constructor 'vector'; 'vector' is declared in library/vector.tower; import that module
```

## Enums

```tower
import tower;
enum State: u32 { Idle, Busy = 4, Done }
var StateAlias: type = State;
var StatePointer: type = pointer_type(State);
fn done(T: type): T { return T.Done; }
var state: State = StateAlias.Done;
var current: StatePointer = &state;
print(*current == State.Done);
print(done(StateAlias) == State.Done);
```

An enum is a nominal type with an explicit built-in integer representation.
Members start at zero or follow the previous discriminant. Explicit signed
discriminants are supported; duplicate names/values and overflow are errors.
Use `State.Idle` in values and match patterns. Equality requires the same enum
type. An enum converts implicitly to its representation and to wider integers,
including as an index (see [implicit conversions](#implicit-conversions));
arithmetic and integer-to-enum conversion stay explicit. Members are values,
not addressable variables.

An array or pointer index can use an enum when it converts implicitly to
`usize` at that use. Here the editor offers `Green` after `table[Slot.`
and `selected` after `table[sel`. Both lines print 42.

```tower
import tower;
enum Slot: u8 { Empty, Green }
var table: i32[2] = {7, 42};
var selected = Slot.Green;
print(table[Slot.Green]);
print(table[selected]);
```

Changing the representation to `i32` or `u64` removes those direct
suggestions, even on a 64-bit target. You can still write
`table[convert(usize, Slot.Green)]` or provide one visible
[`[implicit]` conversion](#implicit-conversions) from `Slot` to `usize`.
An open import makes that conversion available. An alias or a selected
name lets you call it explicitly. If two conversions compete, the
editor omits the candidate and the checker identifies both functions.

A type alias such as `StateAlias` selects the same members as `State`.
In `done(StateAlias)`, the type argument determines which enum supplies
`T.Done`, even if a module also declares a type named `T`.
`StatePointer` names `State*`, so `StatePointer.Done` is an error. Dereference
a stored pointer to compare its value with `State.Done` as above. A local
value or an explicit module alias keeps its own fields or declarations
when an open import supplies an enum type of the same name.

Foundation preserves the enum's identity, representation and members with explicit
discriminants. Tower adds omitted discriminants above that spelling. Explicit
conversion can produce an unnamed discriminant, so a final match fallback is
still required. Forward discriminant expressions, flags and closed-enum
exhaustiveness are not implemented. Editor completion offers enum types and members.

In the body of `done`, hovering over `T` in `T.Done` points to the type
parameter. Hovering over `Done` shows the member access without assigning
it a particular declaration or layout. After `T.`, the editor suggests
member names shared by the enum arguments of the specializations that
need the body in that query. A signature requested only by `decltype`
does not need the body. With only `done(StateAlias)`, the editor offers
`Idle`, `Busy` and `Done`. With no specialization, it offers no enum members.
The query may see only some calls in the project. When the cursor has an
expected integer type, Tower's enum conversions apply to suggestions too.

A `comptime if` can select a different block for each type argument.
Here the editor offers `Green` after the first `T.` and `Blue` after the
second, regardless of call order. The program prints 7 and 19.

```tower
import tower;
enum Small: u8 { Green = 7 }
enum Large: u32 { Blue = 19 }

fn code(T: type): u32 {
    comptime if sizeof(T) == 1 {
        return convert(u32, T.Green);
    } else {
        return convert(u32, T.Blue);
    }
}

print(code(Small));
print(code(Large));
```

Completion keeps a caller in the comparison until the checker knows it
takes a different branch. An ordinary `if` requires both blocks to
type-check for each specialization.

## Conditionals

`if` tests a `bool` condition and runs its block; an optional `else` block runs
otherwise. `else if` continues with another condition, any number of times.

```tower
fn grade(score: i32): u8* {
    if score >= 90 {
        return "A";
    } else if score >= 80 {
        return "B";
    } else {
        return "F";
    }
}
```

An `else if` branch is a block whose only statement is the next conditional,
so it has the same scoping, flow and lowering as `else { if ... }`; Foundation
output writes that nested form. Every branch still requires braces. Each
condition is evaluated only when the earlier ones were false, and a function
whose every branch returns, including a final `else`, needs no later `return`.

## Match and loops

The [prelude](../scaffolding/tower.tower) defines both statements.
The `while` replacement puts the condition at the head of a `loop` and
breaks when it is false. The `match` rule uses `run` to bind the subject
to a fresh name, check patterns against its type and build nested
conditionals. Spliced arm bodies keep their original lexical bindings.

```tower
import tower;

fn classify(value: i32): i32 {
    match value {
        -1 => { return 10; }
        0 | 1 => { return 20; }
        _ => { return 30; }
    }
}

var value = 0;
while value < 4 {
    print(classify(value));
    value = value + 1;
}
```

`match` evaluates an integer, bool or enum subject exactly once. Patterns
are integer or boolean literals or enum members. Use `|` to group alternatives.
Patterns must fit the subject type. Both forms require a final unconditional
`_` arm, even for bool or an enum with every named member listed. Converting
an integer to an enum can produce an unnamed value. Patterns cannot call
functions, introduce bindings or specify ranges. A match statement rejects
duplicate patterns and does not accept guards.

If you close a match without the wildcard arm, the diagnostic points to
the closing brace. Add `_ => {}` before it for a statement with no
fallback action. For an expression, supply a result such as `_ => 1`
with the same type as the other results.

In a statement each body requires braces and introduces a lexical scope.
Commas after braced arms are optional. A match is not a loop:
`break` and `continue` inside an arm apply to an enclosing loop. `while` tests its
bool condition before each iteration; `continue` retests it. Numeric conditions
are not implicitly converted to bool. Conditions/subjects use current Foundation
values with Tower's expression precedence and short-circuit operators.

Import `library.match_value` to use `match` as an expression. Put `=>` between
the subject and the opening brace. Separate the result expressions with
commas. The final comma is optional.

An expression arm can add `if` and a bool expression after the pattern list.
The guard applies to the whole list. Tower tries arms in order and evaluates
the guard once if any alternative matches. A false guard continues to the
next arm. A guarded wildcard such as `_ if urgent` tests its guard whenever
execution reaches it. It still needs a later unconditional fallback.

```tower
import tower;
import library.match_value;

enum State: u8 { Cold, Warm, Hot }
fn cost(state: State, urgent: bool): u8 {
    return match state => {
        State.Cold | State.Warm if urgent => 5,
        State.Cold => 2,
        State.Hot => 9,
        _ if urgent => 7,
        _ => 1,
    };
}
print(cost(State.Cold, true));        // 5
print(cost(State.Cold, false));       // 2
print(comptime(cost(State.Warm, false))); // 1
print(cost(convert(State, 7), true)); // 7
print(cost(State.Hot, true));         // 9
```

The second arm can try `State.Cold` again because the first arm has a guard.
Repeating a value in one list or after an unguarded occurrence is an error.
The checker validates every guard and result, including arms excluded by a
constant subject. Only the selected result runs. All arms must produce one common
scalar type, which can be a pointer. The surrounding expression supplies
the expected type when available. Otherwise the first nonliteral result
provides context for the literals. If all results are literals, the first
sets the type. A constant subject can select a constant array length.
A match accepts up to 128 explicit arms and up to 128 patterns per arm.
Run-time branches also count toward Foundation's block nesting limit of 128.
See [the depth sampler](../scaffolding/examples/shader_compute/temporal_neighborhood/reference.tower)
for a floating-point example.

Counted traversal uses scoped `for`:

```tower
for (var i: usize = 0; i < items.length; i++) {
    if items.data[i] == null { continue; }
    print(i);
}
```

The initializer runs once. The bool condition is evaluated before every body
execution, and the update runs after normal completion or `continue`. `break`
and `return` skip the update. Nested loops handle their own breaks/continues.
The initializer can declare one local or be an expression; condition and update
can be comma expressions. Each clause can be omitted: `for (;;) { ... }` repeats
until an explicit exit. Braces are required.

A declared header local is visible in the condition, update and body, and ends
at the loop's closing brace. Body locals may shadow it without changing header
bindings. A bound such as `items.length` is re-read on each test; `for` does not
snapshot a container or introduce an iterator, allocation, implicit copy or move.
Ordinary pointer validity and container invalidation rules still apply.

A counted range writes the same loop without repeating the counter:

```tower
var items: i32[5] = {1, 2, 3, 4, 5};
var count: usize = 5;
var total: i32 = 0;
for (var i = 0 .. count) {
    total += items[i];
}
for (var row: u8 = 0 .. 3) {
    for (var column = row .. 3) { total += 1; }
}
```

`for (var i = start .. end) body` is grammar sugar for
`for (var i: decltype(start + end) = start; i < end; i += 1) body`, and
`for (var i: T = start .. end) body` for the same loop with the declared type.
The interval is half-open: it runs for `start`, stops before `end`, and does not
execute when `end <= start`. `start` runs once and `end` is re-read before every
test, exactly as in the expanded loop. Both bounds are integers of one type; a
literal takes the other bound's type, so `0 .. count` counts in `usize` above,
while `first .. count()` with a `u32` start and a `usize` end reports
`Expected u32, got usize; use an explicit conversion` at the end bound.
Floating bounds also work and step by one: `0.5 .. 3.0` visits 0.5, 1.5 and
2.5. The `decltype` query evaluates nothing. `break`, `continue`, `defer` and nested
loops behave as in `for`. `..` is the same token as the `..default` initializer
entry; the formatter prints the header as `for(var i = 0 .. count)`.

A range can also be a value. `import library.range;` provides `range(T)`,
holding `first` and `end`, the constructor `range_of(first, end)` and the
iteration protocol, so a range can be stored, passed and returned, and
`foreach (var i in &r)` visits its values once each in order. It works for
any type with `<` and `+= 1`, and `r.length()` is `end - first`, or zero.

```tower
import library.range;
fn total(values: range(i32)): i32 {
    var sum = 0;
    foreach (var v in &values) { sum += v; }
    return sum;
}
print(total(range_of(2, 6)));   // 14
```

`library.range` provides `clamp(value, low, high)` with **inclusive**
bounds. Pass three values of the same ordered type. A value strictly
below `low` returns `low`. Otherwise a value strictly above `high` returns
`high`. This order matters when the bounds are reversed.

```tower
import tower;
import {clamp, clamp_symmetric} from library.range;
print(clamp(12, 0, 10));   // 10
print(clamp(3, 8, -5));    // 8
print(clamp(8, 8, -5));    // -5
print(clamp_symmetric(-300, 256));   // -256
```

If both comparisons are false, the result keeps the input bits. This
preserves the sign of zero on a tie and the payload of a floating NaN.
A NaN bound only disables its own comparison.

For signed values and a nonnegative limit, `clamp_symmetric(value, limit)`
keeps the value between `-limit` and `limit`. It checks the upper limit
first and never takes the absolute value of the input, so the smallest
signed integer is safe to pass.

Import `library.intervals` to ask whether a value lies between two
bounds. Like the counted loop, `..` excludes the upper endpoint.
Use `..=` to include it.

```tower
import tower;
import library.intervals as ranges;

var index: u8 = 9;
print(index in 0 .. 9);     // false
print(index++ in 0 ..= 9);  // true
print(index);               // 10
```

Membership has the precedence of `<`. The item, lower bound and upper
bound are evaluated once each, in that order. Both bounds run even if the
item is below the lower bound. An enclosing `false &&` still skips the
entire expression. The comparisons on the saved values are
`item >= low && item < high` or `item >= low && item <= high`. Reversed
bounds are empty. Equal bounds include just that value with `..=`.

The operands use ordinary generic inference for one ordered type. Literals
take their context from typed operands. Convert differing typed operands
explicitly. A record can supply its ordinary `T_compare` function. A
floating NaN in any position makes membership false.

The import adds boolean tests only. To store or iterate a range, use
`range_of` above. A capture of the membership `TowerExpression` exposes
its original `.item`, `.low` and `.high` children.

`countof(value)` is the element count of a fixed-size array, as a `usize`
constant:

```tower
var images: u8*[4];
var grid: i32[2][3];
for (var i = 0 .. countof(images)) {
    images[i] = null;
}
print(countof(grid));     // 3 elements of i32[2]
print(countof(grid[0]));  // 2
```

Like `decltype`, the operand is checked but never evaluated, so
`countof(*next())` does not call `next`. The count comes from the operand's
array type, so it follows a declaration whose length changes and does not
repeat the element type the way `sizeof(decltype(images)) / sizeof(u8*)` did.
A pointer does not record how many elements it points to:
`countof(pointer)` reports `Array extent requires a fixed-size array, got u8*; pass
the element count with the pointer`. Canonical Foundation holds the resulting
integer constant; no operation or runtime call is added.

`sizeof(T)` gives the target storage size of a type in bytes, as a `usize`.
`sizeof(expression)` gives the same result for the expression's static type.
A unary expression can omit the parentheses. In `sizeof *p * 2`, the first
`*` dereferences `p` and the second multiplies the resulting size by two.
Postfix indexing and field access bind inside the size query.
The expression is checked and remains unevaluated, including calls, increments
and dereferences. A fixed array includes all its elements, a record includes
padding, and a pointer occupies one target pointer slot. An ordinary local
variable shadows a same-named record inside `sizeof`. Type aliases and staged
type constructors continue to select the type they denote.
`bytesof(value)` remains available as shorthand for `sizeof(decltype(value))`.

An imported Tower grammar can read the same layout properties. For example,
`type_layout(u16[3]).size` gives 6 and `type_layout(u16[3]).extent` gives
3. The other projections are `alignment` in target bytes and `is_array`,
a boolean. `operand_layout(e)` also accepts an ordinary expression. It
uses the type denoted by a type operand and the static type of a value
operand. Both forms check the operand in its lexical scope.

In `sizeof` and `operand_layout`, `context_of().expected_type` denotes
the type expected at the query site. `context_of().return_type` denotes
the enclosing function's result type. `storage_type` selects an enum's
underlying type. In the example below, `storage_type(Tag)` denotes
`u8` and `decltype(storage_type(Tag))` denotes `type`.

```tower
import tower;

var width: usize = sizeof(context_of().expected_type);
print(width);                           // 4 on wasm32, 8 on x86-64

fn result_bytes(): u16 {
    return convert(u16, sizeof(context_of().return_type));
}
print(result_bytes());                  // 2

enum Tag: u8 { Empty, Full }
print(sizeof(storage_type(Tag)));       // 1
print(sizeof(decltype(storage_type(Tag))) == sizeof(type));  // true
```

Omitting `: usize` here leaves the query without an expected type.
A return type is available only inside a function body.

```tower
var pixels: u32[3];
var i: usize = 0;
print(countof(pixels));       // 3 elements
print(sizeof(pixels));        // 12 bytes
print(sizeof pixels[i++]);    // 4 bytes, i stays zero
print(sizeof(&pixels[0]));    // 4 on wasm32, 8 on x86-64
```

`offsetof(Record, field)` gives the byte offset of a named field as a `usize`.
The ordinary record layout query accounts for the target's alignment and padding.
The record or its type alias can be declared later in the module. Array bounds can use
the record's size, alignment or field offsets, including at module scope.

```tower
struct Header {
    tag: u8;
    payload: u8*;
    count: u32;
}

print(offsetof(Header, tag));     // 0 on both targets
print(offsetof(Header, payload)); // 4 on wasm32, 8 on x86-64
var prefix: u8[offsetof(Header, count)];
var packet: u8[sizeof(Header) + 1]; // room for the whole record and a trailing byte
```

A compile-time function or binding can supply the bound. When evaluating a
size or alignment query, the compiler waits for the selected target's layout.
For example, this buffer has nine elements on both wasm32 and x86-64.

```tower
struct Pair { first: u32; second: u32; }
fn storage_size(T: type): usize { return sizeof(T); }
var pair_bytes: usize = storage_size(Pair);
var with_tag: u8[pair_bytes + 1];
```

A conditional array bound checks both branches and reads only the selected
layout. This record occupies four bytes. Changing the condition to `true`
requires the size of the record while computing its own field and reports a
dependency cycle.

```tower
struct Packet { data: u8[false ? sizeof(Packet) : 4]; }
```

An imported generic function can check a count before using it to
construct a record. The pointer below accepts the original buffer type.
Changing the last count from 2 to 5 reports the guard at the call.

```tower
fn buffer(T: type, n: usize): type {
    struct Result { data: T[n]; }
    return Result;
}
fn checked(T: type, n: usize): type {
    if n > 4 { trap("Buffer count exceeds four", 0); }
    return buffer(T, n);
}
var value: buffer(i32, 2);
var alias: checked(i32, 2)* = &value;
```

Tower binds the explicit type and numeric arguments for the call when
the final return passes the numeric inputs to a record constructor,
directly or through local initializers. Checks and early returns still
execute. Writing to a parameter or taking its address prevents using
that parameter as a known count. A number used only for a branch can
remain an ordinary function input.

Inside a record returned by a type constructor, `sizeof` and `alignof`
recognize that instance's own name in its fields. For example,
`Row` in `sizeof(Row)` below refers to the record created for each call.

```tower
fn conditional_row(T: type, recursive: u32): type {
    struct Row { bytes: u8[recursive != 0 ? sizeof(Row) : sizeof(T)]; }
    return Row;
}
var row: conditional_row(u32, 0); // four bytes
```

A record layout can span up to 2,147,483,647 bytes, including padding.
`sizeof`, `alignof` and `offsetof` work throughout that range. For example,
an imported module can use this declaration to read the last field of a buffer
supplied by a C library.

```tower
struct Table { words: u32[1048576]; generation: u32; }
fn generation(table: Table*): u32 { return table.generation; }
print(sizeof(Table));                  // 4194308
print(offsetof(Table, generation));    // 4194304
```

Use a pointer to access fields in external storage or in a block obtained
with `alloc(Table, count)`. Arrays, function frames and individual record
values each retain their 4 MiB storage limit. The compiler diagnoses a
larger record used by value in a binding, parameter, result, assignment,
initializer or staged allocation that must be copied into the target.

An array storage diagnostic points to the dimension that exceeds the limit.
For example, `u32[1048576][2]` fits through the first dimension and reports
the error at `2`. In a specialized record field the diagnostic points to the
extent in the definition and includes the call that instantiated it.

`maxof(T)` and `minof(T)` give the largest and smallest values of an integer
type on the selected target, typed as `T`. A signed minimum is the type's two's
complement pattern, so `minof(i64) - 1 == maxof(i64)` under wrapping
arithmetic. They are ordinary generic functions in the Tower module, over the
layout query `type_layout(T).max` and `.min`, so they add no grammar. A module
variable initialized by a call holds the constant, and a call can size an
array; elsewhere a call returns the constant, which optimizing backends
inline.

```tower
var limit = maxof(usize);         // 18446744073709551615 on x86-64
var lowest = minof(i32);          // -2147483648
var lanes: u8[convert(usize, maxof(u8)) + 1];  // 256 lanes
```

An enum defines its values through its members. Use
`type_layout(storage_type(Mode)).max` for the upper bound of its
underlying integer type. A pointer such as `Mode*` has no integer range.
For `type_layout(inspect_operand(u8[2]).resolved_type).max`, the checker
points to `u8[2]` and explains that it is not an integer type.

For lowering uses the same shared Foundation entities as `while`. The usual case
appends the update after the body. If the body can continue this loop, a generated
first-entry flag lets the update run at the next loop head, before the next test.
This avoids copying effectful updates or changing nested continues. No interpreter
opcode, backend ABI, Foundation grammar or Bedrock change is needed. The same
128-level Foundation nesting limit applies.

These constructs lower to existing Foundation operations. Canonical Foundation
contains generated locals, blocks, comparisons, ifs and loops; no backend opcode
or separate interpreter is required. Generated locals avoid all source spellings,
including quoted names. Lowering validates the existing 128-level Foundation
block limit, so a very large or deeply nested match can hit that limit sooner
than its surface braces suggest. The additional arm-count ceiling is 128.

`match` and `while` are keywords in the imported Tower grammar. Existing bindings
with those names may be written as quoted identifiers, such as `` `match` ``.
Foundation alone does not import these keywords or control-flow rules.

## Scoped cleanup

```tower
fn first(): i32 {
    var data = alloc(i32, 1);
    defer free(data);
    *data = 42;
    return *data;
}
```

`defer expression;` and `defer { statements }` register explicit cleanup for the
current lexical scope. Reached registrations run in reverse order on ordinary
fallthrough, `return`, `break` and `continue`. A return value is evaluated once
before cleanup. Loop-body cleanup runs before a `for` update; breaking an inner
loop leaves outer-scope registrations pending. Module-scope cleanup runs after
all top-level program statements finish, in reverse registration order across
the entry module and its dependencies. A shared imported module registers once.

Names resolve at the registration, including locals, parameters and globals.
Values and call arguments are read when cleanup executes. Assigning a new pointer
therefore changes what `defer free(pointer);` will free; use a separate binding
when the original pointer must be retained. A registration skipped by an earlier
exit never runs. Defers in a nested block finish when that block exits.

Cleanup blocks can declare locals, use their own loops and register nested
cleanup. They cannot return or jump out of their cleanup scope. The initial
implementation rejects functions combining defer with explicit `label`/`jump`
control flow. Traps and process termination stop execution without unwinding;
a trap during cleanup stops the remaining cleanup too.

The implementation is Tower code on the shared entities. Checked cleanup is
expanded into ordinary Foundation blocks at structured exits, with fresh locals
and preserved bindings. Captured declarations receive deterministic unique
Foundation names so serialization preserves bindings across shadowing scopes.
Source formatting and editor completion retain their source names. No destructor
inference, ownership transfer rule, new Foundation opcode or backend ABI is added.
Existing component, frame-size and nesting budgets still apply.

## Comparing with string literals

`==` and `!=` between a `u8*` and a string literal compare the bytes up to
the terminating zero, with the literal on either side. A null pointer equals
no string. Two pointers that are not both literals still compare as
addresses.

```tower
fn kind(name: u8*): i32 {
    if name == "convert" { return 1; }
    if "bits" == name { return 2; }
    return 0;
}
```

The comparison calls `text_equal(left, right)` from `tower.tower`, an
ordinary Tower function found by the usual name lookup, so a module that
imports only `foundation` keeps address comparison. Functions of the Tower
language module are emitted only when a program calls them.

## `try` and `?? return`

```tower
var found = find(key) ?? return null;   // found is non-null below
try write(&out, bytes);                 // returns the error unless it is zero
```

- `VALUE ?? return RESULT` returns `RESULT` from the function when `VALUE` is
  null and otherwise produces `VALUE`, so a declaration such as
  `var found = find(key) ?? return null;` sees a non-null pointer. The returned
  value extends over every operator that binds more tightly than `? :`, so
  `p ?? return a + b` returns the sum. Write `p ?? return (ok ? a : b)` with
  parentheses, because `p ?? return ok ? a : b` means `(p ?? return ok) ? a : b`.
  Only `return` is allowed after `??`; a loop exit is written with an ordinary `if`.
- `try VALUE;` evaluates the value once with the function's return type and
  returns it unless it is the type's zero value, which error enums such as
  `WorkBudgetError` name `None`.
- In a function that returns a struct, `try VALUE;` returns the value when its
  `failed()` method says so. Any result type can take part, and `JsValue` does:

```tower
struct Parsed { error: u8*; value: i32; }
fn Parsed_failed(self: Parsed): bool { return self.error != null; }

fn sum(a: u8*, b: u8*): Parsed {
    var left = parse(a);
    try left;                     // if left.failed() { return left; }
    var right = parse(b);
    try right;
    return {error: null, value: left.value + right.value};
}
```

The value must have the function's own result type; `try` does not convert one
result type into another. A function that returns nothing cannot use it.

Pending cleanup runs before each exit. The `try` rule in
[`tower.tower`](../scaffolding/tower.tower) uses `run_result_type()` to
check the enclosing function's result. The generated local uses
`context_of().return_type`, so the operand gets the expected type even
when it is a literal. For enums the rule compares the underlying integer
to zero. The early exit is an ordinary `return`. See the
[scalar, enum, pointer and cleanup examples](../scaffolding/tests/control_rewrites/try_original.tower).

`try` is a reserved word. Write other conditional exits as
`if CONDITION { return VALUE; }`.

## Copying fixed arrays

Assigning a whole fixed array copies its elements, as arrays do in Go, Rust
and Swift. The copy happens in an initializer, typed or untyped, and in an
assignment to a variable, field or element of the same array type:

```tower
var source: i32[4] = {1, 2, 3, 4};
var copy = source;           // copy[0] = 9 leaves source[0] at 1
var rows: i32[4][2] = default;
rows[1] = source;            // i32[4][2] holds two rows of i32[4]
```

Another array type is an ordinary mismatch: "Expected i32[4], got i32[2]".
Anywhere else, such as `a == b` or `print(a)`, an array stays a place to index
or take the address of. Arrays still pass to and return from functions by
pointer, or inside a struct.

## Collection basics

```tower
import tower;
import library.queue;

var work: queue(i32);
queue_init(i32, &work);
var stored = queue_push(i32, &work, 42);
if stored {
    var value: i32;
    while queue_pop(i32, &work, &value) { print(value); }
}
queue_dispose(i32, &work);
```

`library/vector`, `library/stack` and `library/queue` use ordinary Tower type
constructors with explicit type arguments. Stack is a vector policy sharing its
storage type. Queue is a growing ring buffer preserving FIFO order when wrapping
or growing. Push/pop support scalar and pointer elements; aggregate ownership,
destructors, general iterators and templated foreach are later milestones.

Initialize before use and dispose afterward. Push/reserve return bool; failure
preserves the existing collection. Pop returns false for an empty collection or
null output and preserves both collection and output. A successful pop requires
valid output storage outside the remaining live elements. Output pointers and
collection structs are raw Foundation pointers/storage, not checked handles.

`vector_move`, `stack_move` and `queue_move` explicitly replace the destination's
storage, transfer the source storage, and reset the source to empty. Self-move is
a no-op. Distinct operands must already be initialized independent owners.
Element pointers are borrowed values: disposing a collection does not free
pointees. Growth invalidates borrowed element addresses. No implicit copy, move,
element destruction, garbage collection or exceptions are introduced.

Recoverable errors will use ordinary `result(T, E)` values after tagged payload,
aggregate-return and ownership contracts exist. The current scalar `try`
returns on a nonzero value. Check boolean collection operations that
return `true` on success with an explicit conditional.

The playground has **Match** and **Collections** examples. Imported library files
appear in the builtin tree and can be opened or edited there.

[Library modules](library-modules.md) lists the modules for file formats, JSON, math,
containers and parallel loops.

## Compile-time limits

One `comptime(...)` evaluation may run 1,000,000 interpreter steps
(`EvaluationFuel` in compiler/semantic_evaluation.tower). Past that it fails
with "Compile-time evaluation fuel exhausted". The limit is a policy value;
changing it is the owner's decision.

`syntax_snapshot` spends about 85 steps per record, so one evaluation copies
about 11,800 records: a flat bracketed list of roughly 5,950 items, where
each item is a value record and its token. Measured on 2026-12-13 with the
pin of that day:

| Builder | Largest flat list |
| --- | --- |
| struct literal per record | 5,750-5,781 items |
| direct field stores (current) | 5,937-5,968 items |
| without the five `syntax_info` reads (experiment only) | 6,640-6,776 items |

The cost is linear: lists nested ten deep per group reach a similar record
count. Most steps go to the call, loop, `alloc` and stores of each record,
not to the syntax queries, so a large snapshot needs either a
compiler-provided copy or a higher limit. Split very large captures into
several `comptime` evaluations meanwhile.

Static data has its own limits outside the language layer: workers reported
4 MiB storage limits for large initialized data, which is backend work.

Checking one program has cumulative limits as well. There are two sets of them:

| Limit | Editors and pages | `tower` |
| --- | --- | --- |
| Template instances | 512 (`GenericInstanceLimit`) | 8,192 (`GenericLargeInstanceLimit`) |
| Nodes copied into them | 65,536 (`GenericNodeLimit`) | 1,048,576 (`GenericLargeNodeLimit`) |
| Foundation nodes, by their size | 224 MiB (`SemanticComponentBudgetBytes`) | 1 GiB (`SemanticLargeComponentBudgetBytes`) |

The small set ends a runaway expansion soon, which matters while someone types. A
host asks for the large set with `frontend_modules_allow_large`. They are upper
bounds: a small program takes no more memory with the large set. The page that builds
the compiler asks for it as well, for the compiler's own units and for nothing else.

An application of about 32,000 lines, with containers for many element types and
readers and writers for its data formats, needs more than 512 instances. An editor
refuses such a program with "Program limit of 512 template instances reached",
although `tower` compiles it.

## Compiler work graph

`library.work_graph` is the shared Tower dependency index for compiler execution.
It deduplicates queries over borrowed shared entities, records dependencies and
consumers, and yields ready tickets for an executor. Work states are nominal enums.
Only demanded queries run; failed inputs block their consumers. Tickets include
the explicit revision and target/semantics profile. Cancellation rejects outstanding
results. Iterative cycle diagnostics return the actual closed dependency path.

The coordinator owns this mutable index. Workers must own their scratch/results
and publish through the coordinator; this API does not make the entity store
thread safe. Type layout uses the Tower pool with private result components and
publication after joins. Native and shared-memory Wasm hosts supply threads;
portable Wasm uses the same scheduling contract with one execution slot.
Layout dependencies are discovered once, pointer fields do not demand pointee
layout, and layout kernels consume completed dependency layouts. The former
128-level layout recursion and 256-type/field caps are removed. Compilation
node/storage budgets still apply. Semantic compilation now accepts an explicit
component-payload byte budget through `semantic_compile_budget`; the default is
192 MiB. This accounts newly attached payloads during semantic checking, not
total process memory. Existing/generated nodes, syntax expansion, runtime storage
and other resource budgets remain separate.

`work_access` declares a task's complete component access set before sealing it:
domain identity, component identity, half-open row/byte range, and nominal
`WorkAccessMode.Read`, `Write` or `Structure`. Overlapping readers and disjoint
writes can run together. A structural claim excludes all other accesses within
that domain. Conflicting work stays queued until its lease is released. Claims
do not infer semantic order: add dependency edges where write order matters.
They also do not pin entities or intercept undeclared raw-pointer writes. The
executor must preserve input lifetimes and own scratch, and the coordinator must
remain the sole writer of scheduler state.

`library.compiler_work` uses the same graph for compiler unit builds. Its Tower
API bounds active work, accepts revision/profile tickets, joins prerequisites,
selects failures in recipe order and cancels outstanding results. Browser
compiler rebuilds use isolated compiler instances on up to two real workers.
The host adapter can select 1/2/4/8 workers; Node worker threads exercise the same
transport and Tower code. Objects publish in recipe order only after all units
succeed; linking and candidate activation checks remain serial and atomic at
the project boundary. Cancelling a browser build also terminates its children.
After failure the coordinator stops admitting later units. Once all earlier
ordinals settle, its first diagnostic is final and the host terminates irrelevant
later workers before closing the coordinator.

This is parallel compilation of the compiler's import units. Layout/type/body
phases inside each unit still run serially. Native CLI worker pools, concurrent
phases over frozen shared entities, incremental invalidation, packed component
columns and measured SIMD improvements remain required work. A sparse payload
store with dense pointer indexes is not automatically vectorized storage.

## Pinned world views

`library/entities` supports separate entity stores. `entity_view_open(anchor)`
pins the anchor's store until `entity_view_close(view)`. During that interval,
creation, new component registration/addition, removal and containment changes
fail without changing the graph. Existing component lookup/registration remains
available. Releasing the final reference defers reclamation until the last nested
view closes; query indexes, component payloads and their owners stay allocated.

`entity_view_query(view, type, first, count, &query)` borrows a dense range of
component pointers with stable payload addresses. Empty ranges succeed; invalid
or cross-store ranges leave the output unchanged. The view and all query ranges
are borrowed by workers. The coordinator must join/drain them before closing the
view, and owns all retain/release/open/close operations. Payload reads and writes
still require the scheduler's access contracts; raw pointers do not enforce them.
This provides lifetime/structure pinning, not atomic refcounts or automatic SIMD.

For a stage that reads one or more dense ranges, declare a local
`var pin: EntityPin = default;`. Call `entity_pin(anchor, &pin)` on the
coordinator and check its result before querying. The pin uses one pointer
in caller storage. It shares the store's reader count with owning views.
It allocates no query object. For example, a stage can borrow a range until
its last worker joins.

```tower
var pin: EntityPin = default;
if !entity_pin(kind, &pin) { return false; }
defer entity_unpin(&pin);
var rows: EntityQuery;
if !entity_pin_query(&pin, kind, first, count, &rows) { return false; }
// Consume rows here and join any workers before leaving the scope.
```

Keep a live pin in one place. Reopening it fails. The same pin can query
another kind in its store. A closed pin, a foreign kind or an invalid range
leaves the output untouched. Discard the borrowed rows before unpinning.
Unpinning an empty pin has no effect. Use an owning view for table queries
that build and retain a query plan.

Type-layout discovery happens before opening a view; the compiler now executes
layout kernels inside it and closes it on success or error. This applies to CLI,
browser compilation and language queries through the same Tower implementation.
The executor remains serial within each compiler unit.

The eventual compiler-service world owns module inputs, sessions, type registries,
entities, diagnostics and a revision/cancellation lifetime, like an independent
language-runtime environment. The legacy compiler still selects one default
world and has native session/grammar caches. Migrating those boundaries is required
before offering several independent compiler worlds in one native instance.
Browser worker/Wasm-instance isolation continues to provide that separation now.

Generic component registries are now program-owned Tower entities. A context
component retains its registry type, and that registry owns its template,
instance and origin type entities. Programs use distinct component identities
even when they share an underlying store. Releasing a program reclaims its
registry through ordinary entity ownership; a retained component still keeps its
own type alive. `compiler/generic-registry` provides this without a native type
cache or process-lifetime generic registry.

`compiler/world` now owns a store and its parser, syntax and Foundation component
types in Tower. `compiler_world_create` creates an independent registry;
`compiler_world_type` lazily registers a borrowed type handle, and
`compiler_world_component` creates/initializes or reuses a payload on a node in
that same world. `compiler_world_get` never creates a type. Foreign-world nodes
and invalid kinds are rejected. Allocation failure leaves the node unchanged;
a successfully registered type may remain cached for retry. Parser/syntax payload
destruction now dispatches directly in Tower, alongside Foundation destruction.

`compiler_world_dispose` succeeds only after nodes, components, pinned views and
retained type references drain. A rejected disposal leaves the world usable.
Store/type handles are borrowed; the world owns the store and callers must not
dispose it separately. Registry mutation and refcounts remain coordinator-owned.
The production host uses these APIs through one default-world handle retained
by its existing native boundary. Library objects currently reject top-level
variables, so that handle has not moved to a Tower global. Explicit registry
worlds are available, but complete independent compilation still requires moving
native sessions, grammar baselines, syntax provenance metadata and default-only
semantic accessors. The native provenance component registry is not one of the
seven primary payload kinds migrated here.

Module environments now lend exclusive parser-session leases to active module
graphs and retain one idle session for reuse. Cache invalidation does not destroy
an active lease. See [module lifetime rules](modules.md). These changes establish
ownership boundaries used by compilation and tooling; shared-world phases remain
serial until their remaining mutable state and publication contracts are moved.

## Validation fixtures

`scaffolding/tests/language_control.tower` and `language_collections.tower` contain
the functional assertions as failure codes. Success prints `42` then `0` for the
control fixture, and `0` for collections. The existing browser test adapter runs
them on the graph and fast interpreters at both pointer widths, round-trips
canonical Foundation, and executes browser LLVM output. Negative semantic and
syntax fixtures cover malformed control flow, types, duplicate patterns and scope.
Syntax-invalid fixtures are deliberately excluded from the source formatter.
