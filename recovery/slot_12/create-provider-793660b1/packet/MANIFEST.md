# Draw image creation v1 on slot 12

Job 793660b1-3055-4f07-b4d3-f382be98e200. The portable source, SDK C
header and retained Tower caller are at
60b74c561c50ac30b649f99c52f763ad2b57867b. The C ABI recording checks
are at 6b66294b3feb60f531db8827791be41a4271b1a8. The journal and Linux
receipt are at the bundle tip 0d200691ca5c5e12df132531c92c6ffdc0fb8fd1.
The bundle advertises both HEAD and the exact job UUID tag. It requires
only published 6b39d552b312a4d79436b49337cf3fff20b9b5cc.

The original pre-port controls 6de70379 and 8f640072, their tested trees,
the manager's 4096eba0 view adoption receipt and the confirmed Tower
contract a6ddd459 are ancestors of the tip. The latter two upstream
changes are documentation. commits.txt records all parents. Original
baseline archive SHA-256 is
08219e2a07c39bf2cccd24ef2e9c3940bf423fd06b9706f43247e8c7bf0672f0.
It is retained separately under the job ID with suffix 8f640072.
The shared main checkout's seven unpublished commits and existing
unstaged documentation edit were preserved after the initial pull
refused. All work and clean reconstructions used private main checkouts.
A fetch with the clone's broad default refspec was stopped and the final
pull used only the assigned rendering ref. No remote push or Draw edit.

## Source and ABI

Draw confirmed 852d5de3736848ceed696bf617312f75f6dba488, draw.c blob
ff998ac29d15e6ef8ed2c8d06a6a26c08ea6d027, image_create_checked
2076–2084, image_allocate 2087 onward and vulkan_image.tower 76–93.
contract.md is the original Tower-side receipt and declaration.c checks
its exact C declaration alongside the SDK header. The interface is

```c
VkResult tower_vk_create_image_v1(VkDevice device, const VkImageCreateInfo *info, VkImage *out);
```

The caller supplies the live device, descriptor and reachable storage,
and a separate initially null output. The provider forwards device and
the original info pointer to one vkCreateImage with a NULL allocator and
an initially null local image. Only VK_SUCCESS publishes to out. All
signed results are returned intact. The borrowed storage lasts through
the call. The optimized LLVM in provider.ll performs no descriptor load.
bin/ contains the public SDK header, object, DSO, hashes and link map.
The only external object symbol is vkCreateImage and the only dynamic
dependency of the DSO is libvulkan.so.1.

| Linux x86-64 artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| create.o | 952 | 9e870edce24bc9759319332a5fc643b4b0cc16cc35d7d04042a17d970e7c174c |
| libtower_create_image.so | 13536 | e7d7692869d4652c8f6a865b9b836b60a0916400788197e45dce8999470eabfd |

bind_new_image still builds the descriptor, queries requirements, picks
device-local memory and binds at offset zero. Draw owns its capability
queries, diagnostic policy and accounting. One changed call site covers
the five retained sources and five readback attachments. Existing view
creation, retirement and failure paths remain exercised. See the contract
and final two journal sections in the bundle for the counted and clear
path audit and exact inventory.

## CPU and hardware acceptance

The independent SDK C reference, C linked to the actual DSO and C linked
to the direct object each passed four SDK-owned descriptors at results
0, -1, -2 and synthetic +1. These are a one-layer 2D texture, a
cube-compatible 2D image with six layers, a 3D storage image with depth
nine and one physical layer, and a multisampled concurrent image with
two queue indices and a pNext format list with its own format array.
Every call checked the actual device, exact top-level descriptor address
and contents, allocator, private initial slot and guarded output. Both
the queue indices and pNext storage (including the nested pointer and
formats) were compared against byte snapshots during and after the call.
The double writes its private slot even on signed failure. All 48 calls
returned exact status with success-only publication. results/caller/
contains raw call records, logs, maps and per-process cost. Each 128-byte
record includes the device, allocator, private slot address, successful
handle or zero, signed result and original descriptor fields. Addresses
are process-local. The in-process assertions test identity. Mutating just
the pointer copy, slot address, initial handle or nonzero result policy
produced the expected failure and exit 3. See results/mutations/.

Vulkan selected physical device 0, NVIDIA GeForce RTX 3090 (discrete),
UUID cd3d9791fe794e0b3ec29fc16b74d31c, driver 565.57.01, API 1.3.289,
synchronization2 enabled, family/index 0/0. results/images/success/bindings
shows the actual caller → provider → recording probe → real Vulkan loader.
The five sources and five readback targets all used TYPE_2D. Only the
subsequent view selection chose 2D or 2D_ARRAY. The five sources were
bound and uploaded, each staging release followed queue retirement, and
all sources survived sixteen sampling draws and guarded readbacks.
The 4408-byte owner/loader upload traces agreed. The 189 lifetime events,
all view ranges, device ownership and destruction order passed. Each
checked capture includes all 103158144 bytes with the four-byte outer
guards and two-texel row padding. SHA-256 is
140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b.
The prior frozen reference is inputs/inventory/pixels/external.bin.gz.
The candidate capture is results/hardware/new.bin.gz.

Injecting OOM at the second source wrote a nonnull value into the driver
slot. The ordinary reference diagnostic reported signed -2, exited 1
and produced zero pixels. All 21 lifetime events matched. The first
upload completed, both staging allocations were released, and the first
view/image/memory were disposed on the creating device. The failed owner
had null image/memory slots and no bind, view or submission for that
source. The separate later view OOM and the saved trace mutation controls
also passed. Normal hardware success and injected failures counted zero
validation warnings/errors. Cube, 3D and nested pointer transport were
recording-only. The shipped Draw application and Windows ABI remain
outside this Linux hardware acceptance.

## Reproduce

From the extracted packet, on the authorized worker with the checksummed
SDK and driver installed:

```bash
sha256sum --quiet -c SHA256SUMS
export LOCAL_TOWER=/home/agent/projects/tower
export REPLAY=$(mktemp -d)
bash replay.sh
```

This rebuilds the original 8f640072 baseline and the final candidate
separately from the bundle on the pinned Linux bootstrap, verifies the
public artifacts, runs all three recording link modes and four rejected
mutants, alternates the six checked hardware runs, repeats all three
trace paths including both fault injections, and checks the clean source
trees. The compared device executables contain absolute source paths in
their local symbols. Their stripped hashes are verified; the delivered
provider object and DSO are checked without stripping. replay.log
contains the complete commands and diagnostics. replay-results/ holds
the fresh device and caller checks. Set up the following for additional
benchmarks and sanitizer runs after replay:

```bash
p=$PWD
export OUT=$REPLAY/build RESULTS=$REPLAY/results BASE_BUILD=$REPLAY/baseline-build PRIOR=$p/inputs
cd "$REPLAY/src"
bash "$p/bench.sh"
bash "$p/instrument.sh" address
bash "$p/instrument.sh" thread
bash "$p/tsan-diagnose.sh"
bash "$p/tsan-cpu.sh"
```

Invoke the instrumentation commands separately to retain the failures.

## Timing and coverage

EPYC 7282, CPUs 0–31, cgroup quota 15.36 cores. One process at a time,
one Vulkan queue, warm files, fresh device, identical captured inputs.
The unchanged baseline device executable and its libraries were rehashed
before timing. Measured processes compared every guarded byte before
acceptance. Each table entry gives wall ms / CPU ms / peak RSS KiB.

| Lane | Run 1 | Run 2 | Run 3 |
| --- | --- | --- | --- |
| Published caller | 2066.29 / 2057.24 / 115824 | 2023.15 / 2022.27 / 115844 | 2034.76 / 2034.69 / 115868 |
| C ABI provider in Tower caller | 2030.62 / 2030.63 / 116112 | 1982.57 / 1982.62 / 116276 | 2262.35 / 2262.61 / 115824 |

The second invocation of two million calls in the same CPU process cost
a median 3.93 ns per raw call and 5.62 ns per external shared call. The
first batches took 5.92 and 7.81 ns/call. This measures checks and the C
ABI crossing with the recording double. The three whole recording
processes per arm had median wall/CPU/RSS of 21.56/21.36 ms/1028 KiB raw
and 29.53/29.30 ms/2064 KiB shared. The provider uses one stack slot.
GPU end-to-end samples overlap. results/{bench,hardware} hold every
timing as wall ns, user us, system us and peak RSS KiB. The test covers
single-caller behavior.

CPU ASan/UBSan passed for the SDK C boundary, with LLVM ASan on the Tower
provider and checkers. The instrumented ordinary device caller passed
the address-only success and injected-failure checks. Full hardware
LSan with synchronization validation reported 4187 bytes in 15
allocations. Attribution is unresolved, and the external symbolizer
was unavailable for that report. The same leak total appeared before the
port. A private build disabling only synchronization validation passed
the full leak check with identical pixels and lifetime. UBSan here
covers the C boundary. Driver internals were outside instrumentation.

The TSan-instrumented raw and shared CPU recording lanes each completed
once with all 16 calls. The other 18 CPU launches exited 139 at the
container personality check. Each exit is retained in the packet.
The initial instrumented GPU run exited 66 with a nested TSan SEGV, zero recorded images and no pixel
result. Three interleaved GPU retries each for the frozen caller and
candidate exited 139 on the personality restriction. There is no completed
GPU TSan run. The ABI helper and device LLVM call hooks, link maps, error
logs and exits are in results/address, results/thread and the two
thread retry directories. size-conversion.log records the original test
compile diagnostic for an SDK count compared to a Tower size.

c-device.sh additionally tests both real C routes on the selected GPU.
llvm-objcopy redirects only the Tower device object's provider reference
to fixture_issue_image in a test executable. The original compiled SDK C
object then calls either raw Vulkan or the actual provider DSO. Both
routes reproduce all 103158144 guarded bytes and pass the view, upload,
binding, retirement and second-image fault checks. Per-lane maps, dynamic
bindings, all records, raw statuses and measured diagnostic process costs
are in results/c-device. The GPU tests above also exercise the ordinary
Tower call site directly. This additional C linkage is confined to tests.
