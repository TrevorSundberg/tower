# Two proofs from Bedrock

Start with [swap.tower](swap.tower). It defines the syntax of conjunction,
declares two projection rules and an introduction rule, and uses them to
swap the two halves of a conjunction. Try changing `right_part` to
`left_part` on the first proof line. The premise then proves `P` and the
checker points to the line claiming `Q`.

[triangle.tower](triangle.tower) proves that twice the sum of the first
`n` natural numbers is `n * (n + 1)`. The calculation uses the recursive
equations for `triangle` and arithmetic laws from [hol.tower](hol.tower).
The induction hypothesis is available only in the successor case and only
at the predecessor. Try replacing `triangle(k)` in the hypothesis with
`triangle(k + 1)`.

## Run the checks

Run from the repository root with the Linux x64 bootstrap, CMake, Ninja
and Clang 19. These examples use their own Bedrock grammars and run in a
native proof driver. They have no Playground entry point.

```sh
cmake -S . -B build/proofs -G Ninja -DTOWER_PARSER_ONLY=ON \
  -DTOWER_BOOTSTRAP_COMPILER="$PWD/bootstrap/linux-x64/towerc" \
  -DCMAKE_C_COMPILER=clang-19 -DCMAKE_CXX_COMPILER=clang++-19 \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo
cmake --build build/proofs --target tower-proof-check --parallel 4
ctest --test-dir build/proofs --no-tests=error -R '^tower-proof-' --output-on-failure
```

For the independent audit, configure with an absolute path to Lean 4
(tested with 4.37.0). The two extra tests generate proofs, ask Lean to
reject a bad projection and a step with the hypothesis removed, and
check the output of `#print axioms`. No Mathlib download is needed.

```sh
cmake -S . -B build/proofs -DTOWER_LEAN_EXECUTABLE="$(command -v lean)"
ctest --test-dir build/proofs --no-tests=error -R '^tower-proof-lean-' --output-on-failure
```

To inspect an individual export, run the driver without the mutation tests.
The optional middle argument selects the trusted natural-number logic.

```sh
tool=build/proofs/tower-proof-check
root=$PWD/scaffolding
examples=$root/examples/proofs
"$tool" "$root" "$examples/swap.tower" > build/proofs/Swap.lean
"$tool" "$root" "$examples/hol.tower" "$examples/triangle.tower" > build/proofs/Triangle.lean
lean build/proofs/Swap.lean
lean build/proofs/Triangle.lean
```

## Scope

The trusted inputs are Bedrock, the imported grammar, the declared rules
and laws, and the replay code. Choose the logic file as carefully as the
theorem. Changing a rule changes the logic. The Lean audit separately
derives the supplied rules and laws using Lean's natural numbers and
propositions. It checks every recorded step against those declarations.

The propositional checker accepts binder-free binary formulas. The
natural-number fragment supports one property of type `nat -> prop`,
equations, the numerals 0, 1 and 2, addition, multiplication and
`triangle`. The `algebra` tactic factors a common operand and reorders
the product. A proof with a different calculation may need another
tactic. See [the proposal](../../../docs/research/stronghold-proofs-proposal.md)
for the larger design.
