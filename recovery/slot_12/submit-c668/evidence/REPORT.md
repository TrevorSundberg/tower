# Host 12 synchronous Vulkan queue retirement

Assignment c6689824-b5c5-42c0-a0c5-edcc01f9bddd. The local source bundle
advertises HEAD **860498afc61fe166fe8f3dffe1746e3f0664c514** and requires
**4bd679415e655a263062e6da5db33a310b80cf37**. A fresh repository seeded
with only that counted parent verified, fetched and built the bundle. A
second fetch and rebase check found the pinned counted ref still current.
Publication belongs to the rendering manager.

## Input history and scope

The Tower reader fetched refs/heads/rendering/vulkan-counted-raster-fb49e797
at 4bd679415e655a263062e6da5db33a310b80cf37 and
refs/heads/rendering/vulkan-rgba8-span24-9d4f7286 at
04cacddc0334a5636a80fe6c69cc938368f0700a. In an empty private repo on
main the source preparation was:

```bash
git checkout -B main origin/counted
git pull --rebase origin refs/heads/rendering/vulkan-counted-raster-fb49e797
git cherry-pick f018381351d1642a60758af49bd426d8a690cdbe 9d4f728686e415c38038f794354a96769ef7b876
```

The initial cherry-pick stopped for missing committer identity. Configuring
a local identity and running git cherry-pick --continue produced be046e8 and
c7e7783. The shaderless baseline passed at c7e7783; the counted compile
failed on unknown puts at counted_device.tower:29. Tower imports are direct.
The independent baseline repair **d817e45fc4e53e4a5e5a41a894af2099e2c14110**
preserves the counted device module's diagnostic interface using the shared
formatter and compatible libc declarations. Both ordinary baselines then
passed. The library/callers are at 07857fd4, tests at 61ab4ef6; the final
commit updates the contract and journal. The shader-module, feature-selection,
Windows and indexed draw implementation files were untouched. No manager
journal from the span branch was cherry-picked. The original checkout and
previous worktrees and jobs were preserved.

## Contract and runs

vk_submit_and_wait borrows one externally synchronized queue on the device,
one executable primary buffer, an unsignaled fence and everything referenced
by that buffer through return. It returns true only for successful submit
and successful fence wait. It logs the actual failing call and VkResult.
Submit host/device OOM means no new pending use. Submit device loss counts
as a submit for pending-state purposes. An ambiguous submit drains the
submitted queue. Fence device loss retires for cleanup. Other unsuccessful
fence waits drain that queue. Successful idle and idle reporting device loss
both allow cleanup and return failure. An indeterminate drain prints both
results and aborts without unwinding the owner.

The compiled contract is in scaffolding/library/graphics/vulkan/submit_and_wait.tower.
readback_v1.md contains the lifetime table and Khronos links. counted_draw.md
identifies the Draw counted contract at 7be8d020b07454789195427588712c72ee465637.
The Draw C clear oracle revision recorded by rendering is
36f61b4b312e41846742985bab4884f99f2c62ed. This reader has Tower only.
The Tower base a580e70af42e67d5309c4121737fa9e21652a9dd tree had no
filename matching rgba8 or readback. The checked span oracle SHA-256 is
b74c48a8da072dcd235efbcb06b2fe64f6f9ce588957e3b67d7fa7d1a5465e44.

| Entry | Actual check on RTX 3090 / NVIDIA 565.57.01, API 1.3.289 |
| --- | --- |
| readback_fixture 0 | One clear/store submit and signaled fence. Offset 4, pitch 12, loan 24, four 112233ff pixels, all guards. CPU marker accepted at 24 and 20; pitch 7, span 19 and source 263 refused without writes. |
| counted_fixture counted-core13 with the three checked SPIR-V files | One submit/fence. GPU counts 0 then 1, record (3,1,0,0,0) twice, four 112233ff then four 4080bfff, all guards. |

Each runner reported zero validation warnings/errors. Hardware and llvmpipe
(Mesa 22.3.6, LLVM 15.0.6) are separate logs. Before/after and final-bundle
replay logs match byte-for-byte per fixture and adapter. captures.sha256
identifies the actual binary count/record, guarded and active outputs from
those logs. All counted bytes also matched the previously accepted slot 12
captures. The tight clear and raster digests are f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88
and 048402e9c4d980772355b55651974f77b1eca456a62116b54bfce1871d725ff1.
The guarded digests are 19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374
and 4779274b5277e394849c8af2300b9eda87631c841dc55bcfcbb5669299293ab8.

## Failure evidence

Standalone Tower controls replace the loader's three typed symbols. CPU
state records S submit, W wait, D drain, C consume, R release. They verify
arguments and the complete sequence for success, both submit OOMs, submit
loss, unclassified submit failure, wait loss, wait OOM plus successful idle
or idle loss. The terminal child logged the original -1 and drain -2, then
received SIGABRT (134). checks.log and terminal.log are injected tests.

caller_probe.tower links against each ordinary entry object. With OOM
injected at submit, each released its fence and exited 1, without waiting
or mapping. With real submit and injected wait OOM, real queue idle retired
the signaled fence before cleanup; neither entry attempted map and both
exited 1. Each terminal child used a synthetic submit, injected wait/drain
failures and showed submit/wait/drain with no map or cleanup before abort.
The trace order, statuses, zero delivered warnings/errors on recoverable
failures, and fatal diagnostics are checked by caller-probe.sh.

two_queues.tower used two actual family-0 queues on the RTX 3090. Queue 1
submitted a wait for a future timeline value. Queue 0 submitted an empty
recorded buffer, and only its fence-wait result was injected. The production
queue drain returned, queue 0's fence was signaled, and queue 1 was still
pending. After a real host signal and drain, queue 1's fence was signaled.
Twelve additional trials passed. No real device loss or driver OOM occurred.
The normal ELF imports and the source-call inventory are in *.imports and
source-calls.txt. Both real binaries replaced vkDeviceWaitIdle with
vkQueueWaitIdle.

## Measurements and open checks

On the EPYC 7282, affinity 0–31 and 15.36 CPU quota, both revisions used the
same checked bootstrap and serial fresh GPU processes with validation. Five
paired, warm-file samples gave unchanged median wall times of 0.30 s clear
and 0.31 s counted. Median RSS (KiB) was 91540 to 91556 and 94616 to 94628.
runtime.time includes individual wall, user, system seconds, peak KiB and
exit. compile.time adds worker count (1 or 4) with three samples per setting
and byte-checked objects. The journal gives all medians. The frontend
bootstrap, target and profiler details are in environment.txt. No GPU timestamp,
device allocation total, hardware throughput or portable scaling claim.

LLVM 19 instrumented the changed function and native Tower runtime; maps
identify tower_allocate, the loader and sanitizer DSOs. Address-only ASan
passed both real GPU pixel runs. ASan+LSan retained 3511 bytes/8 allocations
for clear and 4075/14 for counted on both revisions with the validation
layer. Baseline and candidate GPU TSan startup failed at denied personality
(139), including three candidate retries for each entry. The standalone
ownership executable completed unfiltered ASan+LSan and TSan with exit 0.
Source-level Tower UBSan, noncoherent host memory and real hardware faults
remain open. The same two small fixtures were used for timing and instrumented
execution. Their results do not qualify the Draw Vulkan 1.4 profile or Windows.

## Reproduce

Use the extracted packet as E and a new build directory as OUT (both
absolute and exported). From a checkout containing the counted prerequisite,
run `bash "$E/replay.sh"`. That script verifies the packet manifest, uses
the bundle HEAD, verifies source hashes, compiles each ordinary fixture,
replays both ICDs, compares logs and stripped ELFs, then exercises the CPU,
caller and two-queue controls. Reproduction is host-12-specific. The exact
hardware commands, issued in the build directory, are:

```bash
./readback_fixture 0
./counted_fixture counted-core13 shaders/produce.comp.spv shaders/triangle.vert.spv shaders/color.frag.spv
```

host.env points at the existing private sysroot in /tmp/tower12 and the
three extracted extras in /tmp/submit-c668/tools. For a fresh Debian
bookworm amd64 host, prepare_host.sh uses deb-versions.txt and deb-sha256.txt
to populate a new /tmp/tower12. In a fresh extras directory, apt-get download
glslang-tools=12.0.0-2 spirv-tools=2023.1-2 time=1.9-0.2, check
extra-packages.sha256, and extract the three packages with dpkg-deb -x into
/tmp/submit-c668/tools. Provide the NVIDIA driver/device mounts and private
XDG runtime path, or adapt the transport paths to an equivalent SDK.
build_v1.sh, build.sh, compile-samples.sh, compare.sh, captures.sh,
instrument.sh, baseline-instrument.sh and tsan-retries.sh contain the exact
transport commands. compare.sh expects ROOT/before and ROOT/after; E and
TIMER identify the writable evidence dir and GNU time executable. The
instrumentation scripts record each program's actual status in *.exit,
including sanitizer failures. Use writable scratch copies for reruns.
The initial unversioned nm lookup failed, then llvm-nm-19 supplied ELF
imports. An early standalone test failed to compile with module-level
mutable state; the final test carries that state in borrowed handle slots.

Whole-file replay hashes differed across checkout paths. llvm-strings-19
identified the work/replay absolute path on the module-qualified internal
readback_number symbol. Both stripped ELFs matched byte-for-byte; the
runtime object and SPIR-V files also matched. Both original whole-ELF
hash sets, symbol diffs and stripped hashes are included. The final
ordinary comparisons executed the unstripped binaries.
