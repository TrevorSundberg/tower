# A checked parameter read in the browser LLVM backend

Host 2 tested the first executed lexical operand in the existing `ix_queue` reproducer. The checker publishes enough information for the LLVM address reader to reuse that operand's parameter selection across an import edit. The next load already needs a binding to a compiler-generated local. Both Body and Lower still execute on each changed input. All changes here are opt-in overlays for the browser self-build experiment.

## Source and ownership

The starting checkout included published main `e35d0cc1`, a descendant of `827cf2c0`. The 3bb9a793 archive and its five required members matched the manifest sizes and SHA-256 values. Its 895-source Pages recipe `eac2ff26` is the frozen browser input. The lexical checker, LLVM lowering, source session, Foundation types and history implementation in that recipe match the corresponding files on this main byte for byte before the experimental overlays. The accepted body observer is generator `49c6691d`. The new generator is `a7c8b9f0`. A clean reconstruction using the public Pages compiler reproduced both the stock LLVM hash `cf5e4c1e` and the new hash. The checked-in compiler and site use their ordinary source files.

At `sem_location`, ordinary lookup resolves a binding and copies the checked declaration type. The trial records the first such read per function. For a parameter with no nominal record edge it copies the parameter slot, scalar, pointer depth, target pointer width and complete declaration name into owned history storage. The recorded call reads every byte and returns a one-based slot on equality. The accepted record owns its history, module and function strings. Successor lookup keys use a unique declaration in its lexical module and the operand's function-relative position. Function ordinals only index current-request scratch. An ambiguous declaration, changed key or unsupported shape falls back. Name selection in the inherited probes only controls printing. The inherited exact-program control restricts whole-program retention to the interpreter entry. Parameter recording and replay run independently in both readers.

The coordinator holds candidate rows until the synchronous Wasm compiler returns. After checking, `backend_address` matches the current operand and binding and checks the published operand type against the current declaration. It repairs the prior temporal input using the successor read. On a match the saved slot indexes the **successor** function's parameters. LLVM then looks up the successor declaration's local index and builds the load. A changed read uses the fresh slot. A failed request discards candidate rows. A successful one transfers the owned rows after clearing temporary entity pointers. Revalidation restores the accepted history input before leaving the reader, so a later backend failure can discard the candidate. Actual browser lanes have separate Wasm instances and the inner checker here is synchronous. A native shared-world implementation would need worker-private staging and joined publication.

In the original minimal import, shifting the module by 32 bytes changed parameter entity 17990704 to 13608136. The recorder validated the 20 bytes of the original read with zero reruns and returned slot 1 in the new function's parameter array. The new program root shares the long-lived compiler world with its predecessor. The object hash remained the accepted `93c62cb6`. The exact-repeat control reused the resident checked program through the inherited guard.

## Rebinding and the first uncovered read

The paired fixture adds a second pointer parameter and a guarded division. Editing only `if node` to `if peer` kept the function signature, relative position, name width and operand type fixed. Temporal repair reran once and rejected slot 1. LLVM loaded slot 2. A separate edit changed only the type of that parameter with the spelling padded to keep the body position fixed. That too reran once and rejected the old input. Inserting an unrelated function moved the owner from ordinal 4 to 5 and retained the correct slot with zero reruns. An invalid import reported `absent` in `ops.tower` at byte 207. Immediate repair reused the last accepted receipt. All 12 minimal requests matched independent, newly instantiated stock compilers on their products or diagnostic.

The deliberately faulty image forced the rejected historical slot into LLVM and bypassed the binding assertion. It emitted object `ec1d0faa` from the old load when cold emitted `cde27b30`. The IR comparison also failed. The trap coordinates still matched. This control distinguishes consuming the returned parameter from merely logging a successful comparison.

The first uncovered binding after the parameter on the minimal LLVM address path is a `KOperand.binding` to a generated `KDeclare`. In the original raw IR, the result of the load from `%node` is stored to `%"control value 4.0"`. The next instruction loads that temporary. At the actual lookup the declaration occupied slot 4 of 11 function locals. After the 32-byte insertion its zero-length source span moved from 20146 to 20178, and both its entity and LLVM allocation changed. In the full interpreter the analogous temporary is `control value 201.0`, also slot 4 of 11. A parameter receipt cannot construct or validate this private declaration, its defining store, or the successor's allocation. Whole-body admission would require an owned def-use relationship for this generated value and its consumers.

In the full browser project an extra guard made `m` the first executed operand of the same `ix_queue` declaration. This parameter's type refers to the nominal `IMExecution` entity. The LLVM reader used the fresh `m` binding in both units. It admitted no retained primitive parameter for this read. Both compiler guests returned 4.

## Positions, products and cost

The same-width comment and 47-byte insertion validated slot 1 with zero reruns on the resident interpreter at one and four requested outer lanes. The evaluation worker started fresh on each edit. Each reader entered Body and Lower once for the sibling. The whole interpreter unit entered them 649 and 457 times respectively and evaluation entered them 481 and 376 times. The same-width comment emitted zero objects and entered zero reactor links. The insertion and the extra guard each emitted two reader objects and entered all three links.

The map check captured each raw call to `tower_trap` from the two readers and queried the compiling instance's `frontend_modules_source_location`. Each of four inputs had 223 interpreter sites and 176 evaluation sites. Every function, absolute position, file, local byte, line and column matched its fresh stock counterpart. The same-width edit moved zero sites. The insertion moved 72 interpreter and 25 evaluation sites. The extra guard moved 61 and 14 respectively relative to the starting input. These totals include source bases displaced in following modules. The compiler-entry captures matched the editor's two named objects, full raw IR and trap argument order. Twenty accepted browser requests, including setup and recovery, matched cold on all 25 named objects, both raw IRs, all three reactors and the guest products. One rejection matched the cold location and preserved the prior guest. Cancellation retired both owners with zero remaining worker targets. Immediate recovery matched cold.

Each timing cell below gives click wall milliseconds, browser-family CPU seconds and peak summed RSS KiB. One warm observation per arm, input and requested width used host 2, an Intel Core Ultra 9 285K, CPUs 0–3, CPU quota 11.52, Chromium 159 and Node 24.22.3. The two timing locks serialized browser families. The accepted generator and candidate used the same transport, source hashes, submitted generator, wasm32 optimized library target and product capture. RSS sums include shared pages in each process.

| Input | Lanes | Accepted body observer | Parameter receipt |
| --- | ---: | ---: | ---: |
| Same-width comment | 1 | 2105 / 4.78 / 2113432 | 2139 / 4.82 / 2172028 |
| Same-width comment | 4 | 1410 / 4.28 / 2217976 | 1488 / 4.55 / 2197728 |
| Insertion | 1 | 6299 / 12.56 / 3057440 | 6619 / 13.22 / 2977728 |
| Insertion | 4 | 5101 / 12.14 / 3070004 | 5038 / 12.10 / 2940328 |

The two candidate unit intervals overlapped by zero at one lane. At four lanes they overlapped by 609 ms on the comment and 1885 ms on the insertion. On the insertion the interpreter's linear memory capacity increased from 147914752 baseline bytes to 148570112 candidate bytes. Per-reader capacities and RSS samples are in the raw rows. The allocation-budget footer was zero under this release configuration. These observations do not establish a latency or memory improvement.

## Replay and coverage

From a clean checkout, run the following with the accepted 3bb9a793 evidence archive in `input`. The prepare script verifies the input, reconstructs the producer's fixtures and builds the changed provider objects using the pinned browser compiler. The browser sequences and the deliberate stale-slot test use separate generator outputs.

```bash
s=$PWD/docs/research/browser_parameter_receipt
mkdir -p build/parameter-trial
cd build/parameter-trial
bash "$s/prepare.sh" "$input"
bash "$s/run.sh"
bash "$s/sensitivity.sh"
```

From the delivered raw packet run `bash source/verify.sh`. The packet includes all raw observations, ordered moved positions, clean and faulty products, the generated diagnostic reactor, source bundle and build logs. The clean build also passed the minimal comparisons under V8 explicit Wasm bounds checks. Native ASan and TSan do not instrument the packaged browser LLVM workers. Browser retirement exercised cancellation of real owners. Failure injection into the history allocator, concurrent mutation of one shared checker, arbitrary code motion within a body, generated-local transport and checked-body skipping remain open.

Four preliminary builds diagnosed a reserved identifier, a missing direct tag import, an implicit width conversion and an extra borrowed pointer indirection. An earlier type-only control shortened the declaration and conservatively missed its relative-position key before temporal repair. Equal-width spellings isolated the type read. The packet keeps that failed expectation and the deliberate stale-slot mismatch.
