# Recheck a Lean export in Tower

The [Lean module](lean.tower) reads an elaborated
[Lean 4 export in NDJSON format 3.1.0](https://lean-lang.org/doc/reference/latest/External-Kernels/).
The checker is written in Tower and runs on every computer. Lean is
needed to **produce** a new export
and to audit the result independently. This module is separate from
[Cornerstone's HOL proofs](../examples/proofs/README.md). Accepting a
Lean file does not add any rule or theorem to the HOL checker.

## Try a proof

Use Linux x86-64 with glibc, Ninja, CMake 3.20
or newer, Clang 19 and LLVM 19 including `llvm-config-19` and
`libLLVM.so.19.1`. Select Lean 4.37.0 with `lean`, `leanexport` and
`leanchecker` in the same directory. Run from the repository root
with that Lean on your path.

```sh
LEAN_BIN="$(lean --print-prefix)/bin"
export PATH="$LEAN_BIN:$PATH"
cmake -S . -B build/lean -G Ninja -DCMAKE_BUILD_TYPE=RelWithDebInfo \
  -DCMAKE_C_COMPILER=clang-19 -DCMAKE_CXX_COMPILER=clang++-19 \
  -DTOWER_PARSER_ONLY=ON -DTOWER_LEAN_KERNEL=ON \
  -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/tower" \
  -DTOWER_RUNTIME_HOST_CC="$(command -v clang-19)" \
  -DTOWER_LEAN_EXECUTABLE="$LEAN_BIN/lean"
cmake --build build/lean --target tower-check-lean tower-lean-reader \
  tower-lean-successor tower-lean-mutation
ctest --test-dir build/lean -R '^tower-proof-lean-(reader|successor)$' \
  --no-tests=error --output-on-failure
build/lean/tower-lean-successor
IN=build/lean/Successor.ndjson build/lean/tower-check-lean
```

The [example](../examples/proofs/successor.tower) proves `2 = Nat.succ 1`
by reflexivity. The test checks Lean's axiom report and exports just
this theorem and its dependencies. It then changes 2 to 3 in the
elaborated file, leaving the proof alone. Try setting `IN` to
`build/lean/Changed.ndjson`. Both kernels reject the last declaration.
Tower checks both inputs with one and four workers.

The three [Bedrock examples](../examples/proofs/README.md) also work
in the other direction. Tower emits Lean source. Lean checks each
proof and its axiom report, then exports the elaborated terms for
Tower to check at one and four workers.

```sh
cmake --build build/lean --target tower-proof-check
ctest --test-dir build/lean --no-tests=error --output-on-failure \
  -R '^tower-proof-lean-(swap|triangle_formula|four_parts)$'
```

For an existing file you can omit `TOWER_LEAN_EXECUTABLE` and build just
`tower-check-lean` and `tower-lean-reader`. The [command](../tools/check_lean.tower)
takes its input from the path in `IN`. Exit 0 means accepted, 1 means
rejected, and 2 means declined, including an unsupported feature,
unreadable input or a resource limit. A crash or a timeout fails the
test. Do not change the input before the program ends.

### Checking a particular theorem

The checker normally validates the declarations present in the export.
To check that the export includes the proof you requested, pass its full
name separately. You can list several names after the same option.

```sh
IN=build/lean/Successor.ndjson build/lean/tower-check-lean --require-theorems two_is_next
```

The Tower proof audits pass the same names to the exporter and the
checker. After all workers succeed, every requested name must identify
a theorem. An axiom, a definition, or a missing name fails the check.
Use dots between nonempty string components, as in `Indexed.permission`.
Numeric components and quoted components containing dots are outside
this option's syntax.

The name check detects incomplete exports. It cannot establish that
an untrusted file gives the intended statement to a name. Keep the
generated source, its axiom report and the matching export together.

## Repeat the roadmap checks offline

The tests take local paths and check SHA-256 before running. The
[Arena bundle](https://arena.lean-lang.org/lean-arena-tests.tar.gz)
used for the proposal has 140 positive and 98 negative cases. Its
digest and the full Mathlib digest are pinned in
[TowerLeanReplay.cmake](../../cmake/TowerLeanReplay.cmake). That address
serves a new bundle now and then, so keep a copy of the one you use.
The [Arena source](https://github.com/leanprover/lean-kernel-arena/tree/279d59ddc7170232c45ee3a14d067e11d1fa86e2)
also lists larger tests and cases that permit either outcome.

Produce the full export as in the
[Arena recipe](https://github.com/leanprover/lean-kernel-arena/blob/279d59ddc7170232c45ee3a14d067e11d1fa86e2/tests/mathlib.yaml).
In a Mathlib checkout at `fc4f59e577feb1a4956671bc04ac18aaaf8cd842`
with Lean 4.36.0 run `lake exe cache get` and then
`lake env leanexport Mathlib > Mathlib.ndjson`. This preparation needs
network access for uncached dependencies. Copy the resulting file and
the unmodified archive to the test host.

From Tower's root with the build above, set `ARENA` and `MATHLIB` to
the absolute paths of those files. Either option can be used alone.

```sh
cmake -S . -B build/lean -DTOWER_LEAN_ARENA="$ARENA" \
  -DTOWER_LEAN_MATHLIB="$MATHLIB"
ctest --test-dir build/lean -R '^tower-proof-lean-(arena|mathlib)$' \
  --no-tests=error -V
```

The program normally runs serially. The Mathlib test defaults to eight
threads and a 4,120 second timeout. Use `TOWER_LEAN_JOBS=1` through
`8` to select the width and `TOWER_LEAN_PROGRESS=1` for lines about the
progress before the verdict. They describe the first thread. The
verdict waits for all of them. Use a host with enough memory for the
parsed terms, which all threads share, and for new terms and caches of
each thread. The full check was developed on a 60 GiB Linux executor,
with a process for each worker.

## What the result covers

* [The reader](lean/reader.tower) resolves names, levels and expressions
  in separate tables. It rejects missing references and duplicate
  indices. [Substitution](lean/substitute.tower) opens binders with fresh
  locals and replaces universe parameters simultaneously.
* [The kernel](lean/kernel.tower) checks types and bodies, including
  proof irrelevance only at convertible propositions. It reconstructs
  [inductive](lean/inductive.tower) and [mutual](lean/group.tower)
  recursor types and rules, checks quotient operations and handles
  literals, projections and structure eta. Arithmetic uses machine
  words when the answer fits and
  [large naturals](../library/naturals.tower) otherwise.
* [Parallel replay](../tools/lean_replay.tower) starts threads after the
  parse. Each thread handles its assigned ordinary declarations and
  checks the inductives and primitives. Forward references force
  recursive checks. A cycle must be seen by the thread responsible
  for its earliest member. All threads read the terms of the export,
  which nobody changes any more. Each has its own new terms, caches and
  result, and every thread must succeed.
* [Arithmetic on literals](lean/literal.tower) computes 14 functions,
  such as `Nat.add` and `Nat.lor`, by itself. Before it does so, it
  [compares them](lean/nat_functions.tower) with their definitions in
  the file: equations have to hold for all numbers, and the values
  follow from them. A function that does something else is unfolded like
  any other. So [this file](../tests/lean_wrong_add.ndjson), which
  defines `Nat.add` as always zero, can't prove `False` with it. A text
  in quotes is a value only if the functions that it stands for, such as
  `String.ofList` and `Char.ofNat`, have the types that they have in Lean.
* The input's axioms remain assumptions. A declaration marked unsafe
  or partial is excluded from the trusted environment. A checked
  declaration cannot refer to it. This test measures kernel agreement
  on particular exports. It gives no guarantee about source elaboration,
  tactics, arbitrary exports, or the correctness of this implementation.
  Review the exporter, the primitive encodings and the axiom set before
  relying on a result.
* Limits include 64 members including nested auxiliaries per mutual
  group, 16 independent universe zero tests in one comparison, bounded
  term tables, recursion depth and reduction fuel. An unsupported
  input or exhausted budget can therefore prevent a verdict.
