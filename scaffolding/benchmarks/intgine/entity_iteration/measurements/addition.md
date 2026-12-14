# Repeated single-component additions

The coordinator remembers the source table, destination table, type ID and
inserted column for its last successful component addition. An exact hit
proves that the source lacks the kind. When the destination has space and
no pending reservations, copy the existing columns into the reserved row
in sorted type order before removing the old row. Removal can swap the
last owner into that row or free the entire table. Pruning either table
clears the entry. Capacity misses, staged changes, pinned views and
reclamation retain the ordinary checks. No job or query reads this hint.

## Windows x64 measurements

UD is the [page growth build](dense.md). VD adds this one-entry hint.
Each row sums 176 observations in 100 ns ticks, from four launches of
each build at 44 [sizes with known sums](boundary-cases.csv). Setup includes
query construction. Update is the sum of the medians of 11 samples of 32
steps after four warmup steps. The last two columns count strict wins
against the corresponding Unity session when charging setup once plus
one median update. This is an estimate from separate timers.

| Tower creation order | UD setup | VD setup | UD updates | VD updates | Burst paired with VD | UD wins | VD wins |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| [3 interleaved](addition/fragmented/setup.csv) | 3169857 | 2861094 | 205099 | 207775 | 433765 | 144 | 155 |
| [1 sequential](addition/sequential/setup.csv) | 3043128 | 2723192 | 202698 | 202170 | 437525 | 150 | 152 |
| [B batch](addition/bulk/setup.csv) | 1679301 | 1711430 | 206410 | 192647 | 449152 | 176 | 176 |
| [C deferred](addition/deferred/setup.csv) | 3069981 | 2793349 | 202824 | 204198 | 432748 | 148 | 154 |

All 15,488 sample pairs matched their expected checksums. VD won 704
of 704 update medians and 7,741 of 7,744 individual batches. The
[three losses](addition/losses.csv) were at 15, 17 and 16,383 rows.
The release runs used 32 fresh Unity Editors. Unity creates entities in
bulk in all four groups. B is the closest setup comparison and bypasses
the single-add path. The other groups publish each addition individually
in Tower. C initializes positions at the untimed reset.

Single-add setup plus query fell by 9.74%, 10.51% and 9.01% respectively.
VD beat UD on setup in all 36 observations at 65,535 through 65,537
rows across those three groups. In all 36, VD still trailed Unity bulk
creation plus the first batch. There were 67 losses across the 528
individual-add cases, down from 86 for UD. The largest observed deficit
was 6.2581 ms at 65,537 interleaved rows. That pair needed nine batches
for a strict win if the same costs repeat. The maximum was 12 batches. This does not establish
parity for setup.

The batch control had 1.91% higher setup time and 6.67% lower update
time. Warm update totals rose 1.30% interleaved and 0.68% deferred
and fell 0.26% sequentially. These measurements include scheduling
variation. They do not isolate a cause for those differences.

## Storage, code and checks

The x64 store allocation grew by 32 bytes, from 2,368 to 2,400. The
storage accounting fixture reported 32,167 and 32,199 peak bytes and
zero retained world and ledger bytes after teardown. The hint does not
allocate per owner. Both builds rejected creation at the store-only
budget limit and passed the rollback and reuse checks.

The direct worker loop kept the same 16 instructions on x64 and 19 on
cross-compiled ARM64, byte for byte. The x64 add function grew from
269 to 352 static disassembly lines and calls a separate 86-instruction
helper on a hit. The corresponding ARM64 counts are 247, 328 and 75.
These counts include alignment instructions and exclude callees.
The cached 595-byte Burst job matched the external project's JIT hashes.

[Process measurements](addition/resources.txt) include summed sample
wall and CPU times and large-case overlap. VD had at least two overlapping
callbacks in 45 of 48 large traces and four in one. These traces are
separate from timing. CPU readings are coarse, memory includes the
process and caller GC observations exclude native and worker allocations.
The [test](../../../../tests/entity_store_cases_test.tower) covers insertion
in the middle of a sorted signature with reversed owner order, swaps,
growth, duplicate lookup, a pin, private rollback, a pending reservation
and both table retirement orders. It runs in budgeted and unbudgeted stores.

## Reproduction

Build VD with the [regular launcher](../README.md) and `-BuildOnly`.
In a separate checkout with the same sources at the repository root,
run `git apply --unidiff-zero scaffolding/benchmarks/intgine/entity_iteration/measurements/addition/baseline.patch`
and repeat the build for UD with the same compiler. Use LLVM 19, Windows
SDK 10.0.26100.0 and an external Unity 6000.6.8f1 project with the pinned
Burst 2.0.0 and Entities 6.6.0 lock. The machine was an Intel Core Ultra 9
285K. Only Windows x64 ran natively. Replace only the size and expected
arrays in the external copy with the boundary cases. Force safety checks.

Set `ECS_CORE_MASK=3C`, `TOWER_ECS_WORKERS=4`, `TOWER_ECS_ADDRESS_MODE=D`,
`TOWER_ECS_BOUNDARIES=1`, `TOWER_ECS_AUDIT=0` and `TOWER_ECS_LAYOUT`
to the code in the table. Clear the round policy. For each launch set
`ECS_TOWER_EXE` to the corresponding executable. Run the Editor with
`-batchmode -nographics -projectPath` followed by the external path,
`-executeMethod EntityIteration.RunPaired -job-worker-count 4 -logFile`
and a unique log path. Verify both affinity masks and `ECS_PAIRED_PASS`.
Run groups 3, 1, B and C. Within each, run VD then UD for `ECS_REPEAT=0`
and UD then VD for repeat 1. Reverse these build orders for the next cycle.

In each directory, control-launches.csv and trial-launches.csv record
the separate setup and update timers with their own Unity measurements.
The file comparison.csv contains twice the four-launch median in ticks, totals.csv
splits the cycles and control.csv and trial.csv separate sample orders.
The final two columns of setup.csv give estimated batches to a strict win.

| VD artifact | SHA-256 |
| --- | --- |
| Windows PE | `8847044b79bab8903b78252d5ca5f5f5b50c53b0dd23d34d9ab54a1f77cedc52` |
| x86_64-pc-windows-msvc object | `3b982ba03daeefd26dcbbb52b7d58690fe9bef9ed9376fa1d5cf14c963592f16` |
| aarch64-pc-windows-msvc object | `ed4a25a15d1570a1db94d98483928dc3b4f45334af7b3e37c7b792eaa50d75e8` |
| Cached Burst job | `626114300fefe2c032031ef042ff0050989a23d1b826c46ac98c035f3f3c4fb6` |
