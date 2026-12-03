# Fixed f32 vector CPU oracle

This fixture is for compiler assignment `c58ce148` and consumers of
`library.float_vectors` from `3cb178cea43b004cea1d225c2abd28cd6975cb94`.
The run used the resource tree at `be304521d3eebe4f5bd7462a5a47bf890d23c9d8`
plus the fixtures here. The imported functions pass vectors by value and
observe every lane as a binary32 word. The four-lane type crosses the
`array_image.Texel4` alias in both directions and retains named RGBA
construction.

| Expression | Scalar prediction in lane order |
| --- | --- |
| Left input | 3, −2, +0, −0 |
| Right input | 2, 4, −8, 0.5 |
| Left + right | 5, 2, −8, 0.5 |
| Left − right | 1, −6, 8, −0.5 |
| Left × right | 6, −8, −0, −0 |
| Left ÷ right | 1.5, −0.5, −0, −0 |
| Either scalar multiply with −2 | −6, 4, −0, +0 |
| Negate left | −3, 2, −0, +0 |
| Swap left x and y | −2, 3, +0, −0 |
| Read left yx, grg, wzxx | (−2, 3), (−2, 3, −2), (−0, +0, 3, 3) |

All arithmetic results are exactly representable. Unary negation flips the
sign bit, and multiply and divide XOR operand signs, including on zero. Thus
+0 is `0x00000000` and −0 is `0x80000000`. The Tower files spell the frozen
words in decimal. The strict scalar expressions, explicit saved-lane swap
and existing `vec_add` / `vec_scale` calls provide executable controls.
The trace shifts one decimal digit per call. `12` proves first operand or
destination evaluation before the second operand or RHS, once each. `1` in
the read trace proves the swizzle receiver was evaluated once. Each positive
program prints `1` only after its lane and effect assertions pass.

## Replay

From the repository root in PowerShell, acquire the published baseline reactor
and verify its bytes against the recorded digest. The hosted URL can advance.

```powershell
curl.exe -fsS https://tower-lang.org/tower.wasm -o .git/vector-site.wasm
if ($LASTEXITCODE) { throw 'Playground reactor download failed' }
$digest = (Get-FileHash .git/vector-site.wasm -Algorithm SHA256).Hash
if ($digest -ne '7ec08ecbcc2f8b21e4251038d13ec53751c956517a4be81996f7d9e748cc0f2b') {
    throw 'The hosted reactor has advanced. Use the archived reactor for this digest.'
}
node playground/scripts/run-cpu-vector-oracle.mjs .git/vector-site.wasm
node playground/scripts/run-cpu-vector-oracle.mjs .git/vector-site.wasm --baseline
```

The first invocation defaults to `control`. The second compares the exact
old diagnostic text, source byte offset, status and output in
[`baseline.jsonl`](baseline.jsonl). There are 13 unimplemented expressions
and four invalid programs. The old diagnostics establish a baseline only.
For a qualified successor, use its matching reactor and compatible resources.
Run the positive cases explicitly:

```powershell
node playground/scripts/run-cpu-vector-oracle.mjs $successor control add add2 aliases divide multiply negate overlap read scale3 scale_left scale_right subtract write_effects
```

Run `wrong_width lookalike duplicate_destination out_of_range_destination`
as explicit cases. The runner prints the raw results and exits 1 on rejection.
Check each diagnostic at the intended expression and require its respective
reason: unequal lane counts, foreign nominal type, duplicate destination
lane, or lane outside the receiving width. A generic unknown-field or
non-scalar diagnostic from the old compiler supplies no successor evidence.

For a qualified native CLI, replay each source with
`towerc --foundation scaffolding/foundation.tower scaffolding/tests/cpu_vector_oracle/control.tower --interpret --jobs 1`
and substitute each probe filename. The existing native CLI's compiled path
can also be used on targets where its linker and runtime are supplied.

## Recorded run

Windows x64, build `10.0.26200`, Intel Core Ultra 9 285K (24 cores,
24 logical processors), Node `v24.23.0` x64. One serial Node process used
the Playground graph interpreter with 4-byte guest pointers. The hosted
deployment manifest listed the same reactor SHA-256 as the downloaded
bytes. The hosted receipt before and after the download identified
`24a3dd979b82331b3aeaf78072abc56fb02a0c9b`, site archive SHA-256
`8c40f1a8e8ede02d068b4b7498e198a8bb3f62049476674325346c60289cae05`.
This is a portable baseline run with the resource overlay named above.
The checked-in development compiler is Linux x64. The available Windows x64
kit from `58511c5f085723f8bdbced727d05dde490206594` reported
`Tower Vulkan shader compiler for Windows x64` and rejected the CPU
invocation with `Expected a .tower source and --target vulkan1.1`.
Successor native and portable qualification remain pending.

Only fixture and transport code changed. The run makes no timing,
sanitizer, GPU, or compiler-throughput claims.
