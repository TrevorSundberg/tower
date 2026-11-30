# Win64 tight color region builder

Job 6b525080-f381-4ba2-9972-1e21298e1e9e, host 11. Implementation
b8b59ccc86d4393117f5d27ec447ac42a3672c20 and handoff
7dd1e8ac3b9e3e95f033d3a070a1bc3a12b29828 are local commits based on
8f8076481bbdccb55d6ccb43478855a8336543e4. The job-ID bundle advertises
HEAD and refs/tags/rendering-win64-tight-regions-6b525080-report. That
base is its sole prerequisite. inputs/ contains the intact 12a29d40
archive with its base bundle, frozen native SDK fixture and the original
ordinal-eight release. The new DLL and import library are in artifacts/
alongside both public headers, caller/provider COFF files, link maps, the
C main, the hardware executable and the maximum-span/shift test.

## Replay

Extract the archive on host 11 with the prepared SDK, LLVM 19 tools,
Xvfb, xauth, the NVIDIA ICD and the same Quadro. The registered complete
ordinal-eight working snapshot is sufficient. The read-only fetch uses
depth one because older, unrelated history is incomplete on the worker.
D must name a new directory. The script verifies the three manifests,
imports the baseline and handoff bundles, validates the changed source
and rebuilds using the checked-in Linux x64 bootstrap.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
export D=/tmp/tight-ordinal-nine-review
export TOWER_READER=/tmp/osd-9821d998/src
export PREPARED_SDK=/tmp/finish-cce07bd9/sdk
bash replay.sh
```

build, check, compat and native must exit zero and all 15 product hashes
must match. scripts/ contains the exact commands. results/final-replay.log
identifies the imported refs and each phase outcome. products.sha256
uses paths relative to the replay's e directory. results/original,
source-replay and final contain expanded compile/link commands,
individual process logs, timings (wall, user, system, peak KiB, exit),
full loader traces, PE tables, fields and sample verification. The
`*.raw.gz` files contain the complete synthetic stream. To verify one:

```sh
gzip -dc results/final/capture.raw.gz > "$D/checked.raw"
sha256sum "$D/checked.raw"
"$D/e/bin/verify_capture" "$D/checked.raw"
```

Expect 5b950be5050057096468fe29f087c5a3a5186d8de1910b174f5ba233ba44c811
and 256 matching sampled RGBA texels with every guard intact.

## Results and interpretation

- The reviewed header and Tower source have the same Git blobs at
  0e385907, the GPU-tested dependency 36c01243 and this handoff.
  inputs/source.sha256 also locks the recorder. The 1472-byte Linux
  ELF matches the reviewed object. The prior six COFFs compare exactly.
  The C main imports both functions from the generated import library.
  See check-release.exe.pe, gpu-release.exe.pe, tower_graphics.dll.pe,
  linkage.txt and the three artifact link maps. The new DLL maps
  the recorder to 8 and the builder to 9. Its only import module is
  vulkan-1.dll, supplying the same nine Vulkan functions as before.
- fields-release.txt contains each actual SDK region index and all 13
  member values in declaration order. The initial 16 rows describe
  fonts/bitmap/inverted/firmware/images. The next two check offsets
  over 4 GiB, then four rows exercise combined layers and mip levels.
  Counts 6/2/2/4/2 and the 28 recording barriers (12/2/2/8/4) are in
  record-release.log. The recording loader checks handles, original
  pointer, field values and transition scopes synchronously. The full
  device run uses the Wine system loader. The SDK build/check commands
  and old failing single-symbol link are preserved in the original packet.
- The full device capture contains 27,541,504 transfer bytes, 1,024
  shader sample bytes and 240 guard bytes. retirement-release.trace
  shows 90 ordered operations including ten paired submits and idle
  waits on the same queue. buffers-release.trace checks the bound
  buffer/memory pairs against destruction after each idle. The
  old-eight client also matches the complete capture with the new DLL.
  The older counted, smoke and small/large upload regressions passed.
- The GPU reported discrete Quadro RTX 6000, device index 0, UUID
  26f60f6cead65faf0253a959b2e93a2d, NVIDIA 615.71.10, API 1.4.351,
  queue 0/0, sync2 enabled. Wine 8 used built-in vulkan-1.dll and
  winevulkan, the host Vulkan loader and the NVIDIA ICD. Host Khronos
  layer insertion and the guest's zero debug-utils count are in the
  capture logs. Explicit guest validation-layer creation returned -6.
  Draw's real files, application and physical Windows execution are open.
- CPU cost samples and QPC frequency are in cost-{raw,linked}-{1,2,3}.log.
  They use one caller. Small batches build 1M lists over the inventory.
  Large batches build 25k lists of 1024 descriptors. The raw path uses
  the frozen directly linked SDK control. The DLL path uses the C SDK
  adapter and the ordinal-nine import. The journal gives separate first
  and second batches, whole-process CPU, RSS and hardware measurements.
- native.sh identifies the LLVM-instrumented builder and libc pthread
  harness. Linux ASan/LSan and trapping C UBSan checked the actual SDK
  structs. ASan and TSan exercised four private maximal-chain clients.
  See the per-attempt exit/stderr files for TSan startup outcomes.
  Win64 used C trapping UBSan. Its ASan runtime import libraries were
  unavailable and Clang rejected Win64 TSan. The production Win64 Tower
  object and the graphics driver ran outside these sanitizers.
- The initial unbounded fetches from incomplete historical Git readers
  failed before building. Both transfer diagnostics are retained under
  results/. The successful replay uses the public ordinal-eight tree
  with depth one. No renderer, compiler or Draw publication is required
  for local replay.

## Final named-tip replay

The named handoff at 7dd1e8ac passed all four phases and all 15 locked
hashes. Final control/linked wall times were 1.20/1.32 seconds, user +
system CPU 1.16/1.18 seconds, peak RSS 192732/192532 KiB. Both hardware
captures passed before timing comparisons. Linux TSan started on the
first original launch, the second source-replay launch and the eleventh
final launch. The other eleven launches failed before main at the
container ADDR_NO_RANDOMIZE personality check with status 139. Each
completed run exercised four threads and sixteen suites with zero
reported races. Both failed historical Git transfers exited 128.
