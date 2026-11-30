# Windows x64 OSD texture upload, host 11

Assignment `9821d998-31d1-4665-8369-27063d5d5d84`. Local bundle HEAD and
`refs/tags/rendering-windows-osd-9821d998` point to
`67345e19570c3a1bda12dbbc3938e47dafcb5156`. The executable source is
`eb6f1ce89aa0b097638a3f79de7df67a10e57153`. The final commit records the
verification and updates the Windows guide. The bundle includes the original
82882580 raw control and c2bafc6f sampling supplement in its ancestry.
Their original archives, source bundles, and hashes are all under previous/.

## Artifacts

* bin/tower_graphics.dll and tower_graphics.lib are the release pair.
  bin/linked.exe is the Win64 hardware fixture, with a Tower main and an
  SDK C object calling the single imported OSD function through the public
  header. The release DLL link map locates that function in the actual
  Tower COFF. linked.symbols and provider.symbols identify both sides.
* bin/matrix/linked.exe uses a descriptor-recording Vulkan loader and the
  same release DLL. Every region field, the array address, command order,
  scopes and forwarded handles are checked. Wine tracing in record-linked.err
  locates both native modules. capture-linked.err locates the release DLL
  and Wine's system32 Vulkan loader for the physical-device execution.
* guarded-raw.gz and guarded-linked.gz each contain a complete fresh
  27,542,768-byte stream. Both match the original control capture and the
  independent verifier. clean/guarded-linked.gz contains the clean replay.
  The whole stream SHA-256 is
  5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811.
  The body contains 27,541,504 transfer bytes, 1,024 fragment bytes and
  240 guard bytes. oracle-linked.log records the 256 verified samples.
* fault-layer, fault-mip and fault-row logs identify the first differing
  atlas byte. Their exit status is 3. The expected/observed bytes are 37/0
  at 64, 5/90 at 64 and 0/118 at 0. Positive linked runs exited 0.
  The clean and initial PE imports, symbol tables, raw stdout/stderr,
  phase/individual statuses, time samples, buffer and retirement traces,
  native link maps and sanitizer disassembly accompany the captures.
* elf/ contains the host-built provider. The ELF object matches slot 12's
  hash. LLD linked this host's DSO. Its SONAME, single Vulkan dependency,
  two API imports and sole public entry are in provider.elf. plain-needed.txt
  identifies the external DSO used by the native descriptor test.

## Replay on host 11

The prepared SDK, installed host NVIDIA ICD, working GPU access, Xvfb,
xauth and existing Tower reader are required. current-platform.txt and
packages.txt record the host and SDK. Set PACKET to the absolute extracted
directory, PREPARED_SDK to the SDK root and D to an empty absolute directory.
The following commands use host 11's checksummed, registered public-seven
reader. A reader of the published rendering/windows-vulkan-upload-1512cb96
ref at 4d40a3b0 supplies the same base. The bundle requires 4d40a3b0,
1512cb96 and f4494a9e. No access to the Draw repository is required.

```bash
set -euo pipefail
id=9821d998-31d1-4665-8369-27063d5d5d84
(cd "$PACKET" && sha256sum --quiet -c SHA256SUMS)
git init -q -b main "$D/src"
git -C "$D/src" fetch --depth=3 file:///tmp/osd-6cd74574/verify \
    refs/tags/public-seven:refs/tags/public-seven
git -C "$D/src" bundle verify "$PACKET/$id.bundle"
git -C "$D/src" fetch "$PACKET/$id.bundle" HEAD \
    refs/tags/rendering-windows-osd-9821d998:refs/tags/rendering-windows-osd-9821d998
git -C "$D/src" merge --ff-only FETCH_HEAD
D="$D" PREPARED_SDK="$PREPARED_SDK" bash "$PACKET/replay.sh"
gzip -dc "$PACKET/guarded-linked.gz" | cmp - "$D/e/bin/linked.raw"
"$D/e/bin/verify_capture" "$D/e/bin/linked.raw"
```

replay.sh checks both previous packet manifests, rebuilds the release and
C caller, and relinks the checksummed frozen fixture/shader inputs. It
executes build.sh, session.sh/check.sh, audit.sh and native.sh in sequence.
clean-replay.log records all phase results and the 14 product hash checks.
build.log and native.log record the expanded toolchain commands. check.sh
passes each documented environment and argument list to run.sh, which
stores stdout, stderr, process status and wall/user/system seconds and peak
RSS in KiB. The original packets contain the commands and bytes to rebuild
the frozen fixture, raw control and shader variants. The verifier's source
and the C caller's public header are in the Git bundle.

The Vulkan API reported discrete Quadro RTX 6000, device 0, UUID
26f60f6cead65faf0253a959b2e93a2d, NVIDIA 615.71.10, API 1.4.351 and queue
0/0 in both healthy lanes. Khronos synchronization validation was requested
on the host; Wine's host loader logged the layer insertion at instance
and device creation. The healthy guest debug-utils count was zero.
The explicit guest layer probe exited 1 with -6. Faulting shaders exited
at the sample check before reporting a guest warning/error total.

The Win64 trapping UBSan run covered the SDK C boundary and capture helpers.
Linux ASan and TSan instrumented the Tower provider and observer and C
boundary with four concurrent libc pthreads. The native TSan startup
failures and successful retries are accounted separately. Win64 ASan
could not link its target libraries, and Clang rejected Win64 TSan.
The driver and Windows Tower code were outside that instrumentation.
See the final journal entry for the per-shape recording measurements,
old-caller regressions, lifetime observations and remaining coverage.
The fixture uses synthetic texels. Draw's assets, application execution
and physical Windows remain unverified.

The initial session launch exited 127 on a relative script path, and the
initial native wrapper returned 1 on an overly specific expected ASan
linker message after the completed ASan/TSan tests. check-initial.log,
development/native.log and the clean logs preserve the diagnostics and
successful replay. Compiler and Draw sources were outside this change.
