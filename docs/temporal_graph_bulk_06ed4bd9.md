# One bulk stdin read through the checked Graph reactor

At 4,096 bytes, editing the final byte dispatched four guest occurrences and
changed one stdout byte. Editing the middle byte dispatched zero. A repeated
identical input also dispatched zero, but the host still took **613 µs** from
submission to display acknowledgment after the consumed edit. The reactor
validated all 4,096 input observations and built a new stdin history.

## Execution and cost

Assignment `06ed4bd9-f57e-4512-ba0a-4bac7c54a680`, host 11. The guest is
the literal source from `opcode_test_bulk_lane` in main
`2b076d4a79076935569f6f36c5cb49a82c632a6c`. The 4,096-byte variant changes
only the array extent. Both read the entire image in one `platform_read`
and print the first and last bytes. The ordinary host compiles the top-level
source. `openGraphInput(handle,17)` requests the checked Graph entry, and
`begin` receives the complete string on every ticket.

Times are wall / process CPU in µs. **Receipt** ends when the production host
has decoded the v2 receipt, copied the output and built the display result.
**Ack** ends when the next submission names that ticket as displayed and the
reactor returns from accepting it. The driver submits that acknowledgment
immediately. Consecutive ticket windows overlap during the prior acceptance.
Browser paint, worker transport, compilation and inspection are outside these
times.

| Phase | 1,000 B receipt | 1,000 B ack | 4,096 B receipt | 4,096 B ack | Guest dispatched / reused |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ordinary full execution, first checked handle | 2,057 / 2,046 | — | 2,003 / 1,996 | — | Ordinary completion |
| Initial recording | 5,050 / 5,049 | 5,759 / 5,757 | 14,661 / 14,659 | 15,307 / 15,305 | 47 / 0 |
| Change unused middle byte | 182 / 181 | 218 / 218 | 503 / 503 | 619 / 618 | 0 / 47 |
| Change consumed last byte | 281 / 280 | 319 / 319 | 709 / 707 | 835 / 834 | 4 / 43 |
| Identical to consumed edit | 200 / 200 | 212 / 213 | 599 / 599 | 613 / 613 | 0 / 47 |
| Undo consumed edit | 222 / 221 | 259 / 259 | 584 / 584 | 703 / 703 | 4 / 43 |
| Undo unused edit | 207 / 206 | 243 / 243 | 613 / 612 | 730 / 730 | 0 / 47 |
| Identical to original | 193 / 192 | 206 / 206 | 565 / 563 | 577 / 577 | 0 / 47 |

Each process began with ASCII A throughout. The middle and final edits each
replace one A with B. A fresh ordinary execution for each of the three
distinct images supplied the output oracle. Single-step ordinary execution
also exposed the two separate print results. Every temporal ticket matched
both stdout writes, including byte coordinates and ordering. The first write
remained `65\n`. The second went from `65\n` to `66\n` and back. Its changed
range was [4,5). Neither unused nor identical edits produced marks. Comparing
the prepared and acknowledged dispatch pages recovered the same four IDs
for the consumed edit and its undo.

| 1,000 B / 4,096 B | Unused edit or undo | Consumed edit or undo | Identical |
| --- | ---: | ---: | ---: |
| Changed stdin bytes | 1 / 1 | 1 / 1 | 0 / 0 |
| Input observations validated | 1,000 / 4,096 | 1,000 / 4,096 | 1,000 / 4,096 |
| Total recorder rows checked, including validation | 2,022 / 8,214 | 3,049 / 12,337 | 1,000 / 4,096 |
| Consumer edges checked | 1 / 1 | 5 / 5 | 0 / 0 |
| Recorder dispatches | 1 / 1 | 1 / 1 | 0 / 0 |
| Changed final machine bytes | 1 / 1 | 2 / 2 | 0 / 0 |

The middle edit updates its input lane and has no guest subscriber. For the
final edit the load, temporary store, reload and print ran at IDs
2045/2046/2048/2049 or 8237/8238/8240/8241 respectively. The first print
kept its occurrence. The earlier native 1,000-byte control in `4b16b1e6`
also checked all destination bytes and recorded 0/4 guest dispatches.

## Where the time and memory went

In a separate run with ABI calls timed, the median JS-to-Wasm input
copy interval (end of `tw_alloc` to entry to `tw_exec_graph_temporal_begin`)
was 1.8 / 2.0 µs for 1,000 / 4,096 bytes. This includes JS call overhead.
UTF-8 encoding precedes allocation. The corresponding median inside the
begin export was 103 / 428 µs over the six warm phases. At 4,096 bytes the
accept call alone took 109–113 µs for changed inputs and 6 µs for identical
ones. The changed path stages values and dirty flags, then scans the rows
and final byte versions at publication.

V8 sampled 450 / 1,688 stacks inside the Wasm begin export in separate
96-cycle processes. Of those, 129 / 534 contained `temporal_store_at`
while seeding the stdin image, 132 / 443 contained `temporal_stdin_observe`,
and 14 / 59 contained `opcode_repair_open`, which copies retained values
and initializes the dirty array. Inlining limits finer attribution. The
sampled module differs from the production reactor by its function-name
section. Removing that section reproduced the production SHA-256.

| Requested bytes for the two history owners | 1,000 B | 4,096 B |
| --- | ---: | ---: |
| Opcode index live / reserved | 201,436 / 397,472 | 808,252 / 1,589,408 |
| Occurrences / operand edges | 2,051 / 1,058 | 8,243 / 4,154 |
| One complete stdin history live / reserved, including lane handles | 117,500 / 119,801 | 479,732 / 840,369 |
| Incremental candidate reservation at preview, unused edit | 140,508 | 916,804 |
| Incremental candidate reservation at preview, consumed edit | 140,764 | 917,060 |
| Incremental candidate reservation at preview, identical | 122,049 | 842,617 |
| Repair-vector capacity within consumed preview, then after accept | 18,491 → 32 | 74,219 → 32 |
| Total accepted run reservation after consumed edit | 519,809 | 2,432,313 |

The separate Tower inspection export summed each owner's vector lengths and
capacities at preview and immediately after accept. Its index capacity
matched the production receipt at every ticket. Preview retains the accepted
run and allocates a candidate with its own stdin file, read subscriptions and
display buffers. The candidate borrowed the accepted index on these edits.
Accept transfers index ownership, releases the prior run and discards the
staged values and dirty flags. For the consumed edit it keeps the dispatch
list. Across 96 edits at each size, the accepted sizes repeated exactly for
each phase. The observations bound these fixed shapes only.

The byte table covers the Graph run struct, owned index, repair, stdin,
effect and output storage. Allocator headers, guest machine, trace and JS
buffers are outside it. High-water allocation inside individual calls and
total allocator churn were unavailable. Production Wasm memory capacity at
inspection was 276 pages at 1,000 bytes and 300–304 pages at 4,096 bytes
(64 KiB/page). Peak process RSS for the five ordinary runs was
91,060–96,572 / 93,948–97,884 KiB. For the five instrumented host runs it
was 93,516–95,852 / 95,136–97,912 KiB. Those peaks include compilation,
the JS runtime and replies held for verification.

## Reproduction and comparison

The serial Release WASI reactor from the pinned source has SHA-256
`18969171f59105518f9124a77b8526f5ce2b9de18bbc267d8e68b63d42764fce`.
The build used the checked-in Linux x64 bootstrap, host LLVM 19 and WASI SDK
34. Node 24.22.3 ran on Linux x86-64, Intel Xeon E5-2676 v3, pinned to CPU
8, with both host timing locks held. Before each process we required at least
90% aggregate idle and 95% idle on CPU 8 and its SMT sibling 20 over one
second. Node reported seven OS threads. Graph ran synchronously on one lane
with zero guest-worker overlap. Five fresh processes per size and arm ran
serially on a warm filesystem. One cold sample per process includes first
execution on a checked handle. For repairs, the table gives the median of
the five process medians over cycles 9–16 of 16. For the consumed edit the
five ack medians ranged from 307–458 / 813–878 µs. Median reactor and grammar
setup was 347 / 345 ms and checked compile 352 / 355 ms.

The storage owner's earlier dense 4,096-byte comparison used two reads and an
overlay, 331,912 Graph guest occurrences and a direct-ABI timer that excluded
receipt serialization. Its explicit native arm dispatched one callback on
the bulk edit. Both studies observed zero guest or callback dispatch on an
identical image. The different guest work, host CPUs and timing windows
preclude a latency ratio between them. [Storage owner's paired measurements](temporal_bulk_storage_0dd5ddb3.md#whole-program-graph-comparison-on-slot-4)

The assignment packet contains the reactors, pinned resources, fixture
sources, per-ticket JSONL, process timings, CPU profiles, storage probe and
reproduction commands in `reproduce.md`. The SHA-256 of its
`measurements.sha256` manifest is
`e3e337e79ec0fcc60054bf7567ccda7c60cd603dfcd572ddf3571414fae95bd3`.
