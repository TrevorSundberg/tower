# A tour of Tower

Tower is an experimental systems language. Its grammar is written in Tower,
so a program can add syntax the same way the language defines its own. It
compiles to native code through LLVM, runs in the browser, and can rerun
only the parts of a program that a change reaches.

This tour walks through the language with small programs you can paste into
the [playground](https://tower-lang.org/playground/). Choose **New project**
and replace the contents of `main.tower` with the example you want to run.
Tower is a pilot: some goals below are still in progress, and the tour says
so where it matters.

## Hello, Tower

```zig
import tower;

fn sum_to(count: i32): i32 {
    var total: i32 = 0;
    for (var i: i32 = 1; i <= count; i++) {
        total += i;
    }
    return total;
}

print(sum_to(10));   // 55
```

To try this example locally, [install Tower](install.md), save the code as
`sum.tower` and run `tower --run sum.tower`. It prints `55`.

`import tower;` loads the Tower language itself, from an ordinary source
file named `tower.tower`. Nothing about it is built into the compiler, which
is the first big idea.

## Three layers, one grammar

Tower is built in three layers, each written in the one below it:

| Layer | What it adds |
| --- | --- |
| **Bedrock** | How to declare grammar: tokens and `parse` rules. |
| **Foundation** | Typed operations, raw pointers, functions, structs and `loop`. |
| **Tower** | The language you use: `while`, `for`, `match`, enums, `defer`, generics and more. |

Every file starts from Bedrock and imports the layer it wants. Tower's own
`while` loop is one rule in `tower.tower` that rewrites into Foundation:

```text
parse TowerWhile = 'while' $condition:CoreValue $body:CoreBlock
    => replace { loop { if var $condition $body else { break; } } };
```

Foundation text is also the format the compiler stores and exchanges. Any
program, however much syntax it adds, can be printed as plain Foundation and
compiled again.

## Values and types

```zig
import tower;

var count = 3;                     // i32, inferred
var total: u64 = 10;
var letter: u8 = b'A';             // 65
var half: f32 = 0.5;

// Conversions are always explicit.
var sum = convert(u64, count) + total;
print(sum);                        // 13
print(letter);                     // 65
```

Integers have fixed widths and wrap on overflow. Floating point follows
strict IEEE rules, so a program computes the same result on every host.

## Structs, methods and operators

```zig
import tower;

struct Point {
    x: i32;
    y: i32;
}

// Point_add makes + work on points.
fn Point_add(left: Point, right: Point): Point {
    return {x: left.x + right.x, y: left.y + right.y};
}

// Point_sum makes point.sum() work.
fn Point_sum(point: Point*): i32 {
    return point.x + point.y;
}

var a: Point = {x: 1, y: 2};
var b = a + a;
var at = &b;
print(at.sum());                   // 6
```

Methods and operators are ordinary functions found by name, so there is no
separate class or trait system to learn.

## Control flow

```zig
import tower;

enum Size: u32 { Small, Medium, Large }

fn size_of(apples: i32): Size {
    if apples < 3 { return Size.Small; }
    if apples < 10 { return Size.Medium; }
    return Size.Large;
}

fn score(apples: i32): i32 {
    match apples {
        0 => { return 0; }
        1 | 2 => { return 10; }
        _ => { return 20; }
    }
}

var total = 0;
for (var apples = 0..12) {
    if size_of(apples) == Size.Large { total += 100; }
    total += score(apples);
}
print(total);                      // 400
```

## Memory you control

Foundation pointers are plain addresses, as in C. `defer` runs cleanup when
the scope ends, however it ends.

```zig
import tower;

fn first(): i32 {
    var data = alloc(i32, 1);
    defer free(data);
    *data = 42;
    return *data;
}

print(first());                    // 42
```

Containers come from the library, and generics are ordinary functions that
take and return types:

```zig
import tower;
import library.vector;

fn Pair(T: type): type {
    struct Pair { first: T; second: T; }
    return Pair;
}

var pair: Pair(i32) = {first: 20, second: 22};

var values: vector(i32);
vector_init(&values);
defer vector_dispose(&values);
vector_push(&values, pair.first);
vector_push(&values, pair.second);
foreach (var value in &values) { print(value); }   // 20, then 22
```

## Compile time is just Tower

`comptime` runs ordinary Tower code while compiling, with the same
interpreter and the same arithmetic as at run time. `decltype` asks for an
expression's type without running it.

```zig
import tower;

fn twice(value: u64): decltype(value) { return value * 2; }

var answer: decltype(twice(21)) = comptime(twice(21));
print(answer);                     // 42
```

There is no separate macro or template language. Types are values, so the
`Pair` function above is a generic. Numbers, booleans, pointers and
fixed-layout structs cross from compile time to run time today; more
general compile-time values are in progress.

## Grow the language

A `parse` rule adds syntax, and `replace` says what it means in code you
already have. This adds a `repeat` statement:

```zig
import tower;

parse Statement |= 'repeat' $count:TowerExpression $body:CoreBlock
    => replace { for (var i = 0..$count) $body };

var i = 100;
repeat 2 {
    repeat 3 {
        i += 1;
    }
}
print(i);                          // 106
```

The rule's own `i` never touches yours. Each expansion is parsed as a tree
with its own names, so nesting `repeat` is safe.

Rules work at every layer. Foundation has no `++` operator, so here is one:

```zig
import foundation;

fn post_increment(p: i32*): i32 {
    var old: i32 = *p;
    *p = old + 1;
    return old;
}

parse CoreCall |= $target:CoreLocation '++'
    => replace { post_increment(&$target) };

var count: i32 = 41;
count++;
print(count);                      // 42
```

A rule takes effect right after its declaration, in its own file and in
files that import it. See the [increment](../scaffolding/examples/increment.tower)
and [replacement](../scaffolding/examples/replacements.tower) examples for more.

## Only redo what changed

Tower can record a run of a program step by step, along with what each step
read. When an input changes, it reruns only the steps that used the changed
bytes and keeps every other result. This is temporal execution.

The [home page](https://tower-lang.org/) runs this fruit stand live. Each
`read_number` call adds a control, and pressing + or − marks the lines that
ran again:

<!-- skip -->

```zig
import io;

var apples = read_number("🍎 Apples");
var pears = read_number("🍐 Pears");

var apple_cost = apples * 2;
var pear_cost = pears * 3;
var total = apple_cost + pear_cost;

write_number("apples cost ", apple_cost);
write_number("pears cost  ", pear_cost);
write_number("total       ", total);
```

Changing apples reruns the apple lines and the total. The pear lines are
remembered. Standard input edits in the playground use the same engine. The source is in [fruit_stand](../scaffolding/examples/fruit_stand).

## Native code and the GPU

`tower` interprets a program or compiles it to a native executable through
LLVM. It targets Linux, Windows, macOS and WebAssembly.

```sh
tower example.tower --interpret
tower example.tower -o example && ./example
```

Shaders are Tower too. This function compiles to a Vulkan SPIR-V compute
shader with `--target vulkan1.1 --shader-stage compute --entry mix_word`,
and to WGSL for WebGPU. On the CPU it is an ordinary call:

```zig
import tower;

export fn mix_word(x: u32): u32 {
    return (x * 17 + 34) ^ 51;
}

print(mix_word(2));                // 119
```

The [graphics library](../scaffolding/library/graphics/README.md) records draws
and dispatches for Vulkan, WebGPU, Direct3D 12 and Metal.

## Toward provable memory safety

Foundation stays raw: pointers are addresses and nothing is checked for you.
Safety is meant to be a layer above it. Stronghold is that layer. It is a
build profile that admits only code it can check, and it is still early. It
currently covers initialized integer and boolean variables, direct calls,
callbacks and simple control flow:

```sh
tower scaffolding/examples/stronghold_counter.tower --profile stronghold --interpret
```

Remove the initial value of `count` in that example and the compiler names
the missing value. See the [Stronghold examples](../scaffolding/stronghold/README.md)
and the [safety goal](research/stronghold-safety-goal.md).

Tower checks proofs too. Cornerstone is a Lean-compatible proof checker
written in Tower, and a proof file can declare its own logic in Bedrock. See
the [proof examples](../scaffolding/examples/proofs/README.md).

## Design goals

- **One language, top to bottom.** The grammar, the compiler and the
  standard library are Tower source you can read and edit.
- **Same program, same result.** A program with the same inputs and target
  behaves the same at compile time, at run time and on every host.
- **Foundation is the contract.** Every program can be printed as plain
  Foundation text and compiled again.
- **Fast by default.** Low-level control, native code through LLVM, and a
  compiler that works in parallel on every core.
- **Safe when you ask.** Raw access stays available. Checked safety is
  opt-in, built as a layer above Foundation rather than inside it.

## Where to go next

- [Playground](https://tower-lang.org/playground/): edit and run Tower in your browser.
- [Language guide](tower.md): the complete Tower reference.
- [Foundation](foundation.md): the low-level layer and its memory model.
- [Modules](modules.md): imports and how the layers connect.
- [Examples](../scaffolding/examples): runnable programs, from collections to Vulkan.
