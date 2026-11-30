# Slot 12 ordinary Linux application build

Assignment 54eb1dbf-88ea-4b15-8782-7b35a1c18cc3. This packet qualifies
the ordinary compiler path with the isolated control. It contains no public
declarations qualification or new on-device sample. Job 0849da80's reviewed
slot 11 ref was absent in the registered Tower reader's 66 rendering refs at
handoff. See reviewed-refs. The shared working tree and Draw were untouched.
The manager owns publication.

The bounded bundle advertises HEAD at 62f9fdcf08d9dadbf6bb0edd75e20f27248e8ab2.
Its prerequisite is 6bf5d79d14e62c909e3e39b6bae85f26678d9862, published
as rendering/linux-vulkan-application-f4f703cb. The sixteen-entry release
source f2d6df4b5604b5a66ea58f8772ddf8764ea883d4 is an ancestor. The bundle
was verified, restored into an independent checkout, and passed CPU_REPLAY.sh.
The initial shared pull was blocked by its pre-existing readback_v1.md edit.
The first local partial clone lacked some fixture blobs. The isolated main
fetched them with the reader. On clean restoration the empty index first
refused the fast-forward. Materializing the base before merging fixed it.
No push or deployment was performed.

## CPU recipe

Verify the raw archive with its sidecar and run `sha256sum --quiet -c SHA256SUMS`
in the extracted directory. A separate CPU-only archive contains the bundle,
CPU_REPLAY.sh, private control sources and frozen reference rows. No GPU
packet, saved caller, shared library or device is needed for the CPU command.
From the extracted evidence or CPU archive, on Linux x86-64:

```sh
PACKET=$PWD
git init -b main "$NEW_CHECKOUT"
git -C "$NEW_CHECKOUT" fetch "$TOWER_READER" refs/heads/rendering/linux-vulkan-application-f4f703cb
git -C "$NEW_CHECKOUT" checkout -B main 6bf5d79d14e62c909e3e39b6bae85f26678d9862
git -C "$NEW_CHECKOUT" bundle verify "$PACKET/linux-application-objects-54eb1dbf.bundle"
git -C "$NEW_CHECKOUT" fetch "$PACKET/linux-application-objects-54eb1dbf.bundle" HEAD
git -C "$NEW_CHECKOUT" merge --ff-only FETCH_HEAD
TOWER_SDK_ROOT=/tmp/tower12/sysroot bash CPU_REPLAY.sh "$NEW_CHECKOUT" "$NEW_OUTPUT"
```

Use new directories. Set TOWER_READER to the registered read URL for Tower.
Use the installed SDK sysroot on another CPU host. The recorded sysroot
contains LLVM/Clang 19.1.7 under usr/bin, headers under usr/include/vulkan,
and libLLVM.so.19.1, libvulkan.so.1 and glibc startup objects under
usr/lib/x86_64-linux-gnu. GNU x86_64-linux-gnu-ld 2.40 was on PATH.
host/sdk.sha256 records hashes. The pinned towerc SHA-256 is
7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896,
Git blob ba92031697046885c8e1477cb350014e416a2ca3. The bootstrap manifest
and its resources passed verification. Its package build records LLVM 19.1.1.
Host tools and the dynamically loaded host libLLVM were recorded separately.

CPU_REPLAY.sh installs the two unmodified private source files at sdk/ under
a fresh lexical Foundation root. The pinned compiler runs in the checkout's
application directory. clean.log, qualified.log, consumer.d, consumer.o and
cpu/ contain the invocations and outcomes. The direct minimal consumer command
from that directory, with absolute paths supplied by the caller, is:

```sh
"$ROOT/bootstrap/linux-x64/towerc" --library --jobs 1 \
  --foundation "$NEW_OUTPUT/modules/foundation.tower" combined.tower \
  --depfile "$OUT.d" -o "$OUT.o"
```

The minimal result matched the clean combined.o including its bytes.
control.sha256 and control.blobs identify the original imports and shared
type blobs. application.blobs identifies the test-source adaptation. The
review bundle contains neither private file. Each client keeps its typed
slots; private_owner.tower declares its own raw vkDestroyImage. The user can
select the actual application and binding sources from the depfiles.

## Observations

* cpu/image_client.relocations has three PLT32 calls, memory_client.relocations
  has four, and combined.relocations has all seven. cpu/cpu.relocations and
  cpu/cpu.bindings confirm each jump slot and concrete provider on execution.
  cpu/driver.bindings confirms the nine Vulkan recorder calls. The source-built
  DSO has 16 exports and digest 2d924e642e1820a8651015802bf56c332215178db373709ee80a5f5d91be76bf.
  provider.blobs, dso.exports and dso.dynamic record its inputs and boundary.
  Manual combined, image and memory objects have different hashes from ordinary
  objects. Both modes agree on the calls and checked behavior.
* cpu/ contains all four exact diagnostic texts and exit codes, C SDK layout
  object, loader trace, link map, default and pre-populated recording logs,
  binary records and comparable rows. frozen.rows, manual.rows, cpu/cases.rows
  and cpu/canary.rows compare equal and hash to bf088f3e1212091cfe01ded4d861a2e93c2e20b3fd8f22edef8d0a22d0627226.
  Fields are fault, signed result, decision, image and allocation observed,
  allocation size, charged bytes at bind and event digits. Within each record
  the row reader first checks the observed descriptor and extension addresses.
  Short, trailing and damaged pointer controls each returned 1 in malformed/.
* The CPU fixture owns three handles, byte count and completion on the stack.
  The earlier linked SDK owner separately logged 512 live bytes before bind and
  zero after release. Draw's shipping 64-byte owner is outside this CPU control.
* profile/ has raw wall ns, user/system microseconds and peak KiB for the three
  alternating samples (plus warmup), the Tower measurement and pthread sources,
  checked output and runnable commands. See the journal for ranges. Builds
  used one job on EPYC 7282, affinity 0–31, CPU quota 15.36. Runtime cases ran
  one or four independent owners, 160,000 cases per owner. The task issued no device work
  for these CPU comparisons; device utilization was not measured.
* CPU ASan with leak detection, fatal C-layout UBSan, and CPU TSan passed with
  four owners. The row reader passed both supported LLVM instrumentation runs.
  Eight TSan row-reader personality refusals preceded the successful ninth
  start. sanitize.log preserves the first TSan link failure; sanitized.log and
  sanitizers/ contain the explicit unwind library, hooks, maps and completed
  results. The release DSO and runtime remain release-built. No GPU sanitizer
  result was added. The earlier GPU LSan finding (4,187 bytes, 15 allocations)
  and GPU TSan nested SEGV (66) remain open.

## Hardware evidence and outstanding replay

Prior package SHA-256 1ed5e76c853b07b4f89db6e32aea7700b24fab70f7f15fe60e2df95383debc39.
Its included e9a55c1c retirement packet has SHA-256 4399ea3d12fe29c573fcdc6d3f41cbb35e5f08c0d53b258f7c125d2a85e89cf0.
The raw reference hashes to 140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b.
Four archived guarded captures were decompressed and compared by cmp against
all 103,158,144 reference bytes. prior/compare and prior/ retain the offline
checks and original logs. Those runs selected the discrete RTX 3090 at
0000:81:00.0, UUID cd3d9791fe794e0b3ec29fc16b74d31c, NVIDIA 565.57.01,
Vulkan 1.3.289, queue 0/family 0. Each had sixteen reads, five retired
triples and zero validation warnings/errors. The 199-event verifier and
plan, allocation and bind failure outcomes belong to the earlier packet.

With the reviewed ref from the manager, fetch it through the registered
reader into a separate clean SDK checkout. Record both shipped path names,
match the test application's two imports and field spellings to that package
once, and review that test-source diff against this bundle. Use the unmodified
declarations and type blobs from the reviewed ref. The exact remaining execution
on host 12, with a fresh output directory, is:

```sh
TOWER_SDK_ROOT=/tmp/tower12/sysroot bash SHIPPED_REPLAY.sh \
  "$ADAPTED_APP_CHECKOUT" "$REVIEWED_SDK_CHECKOUT" "$SDK_COMMIT" \
  "$EXTERNS_REPO_PATH" "$TYPES_REPO_PATH" "$RETIREMENT_PACKET" "$NEW_DEVICE_OUTPUT"
```

The script verifies the SDK commit and both source blobs, selects the shipped
Foundation search root and runs the CPU and device lanes with ordinary objects.
Supply the real module paths when issued. The unresolved gates are the canonical
depfiles and layout, fault/canary rows, four negative diagnostics, live seven
bindings, C/SDK accounting, full guarded pixels, retirement, fault cleanup and
hardware sanitizer outcomes. The private binding was used only on CPU this turn.
