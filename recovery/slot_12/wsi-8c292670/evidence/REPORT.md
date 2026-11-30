# Renderer-owned Vulkan presentation on Linux host 12

The RTX 3090 displayed the expected marker on every tested window configuration.
One existing SDL3 window, Vulkan device, graphics/present queue, and command buffer
served four successive swapchains. The same six-entry shared library also ran the
previously built four-entry SDL2 client through 244 frames. This worker produced a
local review commit and a replay bundle. The manager controls publication.

## Source and review

| Input | Revision or SHA-256 |
| --- | --- |
| Worker commit | `4f77f7a879552324b5135bcb796439d3c15653ff` |
| Linux sample parent | `415fb1c616225da5449bf7ff455daf90cde26fe5` |
| Bundle prerequisite | `d5b5de138311d0f222e3c8b21c5d2a23cc76e523` |
| Manager's source identity | `9d40546bcaf23fda7685349cd51b0d578b435101` |
| Original 3,406-byte gzip | `ee1f9966d952490dad51ff9afdd55f5bef77a61f0af6d6ba45d4fa59cc398933` |
| Tested DSO | `0daa7973de237effb9e8a323ddf86d755c9087ffdd23ba54d7221b97c1332752` |
| Unchanged SDL2 executable | `e72363f1c13c756583b231ea5366683f98af54c123ad62a475c76bf3245af0db` |

The member named **`inputs/tower-wsi-sources-9d40546b.tar.gz`** is the
original input in its entirety. Its digest was checked before extraction.
All six member hashes matched the supplied manifest, both in isolation and
in the final Git tree. The manager identified the source revision. This
host could not fetch that Git object independently. The original gzip is
the sole member designated for a possible separate Draw authorization.
There is no private Draw material in the packet.

The worker commit adds the SDK example, reuses command recording from the
existing renderer, and makes the host's optional device extension and feature
explicit during attachment. The prior four C entries keep their signatures.
The source bundle includes earlier window work from the stated prerequisite
to the sample parent. Use `sample.patch` for this assignment's delta alone.
Current-main integration, PR publication, Pages deployment and Draw's production
adoption belong to their respective owners. The shared worker checkout was
already seven local commits ahead with an unrelated edit to readback_v1.md.
Its initial pull refused that edit. The isolated local main rebased cleanly
against its sample parent after commit.

## Hardware and displayed results

The on-device physical properties reported discrete NVIDIA GeForce RTX 3090,
API 1.3.289 and driver 565.57.01, PCI 0000:81:00.0. Family 0 queue index
0 handled both graphics and presentation. The driver advertised FIFO (2) and
IMMEDIATE (0). Every swapchain used BGRA8_UNORM (44) and three images. The
application sampled the device, queue, chain and semaphore handles in the
frame path. Independent checks of the trace verified the index-to-semaphore
mapping, successful submit preceding every present, stable device and queue,
and completed retirement. A mutated signal handle failed this check.

| Phase | Root crop | Created mode | RGB background | Captured PPM SHA-256 |
| --- | --- | --- | --- | --- |
| Windowed | 320×200 | FIFO | red | `47badfd11316d1138b542cfe516675846813721f026f7d0ce84052376b013b87` |
| Resized | 384×224 | IMMEDIATE | green | `f0bf4154141008759ae66593b6e42aa8b510d1c2343b27ec684772870b9296db` |
| Desktop fullscreen | 1440×900 | FIFO | blue | `febc0bb874be52390ac9fd01ac238f18ac1a774d88e8a971bc01abfe507efafb` |
| Window restored | 384×224 | IMMEDIATE | yellow | `9e150cdcafaf01d5155265daafb89bd3ff08be2d10fb1bc334dfc082099a0a10` |

The GPU recorded a white 32×20 rectangle at (8,12) inside dynamic rendering
on each acquired image. The X11 root capture and Netpbm reference matched
byte for byte on the SDK and raw paths for all four phases. EWMH fullscreen
state, window geometry and window ID were checked separately. TigerVNC and
Openbox supplied the desktop. Neither physical scanout nor an in-swapchain
transfer readback was measured.

Each of 48 SDK frames used one per-image binary semaphore, signaled by the
owner's submit and waited by a single external present. Ordinary submit fences
retire the reusable command buffer. Waiting for reacquisition permits reuse of
that image's binary semaphore. The owner retired each planned chain *before*
changing the window state. Its 12 additional retirement frames, three per
generation, each acquired, submitted and presented once through raw Vulkan
with an EXT maintenance present fence. A completed reacquire retires the
previous unfenced wait and the new present fence retires the final wait.
Every successful hardware trace showed acquire/submit/present status 0 and
all 12 present-fence waits returned 0. A preliminary approach held the
acquired images while waiting for the last displayed image to return. That
driver acquire timed out with +2 and the test stopped with resources live.
This experiment is retained in `preliminary/logs/trial.log`.

The two SDK entries do not expose a present fence. The example's chosen
shutdown path requires a still-acquirable chain and maintenance1 support.
An already out-of-date chain, split queue families, asynchronous multiple
frames in flight and recovery after device loss remain open. CPU recorder
returns of +1000001003, -1000001004, -4 and -1000000000 were injected. The
recorder passed seven mode cases and five one-wait present calls. A separate
interposed submit returned -1 before reaching the ICD. The client exited 1
and made zero present calls. Those statuses are independent of the successful
on-device results.

## ABI, loader and original RGBA8 fixture

`logs/*.exports`, `*.imports`, `*.elf`, `*.ldd` and the binding logs list
actual symbols and origins. The DSO exports exactly six Tower entries and
needs libc and libvulkan. The new executable imports just the two borrowed
Tower entries from the DSO. The old executable imports just the four existing
entries. Both loaded the rebuilt DSO. The SDL3 host, DSO and raw control used
the same libvulkan.so.1.3.239 and NVIDIA GLX ICD. Khronos validation 1.3.239
was loaded and synchronization validation requested. The qualification logs
contained no VUID, validation error or synchronization hazard. Loader notices
about the requested layer are present.

The separate guarded 2×2 fixture was rebuilt and checked against the CPU byte
oracle in the documented Tower contract. The rows/oracle files first appear
in `3dd5f11fabb4b08cce2a12f2ef8109a277b35380`, a direct child of
`a580e70af42e67d5309c4121737fa9e21652a9dd`. The two exact files, their Git
blob IDs and SHA-256 manifest are in `fixtures/`. The CPU and completed
on-device readback used RGBA8 (17,34,51,255), destination pitch 12, span 20,
offset 4 of 32, and guards 0xa5. Short pitch 7, destination span 19 and a
263-byte padded source were rejected. NVIDIA and Mesa llvmpipe produced the
two expected 112233ff112233ff rows with zero validation warnings/errors.
llvmpipe provided a separate software readback reference. Its window attempt
refused the maintenance instance extension with VkResult -7. The prior
contract records Draw revision `7be8d020b07454789195427588712c72ee465637`.
No Draw build or WebGPU run is attributed to this assignment.

## Timing and sanitizer observations

Host AMD EPYC 7282, 32 visible logical CPUs, cgroup quota 15.36 CPUs. Compiler
width 1, one live app, one window and one serialized queue. Process timing used
fresh launches on warm host caches after pixel verification, without validation,
capture pauses, or GPU timestamps. Both routes used identical marker, transitions,
per-frame logging, submissions and fences. Three process samples per route ran in
raw/SDK/SDK/raw/raw/SDK order. Wall/user/system seconds and maximum RSS KiB
are recorded in `logs/times.tsv`. Median wall was 0.60 s on each route.
The sample size, VNC and driver waits limit any performance conclusion.

The CPU test pinned one caller on logical CPU 2. Each iteration verified one
selection and one signed recorded present at the external ABI, alternating
vsync, index, signal and result. The raw comparison constructs the same
one-wait structure in a separate ELF object, with the same fake driver.
Five million iterations ran twice per process. Second-call times were
9.74–9.79 ns per SDK pair and 10.68–10.76 ns per raw pair. ELF layout and
call dispatch contribute to these microbenchmarks. The helpers allocate no
per-call heap storage. The host builds its per-image table at swapchain setup.

ASan address checks completed for the GPU client and CPU recorder. The recorder
also completed with leak detection. Unfiltered LSan on SDK and raw each reported
21,824 bytes in 12 allocations, exit 1. With the NVIDIA library kept resident,
allocation stacks resolve into glcore and GLX during retirement. Ownership
attribution remains open. TSan passed the CPU recorder. GPU attempts first
hit the container's denied personality request (139). The SDK and raw attempts
that got past that check ended with a nested TSan SEGV at 0x1048 (66). GPU
TSan is unresolved. The tested Tower bootstrap has no source-level UBSan.
Instrumentation extracts and link maps are included. The final sanitizer
status command returns nonzero for the two open checks.

## Replay

Use a fresh unpacking on the reserved Linux host. The evidence was generated
with the checked-in Linux x64 Tower bootstrap, LLVM 19.1.7, the existing
host-12 sysroot and the SDL3 library whose original receipt is listed above.
The build does not require a private compiler. A local authorized Tower clone
must have d5b5de13 and permission to materialize any filtered base blobs.
The first clean replay from a blob-filtered clone lacked six delta bases.
Hydrating its base tree in an isolated checkout fixed the replay. The release
DSO, both new executables and the hardware smoke output were then reproduced.
Each of seven copied linker inputs independently relinked the client once;
the next invocation was clean and the object stayed clean.

```bash
sha256sum -c --quiet MANIFEST.sha256
export W=$(mktemp -d)
export BASE_REPO=/home/agent/projects/tower
bash commands/replay.sh
```

The full replay runs on X11 display :91 with its established Xauthority,
the existing /tmp/tower12/sysroot, /tmp/tower12/lvp.json and host timing/Ninja
tools in /tmp/sdk-app-de888912/tools. Debian foreign packages are extracted
locally. The replay checks their SHA-256 values. Inspect `$W/evidence/logs`
for receipts and the final nonzero sanitizer qualification result. To replay
only the frozen build and hardware smoke check, point `DEBS` at the verified
local Debian packages and use `commands/clean_check.sh` with a new `W`.
`logs/clean-replay.log` records that clean check. `preliminary/` retains the
first implementation's diagnostics. The frozen revision uses `logs/` and
`pixels/` for all acceptance results.

A second fresh checkout executed the full replay driver, including package
checks, both pixel comparisons, ABI checks, performance runs and sanitizer
diagnostics. It reproduced the functional checks and returned 1 for GPU LSan
and GPU TSan. See `logs/full-replay.log` and `clean_full/`. The C and C++
public-header syntax checks also completed with Clang 19 and warnings as
errors. `release/` contains the exact DSO, client and recorder binaries used
for the frozen run.
