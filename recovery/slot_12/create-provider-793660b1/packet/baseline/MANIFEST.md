# SDK and device baseline for unbound image creation

Slot 12, job 793660b1-3055-4f07-b4d3-f382be98e200. The prerequisite is the
published Tower ref refs/heads/rendering/vulkan-bound-image-view-793a7dca
at 6b39d552b312a4d79436b49337cf3fff20b9b5cc. The two original local
commits are listed in commits.txt. The bundle's HEAD and UUID tag resolve
to 8f64007247f9a78c95203c7e8fd5573d875dedd5. Test implementation is
6de703798e3211755bdb0059bd657d2b8ecbd372. The shared checkout's required
pull refused its pre-existing edit. The isolated main pulled the published
ref before work and after committing. The shared files and its seven local
commits were preserved. All source changes are baseline tests and the
project journal.

## Scope and prerequisite

The prior Draw receipt at bd203f60b00954acd3b0405720e40a24e94ef430 pins
draw.c blob c3e7800ae7e7431a3106e2503f7cda1d1a3c6bd2 and
tower/vulkan_image.tower blob 6cda46b30b78cd2fc7a6a16cb532b90e78443972.
It covers the later view constructor. The new image constructor needs
Draw's confirmed descriptor inputs and policy, handling of signed failures
and the caller output. This baseline does not establish that contract.
There is no new production signature or Draw change. The journal audits
bind_new_image, retained uploads and attachments, counted, clear and the
image-copy fixture. The narrow candidate is one handle creation before
requirements, memory selection, allocation, binding, view and retirement.

## Inputs and replay

From the extracted packet root on slot 12, with the named SDK sysroot
present and a local authorized Tower repo containing the prerequisite:

```bash
sha256sum --quiet -c SHA256SUMS
export LOCAL_TOWER=/home/agent/projects/tower
export REPLAY=$(mktemp -d)
bash replay.sh
```

replay.sh starts from the published SHA, verifies and restores the bounded
bundle, verifies the exact tip/tree, toolchain and bootstrap, rebuilds the
unchanged caller and runs the SDK, GPU, failure and negative checks. It
compares the built objects and executables to build.sha256. Replay requires
the pinned SDK, NVIDIA ICD, driver, validation layer and bootstrap listed
in inputs/{toolchain,native-tools}.sha256 and host.txt. build.sh, trace.sh,
views.sh and hardware.sh are exact copies from slot 12's prior bound-view
packet. The input shader, independent reference capture and support tools
are from the same packet. The inherited label “new” in hardware output is
the unmodified published caller. Both SHA-256 manifests cover the SDK
header and loader or build tools. The inherited region, upload and view
objects and shared libraries match their respective release hashes.

To repeat the additional matched probe measurements or sanitizer attempts
after replay, in the extracted packet:

```bash
p=$PWD
export PRIOR=$p/inputs OUT=$REPLAY/build RESULTS=$REPLAY/results
cd "$REPLAY/src"
bash "$p/measure-probes.sh"
bash "$p/instrument.sh" address
bash "$p/instrument.sh" thread
```

Run the two sanitizer commands independently to retain both failure reports.
No remote pushes, deployment, application adoption or capacity changes.

## SDK, GPU and ordinary failure

The SDK C translation unit imports only vkCreateImage. It supplies ten
explicit descriptors (five source images, five corresponding attachments)
and repeats the second descriptor for a signed -2 call. The recording
double clobbers the output on success and failure. The raw direct caller
observes that clobber. The Tower reference clears its own slot on failure.
All five sources use TYPE_2D even when the later view has type 2D_ARRAY.
The image and view descriptors, dimensions, formats, usage and flags are
in the source journal's final entry. The live-loader and SDK comparison
checks every named field, including the queue-family count and pointer.
The actual loader was resolved by the probe to libvulkan.so.1.

Each results/images/{success,failure}/images record contains a native
40-byte header (device, allocator, output-slot address, successful handle
or zero, sign-extended result) and the 88-byte VkImageCreateInfo. Use the
SDK and Tower definitions for fields. Pointer values are process-local.
Only compare named fields across processes. The results/images/sdk.calls
stream holds the eleven SDK records. The hardware record is tied to the
returned handle, device and following view. Separate view and lifetime
checks match that handle to its binding, copy, descriptor, reads and
same-device disposal. The wrong-image-type control exits 3. Existing bad
view mip and premature staging-retirement controls exit 3.

Vulkan selected physical device 0, discrete NVIDIA RTX 3090, UUID
cd3d9791fe794e0b3ec29fc16b74d31c, NVIDIA driver 565.57.01, Vulkan
1.3.289 core with synchronization2, queue family/index 0/0. The five
synthetic OSD inputs yielded 16 fragment readbacks. All four-byte outer
guards and two-texel row pads are included in the 103158144 bytes. The
success run reproduced SHA-256
140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b.
inputs/inventory/pixels/external.bin.gz is the frozen reference.
results/hardware/new.bin.gz contains the new complete capture. Both have
the stated length and hash after decompression. Owner and loader uploads
matched over 4408 bytes; 189 events checked retirement and lifetime. The
second-source image fault returns signed -2 after writing the slot, exits
1 and produces zero pixels. Exactly 21 lifetime events include the first
completed upload and cleanup, both staging releases, and the failed
owner's null destroy/free. No second image bind, view or submit occurred.
Both device runs counted zero validation warnings/errors. The existing
second-view fault ran separately and reported its expected status and cleanup.
This is the synthetic retained core-path workload on Linux. Draw's full
application and its shipped textures were not run on this worker.

## Process measurements

Single caller, one Vulkan queue, EPYC 7282, affinity 0–31, 15.36-core
cgroup quota, warm files and fresh processes with synchronization
validation. Each timed sample passed its own complete byte comparison.
Each cell below gives wall ms / user+system CPU ms / peak RSS KiB. Raw
wall ns, user us, system us and peak RSS are in results/hardware/*.time
and results/measure/*/cost. Probe lanes ran interleaved on the same binary
and device. Times include startup, validation, staging, rendering,
readback and file output. There is no new production operation to time.

| Lane | First | Second | Third |
| --- | --- | --- | --- |
| Existing caller, no probes | 2356.37 / 2349.56 / 116100 | 2220.10 / 2220.94 / 116216 | 2023.99 / 2023.32 / 115848 |
| View and lifetime probes | 2395.83 / 2397.61 / 116088 | 2015.80 / 2015.53 / 116124 | 2004.55 / 2004.15 / 116120 |
| Add image probe | 2275.38 / 2276.59 / 116368 | 2289.79 / 2291.21 / 116152 | 2282.69 / 2282.21 / 116104 |

The new recording code uses stack storage and retains its records in a
file. It adds ten downstream dlsym lookups and ten 128-byte writes per
successful device process. These samples do not isolate their cost.
There is no multi-queue or compiler scaling measurement in this operation.

## Instrumentation and diagnostics

Clang ASan/UBSan covered the raw C SDK boundary. LLVM ASan covered the
Tower double, loader probe and both checkers. The CPU and captured-trace
checks passed. Address-only GPU passed the full pixel and lifetime checks.
Full LSan with synchronization validation reported 4187 bytes in 15
allocations (exit 1). The same total appears in the prior published
baseline. Attribution remains open. Six TSan launches failed at startup
with the personality restriction (139), including the GPU program.
The original production caller, driver and validation layer were outside
new instrumentation. No Tower source-level UB or race-freedom claim.
Per-program exits, link maps and representative LLVM calls are in
results/{address,thread}. First compile diagnostics record two explicit
Tower conversions needed in the checker. replay-unborn.log records the
first clean replay's checkout error before any build; switching the empty
repository's main to the fetched base corrected it.

The first built replay matched every GPU/CPU assertion but failed three
unstripped file hashes. Tower includes absolute source paths in local
symbol names. identity/ records both paths and the differing raw hashes.
Mapping just that source prefix in the LLVM text reproduced the entire
original device.ll and its rebuilt device.o byte for byte. Both separately
built device executables also matched byte for byte after removal of the
symbol tables. verify-build.sh applies these checks to copies and verifies
the exact hashes of the path-independent products. build.sha256 retains
the original unstripped hashes. replay-path-mismatch.log preserves the
initial failed hash gate. replay.log is the corrected clean reconstruction.
