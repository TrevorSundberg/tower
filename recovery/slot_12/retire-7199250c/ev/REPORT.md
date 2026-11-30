# Slot 12 counted queue retirement

Assignment 7199250c-13c7-44a1-865a-c5ead3bfb257. Tested local commit
`3f05a9e31cd40c4b24690f1db1d91819dafbf5a1`, tree
`a9d7fbead6e54b6842dc19764f93befa6e29dbc5`. The only Git bundle prerequisite
is the published rendering SDK `ea88e0009af4eec24cd64db9d784f843e1413ccc`.
Bundle SHA-256 is `0f7d91917cc41b692c02b8f4ba604a1b8bb52e886d57d48ad22ba73a6dae0f0b`.

The initial rebase in the registered checkout stopped on a pre-existing
unstaged readback_v1.md. That checkout also had seven local commits. Work
used an independent local main seeded from the public HTTPS SDK ref. The
final pull/rebase found the specified SDK parent current. The worker pushed
no refs. The Win64 build belongs to slot 11. Its inputs, recipe, DSO
exports, public submit ABI and both CountedCalls tables are preserved.

## Get the tested source

From the extracted packet in Bash, set `packet=$PWD`, then run:

```bash
sha256sum -c SHA256SUMS
sha256sum -c BUNDLE_SHA256
git init -b main review
cd review
git remote add origin https://github.com/TrevorSundberg/tower
git fetch --depth=1 --filter=blob:none origin refs/heads/rendering/vulkan-sdk-64d213b2
git bundle verify "$packet/counted-retirement.bundle"
git fetch "$packet/counted-retirement.bundle" HEAD
git reset --hard FETCH_HEAD
test "$(git rev-parse HEAD)" = 3f05a9e31cd40c4b24690f1db1d91819dafbf5a1
```

Run the committed raw and external build recipes in
`scaffolding/library/graphics/vulkan/counted_draw.md`. The command blocks
are also in commands/documented-raw.sh and commands/documented-typed.sh.
Commands and expanded argument vectors for a clean replay are in
commands/replay.sh and logs/replay. A fresh repository with only the public
parent verified the bounded bundle and rebuilt identical raw and typed ELFs,
DSO and shaders. The raw recipe prints its three absolute shader filenames.
Re-running it with the original relative arguments reproduced stdout
byte-for-byte. The first comparator and its paths are in logs/replay-first.

Ordinary executable argv, from the directory containing the three shaders:

```bash
"$packet/bin/raw" counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv
LD_LIBRARY_PATH="$packet/bin:${LD_LIBRARY_PATH:-}" "$packet/bin/counted_app"
"$packet/bin/raw" draw14
```

The first two exited 0 on hardware and software. On the RTX 3090 the third
exited 1 with the Vulkan 1.4 admission diagnostic. See commands/env.sh for
the exact ICD, layer, sysroot, library paths and slot tool configuration.
glslangValidator 12.0.0 and SPIRV-Tools 2023.1 targeted Vulkan 1.1 for the
three digest-checked control shaders. Packaged towerc SHA-256 is
`7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896`.

## Integration results

Both callers still submit the prepared batch exactly once through their
selected function. The completion helper takes its signed result. Its
only successful return follows a signaled fence. Returning failures never
map staging. Immediate cleanup follows submit OOM or fence wait loss.
Indeterminate submit failures and other wait failures drain the same queue.
A drain error other than loss flushes the original and drain diagnostics
then aborts with caller-owned objects live. The two independent clear paths
still have their original error policies. The journal records their ownership
and Win64 input overlap.

On device 0, RTX 3090, 10de:2204, NVIDIA 565.57.01, API 1.3.289, queue 0
of family 0, each ordinary entry returned exactly 112 oracle bytes, SHA-256
`a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
Both count/command prefixes, four clear pixels, four raster pixels and
all guards matched. The ordinary success traces dumped the coherent mapped
staging bytes and each comparison buffer. Khronos synchronization validation
counted zero warnings/errors after teardown. trace/chain and the typed
recover log show the actual caller → SDK → loader submit, with identical
queue, VkSubmitInfo and fence at both boundaries.

For each ordinary entry, logs/{raw,counted_app}.recover separates real
loader submit return 0, injected wait −1, real drain return 0 on the same
queue, and fence/pool/image/buffer/pipeline/memory/device releases. The
debugger rejected any map or device-wide wait. Both processes returned 1
with zero validation messages. Other runs injected both submit OOMs, −4
and −13 before the loader executed. OOM skipped wait and drain. −4 and
−13 drained without waiting on their fences. The terminal traces injected
a second failure after both a submit error and a wait error. They stopped
on SIGABRT before release. Separate native runs with wait and drain
interposed confirmed status 134 for each real-submit caller. No driver
loss or driver OOM was observed.

## Controls and measurements

The new typed matrix retains the reviewed nine returning sequences and
one terminal child. Its arguments, event order, live loans, return values
and signed diagnostics are in commands/matrix.sh and logs/{checks,terminal}.
The reference experiment is reproduced in provenance/two_queues.reference.tower.
Its adaptation in commands/two_queues.tower calls the current SDK and
completion helper. In twelve runs queue 0 completed recovery while queue
1's fence remained pending until its timeline semaphore was signaled.
Only the fence wait was injected. See logs/two.* and trace/two.map.
The recording matrix and two-queue experiment are controls. Integration
uses the ordinary counted executables in bin/.

Separate software runs on llvmpipe (LLVM 15.0.6, Mesa 22.3.6, API 1.3.230,
family/queue 0/0) matched the same bytes, signaled the fence and reported
zero validation messages. The raw clear and CPU short-buffer controls
passed. Suppressing the second draw in the typed hardware run failed the
pixel oracle. oracle/reference.112 is reconstructed from the historical
reference's checksummed observed bytes. oracle/pass.guarded.bin is the
independent expected array from the accepted Linux application fixture.

All profile samples are new to this assignment. One submitting thread,
one queue, EPYC 7282 16 cores/32 logical CPUs, quota 15.36. Five warm
process measurements after one warmup per binary, alternating order,
yielded 0.31 s median wall for all four binaries (raw/typed, before/after).
The journal records CPU, peak RSS and paired one/four-worker build samples.
The raw samples, flags, checked outputs and environment are in profile/,
logs/profile and logs/start. Five Tower allocations per application were
freed at the same five addresses.

Release-DSO runs with address-instrumented raw and typed application IR
passed success and wait-error recovery. The recording matrix also passed
with leak detection enabled. Full GPU LSan reported 4,023 bytes in 12
allocations, reproduced on the parent and both release ELFs under the
same interposer. Its resident validation-layer stacks are in san/*leaks.log.
TSan failed at startup with status 139. UBSan for Tower IR, actual driver
OOM/loss, noncoherent staging and Win64 execution remain open. The
journal and logs/first-gdb, logs/first-terminal, logs/terminal-continue,
and san/matrix-first record the debugger and sanitizer harness failures.

commands/ contains shell/GDB invocation files and the Tower ABI probes.
logs/ records stdout, stderr or expanded commands; trace/ contains ELF
inspection, loader bindings and memory dumps. The provenance directory
contains frozen depfiles, tool/input hashes, reviewed reference sources
and the exact source patch. The commit journal carries the durable
measurements and scope. The rendering manager owns publication.
