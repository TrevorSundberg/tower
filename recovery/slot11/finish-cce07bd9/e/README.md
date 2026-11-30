# Win64 blocking upload finish on host 11

Assignment `cce07bd9-4039-4a29-87d6-7d955443b83f`. The frozen worker
revision is in `revision.txt`. Its Git parents preserve the reviewed
five-entry integration, the complete c40dae39 history, and the separate
208ebc4d header correction. The final five-entry base is
`rendering/windows-vulkan-frame-c40dae39` at `3720ea50`. The tested
provider and header came from `rendering/vulkan-command-finish-d1f468c3`
at `4b1f0af2`; the finish source is byte-identical to `d1f468c3`.
The previous bare-ID archive and header supplement, with both bundles,
are in `prior/`. All source changes are local to the separate Tower checkout.
Publication belongs to the rendering manager.

## Reproduce

Validate the packet and rebuild on this machine with an empty directory.
The full tracked source snapshot and all fixture inputs are included.
The release build uses the verified checked-in Linux x64 development
bootstrap, LLVM 19 and the pinned MinGW-w64 and Vulkan SDK. The replay
uses the installed NVIDIA ICD, Linux system libraries, the 29 checksummed
packages in packages.txt and a private Wine prefix and X display.
Use PREPARED_SDK for a previously restored SDK. Without it the original
package restoration script verifies the public Debian downloads.

```sh
sha256sum --quiet -c SHA256SUMS
D=/tmp/fresh-cce07bd9 PREPARED_SDK=/absolute/path/to/sdk bash replay.sh
```

For independent Git review fetch the named manager base into a local
repository and run these commands from its checkout.

```sh
id=cce07bd9-4039-4a29-87d6-7d955443b83f
git bundle verify "$PACKET/$id.bundle"
git fetch --no-tags "$PACKET/$id.bundle" HEAD
git checkout --detach FETCH_HEAD
sha256sum --quiet -c "$PACKET/source-files.sha256"
```

`independent-bundle.log` records a fresh shallow local reader containing
the manager base before bundle import. Its resulting source files matched
the full source manifest. The source archive can also be unpacked directly.
The public build and C link examples are in
`scaffolding/library/graphics/vulkan/graphics_dll_windows.md`.
The shipped release DLL, import library and map are in `bin/`, the public
C headers in `include/`. Use `bin/tower_graphics.dll` for deployment.
The matrix and fault subdirectories contain isolated test loader DLLs.

## Observed behavior

- LLVM identified a native AMD64 PE DLL with six public ordinals, no
  entry point and six imports from vulkan-1.dll. The finish aggregate
  owns end/submit once each. The new C transport imports only ordinal 6
  from Tower. The raw upload program imports its finish calls directly
  from Vulkan. Both use the same upload object exporting run_upload. See
  actual.pe, export-table.txt, definitions.txt, fixture-symbols.txt,
  raw.pe, linked.pe and bin/tower_graphics.map.
- Hardware runs used Wine 8 on Linux, Quadro RTX 6000, NVIDIA
  615.71.10, UUID 26f60f6cead65faf0253a959b2e93a2d, device-reported
  Vulkan 1.4.351, requested core 1.3, family 0 queue 0. A positive
  upload process exited 0 after checking 64 full 16-byte destinations
  with alternating 8-byte payloads and four guards on each side. The
  guest debug-utils callback saw zero warnings/errors. Guest explicit
  Khronos layer creation returned −6. Host synchronization validation was
  requested and host Khronos device layer insertion was observed.
- The matrix-normal output proves exact E, ES and ESI prefixes and signed
  results −4, −1, +1 for the independent Vulkan C sequence and the C call
  through the actual release DLL. The recorder checks all descriptor fields,
  the primary, null fence, accepted/retired state and no further calls.
  The 18 separate fatal C controls exited 1. Six idle fault PE runs,
  with real end and accepted submit, returned the injected result. The
  owner's independent device PFN drained that same queue first, then
  all 16 bytes equalled a5a5a5a53031323334353637a5a5a5a5. The .exit,
  .log, .err and .calls files retain process status and raw/selected calls.
- The frozen preceding counted raw and five-import programs retained their
  336-byte content and guards, including the 240-byte staging order. The
  38-case HUD/OSD matrix, earlier C executables and CPU guard controls
  matched their original outputs. Both gate lanes observed VK_NOT_READY
  before host release, subsequent completion of both fences and a set
  event. Prior binaries were loaded against the new DLL.
- `sample-*` covers five alternating fresh-process pairs after warmup.
  Timing rows record wall, user, system seconds, peak RSS KiB and exit;
  counted regression timing uses the previous four-column format with
  separate .exit records. All timed outputs were checked. QPC reports
  first, second and sum of 64 finish calls. `development/` retains
  earlier fixture observations which used additional unused Tower export
  roots. Published measurements use the final inputs. The journal in the
  source snapshot gives the medians, hardware, compiler and limitations.
- Win64 trapping C UBSan passed both recording and hardware paths.
  Win64 ASan failed to link its target runtime; Clang rejected PE TSan.
  Linux ASan and TSan instrumented the finish provider, recorder and
  four-pthread stress test. Sanitizer startup failures are retained
  separately. See sanitize.sh, pe-san.sh, the link maps, function
  disassemblies, status files and stderr. Native Windows, real device loss,
  noncoherent memory, WSI and the full Draw application were untested.

`replay-final-tip.log` records the successful clean comparison and checks.
The first launch had a self-referential prepared-SDK argument. The next
exposed a missing PE inspection in the recording-loader setup. A further
byte comparison found two private diagnostic COFF symbol names containing
the absolute fixture directory. The final fixture recipe gives those two
local names stable module suffixes before the test link. The release
build commands and DLL did not need any change. `development/qpc-build`
contains the timed executables. The dumps of .text, .rdata, .pdata, .data,
.tls and .reloc match the corresponding sections in the distributed test
executables byte for byte (timed-sections.sha256). The final replay also
repeats the checked timed runs using the distributed bytes.
The replay starts its private persistent Wine server before the first PE;
a previous run tried to start it while the warmup server was still live.

The clean replay results are in `clean/`. A zero exit for a positive
test and exit 1 from an expected-fault PE are recorded separately. PE
sanitizer build failures and Linux TSan startup attempts retain their own
statuses. No timings from recording-only or failed trials enter the
hardware comparison.
