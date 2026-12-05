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

The decoder accepts changes within the original lane allocation. A
shorter input can reach a changed loop guard in the checked preflight.
A new read window can add a record, and records live until session
close. A change to the number of
decoder stores can be refused by the frame runtime. The session gate
serializes access to decoder histories. The compiler's workers continue
to check bodies and lower functions. Their trace records the entry and
exit clock around the actual kernel. The backend count covers complete
calls to backend_emit. Syntax counts cover nonempty declarations returned
across the wrapped syntax_next boundary.

Two checked Graph entries also supply results directly to the compiler. The
root CLI preflight calls the shared first-NUL scan. The resolver's disk reader
calls the ordinary UTF-8 validator on the selected import. Each request owns
its checked program, execution session and accepted opcode history. The
fixture passes a bulk stdin span and verifies EOF. Each checked entry handles
up to 1024 bytes. The UTF-8 decoder frame and these two Graph histories have
separate dispatch counters.

The runner sets `SOURCE_SCAN`, `IMPORT_SCAN` and `SOURCE_RESOURCES` for the
session. With `TRACE_READS=1`, each dispatched occurrence reports its ID,
kind, invocation, execution order, and the producer/lane pairs it consumed
in the candidate. Only surviving active IDs have a comparable `before`
value. An `activated` line identifies a first visit with `new_slot=1` or
a revisit with `new_slot=0`. The repair summary counts these dispatches
as `newly_executed` and `reactivated`. Neither contributes to the equal-value
counters. The separate `users` line supplies `first_user_edge` from the
reverse consumer list after publication. `graph_index_bytes`
reports retained vector capacity in bytes. The count includes spare slots in
the occurrence, dependency, memory-version, allocation, input, call and
execution-order indexes. Recorder validation and scans are additional work.
`direct` uses the native validators. The separately selected `checkpoint`
argument runs the former Graph baseline for comparisons. The accepted
`frame` path requires each Graph history to have zero checkpoints.

The Linux Jenkins native lane also runs a focused test on the shared opcode
interface. Use an existing native execution-test build to reproduce it.

```bash
cmake --build "$native" --target tower-compiler-source-scans
ctest --test-dir "$native" -R '^tower-compiler-source-opcodes$' --no-tests=error --output-on-failure
```

It asserts convergence on each file, then inserts a NUL in place of the edited
byte. The resulting branch flip currently fails with a control-path diagnostic.
With CTest's `-V` option, `refused_guard` identifies the attempted one-based
occurrence. Its receipt gives the consumed producer, proposed guard value
and edited file offset. A surviving guard also reports its previous value.
A first-visit guard reports its controlling parent. The probe reads the
candidate before cancellation. The same test exercises a first-visit
dispatch beyond the displayed row range and a surviving load whose byte
subscription changes, with both fixed and resized write operand slices.
Cancelling must preserve the prior accepted history and permit a zero-dispatch
retry. This test and the native client qualify a compiler experiment on Graph.
The ordinary released editor, retained semantic and lowering workers, and
foreign LLVM emission still need integration.

The same native client can service the resolver's diagnostic coordinate
request on each live document. The runner sets `LOCATION_SCAN` for six
erroneous saves per document at one and four workers. The checked entry
receives the actual byte offset followed by the snapshot. Its two-word
output feeds the compiler's rendered diagnostic. The native CLI supplies
independent stderr and artifact-presence oracles. Replacing an ASCII byte
before the error reaches the location loop and reconverges. Replacing
one after the error leaves every location opcode reusable. The focused
CTest also denies candidate output storage and checks cancellation and
reuse with the last accepted input independently of branch support.

For valid saves the runner also sets `LITERAL_SCAN`. Each actual integer
operand arrives from the semantic worker with the token text assembled
from its parser match. The module source map supplies the document and
offset. The worker consumes the checked entry's magnitude and validity
before the ordinary width/sign range check writes the Foundation value.
All sites share one frozen checked program. Each reached document offset
owns a separate Graph history until the session closes, including sites
temporarily absent during a syntax error. On each call the Graph entry
reads the supplied count and that many token bytes. The coordinator
rejects an offered token that differs from its submitted source span.
`checks literals TRACE` checks the five observed sites independently at
every save, including the imported producer and both call arguments.
The parser still rebuilds the match entities and the body and lowering
workers still run. The concurrent service serializes literal Graph work
on its session gate.
For these scans `converged` counts equal results of reexecuted binary
operations and conversions. `equal_scalar_rows` also includes operations
with other outputs. The changed integer write returns the same byte count
while its payload changes.

The session forwards ordinary compiler options following `--` after the
save list. The presentation-unit control requests the real
`compiler/units/browser_presentation.tower` entry as an optimized Wasm32
library object. From the clean link directory described above, run

```bash
mkdir "$b/object-results"
bash scaffolding/tests/compiler_source_repair/object.sh "$b/distribution/towerc" "$b/link" "$b/object-results"
```

With `TRACE_IR_CALLER` set, the private link reports actual LLVM call
construction in that function, its scalar constant arguments up to 64 bits
and the native target machine's object-emission result. The request always
performs lowering, optimization and emission. These observations identify
where the object changes. The compiler session currently provides no
object reuse decision for a browser worker.

The shorter emitter edit is also submitted without padding. The checked-in
repaired fixture requires `short.status` to be zero for both one- and
four-worker runs, then compares the candidate object and diagnostics with the
fresh invocation. The archived `a43e103c` copy of `object.sh` remains the
separate negative control that accepts exit 134, checks the import validator’s
guard and producer, and requires no candidate object. The focused Graph test
exercises cancellation and reuse of the accepted history in a live session.

The enum control uses the scaffolding tree at
`a43e103c09f1683e29d082ab0c433bba5be61c28` for the presentation object.
An optional fourth argument to `object.sh` selects an already extracted
copy of that tree. Build the client against the compiler sources under test.

```bash
mkdir "$b/enum-results"
TRACE_ENUM=1 bash scaffolding/tests/compiler_source_repair/enums.sh \
    "$b/distribution/towerc" "$b/link" "$b/enum-results"
```

The semantic worker supplies the raw field token at its source position and
the resolved declaration's ordered member entities to the selected Graph
entry. It uses the same identifier decoder, insertion, first probe and
collision loop as the native compiler. The first occurrence history yields
the occupied slot or zero. The second runs only on an occupied probe.
The session gate protects the pair while it prepares and publishes.
The checked result selects an entity from the source world's live member
relation and supplies the Foundation operand's bits. Each site retains
its histories until the session closes. The native resolver still visits
the alias, type and lexical scopes on every save. With NAME_SCAN set, these
lookups consume checked spelling hashes and checked key comparisons. The
session prepares these operations before accepting the resolver result.
TRACE_NAME=1 records their dynamic producers and byte writes.
The separate body, lowering and foreign LLVM calls still run.

The second fixture submits an imported discriminant edit, a different selected
member, a declaration reorder, an unknown member and recovery. Its last two
saves exchange the two explicit discriminants while selecting the other member,
then undo both changes. Its independent function reads a local struct whose
name shadows an enum. Each accepted Foundation and object is compared with the
ordinary driver at one and four workers. Both this fixture and the presentation
control check every reported guest count on the identical save.

With `TRACE_ENUM=1`, `enum_result` records each output byte's actual write
and producer occurrence. IDs are local to the site and probe or collision
history. The five native-width words are the use position, definition
position, slot or ordinal, member position and discriminant. `enum_binding`
and `lower_enum` identify live native entities within one compiler request.
`llvm_operand` identifies the foreign call and its LLVM value within one
module. These native observations do not authorize reuse of an object.
