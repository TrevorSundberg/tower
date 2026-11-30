# Slot 12 Vulkan queue-family recovery

Assignment `621e9941-f584-4ea0-a659-8a687095645a` recovered the uncommitted
Tower sources, executable products and measurements from
`/tmp/queue-0dd7618b`. Review checkout: `/tmp/queue-621e9941/src`.
The manager owns public integration. All commits for this return are local.

| Git object or input | Identity |
| --- | --- |
| Implementation, advertised as HEAD in device.bundle | `42a5e483ece33b22647a4eab39f4f41bacfa7fc6` |
| Direct parent, public rendering SDK | `1c8b1e52586459b05c98d44600ceae283ea03929` |
| Implementation tree | `c4afbfb575c6229575f8a5c9da3d58ff02a436df` |
| Assigned SDK | `9aaf350ec8d7b364e2e31e49a7d7b7cbe9237016` |
| Physical-selection implementation | `1da5ecafa6ab25cfb089dc8f4e3e398fe9cb1b93` |
| Preserved Win64 receipt | `576d0221650a94884debe3a83319587250c6da21` |
| Accepted binary and result packet SHA-256 | `cacb66d02ad64be027d1578fd226ce0a99a5ab4cc9ab7daa93b0f95dab546a0e` |
| One-commit bundle SHA-256 | `0c0d1eb0e661f93afdc75c4c4a00499a413be773817729592313decef0b79ecf` |

The recovered checkout was on the assigned SDK. Its three measured Tower
files are byte-identical to the candidate. The direct parent adds two
documentation commits to that SDK. Only these four files change in the
implementation commit.

- `scaffolding/library/graphics/vulkan/readback_device.tower`
- `scaffolding/library/graphics/vulkan/counted_device.tower`
- `scaffolding/library/graphics/vulkan/physical_selection_checks.tower`
- `docs/temporal-opcode-research-journal.md`

On a failed create, a handle written by the driver remains private to
the create call. The caller can release its instance and messenger safely.
On success the helper returns one queue at index zero from the first
nonempty family matching the caller's complete mask. The recorder chose
families 2 and 3 for clear and counted and checked the caller's live
physical device, priority 1.0, enable chain and returned memory table.

## Clean replay

First verify the downloaded archive against its separate digest. In the
unpacked archive run the commands below. The replay needs the slot SDK and
tools recorded in `commands/env.sh`, `build/tools.sha256`, the same RTX
for the full hardware transcript comparison, an authorized Tower reader,
and the accepted ad26bc7b archive. Supply a new empty destination path
that does not yet exist. The optional WIN_DEB_CACHE points to a directory
of the four matching MinGW/LLD Debian packages.

```bash
sha256sum --quiet -c SHA256SUMS
bash commands/replay.sh "$TOWER_READER" "$NEW_DIR" "$ACCEPTED_AD26BC7B_ARCHIVE"
```

The replay fetches the published parent, verifies its ancestry and Tower
inputs, then fetches HEAD from the bounded bundle. It verifies the commit,
its parent, tree and changed files. It checks the pinned independent fixture
sources at 3dd5f11f (parent a580e70a), the 349-entry baseline manifest and
tool hashes. It executes the sealed before programs, builds the candidate
in a clean checkout and compares the production, recorder and Win64
outputs. `logs/clean-replay` contains the full replay command trace.
`logs/export-check` also checks a separate Git archive of the candidate
byte for byte against the assigned SDK export with its intervening
documentation and candidate patches applied. Both checks exited 0.

The original paired measurements, inputs, argument traces and process
statuses are in `profile/`, `oracle/`, `inputs/`, `logs/`, `results/`
and `PROCESS_STATUS.tsv`. The fresh verification has separate transcripts
in `clean-replay/`. `logs/sanitizer-input-verification` compares the six
clean optimized LLVM inputs with the recovered sanitizer build inputs.
All six matched. The optional `WORK="$NEW_DIR" bash commands/measure.sh`
repeats the profiles and sanitizer matrix. The retained sanitizer failures
give the measurement script a nonzero overall status on this configuration.

## Observed process outcomes

| Entry or experiment | Actual arguments or configuration | Outcome |
| --- | --- | --- |
| Raw clear | `./raw 0` | 0 |
| SDK clear | `./clear_app` | 0 |
| Raw counted | `./counted counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv` | 0 |
| SDK counted | `./counted_app` | 0 |
| Argument fixture | `./sdk_fixture counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv` | 0 |
| Argument fixture, implicit layer | Same argv with final `--external-layer` | 0 |
| Argument fixture, forced layer | Same external argv with `VK_LOADER_LAYERS_ENABLE=VK_LAYER_KHRONOS_validation` | 1, two expected warnings |
| Normal refusals | `./raw 1`, `./counted draw14`, `./sdk_fixture draw14` | 1 each |
| Queue recorder | `./selection` | 0 on candidate. With the same test the predecessor exits 3 on clobbered output |
| Recorder allocation fault | `./selection --deny-family-list` under the recorded allocation interposition | 0, denial and cleanup observed |
| Application faults | Inject family-list allocation refusal or create returning -7 after writing 0xBAD, five applications per fault | 1 in all ten. Messenger then instance released, no downstream queue lookup, memory read or device destroy |
| Successful/post-create cleanup | Five applications at each disposition | 0/1, acquired device released before messenger and instance |
| ASan | Isolated recorder with leak detection, four GPU paths and argument fixture address checks | Recorder and normal routes passed. Forced route reproduced exit 1. Raw full-process LSan exited 1 on both with 3,511 bytes in eight allocations |
| TSan | Recorder, four pthreads × eight 21-case runs, raw driver before and after | Recorder and threaded recorder exited 0. Raw direct attempt returned 139 at startup. Both debugger-controlled raw revisions reached main and faulted in the driver thread. Two before attempts also failed at startup |
| Sanitizer suite scripts | sanitizers / args-asan / tsan-control / selection-threads | 1 / 0 / 1 / 0. Tower source-level UBSan unavailable |
| Clean qualification, source export, sanitizer-input check | Exact candidate and matched input hashes | 0 each |

The hardware was a discrete NVIDIA GeForce RTX 3090, Vulkan 1.3.289,
driver 565.57.01, UUID cd3d9791fe794e0b3ec29fc16b74d31c.
Physical family/index were 0/0. All successful GPU paths signaled their
fences. The full guarded 32-byte clear stream had SHA-256
`19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374`.
The 112-byte counted stream had SHA-256
`a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
Both matched the independent layout oracle and the accepted packet.
Only the recorder exercised multiple families. The create and allocation
failures above were injected.

On this AMD EPYC 7282, 32 logical CPUs with quota 15.36, the timed paths
used one application process at a time. The measurements used one initial
sample and seven warm pairs in alternating order. Wall medians across the
four entries were 0.30–0.31 s after and 0.31 s before. See
`profile/warm-medians.txt` for per-entry wall, CPU and peak RSS and
`profile/setup.tsv` for the family-query through queue-report interval.
Clear had two Tower allocations, 152 bytes cumulative and 144 peak live.
Counted and the argument fixture had five allocations, 3,376 bytes cumulative
and 1,752 peak live. Each ended at zero on both revisions. The recorder
tracked 23 allocations and frees, 992 bytes cumulative and 120 peak live.
One- and four-job compiler checks and operation-level measurements remain
separate from these process times.

| Rebuilt PE | SDK imports | SHA-256 |
| --- | ---: | --- |
| bin/counted.exe, Tower startup | 5 | da1b7795c2163028f79ae9aa297dc81e5399bcf17f1f12526cefceb54c4ae78c |
| bin/caller.exe, CRT startup | 5 | b6d759d0576d62767ea3524946669eae5fcb57b51855519bd74a5e61458b25b3 |
| bin/control/counted.exe, Tower startup | 2 | f20b726416c244f4abc4ecbc795090bdd8c8d87ddaea9ebaa266c24530afed14 |
| bin/control/caller.exe, CRT startup | 2 | 6544ed3068888ff3222ed7fc197917a5373e17fff373771b9c46959ef87f1f9f |

The replay reproduced all 13 entries in EXECUTABLES.sha256. The shared
library, DLL, import library, public Linux exports and PE SDK imports match
the predecessor. Slot 11 owns separate Win64 execution qualification.
