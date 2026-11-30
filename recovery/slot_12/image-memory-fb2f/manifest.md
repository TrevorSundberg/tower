# Host 12 standalone Draw image-memory provider

Assignment `fb2f4a01-62de-4f17-9d0f-0ae92eed5cba`.
Review HEAD `69c3209ec4a4138f1a969228dec0a2d4fea86f37`,
tree `9ac34688541c3ae10ada2060156284f92ffdc0ca`.
The bundled HEAD and `refs/jobs/fb2f4a01-62de-4f17-9d0f-0ae92eed5cba/review` agree.
The only prerequisite is Tower contract `21e0d03be39e256504d74702b4d75ad0416c8fb5`.
Its documentation successor `edae3cf778089b6991ccbc9eb2e0049416d03ea7`
records Draw's confirmation at `51d4785e6456353b9a65f49d311cb0c6925ee42d`.
The full hashes and parents of the three local commits are in `commits`.
The portable implementation is `6d90fca7bf32e8971e02e2b65039b713d2c11c9e`.

## Objects for consumers

`bin/` contains the SDK header, the Linux x86-64 ELF object and the cross-built
AMD64 COFF. Include `image_memory.h` and link the target object and Vulkan
loader. The COFF uses normal x64 calling conventions with two REL32 Vulkan
relocations. See `results/win64-object`, `results/win64-symbols`,
`results/provider.dis` and the two builds in `build.sh` and `win64.sh`.
The external C client's disassembly and final CPU/GPU link maps identify
the actual standalone object.

| File | Bytes | SHA-256 |
| --- | ---: | --- |
| image_memory.h | 612 | aa3a711505a5c81f33e58fa8f0c0ec837802deaf7630e58fb758db33cbff6ce0 |
| image_memory.o | 1144 | 17c7069d583de69b154c899e077a0b4caea8d94c8a41cc4457f1045cd9f03584 |
| image_memory.obj | 754 | 288c5360fd28fe3701ec32ca9b163f6bbab88618901a104531070478c55c6aed |

Both objects export only `tower_vk_allocate_memory_v1` and
`tower_vk_bind_image_memory_zero_v1`, and require only `vkAllocateMemory`
and `vkBindImageMemory`. Win64 application linking, execution, pixel checks
and any package export decisions belong to that consumer. The existing
13-entry packaging job and artifacts are independent.

## Reproduce

Extract the archive to its own directory. The prepared host-12 SDK paths,
ICD and validation layer are in `host.env`. The following commands run from
the packet directory. Supply a Tower reader authorized for the prerequisite.

```bash
set -euo pipefail
P=$PWD
sha256sum --quiet -c SHA256SUMS
work=$(mktemp -d)
reader=ssh://git@kinmen-9a6f54f775076522-reader/TrevorSundberg/tower.git
bash "$P/replay.sh" "$reader" "$work/replay"
cd "$work/replay/src"
export OUT="$work/replay/build" RESULTS="$work/replay/results"
bash "$P/sanbuild.sh"
bash "$P/sanrun.sh" address cpu
bash "$P/sanrun.sh" thread cpu
bash "$P/sanrun.sh" address gpu
bash "$P/core_validation.sh"
```

Run the two open checks separately and preserve their exit statuses.
Each wrapper returned 1 on this host. Per-process exits are recorded below.

```bash
bash "$P/sanrun.sh" address leaks
bash "$P/sanrun.sh" thread gpu
```

The replay verifies the archive's internal checksums, fetches only the base
from the reader, verifies and applies the bundle, compares the exact HEAD
and tree, and compares both rebuilt objects to `bin/`. It runs the six CPU
cases, three measured SDK/object pairs, four independent pthread owners,
two hardware failure controls per arm, and four negative provider controls.
It reuses the five-image fixture from the preceding planner packet
`a66f0252-1d11-4f29-b6f2-0ef64da646d1`. Every fixture file is checksummed
in `fixture/SHA256SUMS`. With the Tower fixture revision in a reader, its
Vulkan source input can be verified with

```bash
git archive 5dd53312b20bd063cd9d469dc1549d3720017a2b scaffolding/library/graphics/vulkan |
    gzip -n | cmp - "$P/fixture/linux-vulkan.tar.gz"
```

This comparison passed on host 12. `host.txt`, `toolchain.sha256`,
`native-tools.sha256` and the checked-in bootstrap resource manifest
identify the host and toolchain. Each original run has its expanded shell
command and its raw results. The first attempted verifier build failed at
a typed-pointer POSIX read boundary (`check-first.log`). The shared main
checkout's initial pull refused an existing edit and its local upload-pack
could not serve a missing historical promisor blob during the first clean
replay (`clean-first.log`). Work proceeded on a private main checkout;
the final clean replay fetched the prerequisite from the authorized network
reader. The manager owns publication.

## CPU observations

`results/cpu-{raw,external}.log` records each original descriptor and
pNext alongside the actual argument addresses, allocator, size, index,
private and guarded output addresses, written handle, caller slot and
status. Both arms used null allocation callbacks, type 31 and either
16,384 or 4,294,983,680 bytes. The double wrote a nonnull handle on
every allocation result. Both arms protected the initially null public
slot on every allocation error and preserved its guard words. The raw SDK
control models the contracted private-output behavior. Draw's own raw
failure record is in the contract.

`bind` records the owner slot and its allocation bytes, live bytes, peak and
count while inside the SDK bind callback. The returned allocation handle,
device and image matched, and the offset was zero. The events A, B, V, C,
v, i, f mean allocation, bind, view creation, simulated completion, view
destruction, image destruction and free. Signed −2 at allocation ended at
A with no charge. Signed −2 at bind ended at AB with the published handle
and full accounting. +1 on allocation and −7 on bind were also preserved.
The CPU failure owner returned immediately, without a view, free or
rollback. Only success recorded ABVCvif and zero live/count with the peak
retained. The copied descriptor, public driver slot, unconditional
publication and nonzero offset controls all failed at the intended checks
(`results/mutations`).

## GPU evidence and measurements

`results/{raw,external}-{1,2,3}/gpu.log` identifies the API-selected
discrete RTX 3090, device 0, UUID cd3d9791fe794e0b3ec29fc16b74d31c,
driver 565.57.01, API 1.3.289, graphics family/queue 0/0 and enabled
synchronization2. The planner's original descriptor was consumed at its
original address on all five source images. The real driver returned
success to all allocations and binds. Type 1 and sizes 25,165,824,
569,856, 569,856, 1,572,864 and 32,768 bytes matched requirements.
The bind recorder verified identity and the owner byte charge before the
real call. Each capture matched all 103,158,144 guarded bytes, SHA-256
`140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b`.
The raw and linked first capture are retained in compressed form.
`owner` and `driver` match over 4,408 bytes. `events` contains 189 native
32-byte records, decoded in `events.txt`. The lifetime verifier followed
the queue-idle completions, all sixteen sampled reads, and destruction of
each live view, image and memory in owner order. Each passed capture had
zero validation warnings and errors.

The `alloc` and `bind` directories contain the injected −2 device paths.
All four exited 1, produced no pixels or upload records, and stopped before
creating a view. The first source image was live, then the fixture's unwind
released the staging allocation, destroyed that image and called free with
a null memory slot on failed allocation. After failed bind it freed the
actual 25,165,824-byte allocation. The real allocation succeeded before
that injected bind. The verifier compared the device, image and memory in
the events and rejected any additional work. The Linux fixture records a
per-source charge, and its scope closes after the two calls. Global Draw
rollback is observable only in Draw's own owner.

Process time files contain wall ns, user and system µs, and peak RSS KiB.
Three fresh processes used the same warm host, AMD EPYC 7282 (16 cores,
32 hardware threads, affinity 0–31, quota 15.36), one compile job and one
queue. The SDK control and candidate share their exact fixture objects.
The
one-thread CPU benchmark runs 600,000 checked cases, the four-thread
version 2.4 million. The journal contains the wall, CPU and RSS ranges.

| Median wall per process | SDK | External C/object |
| --- | ---: | ---: |
| Serial recording | 32.42 ms | 31.92 ms |
| Four pthread recorders | 33.59 ms | 33.04 ms |
| Full checked GPU capture | 2.309 s | 2.330 s |

## Sanitizer coverage and gaps

`results/address` and `results/thread` include the actual instrumented
Tower IR, per-function hooks, maps and CPU dynamic dependencies. Allocation
has a stack slot and success-only store; bind forwards scalars. The link
maps identify libc/pthreads, compiler-rt and the checked fixture runtime.
Clang's C callers, recorder and GPU probe used fatal UBSan and their
selected sanitizer. CPU ASan/LSan and TSan each completed four private
owners, 24 checked cases per arm, exit 0. One raw CPU TSan attempt exited
139 before startup and its retry passed. GPU ASan with sync validation
and leak detection disabled passed byte and handle checks in both arms.
Core validation with leak detection enabled also passed both arms.
GPU sync-validation leak checks returned 1 and reported 4,187 bytes in 15
allocations per arm. The stacks terminate in an unloaded/unknown module.
The location is unresolved. GPU TSan had 22 raw and 16 linked restricted
personality startup failures (139), then hit a nested SEGV on raw attempt
23 and linked attempt 17 (66). These GPU thread checks did not complete.
The loader, validation layer, prior fixture libraries and driver have their
original instrumentation. Independent Windows execution, Draw adoption and
shipping error recovery remain with their owners.
