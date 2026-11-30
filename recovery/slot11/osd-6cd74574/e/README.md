# Win64 OSD initial-upload control

Host 11's packet for job `6cd74574-f678-4bbe-9de0-701de63065af` contains
the replay recipe, its checksummed inputs, build commands, ordinary seven-entry
DLL and import library, recording-only loader, real Wine PE, validation and
instrumentation logs, and the exact guarded GPU result. Slot 12 owns the
production recorder. The SDK C control in raw.c has test-only linkage.

Use the packet and sibling Git bundle with a Tower reader that can fetch the
published seven-entry history. On a Linux x64 worker with the package versions
and NVIDIA ICD from platform.txt and packages.txt, set PACKET, BUNDLE,
PREPARED_SDK and D to absolute paths. D is a fresh directory.

```bash
set -euo pipefail
(cd "$PACKET" && sha256sum --quiet -c SHA256SUMS)
mkdir -p "$D/src"
git -C "$D/src" init -q -b main
git -C "$D/src" fetch --depth=3 https://github.com/TrevorSundberg/tower \
    refs/heads/rendering/windows-vulkan-upload-1512cb96:refs/tags/public-seven
git -C "$D/src" bundle verify "$BUNDLE"
git -C "$D/src" fetch "$BUNDLE" HEAD
git -C "$D/src" merge --ff-only FETCH_HEAD
D="$D" PREPARED_SDK="$PREPARED_SDK" bash "$PACKET/replay.sh"
gzip -dc "$PACKET/guarded-raw.gz" | sha256sum
```

The four replay phases build, run Wine tests in a private prefix/display,
audit linkage/retirement, and run the supported sanitizers. Keep the fixture
import paths and bootstrap resources from the recipe together. The build
uses the prior reviewed upload fixture's device, buffer and command helpers.
The suffixes .log, .err, .exit and .time identify stdout, stderr, process
exit and wall/user/system seconds plus peak RSS KiB and exit status.

The upload recorder enters and returns with the same primary recording.
A separate owner finishes, releases staging, records fragment sampling
and transfer readback, finishes again and releases both views/images.
The copy region array is caller-owned throughout each recording. The
separate recording test observes all public fields at the Vulkan ABI.
Four-by-four samples per subresource exercise the 2D and array views
and both bitmap mips. The raw hardware control's expected output is
27,542,768 bytes with SHA-256
`5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811`.
For each texture in order the stream contains 16 a5 bytes, every encoded
texel, 16 a5 bytes, the linear RGBA8 sample atlas, and 16 a5 bytes.
The complete observed/expected shape table, measurements and remaining
obligations are in the [project journal](../../../../../docs/temporal-opcode-research-journal.md#win64-raw-control-for-initial-osd-texture-uploads).

## Host 11 receipt

Source bundle HEAD is 8288258067c4069c2ee97f8cfc09ffd868e164e0.
The executable source at 97e30ba2 and this HEAD differ only in the journal
and replay guide. No eighth DLL entry was built. The frozen raw recorder
is a test control pending the reviewed provider. The same seven exported
names and both release hashes match the public packaging input 4d40a3b0.

For exact compile and link commands see build.log and sanitize.log.
The linked host entry for raw.exe is the Tower fixture's main. osd_record
comes exclusively from the external SDK C raw.obj, whose only undefined
symbols are vkCmdPipelineBarrier2 and vkCmdCopyBufferToImage. In the
hardware PE these both resolve through Wine's system32 Vulkan loader.
In matrix/raw.exe they resolve through the separate recording DLL.
Both PEs' import tables, the release exports, and the real raw link map
are included. No Draw source, pack, DLL adoption or process execution
was used on host 11. The provided Draw dump digest is recorded separately
in the journal.

All positive development and clean checks exited 0. The intentional guest
layer request exited 1 (VkResult -6), and matrix/truncate.exe exited 3 for
the final access mask. The Win64 Clang ASan link and TSan target probes
each exited 1. In clean/, three native TSan starts exited 139 due to the
container personality restriction. The fourth completed the threaded
descriptor check with empty stderr. check.sh and audit.sh contain the
exact invocation parameters and asserted outputs. run.sh records per-test
status, time and stdout/stderr. raw.exe made ten submissions in total for
five upload transactions and five separate consumers. audit.sh checks
the traced retirement/destruction sequence. Host-enforced Khronos layer
insertion and guest callback results are separate in the capture logs.

Each SHA in substreams.sha256.txt covers just the named transfer bytes or
the named sample atlas. guarded-raw.gz retains the complete captured stream.
Compatibility jobs reran the older raw/linked 64 × 73-byte and 2 × 64 MiB
inputs against the prior fixed whole-stream digests and the 336-byte counted
consumer against its literal capture. Their downloads are unnecessary for
replay. The original host-11 packet's archive, Git bundle and internal file
manifest were verified before taking the fixture sources and old callers.
inputs.sha256 authenticates the subset used in this replay.

The initial toolchain failures are in build-initial.log, build2.log,
build4.log and gpu-dev1.log. independent-reader.log records the local
partial-clone transport failure, and public-reader.log and final-verify.log
record import and verification through a separate public Tower reader.
clean/ includes independently rebuilt and rerun checks. Only host CPU
recording and process measurements were collected. The repo journal in the
bundle gives measured medians, case sizes, device identity, and scope.
