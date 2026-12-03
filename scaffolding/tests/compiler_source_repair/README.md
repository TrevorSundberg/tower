# Compiler source repair controls on Linux x86-64

Run from the checkout root with Debian LLVM/Clang/LLD 19. The first command
builds the ordinary compiler with its published bootstrap and keeps the
objects for the experimental native link. The output directories must be new.

```bash
t=scaffolding/tests/compiler_source_repair
b=$PWD/build/source_repair
bash "$t/build.sh" --clean "$b"
mkdir "$b/results"
bash "$t/run.sh" "$b/distribution/towerc" "$b/link" "$b/results"
"$b/link/checks" minimal "$b/results/1-object/trace"
```

The last command is a separate red acceptance control. It returns 1 while
the compiler checks or lowers the independent body after the operand edit.
The preceding matrix checks the decoder dispatches, syntax failure, undo,
diagnostics, canonical Foundation, objects and native guest output. It runs
each revision through fresh ordinary CLI processes at one and four workers.

The session receives two source snapshots, one for the entry and one for the
import. The compiler's ordinary root span and observed disk read establish
the allocation lineage of the two immutable SyntaxSource documents. Each
document owns a TemporalFile. The private parser link redirects its calls
to the production UTF-8 decoder on live ranges of these sources. The
explicit frame profile instruments the selected decoder's byte loads and
scalar writes. Each reached (offset, available length) pair owns a record.
The controller's four final byte reads transport the decoded scalar from the
shared scratch word. It returns the accepted scalar and width to the native
lexer. Repeated reaches of a pure decoder on the same live input can share
one record. Read traces distinguish callback dispatches from caller visits.

This experiment requires fixed source extents. A new read window can add
a record, and records live until session close. A change to the number of
decoder stores can be refused by the frame runtime. The session gate
serializes access to decoder histories. The compiler's workers continue
to check bodies and lower functions. Their trace records the entry and
exit clock around the actual kernel. The backend count covers complete
calls to backend_emit. Syntax counts cover nonempty declarations returned
across the wrapped syntax_next boundary.
