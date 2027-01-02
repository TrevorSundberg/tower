# C output

```sh
tower program.tower --emit c -o program.c
cc -std=c89 -pedantic -Wall -Wextra -O2 program.c -o program
```

The first line writes a program as one C file, and the second one compiles it. C is an output for other
compilers. Tower doesn't store programs in it.

The text comes from [Tower's own instructions](tower-instructions.md). `--level` means the same as for every
output: 0 writes the program as it is, 1 removes what is quick to find, and 2, which is the default, makes the
fastest code. LLVM has no part in it, so there is nothing to see with `--raw-ir` and `--optimized-ir`.
[operation_c.tower](../scaffolding/compiler/operation_c.tower) writes the text,
[operation_c_helpers.tower](../scaffolding/compiler/operation_c_helpers.tower) has the support functions, and
[operation_source.tower](../scaffolding/compiler/operation_source.tower) is the part that
[BrightScript](roku-backend.md) shares. It decides what becomes an `if`, a loop or a jump, and which values
stand inside of others.

- The text has only those functions, variables and support functions that the program uses, and every function
  that it exports.
- Values of functions work. A call of a null function ends the program with a message.
- `platform_write` and `platform_read` are there, so a program can write its output and read its standard input.
- Blocks, loops and labels that hand on values become variables of C. Nothing is copied twice.
- `realloc` to 0 bytes frees the memory and gives null. Without that, every C library has an answer of its own.

- Numbers of 4 bytes that several threads use work with GCC, Clang and the compiler of Microsoft. Other
  compilers stop with a message.

Floats and values that are types are not there yet, and the compiler says so.

In the playground, enable **C source** under **Targets**. It is off by default, and the pane has its own
download link. Without optimizing it shows level 0, otherwise level 2.

## Comments

A comment of the source stands in front of what its statement became. If the optimizer has put a function into
those that call it, its comments stay where the function was. `--strip-comments` leaves all of them out, and
so does **Preserve source comments** in the playground when it is off. The viewer there shows only the visible
part of a long text, so the browser's search may miss a line farther down. Download the file to search in it.

Comments have the form `/* ... */` of C89. What C would read in one, such as `??/` or a backslash at the end of
a line, is changed so that it does nothing. Texts are written byte for byte with escapes.

## What the text needs

The output uses C89 declaration/control-flow style and standard headers. Modern
compilers use `<stdint.h>`; a small fallback supports exact-width types on LP64
C89/C++98 hosts and the Microsoft/Borland `__int64` spelling. It does not require
LLVM, a Tower runtime library, or a third-party C support library when compiled.
The generated support functions use the hosted C library for allocation and I/O.
Windows uses its CRT binary-output mode to preserve output bytes. Negative
division/remainder use unsigned magnitudes to specify rounding even in C89.
Long byte strings use array initializers to avoid old string-literal limits.
An optional macro uses GCC/Clang/MSVC non-returning function annotations for
proven terminal functions; other compilers use the plain C fallback. This avoids
conflicting missing-return/unreachable-code diagnostics without disabling warnings.

The browser C profile is **64-bit little endian**. The CLI's explicit `--target`
selects 32/64-bit pointer layout before emission; compile the result for that same
layout. Width/alignment assertions and an endian check prevent an incompatible host from
silently changing Tower layouts. Raw address arithmetic goes through `uintptr_t`;
scalar memory uses `memcpy`, avoiding C aliasing/alignment assumptions. Aggregate
storage uses explicit Tower byte sizes/offsets. Unsigned bit storage implements
wrapping arithmetic, with explicit signed views, conversion checks and traps.
For example, `--target wasm32-unknown-unknown --emit c` selects the supported
32-bit profile. A Linux x86-32 host needs `-m32 -malign-double` and C99/C++11
integer headers to satisfy its eight-byte integer alignment; the ordinary i386
ABI is rejected. The CLI also rejects an incompatible LLVM target description.

This is not a guarantee for every C compiler or microcontroller. A target needs
eight-bit bytes, exact 32/64-bit integers with two's-complement signed storage,
flat 32/64-bit pointers with zero-bit null representation, the selected layout,
and a hosted library (or supplied equivalent). Sixteen-bit pointers, Harvard
address spaces, big endian profiles and freestanding board I/O are not supported
by this profile. Borland's integer adapter is not a tested Borland toolchain
claim. External functions require concrete C ABI declarations; `cpp_name` still
works through the LLVM backend but does not turn a C compiler into a C++ ABI
lowerer. Generated support names and C/C++ keywords cannot be external link names.

LLVM removed its original C output around release 3.1, see its
[release notes](https://releases.llvm.org/3.1/docs/ReleaseNotes.html). The separate
[LLVM-CBE project](https://github.com/JuliaHubOSS/llvm-cbe) follows the releases of LLVM. Writing C from Tower's own
instructions keeps the comments and what Tower defines, and needs no release of LLVM.

## Tests

`sh .githooks/check c/` compiles two programs as C, optimized and not, with Clang and GCC, as C89, C99, C++98 and
C++11, with pointers of 4 and of 8 bytes, and runs them. `engines/` does the same with every program of
`tests/engines`, and `execution/source-texts` looks at comments, names and refusals. On other systems than Linux x64
these programs run in an emulator. [area_c.tower](../scaffolding/check/area_c.tower) has the rows.

The driver of the older build has checks of its own, also for the compiler of Microsoft.
Configure the native build with `-DTOWER_DRIVER_TESTS=ON -DTOWER_C_OUTPUT_TESTS=ON`,
build `tower-driver-tests`, then run `ctest --test-dir <native-build>
-R '^tower-driver-c-' --output-on-failure`. Clang/GCC, their C++ drivers and
32-bit hosted libraries are required (`gcc-multilib g++-multilib` on Ubuntu).
The two CLI tests keep artifacts in `tower-c-backend-checks` and
`tower-c-profiles-checks`. On Linux x64 the optional native guest also runs
each mode through its direct Tower companion in a separate working directory.
Profiles generate their own inputs. Each generated fixture runs in the graph
and both fast interpreter optimization modes before its C executables are
compared with the reference. The integer fixture has an independent stdout
expectation for all five operand types.

Direct commands, run in a writable artifact directory, are:

```
tower-driver-tests --c-backend COMPILER SCAFFOLDING CLANG GCC CLANGXX GXX [CASE]
tower-driver-tests --c-profiles COMPILER SCAFFOLDING CLANG GCC CLANGXX GXX [CASE]
tower-driver-tests --c-downloads CLANG GCC CLANGXX GXX [CASE]
tower-driver-tests.exe --c-msvc CL [CASE]
```

For direct selection use the following entries under `scaffolding/tests`.

| CLI mode | Direct test source |
| --- | --- |
| `--c-backend` | `driver_c_cases_test.tower` |
| `--c-profiles` | `driver_c_validation_test.tower` |
| `--c-downloads` | `driver_c_downloads_test.tower` |

Run in a dedicated writable directory outside the source and examples trees.
Set `TOWER_C_CLANG`, `TOWER_C_GCC`, `TOWER_C_CLANGXX` and `TOWER_C_GXX`
to absolute tool paths. Backend and profiles also take `TOWER_C_COMPILER`
and `TOWER_C_LIBRARY` (the original scaffolding tree, including its tests
and examples). Set `TOWER_C_FILTER` to select one case. For downloads, copy
the four browser C inputs into the work directory before selection.

```sh
"$TOWER_C_COMPILER" --test "$TOWER_C_LIBRARY/tests/driver_c_cases_test.tower" \
  --foundation "$TOWER_C_LIBRARY/foundation.tower" --bedrock "$TOWER_C_LIBRARY/bedrock.tower" \
  --test-details --test-native-runtime "$build/guest-native-test-libc.o" \
  --link "$build/driver-posix-capture.o" --link "$build/libtower-driver-request-services.so" \
  --link "-Wl,-rpath,$build"
```

Selecting `driver_c_cases.tower` as the owner discovers all three C
companions and SHA-256. Supply the four download files for that combined run.

Pass explicit executable and scaffolding paths. Optional case names such as
`integers`, `comments` or `signed_rounding` select focused runs; unknown names
fail. The download mode runs in the deployment verifier's artifact directory
and checks its four desktop/mobile raw/optimized C files. Backend and download
modes publish `expected.json` only after every selected check succeeds; a new
run removes stale expectations and compiled outputs. The Tower Windows runner
consumes that same JSON and generated C. Run it from the artifact directory in
a Visual Studio Developer Command Prompt, passing the full `cl.exe` path; for
example `tower-driver-tests.exe --c-msvc "%VCToolsInstallDir%bin\Hostx64\x64\cl.exe"`.
It checks C and C++ at `/Od` and `/O2` with `/W4 /WX`, including output and exit
status. No PowerShell or generated batch script is required.

The [Windows tooling workflow](../.github/workflows/windows_tooling.yml) builds
the runner from the public Linux bootstrap, links with the installed Windows
CRT and runs the checks on Windows. Download its `tower-windows-tooling` artifact
for the executable; `windows-tooling-inputs` contains the generated C/expectations
and objects. This test runner is separate from a native compiler release.
For the matching-output runtime comparison, use the Tower driver's
[`--measure-c` workload](../scaffolding/tests/README.md#native-measurements).
The research journal records measured compiler/platform coverage and performance;
backend equivalence is tested on defined programs, not inferred from matching C.
