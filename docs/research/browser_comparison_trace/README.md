# The Boolean local consumed by the branch in ix_queue

**The tested receipt saved zero checker or lowerer entries.** On each of
nine successful narrow requests, the sibling entered Body once, checked
one binary expression, entered Lower once, visited `sem_lift_snapshot`
seven times and created seven locals. The entire unit entered Body five
times and Lower six times, matching the preceding local trial. The bad
operand entered the sibling checker once and failed before Lower.

The first missing result at Body admission is the checked function body.
On the comment edit the session closed the prior checked program. The
new function had four parameter locals, a 16-byte frame and a null body.
At entry to `sem_surface_binary` the comparison syntax entity had no
Foundation component. The checker attached it, then obtained its left
operand through lexical lookup. The first instrumented lookup read the
four-byte `c.scope` at 8384732 and got 11054168. Two name-table reads
preceded resolution of `node` to successor declaration 17628568. None
of the three accepted temporal histories registered those bytes. The
parameter receipt was produced after resolution. Its later replay had
zero reruns.

At Lower entry the new body existed but the frame still contained only
the parameters. Lower read the checked binary's operand edges and created
the pointer and Boolean locals in the current function and block. The
former supplies the left operand on the original input. The latter owns
the value the branch reads. The accepted row retains a parameter shape
and the first local's coordinates. Its graph borrows are cleared at
commit. The checked binary, generated declaration, LLVM alloca and
dominating store have no retained owner at either admission point.
These observations bound this particular reuse attempt.

## Executed path

The overlay routes selected scalar loads through the frozen Tower
`temporal_record` implementation. Each observed load takes the live
address and actual type width. Its recorded little-endian bytes are the
value returned to the caller. `temporal_offset` checks coverage by each
previously accepted history. This check describes registered bytes. It
cannot establish identity across allocations. LLVM call-site observations
record the instruction, actual operands and insertion block. The inherited
subject filter limits diagnostic output. No instruction or local receives
a new admission rule.

The following are request-local Wasm handle values from the comment edit
in `observed-a.jsonl`. They can be joined by value within that request.

| Executed use | Result |
| --- | --- |
| Load parameter allocation 11401776 | SSA value 17397408, stored in pointer allocation 13779072 |
| Load 13779072 and obtain typed null with bits 0 | SSA operands 11277328 and 16079280 |
| Compare with Foundation op 9 (`ONe`), extend to i8 | Comparison 12352128, extended result 18825888 |
| Store 18825888 | Instruction 15639920 writes Boolean allocation 11401424 in block 13891904 |
| Read the Boolean for the conditional | Slot 5 loads 11401424, producing 15955360 in the same block |
| Test against zero and branch | Test 11703408 feeds branch 14544736, with successors 16409248 and 16233280 |

The unchanged program returns 0 for a null guest argument and 11 for a
non-null argument. This check executes both branch outcomes. The compiler
emits both blocks. Its instruction handles do not encode a known guest
Boolean.

| Edit | Boolean slot / frame offset | Guest for arguments 0, 1 | Fresh comparison |
| --- | --- | --- | --- |
| Comment or insertion | 5 / 20 | 0, 11 | Same IR, object and reactor as prime |
| Swap to `null != node` | 5 / 20 | 0, 11 | Different raw IR, same optimized object and reactor as prime |
| Reverse to `node == null` | 5 / 20 | 11, 0 | Different IR, object and reactor from prime |
| Add a pointer parameter, retain equality | 6 / 24 | 11, 0 | Raw IR changes again, object and reactor match equality |
| Restore inequality, then read the null peer | 6 / 24 | 0, 11 then 0, 0 | Both sets match fresh |

The swapped and reversed revisions reused the *numerical* comparison
entity 17863648 and Boolean declaration 14155912. The operation changed
from 9 to 8. The sensitivity image still observed 8 but forced the old
inequality predicate. It returned 0, 11 and emitted object `d6805d83`.
Fresh returned 11, 0 and emitted `1ac38f09`. The differential runner
exited 1 on that edit. The invalid `nope` edit matched the stock
diagnostic at byte 341 of `ops.tower`. Repair matched fresh.

## Reproduction

The worker tested source base `49723e998cf75ef891c9872a6986cb09116edd46`.
Run from a checkout containing this recipe and set `packet` to the absolute
path of the evidence archive from job `7d1220f4-ef46-5523-b6e5-bdc1701bdbe2`.
The preparation script verifies the archive and frozen compiler inputs. The preparation rebuilds the stock reactor
and three trace providers with the public Pages compiler. The narrow
runner opens one candidate instance and a new stock instance per request.
Both compile optimized wasm32 library objects, link them and execute
both guest inputs. Run from the repository root on a Linux host with
CPUs 0–3 available.

```bash
trial=$PWD/docs/research/browser_comparison_trace
mkdir -p build/comparison
cd build/comparison
bash "$trial/prepare.sh" "$packet"
flock /tmp/tower-host-timing.lock taskset -c 0-3 node evidence/replay/comparison.mjs local
flock /tmp/tower-host-timing.lock taskset -c 0-3 node --wasm-enforce-bounds-checks evidence/replay/comparison.mjs checked
bash "$trial/sensitivity.sh"
```

All seven overlapping source, caller, IR, object, linked Wasm, guest
and diagnostic records matched the retained narrow data. The archive's
139 indexed files verified. The retained full readers use the same
load, compare, extend, store, load and branch sequence with generated
names `control value 201.1` and `control value 194.1`. Their existing
one- and four-lane records put the Boolean at slot 5 of 11. The fresh
895-source editor product, trap and timing matrix was conditional on
saving compiler work and did not run.

Host 11 used Node 24.22.3 on Linux x64, Xeon E5-2676 v3 at 2.40 GHz,
24 visible logical CPUs and an 11.52-CPU quota. The narrow sequences
were serial, pinned to CPUs 0–3 under the timing lock, with warm
filesystem caches and a fresh Node process for each arm. The figures
cover ten requests plus their ten fresh oracles, including compilation,
linking, guest execution and evidence writes. The compiler provider
build used four workers. Each timing cell gives wall seconds / process
CPU seconds / peak process RSS KiB.

| Matched pair and order | Accepted local trial | Instrumented trial |
| --- | --- | --- |
| A, local first | 9.838 / 15.951 / 375040 | 9.422 / 15.275 / 384312 |
| B, instrumented first | 9.283 / 15.103 / 391176 | 9.716 / 15.951 / 382932 |

The final release budget footer was zero. It supplies no allocator peak.
The explicit V8 bounds run covers the narrow Wasm image. Native address,
undefined-behavior and thread sanitizer coverage is unavailable for the
pinned Wasm LLVM runtime. The measurements cover one synchronous compiler
owner and establish no editor speedup.
