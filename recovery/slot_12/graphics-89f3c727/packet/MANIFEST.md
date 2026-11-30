# Host 12 Linux Vulkan shared planner

Job `89f3c727-312d-485b-839f-4f8670138806`. Local reviewed source candidate
`2b7a733c4cc4e199f4f104b67b0eb9a3bd66fc7d`, tree
`adfcc7a4c3265e69cc69ef8fbe158bf3ed86f101`. The 24,393-byte bounded bundle
advertises HEAD and refs/jobs/89f3c727-312d-485b-839f-4f8670138806. SHA-256
`cca36322602022ff6e2052591d6d38749b13541c51e2a538b7e0a8be6104a5fe`.
The bundle verifier lists 92f70929 and its ancestor 8edf50ba as prerequisites.

## Inputs, product and ownership

| Input or output | Identity |
| --- | --- |
| Tested twelve-entry source | 92f70929f26712511a0485a7c0a977c850b1871f, from the previous local job a3a243ec. Its original indexed packet is under inputs. |
| Twelve-entry shared library | 14,976 bytes, SHA-256 652949ebd1103e806b1e55ad5528a7b7b07bb0d338091bf0f62cec6254496ed6 |
| Twelve-entry preflight object | 1,192 bytes, SHA-256 37b926d98ee6c2dd66785e7f9e4c0d005990690bc235257df5fdf2895f3f1ebf |
| Published predecessor receipts | 73f49979 preserves the eleven-entry Draw shipping merge. 1a33b0ec and 3650b90c preserve Draw's twelve-entry constructor evidence. 3650b90c2e0eb00f7620394caa54e46e9955c64f is the immediate parent. All three changes affect documentation. |
| Tested standalone | rendering/vulkan-image-allocation-plan-a66f0252 at 26efb7bb7d06da8ccd6748c283a8e5eae07c40e4, core 0647ddc086ab7dd0636c23593e63cabc8745e54e. The provider, header and retained cases are byte-identical. The later 552485ac Draw recording receipt accompanies the contract. |
| Standalone planner object | 1,088-byte Linux x86-64 relocatable ELF, SHA-256 2884c8ad19d32dfd05dcb60e3be560599de85e8b724cff1742f54e5246d3ad80. The old packet also retains the raw and Tower recording controls. |
| Five-texture fixture | b68b1835c9c24171222eab85a695a77835c23e54. Its retained Linux owner receives the standalone source-plan patch. Only the five sampled sources transfer to that path. |
| Thirteen-entry release | release/libtower_graphics.so, 15,120 bytes, SHA-256 6816c2282148a963f832409a8a2553663e48d7fc748b3f6a7877c59d97e40bca |
| SDK/compiler | Linux x64 pinned towerc SHA-256 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896. Clang and LLVM 19.1.7, GNU ld 2.40. toolchain.sha256 and native-tools.sha256 identify the binaries, SDK, ICD and validation layer. |

The library build uses `towerc --library --jobs 1 --foundation scaffolding/foundation.tower`
for each unit and GNU ld with `-shared --hash-style=both -z defs -z noexecstack -soname libtower_graphics.so`.
The runtime dependencies consist of libvulkan.so.1. The audited link reproduced the
normal build and all ten prior objects. The eleven provider units have thirteen
dynamic exports. The application links its actual C header call sites with Clang's
normal linker driver and one -ltower_graphics. The repository recipe is
scaffolding/library/graphics/vulkan/linux_checks/build_plan_clients.sh. GNU --wrap
only applies at its own link. The executable observation shim exposes the
retained requirements recorder to the DSO and forwards the void query to the
next definition. The GPU comparison uses the same observer in all three routes.

Tower owns the provider, release, synthetic owner, recorded fixture inputs
and lifetime verifiers. Draw owns shipping constructors, performance and
adoption. This job prepared a local handoff. The manager owns publication.
The initial shared checkout's dirty readback_v1.md edit and seven unpublished
commits at 9d4f7286 were preserved. The initial rebase and the post-interruption
attempt both refused the dirty tree. Local work used a fresh checkout on main.
A full-history fetch from the partial local reader failed on a promisor blob.
Exact Git blob reads supplied the implementation and later direct reads of the
authorized rendering refs supplied the published ancestry. Comparing the first
final rebase with the intended tree caught a flattened documentation merge.
The integration uses the original published merge and later twelve-entry receipts.
The corrected pull reported main up to date. See commits, bundle-verify,
results/flattened-receipt.diff and results/verified-parent-pull.log.

## Device, CPU and ABI results

The API selected the discrete NVIDIA GeForce RTX 3090, physical device 0,
UUID cd3d9791fe794e0b3ec29fc16b74d31c, Vulkan 1.3.289, NVIDIA 565.57.01,
graphics family 0, queue 0. On each successful process, all five plans made
one void requirements query using the watched image and device. Mask 3,
alignment 1024 and the six-type table selected type 1. Sizes in order were
25,165,824, 569,856, 569,856, 1,572,864 and 32,768. The caller passed the
returned descriptor to allocation, accounted the full size after success,
and bound at offset zero. Count, handles, index, signed results and byte
accounting were checked at the real loader boundary. The provider object
imports only the requirements query and uses stack storage.

Raw SDK + twelve, standalone object + twelve and the thirteen-entry DSO
each reproduced all 103,158,144 guarded bytes, SHA-256
`140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b`.
The Tower verifier checked five upload retirements, sixteen sampled reads
and 189 lifetime events. SDK image and view verifiers checked ten image/view
pairs, including the five readback targets. All ordinary runs counted zero
validation warnings/errors. Combined-trace bindings show preflight, create,
plan and view loading from the same DSO in one live process. The separate
2×2 CPU oracle and row-copy source hashes matched the earlier reviewed
3dd5f11f fixture. See the previous packet's clean-results/rgba8.log for that
execution. Its known active hash is f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88.

Nine recorded CPU rows per route matched the prior raw SDK rows byte for byte,
SHA-256 ed6ced81bad6a066292e87b29a78d55630920d2fa4594d69870ffc202ad303e2.
Every case checked table/output guards, and each refusal preserved the full
output slot. Wide size was 4,294,983,680. An empty table still queried once
and exited the live owner before allocation. Allocation −2 stopped before
accounting and bind. Bind −2 followed successful allocation and accounting of
25,165,824 bytes. All nine hardware fault processes exited 1 and wrote zero
pixels. The Tower cleanup reader consumed the seven ordered events from each
and matched the released image and memory slot on the original device.

The original sdk-all, sdk-all-clang-driver and sdk-new binaries passed with
both DSOs. The all-entry clients dynamically resolved all twelve old names
and retained all fifteen expected rows. The original device-new binary also
passed with the new DSO. Linking the new client with the twelve-entry DSO
exited 1, and forcing eager binding of the already linked client against the
old DSO exited 127. Both diagnostics identify the absent planner symbol.

## Timing and instrumentation

EPYC 7282, 16 physical cores/32 threads, affinity 0–31, quota 15.36 CPUs.
One caller and one Vulkan queue per fresh process. Each route had a trace
warmup followed by three warm-file samples in rotating order. Timing files
contain monotonic wall ns, user and system microseconds and peak RSS KiB.
The CPU workloads each verified nine cases 100,000 times. Median process wall
times were 54.74 / 50.01 / 51.23 ms for raw / standalone / combined. For the
full checked hardware fixture the medians were 2.201 / 2.064 / 2.087 s.
Build-twelve and build-thirteen took 3.363 s and 3.693 s respectively.
The journal records CPU/RSS ranges and all three samples. These process
measurements include observation and capture.

All eleven Tower providers and the owner were compiled under LLVM ASan and
TSan. The C boundary had ASan/UBSan or TSan/UBSan. The planner IR shows
instrumentation. The maps identify fixture runtime.o, the sanitizer
runtime, libc allocation and four recording pthreads. Both CPU sanitizer
suites passed 36 rows. CPU TSan required 13 startup retries. GPU ASan passed
without leak detection with the guarded bytes and lifetime checks. With
synchronization validation plus leak detection, LSan exited 1 reporting
4,187 bytes in 15 allocations. Core validation alone passed with leak
detection enabled and matching capture and lifetime checks. Leak ownership
remains open. GPU TSan exited 139 on 21 restricted-personality startups,
then 66 at a nested sanitizer SEGV on attempt 22 before a completed device
test. GPU, driver, layer and frozen binary observers are outside compiler
instrumentation. No race or leak clearance is claimed for them.

## Raw archive index

| Location | Contents |
| --- | --- |
| HEAD, tree, commits, bundle-heads, bundle-verify, diffstat, source-blobs | Bounded Git inputs, resulting tree and source inventory |
| inputs/, input-packets.sha256 | The original indexed predecessor and standalone packets with independent identities |
| release/, release.sha256 | Shipped DSO, eleven object files, SDK headers and executable controls |
| maps/, results/elf/, results/client-build.log | Exact links, C relocations, provider disassembly, symbol inventory, ELF dumps and audited object hashes |
| results/compat/, results/cpu/ | Old-binary comparisons, deliberate link/load failures, nine rows, CPU timings and statuses |
| results/{raw,standalone,combined}-{trace,1,2,3}/ | GPU stdout, time/exit, query/image/view/upload streams, binary events, verifier outputs and full-capture digests. Each trace directory includes compressed guarded pixels and runtime bindings. |
| results/*-{EMPTY_PLAN,FAIL_PLAN_ALLOC,FAIL_PLAN_BIND}/ | Per-route fault/accounting traces, signed status and teardown checks |
| results/legacy-trace/ | Unmodified twelve-entry hardware binary running against the new release |
| results/address/, results/thread/ | Instrumented maps, IR hooks, pthread recording and GPU attempts with distinct stdout and exit codes |
| results/first-*, results/build-twelve-launch.*, results/first-final-pull.log | Initial timer launch, glibc binding filter, offline verifier compile error and Git reconciliation history |
| results/clean-replay.log, clean-results/ | Final bundle import and clean release/header-client replay with ordinary hardware checks |
| *.sh, failure_release.tower, threads.tower, host.env, results/host | Commands, checked host ABI, test-only helper sources and hardware inventory |

## Replay

Use a local Tower Git reader containing 8edf50ba4dd8902c4ae6a8de23c5c987776873d3
and b68b1835c9c24171222eab85a695a77835c23e54 with the prepared host-12
SDK and ICD in host.env. The script imports the original preflight bundle
first, then the bounded thirteen-entry bundle. Allow 1 GiB for work products.
Run from the extracted packet, using a fresh absolute work path.

```bash
sha256sum --quiet -c SHA256SUMS
bash replay.sh /path/to/local/Tower /new/work ordinary
```

For the shorter final-bundle check, use `smoke` as the last argument.
It rebuilds both releases and all three clients, verifies the ELF,
executes the CPU, old-caller and mismatch checks, then checks combined-route
hardware capture, lifetimes and actual DSO resolution. To reproduce the
sanitizer results on that build, run each pair separately and preserve exits.

```bash
export WORK=/new/work RESULTS=/new/work/results
export TWELVE_PACKET=$WORK/previous PLAN_PACKET=$WORK/standalone
bash instrument.sh
bash san_run.sh address cpu
bash san_run.sh thread cpu
bash san_run.sh address gpu
bash san_run.sh address leaks
bash san_run.sh thread gpu
bash core_validation.sh
```

The clean smoke replay exited 0 at 2b7a733c. Both libraries matched their
original digests. From the bundled revision the rebuilt recording client
again matched the nine rows, and the GPU client resolved all four operations
from the same DSO. Its compressed capture compared byte for byte with the
original combined-route trace. The final source checkout was clean.
