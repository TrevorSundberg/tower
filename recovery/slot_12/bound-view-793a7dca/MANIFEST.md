# Retained OSD image-view baseline on host 12

Assignment 793a7dca-648d-45bb-a52f-eb64469b3796. The bundle requires only
a6123328915031e5c66ee94743afd3e2611aea76. HEAD and the exact UUID tag
both identify 442032713f8a860374ab369a51e6511183a83e56. Test code is at
1c1d8aba3bf01ef00b71a7be13dc473de449b018. All commits are local.
The shared checkout's initial pull refused its existing unstaged edit.
A local clone of the retained a6123328 replay provided the isolated main
and both pulls there succeeded. No external repository was accessed.

## Frozen inputs and results

The unmodified a6123328 device and its released tight region builder and
seven-argument upload recorder were rebuilt before editing. The objects
and DSOs matched all four previously released hashes. All three old CPU
link lanes and three corrupted-field controls ran again. inputs/ contains
the prior tool, SDK and loader hashes, checked pixel reference, vertex
shader and original independent oracle and probe tools. build.sh,
cpu-checks.sh, hardware.sh and trace.sh are from the a6123328 packet.
The inherited scripts call the retained baseline lane "new". All
before/hardware measurements in this packet ran the unchanged caller.
Previously reported Draw file-reader and application checks and prior
sanitizer attribution experiments were not rerun. See the source journal
for the exact five formats/ranges and consumer audit.

The independent C control uses Vulkan header types to create all five
source records and an attachment record. Its extra configured one-layer
array exercises nonzero flags, asymmetric swizzles and nonzero bases
on the CPU recorder. The second configured call returns -2 and clobbers
the raw caller output. This is a test of the recording boundary. The
fixture adds no Draw-facing creation symbol.

before/views/sdk.bin contains all eight original 80-byte descriptors,
each preceded by a native 48-byte header. The header contains device,
create-info pointer, allocator, output pointer, success handle (zero on
failure) and sign-extended VkResult, in order. The native descriptor
includes padding. The two live captures in owner.views and loader.views
could be compared byte for byte because they observed identical objects
in the same process. The SDK comparison checks named fields and resolves
the live image and view via the independent lifetime record. Addresses
can change on replay. bindings.log identifies the real downstream
loader. One-mip and swapped-event negative controls each exited 3.

NVIDIA RTX 3090 cd3d9791fe794e0b3ec29fc16b74d31c, Vulkan 1.3.289, driver
565.57.01, family/index 0/0. All ten create calls, five upload retirements
and 16 fragment reads passed. All 103158144 guarded bytes matched SHA-256
140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b.
The failure run injected VK_ERROR_OUT_OF_DEVICE_MEMORY at the second
source's creation call. The caller diagnosed -2, returned 1, released
all staging and image allocations and submitted no second upload. One
valid view was destroyed once, and the caller issued a null view destroy
for the failed source. The 23-event stream and zero validation messages
were checked. This demonstrates Tower's current error path with a
host-injected failure on otherwise real GPU resources.

Three checked fresh whole-process samples without probes on the AMD
EPYC 7282 gave median wall/CPU 2270.84/2270.65 ms and peak RSS 115820 KiB.
With the original lifetime trace and with added view probes, respectively,
the corresponding medians were 2047.37/2047.66 ms, 115996 KiB, and
2121.39/2121.63 ms, 116088 KiB. Three interleaved samples per traced
lane, one caller/queue, warm files, affinity 0–31, 15.36-core quota.
Hardware results used synchronization validation. Timings include
process setup, draws, readback and file output. No isolated view-create
latency or production speedup has been measured.

CPU recording and both checkers passed LLVM ASan, with C ASan/UBSan for
the SDK fixture. The address-only GPU run also passed the full trace
and pixels. Full GPU LSan reported 4187 bytes in 15 allocations (exit
1). Attribution remains unresolved. Each of the four TSan starts failed
before main at the container personality check (139). Instrumentation
covers the new Tower test code and SDK boundary. The driver, unmodified
production modules and Tower source-level UB were outside these passes.
Maps, representative sanitizer calls, actual exits and diagnostics are
under before/{address,thread}. import-diagnostic/ records the initial
missing Foundation import root. first-replay/ records Git's local
alternate-depth failure, fixed by using a local clone of the base.
initial-clean/ covers the initial documentation revision. replay.log
covers the final bundle tip.

## Reproduce on this host

Run in the extracted packet with its pinned sysroot and authorized base.
The replay uses an empty scratch directory, compiles every caller and
links via the full commands in build.sh, trace.sh and views.sh. It checks
the toolchain, release hashes, independent CPU controls, SDK capture,
real GPU pixels, event identities, a descriptor mutation and OOM cleanup.
It finishes by checking that the repository is clean.

```bash
sha256sum --quiet -c SHA256SUMS
export LOCAL_TOWER=/tmp/draw-fields-1ef1efe6/replay/src
export REPLAY=$(mktemp -d)
bash replay.sh
```

To repeat representative timing and the sanitizer attempts from that build:

```bash
p=$PWD
export PRIOR=$p/inputs OUT=$REPLAY/build RESULTS=$REPLAY/results
export BASE_BUILD=$OUT NEW_ONLY=1
cd "$REPLAY/src"
bash "$p/hardware.sh"
bash "$p/time-probes.sh"
bash "$p/instrument.sh" address
bash "$p/instrument.sh" thread
```

Run the sanitizer commands independently so the expected nonzero full
GPU LSan result cannot suppress the TSan attempt.

The pending Draw receipt must identify its existing draw_vk_image_create_view
implementation and linkage, actual signature, view-type selection for a
one-layer array, swizzles/range/flags/allocator, and result/output ownership.
Those determine compatibility and whether consumption or a port is needed.
No production ABI, Draw fatal behavior or adoption decision follows from
these baseline cases. No PR, push or deployment was performed.
