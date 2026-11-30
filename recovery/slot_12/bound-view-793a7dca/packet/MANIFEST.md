# Host 12 · create a view of a bound Vulkan image

Assignment 793a7dca-648d-45bb-a52f-eb64469b3796. The final bundle includes
the frozen baseline and confirmed implementation. Its sole prerequisite is
a6123328915031e5c66ee94743afd3e2611aea76. HEAD and the bare job UUID tag
both advertise cfbc5f044d6bd17faae0d4e702b5b72143a67e29.
The validated code-source is 69d838e7d638812b71ef02a5bb06dd5662ed4059.
The final commit adds documentation. The working main is isolated and local.

Draw confirmed the owning constructor and the source identities in
bound_image_view.md. This port takes just the final construction of the
descriptor and one vkCreateImageView call. c5d609550 contains the standalone
Tower helper/header, a1e7379f6 adopts it for the retained source views and
69d838e7d exercises the independent loader and cleanup contracts. The
caller keeps allocation/binding, submit/finish, error policy and destruction.
No Draw code, device allocation policy, remote refs, or CI were changed.

## Link and consume

Include bound_image_view.h. Its six-argument Linux x86-64 signature is

```c
VkResult tower_vk_create_bound_image_view_v1(VkDevice device, VkImage image,
    VkImageViewType view_type, VkFormat format, const VkImageSubresourceRange *range,
    VkImageView *out);
```

The caller supplies compatible live handles, a valid borrowed range and a
separate writable, initially null slot. The new view uses the caller's type,
format and all five range fields. Components are identity, flags zero,
pNext and allocator null. The driver receives private stack output. VK_SUCCESS
transfers ownership of the created view. Any nonzero result is returned
unchanged and preserves the original slot. Destroy the view on the same
device with a null allocator after its last use, ahead of image and memory.

bin/bound.o (1040 bytes) exports the public entry and imports vkCreateImageView.
Its SHA-256 is 61fdd20166c5844906dfb3320bab3d7b36222268015c546de29a21bc312d0418.
bin/libtower_bound_view.so (13552 bytes) has SHA-256
ea76e706492cb7d449ce42d63f4fcf5e980e069cad0390ac47cede859e5e658f.
Link bound.o and the Vulkan loader or link the supplied DSO and make it
discoverable by the dynamic loader. bound_image_view.md includes the exact
standalone build. build.sh, bound-checks.sh and views.sh have the full caller
compile/link commands. The four released region builder and recorder files
matched inputs/artifacts.sha256. All three upload CPU link lanes and their
corruption cases ran again. The prior Draw file reader and application
traces were not run here.

## Results and evidence

- The raw Vulkan SDK control, independent C caller of the DSO and direct-object
  C caller each passed 36 calls. The true vkCreateImageView recorder checked
  pointer identities, fixed fields, all nine component/range values, private
  descriptor range, distinct loader output, caller guards and exactly one
  call. It clobbered the temporary for 0, -1, -2 and synthetic +1. All nine
  shapes and their VkResult rows have identical scalar records across lanes.
  The CPU-only extra shapes were a one-layer array with nonzero base mip and
  base layer, D32 depth, cube and 3D. results/bound contains original ABI
  frames and scalar files; dynamic addresses vary by run. The earlier
  asymmetric mapping is a separate recorder test outside the production ABI.
- All four mutated helpers failed with exit 3. Results identify direct use
  of the caller output, publishing a positive result, inferring 2D from
  one layer and erasing the base layer. Changing an actual recorded mip
  count and swapping idle/unmap separately failed the device verifiers.
- On the discrete NVIDIA RTX 3090, UUID cd3d9791fe794e0b3ec29fc16b74d31c,
  driver 565.57.01, Vulkan 1.3.289, queue family/index 0/0, the linked
  library created five source views. The other five views were independent
  attachments. All five owner slots differed from the Vulkan driver slots.
  The successful handle for each source matched its image, binding, samples
  and destroy. All destroy/free calls used the original device and null
  allocator. The 6048-byte lifetime and 4408-byte upload records passed.
  All 16 fragment readbacks including guards matched the independent frozen
  103158144-byte stream. SHA-256
  140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b.
  Three timed fresh processes passed the same pixel check. The validation
  warning/error count was zero. results/views/bindings.log records the
  application's DSO and its forwarding chain to the pinned libvulkan.so.1.
- Injecting device OOM into the second creation overwrote the driver's
  temporary. The application retained a null owner slot, reported -2 and
  exited 1. Its 704-byte trace checked all 22 events, one real view destroy,
  both bound images and allocations released, no sampled output and zero
  validation warnings/errors. The owner skips the baseline's null-view
  destroy. The driver did not itself run out of memory.
- The frozen a6123328 baseline came from the previously checksummed packet
  with SHA-256 6710e036f003c400b33931013aa26815615ad83a757013281ef3ade0f941ece7
  and bundle SHA-256 b4e5d237804aa47371fda407d6d7b548645b27e78f46b070da7bd90a87a603b3.
  Selected original records/timings are in baseline/. inputs/ contains the
  pinned oracle stream, SDK/tool hashes and prerequisite inputs.

Median wall/CPU/peak RSS across three fresh, warm-file GPU processes was
2270.84 ms / 2270.65 ms / 115820 KiB for the frozen baseline and
2093.55 ms / 2084.45 ms / 116096 KiB for the new caller. Host AMD EPYC
7282, affinity 0–31, quota 15.36 cores, one caller/queue. The samples
overlap and include setup, validation, GPU work, readback and output.
A CPU recording benchmark took two batches of two million calls over
the five source shapes per process, with three processes per lane.
Median second batches were 6.12 ns/call raw SDK versus 11.92 ns/call
through the C caller and shared library. Every call checked the descriptor
and returned handle. This measures application-side ABI and mock-loader
work. It does not measure hardware view-creation time.

CPU LLVM ASan plus C ASan/UBSan passed, including the C-linked shared helper.
LLVM ASan on the integrated caller, standalone helper and probes passed the
address-only GPU success and failure checks. Full GPU LSan with synchronization
validation exited 1 (4187 bytes in 15 allocations), matching the baseline.
With only that validation feature omitted, full LSan passed and the same pixels,
handles and retirement matched. Ownership of those allocations is unresolved.
Five TSan launches exited 139 before main at the container personality check.
The helper IR, executable maps, actual exits and startup logs are included.
Tower source-level UBSan and driver instrumentation were unavailable. Earlier
ASan link ordering and TSan unwind input errors are in first-sanitizers/.

## Replay on host 12

From the extracted packet, with the authorized base and the pinned sysroot
on this host:

```bash
sha256sum --quiet -c SHA256SUMS
export LOCAL_TOWER=/tmp/draw-fields-1ef1efe6/replay/src
export REPLAY=$(mktemp -d)
bash replay.sh
```

The clean replay validates the bootstrap and host tool hashes, bundle
prerequisite, advertised refs and exact tree, compiles all link lanes,
verifies the new and released artifact hashes, exercises the raw-vs-C-linked
boundary and mutations, and repeats the real device and error-path checks
with a clean final source checkout. replay.log and clean/ record its results.

For the timings and instrumented runs after replay:

```bash
p=$PWD
cd "$REPLAY/src"
export PRIOR="$p/inputs" OUT="$REPLAY/build" RESULTS="$REPLAY/results"
export BASE_BUILD="$OUT" NEW_ONLY=1
bash "$p/hardware.sh"
bash "$p/bench.sh"
bash "$p/instrument.sh" address
bash "$p/diagnose.sh"
bash "$p/instrument.sh" thread
```

Run each diagnostic independently. The address and thread scripts return
nonzero for the recorded failed lanes. diagnose.sh requires the address
build artifacts. Draw application integration and other hardware and ABIs
remain open.
