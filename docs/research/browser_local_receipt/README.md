# Rebinding a generated local after an import edit

Host 2, assignment `7d1220f4-ef46-5523-b6e5-bdc1701bdbe2`. The LLVM address reader can reuse the selection of the first generated local in `ix_queue` once the successor checker and lowerer have produced its declaration and initializer. Both phases still run. This experiment remains opt-in.

The build used main `fee0a5ac3cf6a065c6f4acfe29e38a43288a6684` for the host transport and the published parameter overlay from `e436778a`. Both input archives and all 13 required members matched their receipts. The 153-entry body and 102-entry parameter manifests also verified. The 895-source Pages recipe has SHA-256 `eac2ff26949f4ae2e251b7b2125c77d7c1d1b055273d203857adc819c657f96c`. Building with its public Wasm compiler reproduced stock LLVM `cf5e4c1e` and the parameter generator `a7c8b9f0`. Rebuilding the same three provider objects with the local overlay produced `11b54ac523b0ffd23575877dbe16cb5010c0687ab1e663e82b0553a359e42c7b`. The packet contains the base recipe, complete applied overlay, generator and emitted reader products.

## What identifies the local

The retained traces report **slot 4 of 11** in both full readers. The source checker's first parameter lookup supplies the bound operand and type. During expression lowering, `sem_control_local` appends its generated declaration to the function's frame and to the owning body's locals and statements. The trial observes that execution. After publication it verifies the first body item, the lexical locals entry, the declaration's initializing operand and the binding of the left operand of the next item's inequality. This narrowly specified use is the first LLVM load from the generated local. A different graph shape takes the ordinary path.

The LLVM function reader then observes the real alloca. `backend_assign` evaluates the destination and initializer, emits the store and records the instruction and destination. The local reader requires that store to have executed in the current LLVM basic block. The rebound function-local entry must equal the checked use's binding and resolve to the stored allocation. The per-function cursor expires at lexical block exit. The LLVM allocation itself has function lifetime. The function's actual generated spelling can differ between the two readers.

The accepted row retains the existing owned module, function and temporal parameter input, plus a one-based local index, frame byte offset and lexical locals index. The use and defining-statement path are fixed by the eligibility check. The predecessor supplies only these values. All declaration, operand and block pointers are cleared before transferring a successful candidate to the source session. LLVM instruction and allocation pointers stay in the request cursor. The parent parameter validation must succeed for local replay. A failure preserves the prior accepted rows. This is a synchronous Wasm checker with a separate instance per browser compiler owner.

## Guest sensitivity

The minimal comment edit kept the same IR, object, linked Wasm and guest outputs. The original declaration and alloca had addresses 20491544 and 18524944. The successor declaration and alloca had addresses 14155416 and 13482672. Its store instruction 11382128 initialized that allocation before operand 14155520 read it. The frame offset stayed 16. Inserting 32 bytes above the declaration moved the zero-length declaration span from 20170 to 20202 and again admitted the successor.

Replacing header padding with an extra pointer parameter kept the initializer's spelling, type, relative byte 99 and parameter slot 1. It moved the generated local from slot 4 to 5 and its frame offset from 16 to 20. The parameter history had zero reruns. The local receipt rejected the old slot and the guest returned 11 on a non-null input. Rebinding the initializer from `node` to `peer` subsequently rejected the local receipt at the **same** slot and returned 0, as did fresh compilation. An invalid operand `nope` reported byte 341 of `ops.tower`. The repaired request again returned 11.

The faulty generator `4b265571` forced the rejected local slot into the LLVM load and bypassed the equality assertion. Its IR still stored the load of `%node` into the generated temporary. The next load read `%peer`, the new parameter at slot 4. The guest returned **0** where fresh returned **11**. The stale object started `370dde9b` and the fresh object started `d6805d83`. The expected assertion failure, both executables and both raw IR texts are in the packet.

## Self-build and timing

For each outer width, the editor compiled a prime input, a same-width comment and a 47-byte insertion. The resident interpreter replayed the local on both edits. Evaluation opened a fresh compiler and built its own local on each edit. The following actual load selected the comparison result at slot 5 of 11, named `control value 201.1` in the interpreter and `control value 194.1` in evaluation. Its defining expression depends on the preceding local read and the null operand. It remains outside this receipt.

Each genuine edit entered Body and Lower once for the sibling in each reader. The interpreter unit entered them 649 and 457 times and evaluation entered them 481 and 376 times at both widths. The comment emitted zero objects and entered zero reactor links. The insertion emitted both reader objects and entered all three links. Full object manifests, both raw IR hashes and ordered trap calls, all three reactor hashes and the guest results are compared by source, submitted generator and width. The separate compiler-entry probe resolves every trap in the actual compiling instance and compares it with an independent fresh stock instance. It captured 223 interpreter and 176 evaluation sites for each of four inputs, including the nominal-parameter guard. The insertion moved 72 interpreter sites and 25 evaluation sites.

The two width sequences and the retirement sequence produced 17 successful editor requests, one cancellation and one rejected edit. Both guests printed 4. Cancellation retired both owners with zero worker targets. The invalid edit reported `missing_operand` at byte 37408 and preserved the running guest. Immediate recovery and repair both matched the cold products.

Each cell gives wall milliseconds, browser-family CPU seconds and peak summed browser RSS KiB. Each arm, width and edit has one warm sample. Host 2 ran Chromium 159.0.8154.6 and Node 24.22.3 on an Intel Core Ultra 9 285K, Linux x86_64, pinned to CPUs 0–3 under a quota of 11.52 CPUs. Two host locks serialized timing processes. Both arms used identical recipe sources, transport, wasm32 optimized library objects, links and product capture. Width four ran the local arm first. Width one ran the parameter arm first.

| Edit | Outer width | Parameter trial | Local trial |
| --- | ---: | ---: | ---: |
| Comment | 1 | 2158 / 4.40 / 2132948 | 2079 / 4.43 / 2170828 |
| Comment | 4 | 1453 / 4.38 / 2158472 | 1602 / 4.53 / 2142056 |
| Insertion | 1 | 6357 / 12.70 / 2989652 | 6578 / 12.82 / 2951460 |
| Insertion | 4 | 5225 / 12.24 / 3040176 | 5371 / 12.37 / 2894400 |

The local arm's two reader intervals overlapped by zero at width one and by 681/1862 ms on the four-lane comment/insertion. On the insertion the interpreter's Wasm capacity was 148570112 bytes in both arms. Evaluation's capacity grew from 116981760 to 117047296 bytes. The release budget footer reported zero. Per-process RSS samples include shared pages. The serial minimal host sequence, including seven fresh oracle instances and the guest comparisons, measured 3121 ms / 5.31 CPU seconds / 371920 KiB for the parameter arm and 3200 ms / 5.40 CPU seconds / 377092 KiB for the local arm. These observations establish no production benefit.

## Replay

From a clean checkout, supply the two assigned archive paths as absolute paths. The preparation script verifies their hashes and uses the parameter trial's pinned Pages, host and browser setup. Run the following from the repository root.

```bash
s=$PWD/docs/research/browser_local_receipt
mkdir -p build/local-trial
cd build/local-trial
bash "$s/prepare.sh" "$body_archive" "$parameter_archive"
run() { flock /tmp/tower-host-timing.lock flock /tmp/tower-host2-timing.lock taskset -c 0-3 node "$@"; }
run evidence/replay/local-minimal.mjs >evidence/local-minimal.jsonl
run --wasm-enforce-bounds-checks evidence/replay/local-minimal.mjs >evidence/local-bounds.jsonl
run evidence/replay/parameter-minimal.mjs >evidence/published-fixture.jsonl
bash "$s/sensitivity.sh"
bash "$s/measure.sh"
bash "$s/run.sh"
bash "$s/retirement.sh"
```

From the unpacked manager packet, run `sha256sum -c SHA256SUMS` and `bash source/verify.sh`. The original twelve parameter fixture requests also matched the retained fresh products and diagnostics. Explicit V8 Wasm bounds checks covered the narrow fixture. The packaged browser reactor lacks native ASan, UBSan and TSan instrumentation. Native shared-checker publication, injected allocation refusal, the next boolean local, changed control flow outside the covered shape and any body/lowering skip remain open. An initial build diagnosed the reserved identifier `init`. The next build used `initial_value`. The first timing command found GNU time unavailable, so the portable host measurement uses Node resource accounting.
