# Linux Vulkan image-format preflight for Draw

Job `098ed838-0613-4ba0-9e4a-ee201427aeea`, existing rendering slot 12.
Five local commits, HEAD `91737041ee7fe4cecbbb1a22c97327c73e842658`,
tree `ee8ebd93dd5396c87e5f287dd379535768eb25c3`.
The Git bundle advertises HEAD and
`refs/tags/jobs/098ed838-0613-4ba0-9e4a-ee201427aeea`. Its sole prerequisite
is the published ACK `7e2683c248404957a7e6caaced23f74ba95e839a` on
`rendering/vulkan-image-format-contract-07587159`. That ref includes the
requested `596fda73480cde302f61e4f4722ab8ab1b0d4762` proposal on reviewed
Linux create provider `07587159dbc5606b3e24d85fa6e3babfc2f9b6fe`. The
packet contains both versions of the contract and the slot handoff.

Draw confirmed both shipping constructors at
`b15f6edd305d2234362f3ca863656f2a7487e21e`, draw.c:2076 and
vulkan_image.tower:74. This worker has Tower repository access. The raw
SDK control implements the confirmed field list and decision. The source
comparison with Draw's checkout and shipped asset pack belongs to Draw.
The eleven-entry packaging result at a877e719 was accepted at bef3026f.
The added device link uses its original DSO alongside the preflight DSO.
The shared checkout's initial pull --rebase reported unstaged changes at
9d4f7286. Work used a fresh local main at the ACK and pulled/rebased against
that published ref at completion. Publication remains with the manager.

## Replaying the comparison

Extract on the assigned Linux x64 Vulkan host. From the packet directory
run the following, substituting a new destination path.

```sh
sha256sum --quiet -c SHA256SUMS
bash replay.sh /home/agent/projects/tower /tmp/preflight-replay-new
```

The script checks the frozen SDK, compiler, runtime, fixture and library
hashes, fetches only the prerequisite for the clean checkout, imports the
bundle and compiles using the pinned bootstrap. It compares the original
object and shared library byte for byte and ten stripped test executables.
See logs/clean-replay.log and its exit file. The original unstripped clients
are in bin/original. Branch, tests, and host-local paths are recorded in
commits, revisions, host.txt, host.env and the two toolchain manifests.

The earlier Linux capture, submit/view/image probes, downstream libraries
and checker executables in fixture are frozen. They were copied from
322c325f's checked input set, sourced from the preceding Linux creation
work. The previous package input manifest, stripped baseline binary digest
and standalone create provider receipt are under baseline. baseline/device
is the earlier view-device executable and reproduces the original bytes.
The counted control uses the earlier slot 12 counted fixture shaders.
Source files for the caller and new probes come from the bounded bundle.
The baseline and all test results identify the selected Vulkan physical
device and driver in their device logs where applicable.

## Results at the public boundary

- SDK header, 1,192-byte object, 13,576-byte DSO, optimized LLVM and
  dynamic table are in bin. The object has one exported entry and one
  undefined loader function. Object and DSO SHA-256 are respectively
  `37b926d98ee6c2dd66785e7f9e4c0d005990690bc235257df5fdf2895f3f1ebf` and
  `49d257ae9d80fad613e7ab8f4ac058f030637c9e1a1bba7af9c254e014237367`.
- Four recording links each passed 32 checked calls. The recorder wrote
  limits before returning each injected signed status. The test examined
  all returned fields, the 32-bit decision and both guards after each call.
  Six deliberate provider faults each caused an observed status 3.
- sdk_client.c is a pure C Vulkan executable, compiled against the raw
  SDK control, provider object and provider DSO. All three obtained the
  same limits and decisions on the device for non-array 2D, six-layer
  cube-compatible 2D, 3D storage, four-sample 2D array and zero width.
  results/sdk includes the full request and property records and link maps.
- The retained Tower caller uses its actual selected physical handle and
  a C-compatible external function declaration. Test links redirect only
  that symbol to a C SDK caller for raw and C/shared comparisons. All
  three links identified discrete RTX 3090, UUID
  `cd3d9791fe794e0b3ec29fc16b74d31c`, API 1.3.289, NVIDIA 565.57.01,
  family/index 0/0. Loader bindings, DT_NEEDED and maps identify the call
  chains. Each run observed one device-admission query and ten distinct
  per-create calls in SDK descriptor order. Each trace contains 704 bytes
  of query records. The per-process handle was checked against admission.
- Five images survived through 16 samples and the final queue retirement.
  All 103158144 guarded bytes match SHA-256
  `140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b`.
  Each of the three trace directories retains its original gzip capture,
  4408-byte matching owner/loader upload streams and 189 ordered lifetime
  events. Formats 9 and 43 with usage 7 returned 32768 × 32768 × 1,
  16 mips, 2048 layers, sample mask 15 and resource size 1099511627776.
  The query omitted resource size from the decision.
- The oversized sRGB descriptor received a successful hardware query.
  The caller printed the requested and maximum shapes and exited 1 with
  empty create/view streams. Injected query −11 at the second source
  printed the signed result and input format/type/usage and stopped with
  exactly one prior creation. The separate −2 creation and post-bind view
  injections passed their respective release-order checkers. All three
  caller routes reported zero validation warnings/errors.
- The 24-byte-loan RGBA8 regression reproduced its guarded SHA-256
  `19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374`
  and CPU guards, marker rows and short pitch/span/source refusals.
  The rendering oracle bytes match f0183813. The original compiler-manager
  fixture file is unavailable at a580e70a. The counted-core13 producer and
  pixel regression passed. Strict draw14 refused this 1.3 device with status 1.

## Cost and instrumentation

EPYC 7282, CPUs 0–31, quota 15.36 cores, fixed SDK/LLVM 19.1.7, Tower
bootstrap with --library --jobs 1. The public helper allocates one private
32-byte properties record on the stack and retains no storage. Six measured
fresh processes per lane used warm files, a single caller, one queue and
identical captured outputs. The three extra samples changed the order of
the lane runs after initial timing variation. Median wall ms / CPU ms /
peak RSS KiB were 2284.09 / 2280.02 / 116228 raw SDK, 2274.99 / 2276.71 /
116142 C/DSO and 2027.28 / 2026.83 / 116264 ordinary Tower. Wall ranges
overlap. The earlier frozen caller with its original probes used
2086.72 / 2069.27 / 116100 in its one baseline run. Timing receipts contain
wall ns, user µs, system µs and peak RSS KiB.

Three raw and three DSO recording processes each made two batches of two
million queries over four descriptors. Median warm second batches cost
13.04 ns/call raw and 10.40 ns/call C/DSO, including the recording double
and caller checks. First batches took 15.12 and 12.32 ns/call. Measured
process median wall ms / CPU ms / peak RSS KiB was 59.12 / 58.91 / 2060
raw and 48.26 / 48.04 / 2064 shared. These are single-caller measurements.

Four pthreads each ran the 32-case recording set using independent state.
ASan and TSan completed raw and shared runs. Clang instrumented the SDK C
with UBSan as well. LLVM instrumented the provider, recording test and
ordinary device caller. Maps and helper IR are under results/address and
results/thread. Two TSan CPU launches per lane failed on the container
personality check before the third succeeded. The address-only device runs
passed byte/lifetime and oversized-request checks.

The default clean replay includes the completed sanitizer configurations.
For the two outstanding instrumented GPU checks, run the following commands
individually after replay. Each command returns nonzero on a failing run.

```sh
p=$PWD
cd /tmp/preflight-replay-new/src
export OUT=/tmp/preflight-replay-new/out RESULTS=/tmp/preflight-replay-new/results
bash "$p/san-run.sh" address leaks
bash "$p/san-run.sh" thread gpu
```

Both original full GPU LSan runs with sync validation exited 1, reporting
4187 bytes in 15 allocations. The private sync-disabled full leak run
passed with the same guarded bytes and release order. Allocation ownership
is unresolved. GPU TSan failed before recording an image, raw status 139
at the personality check and shared status 66 at a nested TSan SEGV.
logs and results preserve the actual exits and diagnostics. Driver internals
are outside instrumentation. The independent Draw shipping run remains open.

The first clean replay at implementation handoff 6d9ac7ea exited 0. It rebuilt both standalone
provider artifacts byte for byte, matched all ten stripped executable
hashes, reproduced the three device paths, and passed the recording,
mutation, regression, four-thread and address-only device comparisons.
clean-results contains the replay's observations. The initial runs and
their timings are under results.

## Accepted graphics package and job handoff

The fifth commit records the accepted package pairing. The four preceding
commits and the prior job archive remain recoverable at their original
identities. The first archive SHA-256 is
`5fa36c2c056392f77185a6759c0f0d9c87ec1530288b68f888b929ed6392c5f1`.

The named package ref advertised 8edf50ba during this follow-up. Its only
change since the requested bef3026f is Draw's CPU constructor receipt.
The published builder from the exact pinned commit reproduced the original
14,816-byte libtower_graphics.so. The before/after SHA-256 was
`d926aabb989ac25ac3a5aa79dd00b5f557124c39a04855018ac7f678d5efe715`.
The accepted directory includes this frozen DSO, the published source
identities, export list, builder log and Draw's receipt. To repeat the
package build in a clean checkout of bef3026f on slot 12 use

```sh
source /path/to/packet/host.env
scaffolding/library/graphics/vulkan/build_graphics_so.sh /new/package-output \
  "$TOWER_SDK_ROOT/usr/lib/x86_64-linux-gnu/libvulkan.so.1"
cmp /new/package-output/libtower_graphics.so /path/to/packet/accepted/libtower_graphics.so
```

The default replay uses the frozen package and independently recompiles
the preflight, both SDK recording controls and the device callers.
accepted-package.sh runs the 16-case create and 36-case bound-view checks,
then relinks the same device objects used in the original job. Each
raw SDK, C/shared and ordinary Tower link passed the five device outcomes
with the accepted graphics library. The results/accepted-package directory
includes link maps, expected provider dependencies, dynamic binding
records, checksummed pixel captures, all query limits, creation records,
release traces, diagnostic process measurements and raw failure statuses.

The accepted DSO supplies image creation, bound-view creation, region
building and upload recording in this fixture. The published eleven
exports and sole loader dependency were checked before running. Both
preflight provider routes resolved the new entry in libtower_preflight.so.
All three routes matched the existing 103158144 guarded bytes on the
selected RTX 3090, retained all five sources across sixteen reads and
passed the 189 ordered lifetime events. Each oversized request generated
zero create calls. The query −11, image −2 and view −2 controls passed
with their expected caller diagnostics and release traces. All device
runs counted zero validation warnings or errors. accepted/first-binding-check
retains the first assertion failure and the evidence for the corrected
lifetime-probe → view-probe → loader chain.

Draw's 2f38b19c results on its own constructors cover creation and
bound-view CPU recording against the accepted package. The Draw shipping
binary and pack have separate preflight adoption and hardware checks.
The original sanitizer evidence and open full-device leak/race checks
apply to their documented links.

The clean replay at the final HEAD exited 0. logs/clean-package-replay.log
contains the full invocation trace. package-replay-results holds its raw
outputs, including all 15 updated device runs and the two CPU constructor
suites under accepted-package. The standalone object and DSO, all ten
stripped executable hashes, the hardware query properties and the guarded
capture matched the original handoff. Both package rebuilds and both
preflight-plus-package runs used the eleven-symbol digest above.
