# Seven temporal worked examples

Run these from the repository root. A byte, producer, return value, divergence or execution-count mismatch traps and exits nonzero.

```sh
set -eu
c=$(env -u TOWER_BOOTSTRAP_COMPILER bash playground/scripts/build-bootstrap.sh)
d=scaffolding/tests/temporal_oracles
"$c" --test "$d/image_test.tower" --test-details
"$c" --test "$d/regions_test.tower" --test-details
"$c" "$d/worked_examples.tower" --jobs 1 --interpret > graph.out
"$c" "$d/worked_examples.tower" --jobs 1 --interpret-fast > fast.out
cmp graph.out fast.out
sha256sum graph.out
```

Each fixture owns 64 bytes. Word `m[i]` begins at byte `4*i` and holds a little-endian u32. The caller stores its return values at bytes 32 and 36. Each execution starts from the original allocation, applies captured writes at fixed gaps, and runs ordinary Tower arithmetic. Replacing a slot changes that occurrence's value. This matters when two writes target the same word. The original and corrected histories are separate values. [Worked source examples](../../../docs/research/temporal-c-examples.md) · [Original JS checks](../../../docs/research/temporal-original-examples-validation.mjs)

[regions.tower](regions.tower) can reuse the same invocation's pure product on an exact match of the twelve input bytes and their producers. Both versions must qualify. A changed operand or producer, an interior intervention in either version, or a body outside those two fixed pure products requires full execution under this policy. The caller always performs its output store. Example 7 executes the first call again and reuses the second call with its own later input. The small region tests also exercise unchanged input, an equal-valued new producer, and adding then removing an interior write with identical entry bytes.

[replay.tower](replay.tower) reconstructs each history from scratch over fresh u32 words. It takes only the example and revision and computes each call, including both calls in example 7. A separate sparse vector specifies the literal old and new bytes from the worked arithmetic. The runner compares all 64 positions, including untouched zeros, against both witnesses before computing FNV-1a over the actual bytes. It checks the declared last writer of every byte and the d/e load producers. The initial producer tag denotes initial storage at that byte offset.

## Observations

The historical column gives the earliest changed gap and the lowest changed byte there. At the two interior gaps the only edited byte is 12. The next columns report the first changed calculation observation (load value or observed d/e producer, then derived values in execution order) and the first differing byte in the final image. These three answers can differ.

| ID and example | Earliest changed historical byte | First calculation change | Final byte | Actual old → new return | Full calls old / new | Image FNV-1a old / new |
| --- | --- | --- | ---: | --- | --- | --- |
| 1 Loads | start, 8, 9 → 6 | d | 8 | 72 → 48 | 1 / 1 | 2376093778 / 1175197317 |
| 2 Masking store | start, 8, 2 → 6 | none | none | 72 → 72 | 1 / 1 | 2376093778 / 2376093778 |
| 3 Rewind | after sum, 12, 1 → 2 | e | 12 | 80 → 88 | 1 / 1 | 1014930875 / 88572960 |
| 4 Independence | after sum, 12, 1 → 2 | e | 12 | 800 → 880 | 1 / 1 | 4244371578 / 2739516269 |
| 5 Batched swap | start, 0, 3 → 5 | a | 0 | 80 → 80 | 1 / 1 | 1014930875 / 3270568411 |
| 6 Late insertion | after load, 12, 1 → 2 | none | 12 | 80 → 80 | 1 / 1 | 1014930875 / 690497576 |
| 7 Same-address writes | start, 8, 9 → 3 | d in first call | 32 | (72, 48) → (24, 48) | 2 / 1 | 3532089389 / 2266862973 |

In 2, the ordinary store supplies 9 to the load in both runs. In 4, the independent sum stays 10 and the result bytes at 32–33 change from `20 03` to `70 03` in hexadecimal. In 5, the other changed input is byte 4, from 5 to 3, leaving the sum at 8. In 6, memory changes after the register has captured 1. In 7, the later write still supplies 6 and the caller still stores 48 at byte 36.

Stdout contains one decimal field per line, in table order by case. Each record emits ID, first old/new return, second old/new return if present, gap (0 start, 1 after sum, 2 after load), historical byte offset and old/new values, first calculation change (0 none, 1 a, 4 d, 5 e), first changed final offset (−1 for identical images), full-call counts and the two image checksums. The complete 335-byte output has SHA-256 `91a494b97f0bac6c97cc7d5909f15dcf3b447c15ab996ad91c2f16ff22efc96d`.

## Coverage of the retained JS runner

Numbers below index each suite's cases or mutants starting at 1 in source order. An overlap identifies the exact semantics exercised here. The source links identify every case, including the open ranges. The pinned [aggregate runner](../../../docs/research/temporal-validation-all.mjs) lists these 17 suites.

| JS suite | Tower coverage | Remaining JS coverage |
| --- | --- | --- |
| [memory-validation](../../../docs/research/temporal-memory-validation.mjs) | Directed 2 blind overwrite, 6 ordering, 7 equal-valued producer, 8 batched sum have bounded counterparts in 2, 3/6, the region unit, and 5. | Exact dirty-queue evaluation counts in all eight, directed 1, 3–5, 9×13 cross product, exhaustive sequences and randomized updates. |
| [api-validation](../../../docs/research/temporal-api-validation.mjs) | `originalExamples` arithmetic for insertion and swap in 3/5. | That case's removal, retained scalar and cache contract, `cLikeInputExample`, `exhaustive`, `randomized` and `trapCases`. |
| [api-adversarial](../../../docs/research/temporal-api-adversarial.mjs) | 2 timing, 3 occurrence, 5 overwrite and 7 equal-producer semantics in 6, 7, 2 and the region unit respectively. | Their dynamic API/trace assertions and cases 1, 4, 6, 8–36, covering overlap, retargeting, control changes, rollback, lifetimes and malformed inputs. |
| [api-breaks](../../../docs/research/temporal-api-breaks.mjs) | None of the six JS host-buffer regressions. | 1–6 initial/write/replace/insert capture, subarray extent and hostile subclass copying. |
| [minimal-validation](../../../docs/research/temporal-minimal-validation.mjs) | Case 6's current-memory/earlier-register distinction in 6. | Remaining operations in case 6 and cases 1–5, 7–11, including conversion matrix, overlap, pointers, failed batches and handles. |
| [original-examples-validation](../../../docs/research/temporal-original-examples-validation.mjs) | All seven histories, both byte images, returns, historical ordering and the numerical witnesses above. | Per-instruction hit/miss lists, dynamic invocation keys and marks, staging/publication API and the JS full trace/source-map comparisons at every intermediate publication. |
| [api-mutations](../../../docs/research/temporal-api-mutations.mjs) | Analogous Tower controls for 1 changed historical bytes and 9 wrong occurrence. The region unit checks the producer and caller-store properties of 3/4. | The actual 15 model mutations remain JS. Mutations 2, 5–8, 10–15 include wide-load partial overlap, old-present replay, callee effects, orphan/stale handles, aliasing, missed notifications and typed context. |
| [nested-validation](../../../docs/research/temporal-nested-validation.mjs) | Case 6 load/overwrite arithmetic in 1/2, case 7 insertion timing in 3/6. | Case 7 patch removal and nested API checks, cases 1–5 and 8–10 including parent/child reconstruction, overlapping bytes and transition sequences. |
| [nested-adversarial](../../../docs/research/temporal-nested-adversarial.mjs) | None of the 19 controller/handle cases. | 1–19, including isolation across histories, parent failure after child success, lifetime, orphan and depth/step limits. |
| [nested-mutations](../../../docs/research/temporal-nested-mutations.mjs) | None. | 1–6 rollback, ownership, stale descendants, committed writes, retained point occurrence and second overlapping byte. |
| [nested-surface-validation](../../../docs/research/temporal-nested-surface-validation.mjs) | None of the surface checks. | 1–8 method arities, typed capture, pointer/owner, same-gap order, cancellation, failure and no-op point expiry. |
| [byte-validation](../../../docs/research/temporal-byte-validation.mjs) | Case 1 shares fresh byte comparison for aligned four-byte writes only. | All five full fixtures, including arbitrary extents and 120 seeded replacements in 1, tracked source capture, three-level controllers and malformed-count rollback in 2–5. |
| [byte-adversarial](../../../docs/research/temporal-byte-adversarial.mjs) | None of the raw API cases. | 1–14, including byte counts, overlap, hostile views, current-source snapshot, ownership and opaque pointer-looking bytes. |
| [core-validation](../../../docs/research/temporal-core-validation.mjs) | Numerical outcomes in 1–3 map to 1–3 here. | Scattered registered addresses and stable Points in 1–3, cases 4–8 seeded arithmetic, empty-cell branch, captured source, historical free and nested controllers. |
| [core-adversarial](../../../docs/research/temporal-core-adversarial.mjs) | Case 26 shares ordinary call/return arithmetic. | All 32 core API fixtures, including occurrence retirement/revival, subtree rollback, allocation, ownership, frozen gaps, ordering and execution bounds. |
| [core-mutations](../../../docs/research/temporal-core-mutations.mjs) | Independent byte/producer checks catch wrong stores and arithmetic analogous to probes 1–2. | The eight actual runtime mutations, including 3–8 aliased source, failed publication, owner bypass, allocation baseline, reorder and lost orphan. |
| [core-example](../../../docs/research/temporal-core-example.mjs) | 72 → 48 and 80 → 88 in 1/3. The region unit separately checks 72 → 56 → 72. | The complete 72 → 48 → 56 → 72 edit/replace/remove sequence on one retained write, host source mutation and saved Point on scattered globals. |

The byte and nested models use an earlier eleven-operation surface. The archived final header declares five compiler intrinsics, ten user operations, and repair outcomes OK, ORPHANED_POINT and TRAP. Its Point names a surviving historical occurrence. The fixed gaps in these tests are fixture inputs. General point identity, allocation lifetime, nested repair, external effects, dynamic trace surgery and the public C interface remain outside this port. The documented native lost-dependency, present-in-past, failed-publication and no-op scheduling controls belong to the archived native runtime. [Final header](https://github.com/TrevorSundberg/tower/blob/abf427ed2b3073cac31fafb3c4cb8ff590064d3f/docs/research/temporal-core.h) · [Core contract](../../../docs/research/temporal-core-api.md) · [Native controls](../../../docs/research/native-temporal/results/mutations.json)

## Host 4 receipt

The source parent was `56aef33715973a0c058d4f8e71d382bd9721640b`. The default verified Linux x64 bootstrap had SHA-256 `7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896`. The three small unit tests passed. Graph, fast, ordinary native and AddressSanitizer native execution produced identical stdout. Six private Tower source mutations compiled, then failed at the expected behavioral check on both interpreters. They discarded changed input bytes, reread after the late insertion, changed the wrong write occurrence, used the wrong sum operand, reexecuted the reusable second call, or lost the masking store's producer. Node v24.22.3 passed all 17 retained suites, including all 15 API, six nested and eight core mutants.

The two one-worker CLI samples per interpreter ran serially on CPU 2 of a Ryzen 7 5800H, fresh processes after a warmup, in graph/fast then fast/graph order. Graph took 0.31/0.31 s wall, 0.31/0.30 s CPU and 94,340/96,272 KiB peak RSS. Fast took 0.92/0.92 s wall, 0.91/0.91 s CPU and 218,840/221,776 KiB peak RSS. These samples include frontend and interpreter startup. There was no pre-existing Tower fixture for a before/after comparison. The guest uses fixed-size values in a single thread. Allocator telemetry, scaling and source-level UBSan coverage are open. The archive for assignment `5fedd13c-4423-42d1-9fde-007fc00442d3` contains raw commands, outputs, traces of the negative controls and the bounded Git bundle.

## Shared history runtime

The native `tower-temporal-history` CTest runs examples 1, 2, 5 and 7 through `temporal_run` and `temporal_repair`. Its callbacks explicitly record their scalar loads and stores. It compares both revisions with the literal byte image and cold word computation above. It also checks each retained return and the number of callbacks invoked during repair. A masked input takes zero reruns. Editing the first of two writes to the same word reruns the first product and preserves the second result. The swap stages both replacements in one edit. Examples 3, 4 and 6 require insertion inside a previously recorded callback. The graph and fast `tower-temporal-oracles-*` CTests cover their arithmetic and ordering in the fixture model.
