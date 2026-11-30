# Win64 Draw staged buffer recorder, host 11

Assignment `55b94649-bba9-4cf7-a4e5-0ebf63060a78`. The bundle's HEAD
contains the complete ed308ca0 Win64 lineage and the seven-export
candidate. The auxiliary tag `upload-replay-55b94649` contains the
small test recipe and pinned fixture inputs. Use HEAD for source review.
The release DLL and import library are in `bin/`. The public C headers
and both C linkage paths are available for inspection in `link-source/`.
Production source came byte for byte from the registered Tower topic at
dadf38c0, first implemented at 2ebc7ab2. The indexed draw header comes
unchanged from the Win64 base. See provenance.txt and source-blobs.txt.

## Verify and replay

Verify the sibling archive checksum before extraction. In the extracted
packet, run `sha256sum --quiet -c SHA256SUMS`. The SDK lock, host setup
and relevant binary hashes are in packages.txt and platform.txt.
The clean replay used the host's installed NVIDIA ICD, isolated Xvfb/Wine
state, existing prepared SDK and checked-in Tower development bootstrap.
Set BUNDLE to the absolute path to the standalone job-ID bundle and
LOCAL_TOWER to a Tower repository containing the registered remote ref.
Start with a new temporary directory and a clean SDK path.

```bash
id=55b94649-bba9-4cf7-a4e5-0ebf63060a78
BUNDLE="$PACKET/$id.bundle"
work=$(mktemp -d)
git init -q "$work/source"
cd "$work/source"
git fetch --depth=4 "file://$LOCAL_TOWER" \
  refs/remotes/origin/rendering/windows-vulkan-frame-c40dae39:refs/tags/manager-base-3720ea50
git bundle verify "$BUNDLE"
git fetch "$BUNDLE" HEAD refs/tags/upload-replay-55b94649:refs/tags/upload-replay-55b94649
git checkout --detach FETCH_HEAD
git show refs/tags/upload-replay-55b94649:replay.sh > "$work/replay.sh"
D="$work/build" PREPARED_SDK=/tmp/finish-cce07bd9/sdk bash "$work/replay.sh"
```

The initial fetch supplies the history through 3720ea50. The recipe needs
no additional downloads. It rebuilds the DLL, import library, recorder
COFF, original consumer, raw and linked upload PEs, and checks all six
hashes before execution. It builds the isolated recording loader in a
different directory. The release command, C compiler and linker commands
are in build.log. audit.sh validates COFF definitions, the actual DLL
map/import/export tables, PE caller imports and command-buffer reuse.
The actual export list, per-module imports and C symbols are in exports.txt,
release.pe, linked.pe, raw.pe, prior-linked.pe and the *-c.symbols files.

## Acceptance

- The new public entry has ordinal 7. The release has seven definitions,
  eight named imports from vulkan-1.dll and a zero entry point. The normal
  SDK C consumer wrappers import recorder and finish by name. The release
  forwards only to core vkCmdPipelineBarrier2. capture-small-linked.err
  identifies its release tower_graphics.dll and Wine's system32 loader.
- Both recording-only PEs checked the original three handles, call order,
  the region and every dependency and memory-barrier field. Each returned
  normally for sizes 1, 73, 67108864 and 4294967369. The isolated loader
  is the test double for Vulkan. The Tower DLL is the release binary.
- On Wine 8 the physical Quadro RTX 6000 reported API 1.4.351, NVIDIA
  615.71.10. Both arms requested core 1.3, queried and enabled sync2,
  and used family 0, queue 0. Explicit guest Khronos layer creation
  returned −6. With a guest debug-utils callback, host synchronization
  validation requested and host Khronos device-layer insertion observed,
  the positive tests reported zero callback warnings/errors.
- Both C implementations recorded and then finished on the same queue.
  The Tower fixture compared every byte after separate host readback.
  It reused one resettable primary after each successful retirement.
  The two small streams have 64 × 88 guarded bytes, SHA-256
  464400b39d3b85b232fc092a41fa409846d7ad845e6383f5b69752514b98cdbe.
  Both large streams have 2 × 67108880 bytes, SHA-256
  00ff1657355954087fdc48ca2cb3acc6d2bd6f0b487aaf58a081595342a4ac71.
  These are the Linux reference digests. Four separate *.raw.gz files
  retain all measured bytes. Run `gzip -dc FILE.raw.gz | sha256sum`.
- finish-controls.log covers signed failures −4, −1, +1 at end, submit
  and same-queue idle. The eighteen fatal controls each exited 1. Both
  gate cases observed a pending subject fence before release and both
  fences plus the GPU event afterward. The frozen prior named-import
  counted consumer retained its 336 guarded bytes.
- sample-* records the three alternating timed pairs per size after
  capture validation, including process status, wall/user/system
  seconds, peak RSS KiB, QPC frequency and checked result. The journal
  records medians. QPC intervals are host recording times.
- Win64 C trapping UBSan completed both recording checks and both linked
  hardware sizes. Win64 ASan link errors and the Win64 TSan target error
  are retained. Linux ASan/TSan exercised the instrumented recorder with
  four libc pthreads and stack-private descriptor state. The TSan startup
  failures are recorded separately. Physical Windows, actual device loss,
  Draw process adoption, driver instrumentation and GPU timing remain open.

The initial fixture compile had an incompatible opaque CRT file handle.
The first independent replay found an additional private COFF diagnostic
symbol containing the absolute fixture-module path. The build normalizes
the three path-qualified private names in the fixture object. The
initial timed caller binaries are in development/. The .text, .rdata,
.data, .pdata, .tls and .reloc contents match the distributed callers;
timed-sections.sha256 records those comparisons. The clean run also
repeats the checked timings on the distributed PE bytes. The isolated
replay-input tag and the production checkout remain independently
inspectable. Original prior handoffs remain at their own job IDs.

The clean reader ran the matrix at eaa582c2. The delivered HEAD
1512cb96 adds only the journal entry recording that replay and its
commands. A second bundle import verified the final source tree and the
unchanged recipe. clean/ contains the independently rebuilt run's logs.
