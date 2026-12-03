# Linux cost of a one-byte edit inside a bulk temporal input

For the storage-design owner **b9380abd**, from assignment `6a559303-d7f0-4f56-a4fc-6bc33d489578`. At 4,096 bytes and dense reads and stores, one changed input byte dispatched one of 4,097 callbacks. Replacing the bulk write took 18.15 µs. An identical bulk replacement took 18.15 µs and dispatched zero. Replacing a separate one-byte write in the same history took 56 ns. The single-history cost is sensitive to the extent of the addressed write even when unrelated readers stay reusable.

## Workload and oracle

The input pattern is `(17*i+53) % 256`. One `temporal_store_at` writes the entire input. Dense readers load each byte. Sparse readers load every 16th byte. Dense stores write each reader's low byte XOR 127 into its own output position. Sparse stores do so for every 16th reader. A final unaligned four-byte scalar starts one byte before the hot address (496 or 2,048). The retained controller records that load, then inserts an equal-valued one-byte write at the preceding callback boundary. This rebinds just its second lane and dispatches zero callbacks. The fresh controller supplies the overlay at that boundary before recording the scalar. [Bounded runtime](../scaffolding/library/temporal_history.tower) · [Profile and oracle](../scaffolding/tests/temporal_bulk_profile.tower)

Each of 64 cycles replaces the bulk write with a hot-byte increment, undoes it, increments the overlay, undoes it, and submits an identical bulk replacement. The plain forward oracle materializes the whole region, output bytes and callback results. A separate allocation-order calculation checks every current head and every read's producer/consumer IDs. The earlier load keeps the bulk ID. For a region of extent E and hot offset H the crossing load's four producers are E+H−1, overlay, E+H+1 and E+H+2. Every revision checks the exact positions of all changed output bytes and results against the preceding revision.

Bulk replacement and undo each dispatch only the earlier hot reader. Its result changes. Its output byte changes exactly when that reader stores. At 1,000 sparse/sparse it has ordinal 31 and has no store. Overlay replacement and undo each dispatch only the final scalar, change its result by 256 in magnitude, and change zero output-buffer bytes. Identical replacement changes neither results nor output bytes. The warm arm dispatches 256 callbacks across 320 edits. Fresh recording invokes every callback each time. At 4,096 dense this is 1,311,040 callback invocations across those edits. Ordinary execution uses a plain loop with zero recorder calls. These are fixed-shape native callback and memory observations. Dynamic opcode counts, stdin host calls, heap lifetimes and Graph/Fast/LLVM execution are separate qualifications.

## What occupies the history

All sizes below are requested allocation bytes on Linux x64. The raw packet's `arrays.tsv` gives used and allocated sizes for **every array at all eight densities**. Fixed arrays allocate the region plus one addressable endpoint byte and 12 bytes of initial topology per region byte. A scalar load adds a 16-byte access row and a 12-byte subscription per lane. A one-byte callback store adds a 16-byte access row and a 28-byte version. The input uses one 32-byte descriptor plus 28 bytes per lane. Each callback adds 56 bytes and this fixture captures 24 bytes. The queue reserves space for the entire set of calls during recording, even when repair enqueues just one.

| Array, 4,096 dense/dense | Bytes/row | Live bytes between edits | Allocated bytes |
| --- | ---: | ---: | ---: |
| owner | 312 | 312 | 312 |
| bytes | 1 | 8,192 | 8,193 |
| latest | 4 | 32,768 | 32,768 |
| initial | 8 | 65,536 | 65,536 |
| versions | 28 | 229,404 | 458,752 |
| reads | 12 | 49,200 | 98,304 |
| accesses | 16 | 131,088 | 262,144 |
| inputs | 32 | 64 | 256 |
| calls | 56 | 229,432 | 458,752 |
| captures | 1 | 98,328 | 196,608 |
| queue | 4 | 0 | 32,768 |
| selections | 8 | 0 | 0 |
| traces | 72 | 0 | 0 |

The table below counts one access for each recorded callback load or store, including the four-byte crossing load once. The two controller writes appear in storage costs. Payload counts the published region, one committed value per written version, captured arguments and published result words. Other live bytes include links, addresses, descriptors, candidate copies, flags, headers and structure padding. Slack includes unused vector capacity and the endpoint byte. Allocator headers, transient realloc copies, stack frames and fixture buffers are outside the history charge.

| Input, reads/stores | Accesses | Live B | Payload B | Other live B | Slack B | Allocated B | Allocated B/access |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1000 D/D | 2001 | 206,548 | 36,033 | 170,515 | 63,093 | 269,641 | 134.8 |
| 1000 D/S | 1064 | 165,320 | 35,096 | 130,224 | 48,321 | 213,641 | 200.8 |
| 1000 S/D | 127 | 51,943 | 4,175 | 47,768 | 27,405 | 79,348 | 624.8 |
| 1000 S/S | 68 | 49,347 | 4,116 | 45,231 | 30,001 | 79,348 | 1166.9 |
| 4096 D/D | 8193 | 844,324 | 147,489 | 696,835 | 770,069 | 1,614,393 | 197.0 |
| 4096 D/S | 4353 | 675,364 | 143,649 | 531,715 | 578,581 | 1,253,945 | 288.1 |
| 4096 S/D | 513 | 210,724 | 16,929 | 193,795 | 141,333 | 352,057 | 686.3 |
| 4096 S/S | 273 | 200,164 | 16,689 | 183,475 | 143,701 | 343,865 | 1259.6 |

The retained capacity at initial recording was also the high-water capacity for all 320 repairs in every warm process. The fixture compares used and reserved totals after each repair. The fixed-shape replacement path reuses its rows and the pre-reserved queue. The queue has one live four-byte entry while the sole dependent is enqueued, and zero between edits. These histories keep both input writes addressable until destruction. Trial teardown releases the vectors and region. These replacements give no reclamation evidence for retiring arbitrary writes, readers or guest allocations.

## Matched times

Host 10, Ryzen 5 9600X, 6 cores/12 threads, Debian 12 x86-64, Linux 6.8, 31.0 GiB host RAM, cgroup limits 11.52 CPUs and 31,950,110,720 bytes. One serial process at a time under the host timing locks, pinned to CPU 2. No measured worker overlap or cgroup throttling. SMT sibling 8 and frequency were uncontrolled. The starting load average was 0.15. The public Linux compiler SHA-256 was `fd5d62e608a20b2ac3dc9980312bbe87d21e8c597eabba2ab96b943b2fae298c`. The tested history source SHA-256 was `b78e1f5be516e9fb8d90ab1162e1945bd8b01496587ce06c6516281e36a8af55` on `0dd5ddb362af6f6e87aec2fd03a24a3041b102b1`. The profile used one compiler job, default optimization and x86_64-unknown-linux-gnu. The linked host allocation functions call libc.

One warm-up process per arm and shape, then six scored fresh processes with opposite arm order on alternate rounds. Each table cell is the median of six process means over 64 identical transitions. Setup is wall µs for the first retained recording in the process, including the historical insertion. Other time columns give wall / process CPU ns per revision. Ordinary and fresh columns show the bulk increment. Fresh includes allocation and full recording each time. Closure, oracle comparison, delta checks and printing are outside the phase timers. Each process runs the oracle before the first timed phase. These are warm filesystem measurements. Timing calls are included, with the CPU interval enclosing both wall-clock reads. The tens-of-nanoseconds results are sensitive to clock overhead. Peak RSS includes fixture buffers and allocator effects.

| Input, reads/stores | Setup µs | Ordinary | Fresh | Warm bulk | Warm overlay | Warm identical bulk | Peak KiB ordinary / fresh / warm |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1000 D/D | 58.22 | 381 / 522 | 32024 / 32191 | 4481 / 4609 | 46 / 169 | 4470 / 4598 | 1468 / 1800 / 1800 |
| 1000 D/S | 48.25 | 383 / 522 | 23620 / 23699 | 4476 / 4601 | 46 / 171 | 4464 / 4594 | 1468 / 1746 / 1668 |
| 1000 S/D | 15.62 | 43 / 182 | 5543 / 5687 | 4494 / 4616 | 42 / 162 | 4444 / 4565 | 1468 / 1468 / 1468 |
| 1000 S/S | 15.31 | 43 / 183 | 5408 / 5555 | 4472 / 4597 | 43 / 162 | 4467 / 4588 | 1468 / 1514 / 1468 |
| 4096 D/D | 217.17 | 1546 / 1702 | 217857 / 218042 | 18151 / 18285 | 56 / 181 | 18153 / 18287 | 1468 / 2658 / 2590 |
| 4096 D/S | 186.18 | 1543 / 1693 | 155623 / 155653 | 18221 / 18355 | 57 / 184 | 18154 / 18287 | 1544 / 2576 / 2452 |
| 4096 S/D | 54.05 | 144 / 285 | 23886 / 24046 | 18157 / 18286 | 47 / 169 | 18172 / 18301 | 1468 / 1688 / 1680 |
| 4096 S/S | 52.48 | 145 / 283 | 23233 / 23401 | 18144 / 18275 | 47 / 171 | 18109 / 18238 | 1468 / 1746 / 1624 |

For the 4,096 dense/dense case, bulk undo took 18,132 ns wall and overlay undo took 55 ns. The raw packet contains all five transitions, every repetition and CPU interval. The 1,000→4,096 increase costs about 4.05× on warm bulk edits in the dense/dense case. `temporal_replace` stages **all N** versions. Notification traverses the N-element change list and checks for a changed subscribed byte. Publication traverses the list again, tests each head and stores each visible lane's candidate, even if equal. Increasing live readers from 256 to 4,096 at fixed input width had little influence on bulk time here. The full ordinary loop is faster than warm bulk repair on every measured shape.

## What the split representation buys

The separate Tower prototype stores ordered `(start, writer, first lane)` triples for the **current input producer map**. Extent comes from the next start or allocation end. Lookup adds the intra-run displacement to the first lane. Splitting twice for a one-byte overwrite preserves both surrounding source offsets. Joining requires the same writer and contiguous source lanes. The prototype checks every address after installation, overwrite, undo, alternating-byte fragmentation, and undo of fragmentation. It uses a distinct writer for each new write. [Range prototype](../scaffolding/tests/temporal_bulk_ranges.tower)

| Extent | Existing current input heads | After one split, live / reserved rows in bytes | After alternating overwrites, live / reserved in bytes | Reserved after all undos |
| ---: | ---: | ---: | ---: | ---: |
| 1,000 | 4,000 | 36 / 96 | 12,000 / 12,288 | 12,288 |
| 4,096 | 16,384 | 36 / 96 | 49,152 / 49,152 | 49,152 |

The prototype also owns a 40-byte header including a measurement counter. Its row vector starts at eight slots. At 4,096 the hot split therefore occupies 136 B including its header, versus 16,384 B for the input portion of the existing head array. A replacement of the same write changes its payload while preserving the affine producer mapping. A distinct equal-value write still needs its own one-lane run. A four-byte load crossing that run needs evidence for three source segments. A single writer ID for that load would lose two boundaries.

With one run per byte the 12-byte row costs three times the four-byte current head. In the 4,096 descending-overwrite/ascending-undo trial the vector moved **16,760,836 untouched rows**, excluding realloc copies. Undo restored one live run and left peak capacity reserved. The space result applies to the current input-head index alone. The earlier reader of the bulk hot byte must remain reachable after overlay insertion. Historical predecessor links, inverse reader subscriptions, checked publication and retained payloads still need accounting in any production design. This prototype establishes no repair-time gain. The measured narrow-edit latency used an existing one-byte write handle. Locating the edited byte in a new full host buffer remains a separate cost.

## Reproduction and coverage

From the repository root with the pinned Linux bootstrap, Clang/LLVM 19 and GNU binutils, the ordinary Linux commands are:

```sh
mkdir -p build/bulk-history
out=build/bulk-history
clang-19 -target x86_64-unknown-linux-gnu -O2 -ffunction-sections -c \
  bootstrap/linux-x64/share/tower/runtime-host-linux-x64.ll -o "$out/runtime.o"
objcopy --redefine-sym main=guest_unused_main "$out/runtime.o"
for fixture in profile ranges; do
  bootstrap/linux-x64/towerc "scaffolding/tests/temporal_bulk_$fixture.tower" \
    --target x86_64-unknown-linux-gnu --jobs 1 --library \
    --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
    -o "$out/$fixture.o"
  clang-19 -no-pie -Wl,--gc-sections "$out/$fixture.o" "$out/runtime.o" -o "$out/$fixture"
done
"$out/ranges"
taskset -c 2 "$out/profile" warm 4096 dense dense
```

Substitute `ordinary|fresh|warm`, `1000|4096` and independently `dense|sparse` for reads and stores. The packet contains the exact host-specific build and timing commands, link maps and 168 native runs. The repository LLVM instrumenter covered 19 profile definitions, 4 range definitions and 44 hosted-runtime definitions in each mode. ASan with leak detection completed all 24 profile configurations and the range prototype. TSan completed the same 25 after 35 separately logged host address-layout startup refusals. These fixtures have a single controller. Tower source-level UBSan and concurrent history access were outside this run.

The existing compact initial-version, specialized scalar-ID, historical insertion and history-pool comparisons supplied the controls for row identity, rollback, subscription transfer and independent owners. Their published timings remain specific to their original revisions and hosts. [Compact producer and pool measurements](temporal-opcode-research-journal.md#parallel-recording-ownership-transfer-and-compact-initial-byte-versions) · [Scalar-ID comparison](temporal-opcode-research-journal.md#host-4-qualification-of-scalar-recording-with-compact-producer-ids) · [Historical insertion](temporal-opcode-research-journal.md#historical-insertion-targets-on-host-11)

## Whole-program Graph comparison on slot 4

On the same i7-11700KF CPU, a one-byte edit to the dense 4,096-byte input took 25.02 µs through the explicit native bulk write and 2.896 ms through the whole-program Graph stdin request. The explicit history reexecuted one callback. Graph reexecuted eight guest opcodes, reused 331,904 and inspected 344,184 recorder entries. An identical image had zero callback or guest dispatches on both paths. Graph still validated 4,097 input bytes and published the result in 224.26 µs.

The native profile used the source published in `11759dbe0e16b4e028664aaf4c1bb86178beb6c4`. The Graph guest ran through the checked top-level entry on the production wasm32 reactor from `07adde6ca44ab8e713fb527786a753bb970ad3a2` with 32-bit guest pointers. Both arms used the byte pattern, dense XOR outputs, hot offset 2,048 and four-byte crossing load from the native oracle. The Graph guest read the input and a one-byte overlay with two ordinary stdin calls. On each edit the host supplied the full 4,097-byte image. The native overlay edit addressed an existing one-byte write handle. Graph wrote the 4,096 transformed bytes and the crossing scalar to stdout. Every revision matched all 4,100 expected bytes. Fresh ordinary Graph verified all three distinct images separately.

| Phase | Explicit native wall / CPU (µs) | Whole-program Graph wall / CPU (µs) | Native callbacks | Graph guest opcodes | Graph recorder entries inspected |
| --- | ---: | ---: | ---: | ---: | ---: |
| Initial recording | 420.83 / 423.06 | 111,783.79 / 111,809.00 | 4,097 | 331,912 | 0 repair inspections |
| Bulk byte increment | 25.02 / 25.30 | 2,896.44 / 2,906.60 | 1 | 8 | 344,184 |
| Bulk undo | 25.18 / 25.46 | 2,822.44 / 2,846.16 | 1 | 8 | 344,184 |
| Overlay increment | 0.102 / 0.366 | 2,811.85 / 2,817.77 | 1 | 5 | 344,205 |
| Overlay undo | 0.096 / 0.346 | 2,796.34 / 2,801.77 | 1 | 5 | 344,205 |
| Identical input | 25.27 / 25.54 | 224.26 / 229.52 | 0 | 0 | 4,097 |

Each arm ran alone on logical CPU 8 under both slot-4 timing locks. The host and the target's SMT sibling were sampled for idleness before each process. After one warm-up per arm, six scored processes per arm alternated order, with 64 five-edit cycles per process. The table gives medians of process means. Graph timed copying the host image, beginning, stepping and accepting the revision, including materializing output. Compilation, receipt serialization and verification were outside that timer. Native timed the history edit and repair. Each had one execution lane and zero worker overlap. Whole-process peak RSS was 2,632–2,828 KiB for native and 205,456–211,216 KiB for Node and the Graph reactor. Host 10's 18.15 µs and 56 ns figures above remain its own native measurements.

The paged opcode receipts identify the two subscriptions. Graph's earlier hot-byte load 174151 consumed input producer 4118. The crossing load 340065 consumed producers 4116, 340039, 4120 and 4122 in byte order. Only the second lane came from the later stdin read. A bulk edit ran the earlier load and reused the crossing load. An overlay edit did the converse. Each sparse edit dispatched one additional recorder row. In this Graph revision, input validation visits each observed lane, and the repair cursor advances through recorded occurrences until it reaches the last pending consumer. This accounts for the large inspection counts even when most guest instructions are reusable. The Graph bulk fixture recorded the overlay in forward order. The separate equal-valued store relocation control qualifies reassignment before acknowledgment. [Graph store relocation](temporal-opcode-research-journal.md#relocating-a-scalar-store-in-retained-graph-execution)

After 320 fixed-shape edits per process the native history held 844,324 live bytes and reserved 1,614,393 bytes. Graph reported 45,449,376 bytes of retained opcode-index vector capacity for 340,111 occurrence rows, 508,089 operand edges and their supporting indexes. This capacity stayed constant over those edits. Graph's receipt does not measure total live or transient memory. The separate 136-byte sparse range and 49,152-byte fragmented row vector above model current input heads only. Neither measurement bounds whole-program history with changing control, allocation lifetimes or repeated insertion.

The slot-4 evidence packet `b9380abd-1ea7-4daa-b721-963c8d1852ef-dense-graph-11759dbe.tar.gz` has SHA-256 `32e14c38b5ec62b11677ec410f7ba17e329b3762ffa5814842338ca6de48eac9`. It contains the ordinary Tower guest, original native profile, direct ABI runner, frozen binaries, process timings, dispatch/edge receipts and reproduction commands.
