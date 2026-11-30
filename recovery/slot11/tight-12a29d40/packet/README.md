# Win64 tight color region consumer and raw controls

Host 11 job 12a29d40-8cc7-4451-aa44-701ca62cb66e. The bundle requires
67345e19570c3a1bda12dbbc3938e47dafcb5156. HEAD and
refs/tags/rendering-win64-tight-regions-12a29d40-report resolve to
8f8076481bbdccb55d6ccb43478855a8336543e4. The SDK C test source is
dfdb7a9d. The second commit records measurements in the project journal.

## Replay on host 11

Extract the archive. From that directory run:

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
D=$(mktemp -d /tmp/win64-tight-replay.XXXXXXXX)
export D BASE_READER=/tmp/osd-9821d998/src PREPARED_SDK=/tmp/finish-cce07bd9/sdk
bash ./replay.sh
```

A local Tower reader at ordinal eight, the prepared SDK, Xvfb and the
existing NVIDIA device are required. Included inputs/ordinal8.tar.gz
contains the complete earlier packet, its bundle and dependencies.
The recipe verifies both manifests, rebuilds optimized and trapping UBSan
Win64 C clients, runs both through the raw COFF and release recorder,
and executes the GPU and sanitizer controls. scripts/build-raw.sh,
check-raw.sh, run.sh and sanitize.sh provide the exact commands.
results/final/build-raw.log gives expanded compiler/linker invocations.
results/final-replay.log identifies the replayed tip, exits and eleven
matching products.

## Evidence

* fields-raw.txt contains 16 Draw rows (13 scalar fields each) and two
  wide rows. Each line starts with shape and region index, followed by
  SDK declaration order. The 8,590,065,664-byte logical span gives a
  4,295,032,832-byte second offset using only descriptor storage.
  The short-bitmap raw negative exits 1 on the first changed byte.
  The checked branch of the test freezes the stricter refusal cases.
* observer-raw.log covers five original array pointers and 28 transitions.
  raw.pe identifies the raw-side C main executable's ordinal-8 IAT entry.
  ordinal8.pe lists the eight names/ordinals and nine Vulkan imports.
  products/proposed-client.obj uses Draw's confirmed signature through
  the declaration-only scripts/draw_confirmed.h. Its two Tower references
  are in proposed-client.undefined. The old import library resolved
  ordinal eight and failed solely on the builder.
* results/control.raw.gz expands to 27,542,768 synthetic bytes, SHA-256
  5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811.
  oracle-control.txt records the 256 samples and guards. gpu-control.err,
  buffer.trace and retirement-sequence.txt show the ten retirements.
* results/original/current-host.txt records host CPU, quota and GPU.
  gpu-control.txt identifies the selected device and guest debug-utils
  count. The host loader inserted the Khronos layer. Explicit guest layer
  creation returned -6. Per-command time files give wall, user, system,
  peak RSS KiB and exit status. The native Linux raw C suite ran ASan,
  trapping UBSan and leak detection. Win64 trapping UBSan covers the C
  boundary. win-address.log and win-thread.log record target limitations.
* results/initial predates the recording-mode C main. original and clean
  contain the initial and clean-source client runs. final contains the
  full named-tip replay. The local fixtures trace to the five Draw shapes
  at 752f55c1 and the 3b0c80e4 ABI confirmation. Draw owns real-pack
  validation, serialized-layer normalization and streaming coordinates.

The reviewed slot-12 source, header and ref from job 1ef1efe6 are needed
for ordinal nine. Pending checks include the ordinary DLL build, direct
dual-import C link, full checked refusal suite, the paired GPU capture
through the production builder, retirement and paired timings. The
hardware run in this packet uses ordinal eight through Wine. Physical
Windows and the actual Draw assets/application remain unverified here.
