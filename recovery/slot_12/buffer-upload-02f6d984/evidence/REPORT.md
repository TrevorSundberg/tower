# Host 12 staged buffer recorder calibration

Assignment `02f6d984-af93-43f1-ac69-b7eea816b045`. The offline base is
`44f2cdf6d29e20f00b8d0ead7c1bfec721c46933` and the reviewed fixture is
`scaffolding/library/graphics/vulkan/command_finish_upload.tower`. The source
bundle requires that base. See commits.txt for all three local commits and
source-blobs.txt for the Vulkan library inputs. The shared project checkout
has a pre-existing readback_v1.md edit and stayed untouched. Work used an
offline main checkout with the complete worker-owned local object database.

**Production blocker.** The assignment identifies Draw 30b66f59 draw.c:1892
and 94f2d31e draw.c:1954 and the TRANSFER/TRANSFER_WRITE to
ALL_COMMANDS/MEMORY_READ scopes. The supplied handoff for the previous
finish entry omits the copy offsets, size type and bounds, count/pointer
arguments and exact barrier descriptor, applicable guards and return policy
of the staged recording boundary. The manager requested that exact contract
before public ABI adoption. None was delivered to this worker at packet
freeze. There is no matching recorder in the offline Tower tree. The
existing catalog has the handles, VkBufferCopy, both Vulkan calls, a
complete VkBufferMemoryBarrier and a placeholder VkMemoryBarrier. This
packet exposes no production entry. All executions are isolated fixtures.

## Offline replay

Extract in an empty directory. Run from the directory containing this file.

```bash
sha256sum -c SHA256SUMS
LOCAL_TOWER=/tmp/finish-b820dd37/src REPLAY="$(mktemp -d)" bash replay.sh
```

The x86-64 Linux host needs the SDK and ICD in host.env. replay.sh checks
the bootstrap, tools, Vulkan headers, loader and validation library using
their recorded digests. It initializes an empty main checkout from local
objects, applies source.bundle, builds the paired executables and both
DSOs, runs the fixtures, compares the output and checks the two reviewed
DSO hashes, object and mapped-byte captures. The final-replay.log contains
expanded compile, link and test commands with results at 916cec9f3.
final-replay.exit is 0. For an existing clean checkout at that commit,
the standalone steps are:

```bash
# e is the absolute directory containing this file.
export OUT="$(mktemp -d)"
bash "$e/calibrate.sh"
bash "$e/sample.sh" calibration calibration-external
bash "$e/trace.sh" calibration calibration-external
bash "$e/regress.sh"
bash "$e/sanitize.sh" address
bash "$e/sanitize.sh" thread
```

The sanitizer scripts exit nonzero on any failed instrumented run. They
record each process status. The measured calibration uses the same Tower
owner and C boundary in both executables. In the raw lane C records one
copy. The external C lane passes the original three handle values and
the address of its live VkBufferCopy to a private Tower DSO that records
one copy. Only vkCmdCopyBuffer is imported there. This provisional pointer
transport does not select a public ABI. Both C callers add the same
fixture-only TRANSFER_WRITE to TRANSFER_READ buffer dependency. The
recorder receives neither device nor queue. Actual trace arguments and
external linkage/disassembly appear under observed/.

The owner initializes a 16-byte device-local destination to 3c, retires
that submission, and alternates two eight-byte staging payloads across 64
retired trials. Each private copy uses source/destination offset 0 and
region count 1. A separate copy reads all 16 destination bytes to offset
4 of a 24-byte coherent host buffer. Only the latter buffer gets the
transfer-to-host dependency. The caller owns begin, finish, memory, pool,
primary, both mappings and the observation. All resources survive through
successful finish before reuse. C's region and barrier descriptors live
through their respective void commands. The device-local buffer is never
mapped. Device flags were 6/1/6 for staging/destination/readback. In
each hardware lane the checked bytes alternated between

```text
a5a5a5a530313233343536373c3c3c3c3c3c3c3ca5a5a5a5
a5a5a5a561626364656667683c3c3c3c3c3c3c3ca5a5a5a5
```

Each full 1,536-byte capture from the mapping hashes to
`82c8d4dcba7eaafc8dba55a1a2f0f539fcfbaf11b719991c463421bc8cc8d9a7`.
reference/results/ contains the binary files and observed/ contains
selection, checks and call arguments. Both lanes and traced runs exited
0 with zero validation warnings/errors on the discrete RTX 3090, device
UUID cd3d9791fe794e0b3ec29fc16b74d31c, Vulkan 1.3.289, NVIDIA 565.57.01,
queue family/index 0/0. The old four-export DSO reproduced its accepted
digest. Its signed finish regression matched the reviewed raw and shared
recordings. Both async gate runs returned with the subject fence pending,
then both fences completed and the event was set after host release.

Five interleaved, fresh-device processes per lane ran serially after a
successful guarded check. Each process measured 64 host recording calls
with validation. Median first / second / per-call mean times were
34.66 / 10.94 / 10.05 µs raw and 36.23 / 11.26 / 10.33 µs external.
The process measurements are wall ns, user µs, system µs and peak KiB.
Each lane used one calling thread, one queue and the same SDK on an
EPYC 7282 with CPUs 0–31 available and a cgroup quota of 15.36 cores.
These samples measure this private test boundary. Draw performance and
the production barrier remain unmeasured.

The address-instrumented owner and C ASan/UBSan boundary exited 0 in
address-only mode in both lanes with the same raw bytes. The private
forwarder passes pointers through with no region loads of its own.
With leak checking enabled each GPU run exited 1 with 3,432 bytes in
seven allocations. Allocation sites were unsymbolized. TSan failed
startup at the container's personality call in both lanes (139).
No successful TSan or Tower source-level UBSan result is claimed.
sanitizers/ contains link maps, exact statuses and original diagnostics.
The earlier reserved-name, missing utility and isize build diagnostics
are preserved. The clean replay uses the final i64 write ABI with binary
capture from the mapped allocation.
