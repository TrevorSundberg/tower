# Slot 12 Vulkan staging readback

Assignment `6a147ede-e672-4290-980c-f788e80113f7` is ready for rendering-manager review.
The one-commit bundle contains `53c0d291d98a2e0f0fcfba6506cc6b726ccab86e`,
tree `7453e9be811962a9f55343ec1465d3816a69ace2`. Its sole prerequisite
is the published single-tree SDK `b1db999ae7b5d77e9ec261a1f5d0b6f822db6b4b`
on `rendering/vulkan-sdk-64d213b2`. Bundle SHA-256 is
`400a8186b01086cc431d808783b58bf0964f4a738b1e535f0d2cb7b5ba10799f`
(8317 bytes). The first rebase pull encountered someone else's uncommitted
documentation on the shared main checkout. The work used main in a separate
local clone of the assigned revision. The final rebase there reported
up-to-date. Remote publication belongs to the manager.

The clear and counted consumers get a synchronous borrow of the visible bytes.
Only the shared operation can hand out that pointer. It installs a deferred
unmap immediately after successful map, then skips the consumer on invalidate
error. Raw and SDK clear copy exactly two 8-byte rows into the destination's
20-byte loan at offset 4, pitch 12. Counted capture checks two 40-byte staging
samples in place. Each sample supplies a 24-byte count/command and a 16-byte
tight image for a guarded 32-byte comparison. The two count records and two
guarded images give the 112-byte oracle. Each consumer has a concrete callback
type. Its context is the clear destination or the counted sample stride.
The four ordinary release paths and the enqueue/completion policy are intact.
See the commit's project journal entry for the allocation ownership, experiments,
measurements, source paths and instrumentation limits.

## Reproduce

From the extracted packet on slot 12, verify the manifest and rebuild the
parent and candidate in a new directory. The replay verifies the bundle,
selects the packaged compiler and resources of each revision, reproduces the
four ELF callers and DSO byte-for-byte, runs the eight device invocations
against the independent byte oracles, and builds and runs the standalone CPU
recording and submission control matrices. Its logged fresh run is in
`logs/replay`. Group `bin/before` and `bin/after` each has its own executable
inputs, shaders and libraries.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
export WORK=$(mktemp -d)/replay
bash commands/replay.sh /home/agent/projects/tower "$WORK"
```

The source repository supplied to replay may be any complete local Tower
repository containing the named parent. Slot 12 uses its existing Debian
12 sysroot in /tmp/tower12/sysroot, local LLVM 19.1.7 tools, GNU binutils,
Vulkan loader 1.3.239, Khronos validation and the NVIDIA ICD. glslang 12.0.0
and SPIRV-Tools 2023.1 reproduce the shaders. Other installations can set
TOWER_SDK_ROOT and PATH and select their ICD and layer paths in commands/env.sh.
Host, tool and SDK input identities are under build/. To rerun a single
device lane after replay, from the extracted packet in Bash:

```bash
tag=after
source commands/env.sh
cd "$app"
./raw 0
./clear_app
./counted counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv
./counted_app
```

For the complete traces and measurements, return to the extracted packet
directory and use the same WORK. The replay leaves WORK/src on the bundle
commit. Each command uses serial runs. Keep other profiling jobs off the device.

```bash
mkdir -p "$WORK/evidence"/{logs,profile,san}
for revision in before after; do
    bash commands/faults.sh "$revision"
    bash commands/alloc.sh "$revision"
    bash commands/interval.sh "$revision"
done
bash commands/two.sh
bash commands/profile.sh
bash commands/phases.sh
ulimit -c 0
bash commands/sanitizers.sh
```

The final sanitizer command returns nonzero on this host. It records separate
exit statuses for the full-process leak checks and TSan startup. Its five
ASan checks compare their complete stdout with their ordinary counterparts.
Use the Win64 build independently of the sanitizer command:

```bash
set -euo pipefail
tag=after
source commands/env.sh
mkdir -p "$WORK"/{deps,wtools}
(cd "$WORK/deps" && apt-get download gcc-mingw-w64-x86-64-posix-runtime gcc-mingw-w64-x86-64-posix lld-19 mingw-w64-x86-64-dev)
(cd "$WORK" && sha256sum -c -) < build/win-debs.sha256
for deb in "$WORK"/deps/*.deb; do dpkg-deb -x "$deb" "$WORK/wtools"; done
llvm-dlltool -m i386:x86-64 -d build/vulkan-1.def -l "$WORK/vulkan-1.lib"
bash commands/windows.sh before
bash commands/windows.sh after
bash commands/roots.sh
```

## Device and fault evidence

The real adapter was the discrete NVIDIA GeForce RTX 3090
`cd3d9791fe794e0b3ec29fc16b74d31c`, Vulkan 1.3.289, NVIDIA 565.57.01,
family 0 queue 0. All four normal callers completed their fence and
produced matched full stdout with zero validation warnings/errors. Both clears
matched `19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374`.
The 112 counted bytes matched
`a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
The count words are 0 and 1, the command is (3,1,0,0,0) for both, and
the clear and drawn RGBA8 pixels are 112233ff and 4080bfff respectively.
The oracle directory contains the two source files verified against Git
3dd5f11f (child of a580e70a) and expected bytes verified against packet
523ed590. Physical types 3, 4 and 5 have flags 0x6, 0xe and 0x7.
The real allocation selected flags 0x6. All host-visible types are coherent.

The standalone recording matrix verifies the exact device, memory, offset 0,
VK_WHOLE_SIZE and map flags 0, one invalidate range with null pNext, failure
return ordering, and the entire destination. On the real callers GDB resolves
the transfer-destination-only buffer, captures its bind and follows the same
allocation through its actual submit fence and the Vulkan loader boundary.
Both revisions ran seven modes at each of four entries (56 traces).

| Mode | Observation per entry |
| --- | --- |
| 0 | Successful real fence, map and unmap once, coherent memory, oracle matches. |
| 1 | Debugger removed COHERENT in the application’s memory-property copy. Successful map, whole-allocation invalidate, consumer and unmap, oracle matches. |
| 2 | Successful real fence, injected map −5, zero unmaps or publication. |
| 3 | Successful real map, injected invalidate −2, exactly one unmap, zero publication. |
| 4 | Real submit then wait −1, drain on the same queue, zero maps. |
| 5 | Submit −1, no fence wait, drain or map. |
| 6 | Real submit, wait −1, drain −2, both signed diagnostics flushed before SIGABRT, zero maps. |

The failure guard inspections read all 32 bytes of the still-live clear
destination directly. The counted checks observed zero comparison calls on
every failure and four on success. Each healthy/noncoherent-control GDB run
decoded its 32 or 112 output bytes and matched them against the independent
oracle. Noncoherent cache behavior on hardware remains unmeasured.
The separate two-queue check left queue 1 stalled until host release on all
12 runs. See results/*gdb*, results/*outcome* and results/two.*.

## Costs and coverage

Seven warm samples after one warmup alternated revision order, with one
process and one submitting thread. Process wall medians before → after
in seconds were raw clear 0.30 → 0.31, SDK clear 0.30 → 0.30, raw counted
0.31 → 0.31 and SDK counted 0.31 → 0.31. A separately compiled Tower
clock probe measured post-fence consumption through unmap at medians of
4.57 → 4.40, 3.91 → 3.95, 12.79 → 12.77 and 11.46 → 11.66 µs.
The samples overlap. profile/process.tsv contains the underlying values,
including user, system and peak RSS for the uninstrumented programs.
Both revisions made and freed 152 Tower bytes in two allocations in clear
and 3376 bytes in five allocations in counted. Peak live counted was 1752.
The device evidence predates the profiles, and each measured output matched.

Three warm compile samples after one warmup at one and four workers produced
identical binaries within each revision. In the larger SDK counted build
the one-worker wall median rose 1.26 → 1.33 s and the four-worker median
1.38 → 1.45 s. The compiler's `after` phase rose about 60 ms at one worker.
The host had an EPYC 7282, 16 cores / 32 logical and 15.36 CPU quota.
Raw compiler phase logs and byte-checked samples are in profile/.

AddressSanitizer passed both clears, both counted entries and the recording
failure matrix. The matrix enabled leak detection. Full raw Vulkan processes
reported 3511 bytes in eight allocations on both revisions with validation
layer frames. TSan failed before main on the container's personality call
(exit 139). Generated IR for the changed specialization or inlined check,
link maps and raw reports are in san/. Native Tower UBSan, real driver
faults and hardware noncoherent memory remain open.

All ELF import name sets match the parent, including the optional external
callers' published DSO calls. Shared Tower sources resolved inside the chosen
SDK root on both targets. Both PE forms cross-linked, retaining the two
published graphics DLL imports (shader creation and counted draw).
DSO, DLL and import library matched their parent bytes and 16 exports.
No Win64 execution or command-import qualification was performed by slot 12.
