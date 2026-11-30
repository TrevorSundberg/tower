# Slot 12 RGBA8 format query

| Input or output | Git revision or SHA-256 |
| --- | --- |
| Candidate HEAD, single commit in format.bundle | `c04f0ec8370d3cce3549214551cc90b7f78ab74e` |
| Exact parent, SDK including the accepted Win64 journal | `d5b5de138311d0f222e3c8b21c5d2a23cc76e523` |
| Candidate tree | `12a81e3999ab1f5b84ffff39c6af445172f08517` |
| Assigned SDK source | `2c6d3db36feaa21176a523ac101149787ec038db` |
| Sealed queue-family implementation | `42a5e483ece33b22647a4eab39f4f41bacfa7fc6` |
| Queue-family archive from 621e9941-f584-4ea0-a659-8a687095645a | `4058baa219e12e34996a00b676500b7b6e65ed59f7b6dc887f1918ccb39fb38d` |
| Bundle | `ecd8c0b24f44030b28298569343a3ac066171ffdf4c6fa31eaa07e82d952b1a6` |

The clear and counted openers now share the internal RGBA8 format query.
Strict counted mode retains its early return. The public preflight's depth,
mip-level and array-layer conditions would reject successful recorder
inputs. Its exported implementation and ABI are unchanged.

The initial shared checkout pull refused to rebase an existing modification.
The worker fetched the published SDK into an independent local main and
preserved the shared checkout. Fetching from the shared partial clone
failed on a promised blob. Fetching the same commit from the authorized
Tower reader succeeded. The intervening Win64 receipt is the candidate's
direct parent. Rendering owns publication. HEAD, PARENT, TREE and
CHANGED_FILES are machine-readable. EXECUTABLES.sha256 includes the four
Win64 cross-links and inputs/predecessor.sha256 identifies all sealed
predecessor executables.

## Reproduce

Verify the archive against its neighboring digest, unpack it and run:

```bash
sha256sum --quiet -c SHA256SUMS
bash commands/replay.sh "$TOWER_READER" "$NEW_DIRECTORY" "$SEALED_621E9941_ARCHIVE"
```

Use an authorized reader containing the published parent and the original
fixture commit, a new directory, the pinned slot 12 tool paths in
commands/env.sh, and the NVIDIA device for exact hardware output comparison.
WIN_DEB_CACHE can point to the verified Debian packages in the slot cache.
The optional measurement command below runs the profiles and sanitizer
matrix after replay. Its aggregate exit is nonzero on this configuration.

```bash
WORK="$NEW_DIRECTORY" bash commands/measure.sh
```

## Recorded outcomes

| Entry and arguments | Observed status and output |
| --- | --- |
| `./raw 0`, `./clear_app` | 0 each, 32 guarded bytes including two rows of 112233ff pixels |
| `./counted counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv`, `./counted_app` | 0 each, 112 bytes comprising two 24-byte producer records and two guarded 32-byte images |
| `./sdk_fixture counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv` | 0, same 112 bytes |
| Same sdk_fixture argv with `--external-layer` | 0 under the implicit layer. Forced enablement reported two loader warnings and exit 1. Both returned the expected bytes |
| `./raw 1`, `./counted draw14`, `./sdk_fixture draw14` | 1 each, device index unavailable or device API below Vulkan 1.4 |
| `./selection` on candidate and identical extended recorder on parent | 0 each. Full transcript identical. The original 21-case prefix matches the sealed archive. Six extent/sample refusals and two signed format errors each stop after exactly one format query |
| `./selection --deny-family-list` under the recorded allocation interposition | 0, expected refusal at family list allocation |
| Five entries with injected allocation, device-create or format-query refusal | 1 each. Both original fault sequences match sealed ownership. The new -11 trial checks the query arguments, clobbers the temporary, prohibits subsequent feature/family/device/queue calls and observes messenger then instance release |
| Five entries with normal or injected post-device release | 0 or 1 respectively. Device then messenger then instance released, matching the predecessor |
| Mesa llvmpipe, all five default successful routes on both revisions | 0 each, signaled fence and the same guarded bytes, zero validation warnings or errors |
| Clean Win64 cross-links | Five SDK imports or two in the control, each with Tower and CRT startup. Windows execution belongs to slot 11 |

The RTX 3090 ran NVIDIA 565.57.01, Vulkan 1.3.289, physical device/family/queue
0/0/0. All successful hardware routes signaled and counted zero validation
warnings or errors. The guarded clear and counted streams have SHA-256
19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374
and a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6.
The physical device accepted this RGBA8 query. Only the recorder and
debugger injected format refusals. Mesa 22.3.6 (LLVM 15.0.6) was the
separate software reference.

## Measurements and instrumentation

One EPYC 7282 host, 32 logical CPUs, cgroup quota 15.36 CPUs, LLVM 19.
Seven interleaved warm process pairs followed an initial pair. Wall
medians stayed at 0.30 s for clear and 0.31 s for counted and the
successful argument routes. profile/process.tsv and profile/routes.tsv
contain wall/user/system seconds and peak KiB for every sample.
profile/setup.tsv times just the successful format query and predicate in
ns. The before and after ranges overlap in each route. One- and four-job
compilations of the raw object and packaged counted application checked
their outputs at each sample. Clear used 152 bytes in two Tower grants,
144 peak live. Counted used 3,376 in five, 1,752 peak live. Each ended
at zero. The extended recorder's 31 grants totaled 1,120 bytes, 120 peak
live, zero outstanding.

ASan reproduced the clean recorder with leak checks enabled and the hardware
outputs with leak checks disabled. Full raw leak detection reported 3,511
bytes in eight allocations on both revisions with validation-layer stacks.
Isolated recorder TSan passed after 17 startup failures. The four-thread
stress completed eight 29-case passes per thread after one startup failure.
The raw driver runs reached main and faulted in a thread on both revisions.
The direct raw TSan attempt exited 139 during runtime startup. Source-level
Tower UBSan is unavailable. Link maps, optimized instrumented functions,
diagnostics, attempt logs and process statuses are in san/ and logs/.

The first recorder compile needed a complete match and the supported foreach
syntax. The first Mesa output check expected the raw entry's fence label
from SDK clear. Its log and nonzero harness status are retained. The
corrected check exercises all five entries on each revision.

The fresh bundle replay exited 0 from candidate HEAD and reproduced all
13 entries in EXECUTABLES.sha256. It also reproduced the CPU recorder
transcript, checksummed shaders and GPU bytes. logs/clean-replay contains
the full invoked build and check commands. clean-replay/logs and
clean-replay/results retain child argv, exit files, output, allocations and
ownership traces. The normalized ownership comparisons against the sealed
predecessor also passed in the original and fresh run. Source and binary
qualification are local to slot 12. The original shared main and its
pre-existing documentation edit were left in place.
