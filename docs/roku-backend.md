# BrightScript for Roku

```sh
tower program.tower --target roku -o program.brs
```

writes a program as one BrightScript file that has everything it needs. `--emit brightscript` means the same. In the
playground, select **Targets → Roku BrightScript** and choose **Download BrightScript**. The page doesn't run it.

The text comes from [Tower's own instructions](tower-instructions.md). `--level` means the same as for every output:
0 writes the program as it is, 1 removes what is quick to find, and 2, which is the default, makes the fastest code.
The page writes level 2 if optimizing is on, and level 0 otherwise. LLVM has no part in it.
[operation_brightscript.tower](../scaffolding/compiler/operation_brightscript.tower) writes the text,
[operation_brightscript_helpers.tower](../scaffolding/compiler/operation_brightscript_helpers.tower) has the support
functions, and [operation_source.tower](../scaffolding/compiler/operation_source.tower) is the part that the
[C output](c-backend.md) shares. Comments stay as they do there.

- A variable whose address nobody needs is a variable of BrightScript, and a function has real parameters.
  A number with up to 32 bits is an Integer, and one with 64 bits a LongInteger. Only what the numbers of
  BrightScript can't do by themselves needs a support function, and the text has only those that it uses.
- Values of functions work. A call of a null function ends the program with a message.
- A function has at most 200 variables and 30 parameters in BrightScript. More of them stand in an array.
  [wasm2brs](https://github.com/MotleyCoderDev/wasm2brs) found the limits of the devices.

Floats and values that are types are not there yet, and the compiler says so. A program has one thread, so the
operations for numbers that several threads use are ordinary loads and stores.

To get an archive that a device takes:

```sh
tower scaffolding/tools/package_roku.tower --providers scaffolding/host/tool_targets.tower -o package_roku
./package_roku program.brs program-roku.zip
```

The packager is an ordinary Tower program for every computer.
Its in-house Tower ZIP/CRC/DEFLATE implementation normalizes source to LF and
fixes member metadata for reproducible archives. It uses
fixed Huffman codes with a stored-block fallback, so an archive may be larger than one from zlib.

## What a program can rely on

Addresses have 32 bits, little-endian, and layouts are natural. Add/subtract/multiply wrap;
signed/unsigned division and remainder, comparisons, bitwise operations and
checked conversions follow Tower. Division by zero, signed division overflow
and invalid conversions throw an exception that unwinds the stack of the program.
It requires Roku OS 9.4 or later for
[BrightScript exception handling](https://developer.roku.com/dev/docs/program-statements).

BrightScript computes with Double as soon as a number gets too large for its type, and some of its shifts are not
what the operation says: a shift by 0 makes a negative Integer positive in the simulator, and one of a LongInteger
differs between the simulator and the devices. The writer avoids all of these. What devices do is
known from [wasm2brs](https://github.com/MotleyCoderDev/wasm2brs), which runs its tests on them.

Pointers are numeric target byte addresses into a `roByteArray`, with eight-byte
aligned allocations and explicit frame lifetimes. They do not contain allocation
IDs or generations. Range checks provide VM containment, not object lifetime,
initialization or allocation bounds guarantees. The default memory resource
limit is 64 MiB; `TowerRun(output, memoryLimit)` can change it. Invalid raw access
and invalid allocator calls trap. Freed storage is reusable. No executable
memory or JIT is used.

Call `TowerRun(output, memoryLimit, input)` from an application's `Main` or a SceneGraph Task. All three can be left
out. It creates fresh global storage per invocation and returns the runtime state. `output` is a function that receives
chunks of text; the default writes to the debug console. `input` is a `roByteArray` with the standard input, which
`platform_read` reads. Without one it is empty.
`platform_write(stream, data, length)` supports stdout/stderr text, returning the
byte count, or -1 for an unsupported stream. The console combines those streams.
Arbitrary native imports, native link objects and library-only output are not
supported. Exported Tower functions use generated internal names in this complete
program target; a general BrightScript foreign/export ABI is future work.

A function with more than 240 labels or 200 conditions gets a message. So does a file with more than 1.9 MB or
60,000 lines, a little below the limits that wasm2brs found on devices. If a function only becomes that long because
the optimizer has put others into it, the writer takes the rows of that function as they were. Recursion is limited by
the device's BrightScript stack.

## Tests, and a device later

`sh .githooks/check c/` writes a program with many modules as BrightScript at levels 0 and 2, checks it with
BrighterScript, runs it in the simulator `brs-node`, and compares its output with that of the same program as C.
`engines/` does this with every program of `tests/engines`, which has all operations with their extreme values, and with
random programs. `node/roku` tests the packager. They run on every computer.

The archive of a program has a `Main` that prints `TOWER_ROKU_BEGIN`, runs the program and prints `TOWER_ROKU_END`. Later,
enable Roku developer mode, sideload `build/node/roku-archive.zip` of a check with the device's developer web interface, and
capture its debug console on port 8085. Compare the text between both lines with what `tests/c_output/all.tower` prints, and
record the Roku model and OS version. For a graphical channel, call the program in a Task and route its output to the UI.
Nobody has run these programs on a physical Roku yet.

Sources: [wasm2brs](https://github.com/MotleyCoderDev/wasm2brs),
[Roku expressions and numeric rules](https://developer.roku.com/dev/docs/expressions-variables-types),
and [brs-engine](https://github.com/lvcabral/brs-engine).
