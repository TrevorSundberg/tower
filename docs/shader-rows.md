# Rows for graphics cards

A shader goes the same way as every other output: the checked program becomes [rows](tower-instructions.md), and a writer makes the output from them. A graphics card can't do everything that a row can say. So one more step stands in front of the writer, `backend/device_fit.tower`. It takes rows and gives rows back that every card can run. This page says what the writers can rely on, and what a card does where a processor traps.

**State on 1 January 2027:** every entry of `tests/shader_entries` becomes SPIR-V this way, without the optimizer, and gives the same numbers as on the processor, in a model and on graphics cards. `backend/device_program.tower` leads an entry through all steps. No compiler uses it yet, because without the optimizer most of these modules are two to six times as large as today's. For now shaders go through `backend/shader_lowering.tower` and the other paths of today.

## The order

| | Step | Who else uses it |
|---|---|---|
| 1 | `shader_attributes`: what the attributes of the entry say | every output for cards |
| 2 | Checked program to rows | every output |
| 3 | The shared optimizer, at levels 1 and 2 | every output |
| 4 | `device_fit`: rows that a card can run | SPIR-V now. WGSL, GLSL, MSL and DXIL later |
| 5 | `device_barriers`: does a whole workgroup reach every barrier? | every output for cards |
| 6 | Writer, such as `backend/spirv_writer.tower` | |
| 7 | Validator, for SPIR-V | |

The optimizer never sees the rows of step 4. So a variable that it has turned into a value never reaches step 4 as memory, and it can rely on ordinary addresses. In return it keeps four rules for cards:

- Nothing traps there, so nothing follows from "it would have trapped before".
- It never makes one address out of two that lead to different variables.
- It doesn't leave several blocks at once. A call whose `return` would need that stays a call.
- A row that all invocations have to reach together (`barrier`, `sample`) stays under the same conditions.

## What is left behind the step

1. **Values are `bool`, `i32`, `u32` and `f32`.** Narrow integers are `i32` or `u32` and hold only numbers of their own type. `usize` is a `u32`. In memory it keeps its 8 bytes, so that structs have the same layout as on the processor. A `switch` looks at an `i32` or a `u32`.
2. **An address leads to one word of something that is known in advance**: a variable of this function, a variable of the caller, or a buffer of the entry. It is an `index` of `u32` on that. Nobody adds to an address, compares it or stores it.
3. **Memory consists of words.** Structs, arrays and every variable whose address is passed on are arrays of `u32`, like buffers. A variable that is only loaded and stored as one number keeps its type.
4. **No row can trap or do something undefined.** Where that could happen, rows stand in front that prevent it.
5. `field`, `back`, `copy`, `fill`, `alloc`, `realloc`, `free`, `print`, `trap` and `make_type` don't occur.
6. **The result is an ordinary function.** All rules of [Tower's instructions](tower-instructions.md#what-every-reader-can-rely-on) hold, and the same checker reads it.

A buffer, texture, sampler or image of the entry is a constant of the kind `Variable`. Its symbol is the parameter of the entry. So every function names it directly, as shaders do, and no function hands it on.

## Where a processor traps

These are the rules of today's shaders. WebGPU has the same ones.

| | Result |
|---|---|
| `x / 0` | `x` |
| `x % 0` | 0 |
| The smallest number divided by -1 | It wraps around to itself. The rest is 0 |
| `f32` to an integer | The nearest number of that type. A NaN gives the smallest one |
| An integer to a narrower one | Its low bits |
| An index outside of an array of known length | The last element. If the index is a constant, the compiler refuses it |
| A pointer to an element of a buffer, moved out of it | The last element |
| Any other address outside of its buffer or variable | The last place in it where the number fits |
| `load_texel` outside of the texture | The texel at the edge. The level has to exist. Otherwise everything is open, as today |
| `store_texel` outside of the image | Nothing is written |

So a program whose addresses stay within their buffer or variable gets what it gets on a processor, also where it casts a pointer or goes from one field on to the next.

SPIR-V leaves all of these open, so rows stand in front of each. WGSL defines some of them, such as the division by 0. When it comes, a small table says for each target what it does by itself.

The bits of a NaN and the sign of a zero may differ from a processor, and so may the last bits of `sin` and its relatives. A card may also round `a * b + c` once and not twice, as on the way over LLVM. NVIDIA's do that.

No language for cards has a constant that is infinite or a NaN. The shader makes such a number from its bits while it runs. So it makes no difference whether the optimizer has computed `1.0e30 * 1.0e30`. The way over LLVM refuses these constants.

## Copies of a function

A card has no general addresses. So a function that takes some is written once for each combination of what they lead to. This is part of the combination:

- which buffer or variable. If two addresses lead into one variable, both are offsets in one parameter. WGSL would refuse two parameters for it.
- the size of that variable
- the size of the elements that the pointer counts
- whether it counts the elements of the whole memory, or may lead anywhere in it
- whether it leads to the start

The rest of an address becomes at most one ordinary `u32` parameter. Each place that calls a function needs at most one copy, and equal ones share it. A constant of the kind `Function` names a copy by its `bits`. The functions stay functions: `return` stays a `return`, also inside of a loop. A function that calls itself is refused, directly or through others.

## The stage

The entry is a function with a struct for the inputs, a pointer for each resource and maybe a struct as result. The step writes one more function, `main`, that has nothing but numbers: one parameter for each number that comes into the stage, and one result for each that leaves it. It puts the inputs into the struct, calls the entry and takes the outputs out of the struct. Inputs that the entry never reads have no parameter. A writer only connects these numbers with the inputs and outputs of its language.

`backend/shader_attributes.tower` reads the attributes: stage, size of the workgroup, the numbers of inputs and outputs with their locations, and the resources.

A shader makes rows of its own from the checked program, because in them the functions of `library/graphics/shader.tower` are operations. So are `sinf` and others that only cards compute by themselves. `compiler/operation_names.tower` lists all of them.

## Barriers

All invocations of a workgroup have to reach `workgroup_barrier()` together, or the card hangs. `backend/device_barriers.tower` walks through the rows behind `device_fit`, from the stage into every function at every call. `backend/shader_uniformity.tower` keeps book about what may differ between invocations: their numbers, buffers that somebody writes, workgroup memory, and everything that is computed from them or written under such a condition. A barrier under a condition that may differ is refused, and the message names the condition and its cause.

Two rules keep the answer simple:

- The check always looks at the rows of level 0, also if the optimizer makes better ones from them. So all levels refuse the same programs, and the walk meets no other `{ }` than those of `if` and `loop`. Only a shader with a barrier pays for the second `device_fit`.
- Every word of a variable is watched for itself. If only the card knows which word is meant, all words of that variable count as one.

## What is refused

Each of these has a message with the place in the source, and the tests in `tests/shader_entries/refusals.tower` keep the words: `f64`, `i64` and `u64`, text, heap memory, `print` and `trap`, variables of the module, functions as values, addresses that are stored, returned or made from a number, writing into memory that is only for reading, and writing less than 32 bits into memory that invocations share.

## SPIR-V

`backend/spirv_writer.tower` goes over the rows of each function once.

- The instruction for an operation is the first line of `backend/spirv_rules.tower` that has its name and the classes of its operands. The validator reads the same lines.
- Types and constants are found by their content, so each is written once.
- A row becomes one id, and a row whose value nobody needs is left out. Variables move to the start of the function, because SPIR-V wants them there.
- The results of an `end` and the parameters of a `loop` become `OpPhi`. A loop has one block from which the next round begins. So rows of every level can be written.
- From inside of other `{ }`, SPIR-V can leave only the nearest loop or the nearest `OpSwitch`. So a `block`, and an `if` that is left from there, become an `OpSwitch`. A `leave` that passes one of these on its way to something other than a loop is refused. No program can say that today, and the optimizer makes none.
- A buffer is a struct with an array of words, as today. A buffer that is only read and whose elements have a multiple of 16 bytes consists of `uvec4`, and so does every uniform buffer. So programs that use the shaders see no difference. Where the step of an index is a multiple of 16 bytes, the lane is a constant, because cards read that faster.

Every module goes through `backend/spirv_validator.tower` before it leaves the compiler.

## Tests

- Functions of rows, written by hand, one for each rule above, and random ones with any nesting. Two small models of a card run them, one the rows (`tests/device_model.tower`) and one the SPIR-V (`tests/spirv_model.tower`). Both have to get the same, and both stop wherever a card could do anything. The second one takes the meaning of an instruction from `spirv_rules.tower`.
- Each module has to pass the validator. `compare/spirv` also asks Khronos' `spirv-val`.
- `tests/spirv_entries.tower` compiles the shaders in `tests/shader_entries` and those of the library, in one process. The model runs them, with whole workgroups, textures and the inputs and outputs that the module names. The same program calls the same functions on the processor, and both have to give the same bits. It also tries all refusals.
- The rows `devices/... with shaders from rows` run the same modules on SwiftShader, a card in software, and on every card of the computer: the drawing tests that today's shaders also have to pass, and eight compute shaders with the numbers from above (`tests/platform/gpu_case_checks.tower`).
