# Fast branch repair on Windows WSL

Assignment `a27f5d98-b4e9-4a74-95ab-29c0b7752f3f` from the Intgine project
manager. Tested Tower main `8105a5164fc8030dd326a24043f70dc114577dbb`,
which contains `456f0f6c59e484db46d567d47e70c222f7e0bb22`. The fixture
sources match the [previous prediction receipt](../b3e8e35e-wsl/README.md).
The runner and clean Tower executables were built with Clang/LLVM 19 in a
private native Release build from the pinned Git archive. The packed
`heap-fast-retirement` control passed at pointer widths 4 and 8. Its output
records branch/join PCs, retirement and restoration, and zero guest dispatch
on identical input. [Control](control.log) · [Artifact identities](identities.sha256)

The fresh Windows .NET oracle and optimized native Tower scene executable
matched the frozen expected bytes for every tested prediction input. For
boundary and effects, fresh Tower matched the fixture expectations. Active
effects wrote hex `41` to each stream; retired effects wrote hex `42` to
stderr with empty stdout. The runner compares a prepared candidate with the
expected ordered bytes, emits its dispatch and write records and calls
`graph_accept` before reporting each accepted row. [Commands](commands.log) ·
[Fixture hashes](fixtures.sha256) · [Exit status and accepted rows](status.csv)

- **Effects retirement** accepted all four revisions. The edit dispatched 8
  guest opcodes and retired 13. It removed occurrence 46 on stdout (stream 1)
  at the previous combined range `[0,1)`. Occurrence 60 on stderr (stream 2)
  moved from `[1,2)` to `[0,1)` and changed from A to B. The identical edit
  produced zero dispatches and writes. Undo dispatched 21 guest opcodes,
  restored occurrence 46, and moved occurrence 60 back to its prior position
  with the original byte. [Dispatch and effect records](effects-retire.trace.gz)
- **Boundary flip** accepted all four revisions. Changing input hex `14 2a`
  to `08 2a` dispatched 12 guest opcodes and retired 7. Only stdout occurrence
  90 at `[0,1)` changed, from `10` to `08`. Occurrence 121 at `[1,2)`
  stayed reusable. The identical edit had zero dispatches and writes. Undo
  dispatched 19 guest opcodes and changed occurrence 90 back. The separate
  clamp-equivalent boundary control also accepted all four revisions.
  [Flip trace](boundary-flip.trace.gz) · [Stable trace](boundary-stable.trace.gz)
- **Eight-tick prediction** accepted all eight stable revisions. The first
  correction dispatched 129 guest opcodes and reused 24,657, with zero
  dispatches in the independent later-body function. The identical edit had
  zero dispatches and writes. EOF deletion (eight to seven ticks) and EOF
  insertion (seven to eight ticks) each accepted the initial candidate and
  rejected revision 1 with `Temporal repair requires a new control path`
  at global source offset 22516, entry base 21552. No identical or undo
  candidate was accepted past either rejection. [Stable trace](scene-stable.trace.gz) ·
  [Deletion trace](scene-delete.trace.gz) · [Insertion trace](scene-insert.trace.gz)

The runner only emits dispatch rows for prepared, oracle-matching candidates.
A failed revision's trace records its diagnostic and the earlier accepted
revisions. This packet adds functional evidence only. Full raw files,
fresh oracles, configure/build logs and runner are under
`/home/trevor/tower-fast-a27f5d98/` on the assignment worker. Traces
are losslessly compressed here and the metric rows use input basenames.
[Standalone spring results](../../../standalone/evidence/a27f5d98-fast-wsl/README.md)
