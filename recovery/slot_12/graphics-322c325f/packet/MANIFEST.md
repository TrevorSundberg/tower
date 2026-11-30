# Host 12 Linux graphics library

Assignment 322c325f-64d2-4ca0-8656-438ea23b6260. Review HEAD
`a877e719a92c76aaa1d016f23e3e8f016e1fbae5`, ref
`refs/tags/jobs/322c325f-64d2-4ca0-8656-438ea23b6260`.
The bundle prerequisite is `a0475562c71461cf11479e3a517d6bbf3925566a`.
It contains four local commits in order. The compiler, Windows recipe and
Draw files have no changes. Integration and publication belong to the manager.

## Use the release

The `release` directory contains the 14,816-byte Linux x86-64 DSO, the eight
SDK headers and the independently linked C executable with all eleven imports.
The executable supplies recording Vulkan entry points and checks each public
operation. Its RUNPATH is $ORIGIN. On host 12, from the extracted packet:

```bash
sha256sum --quiet -c SHA256SUMS
source ./host.env
./release/sdk-all-combined
llvm-nm-19 -D release/libtower_graphics.so
llvm-readelf-19 -d release/libtower_graphics.so
```

Use llvm-nm-19 and llvm-readelf-19 in the extracted SDK on this host.
The release SHA-256 is `d926aabb989ac25ac3a5aa79dd00b5f557124c39a04855018ac7f678d5efe715`.
SONAME libtower_graphics.so. DT_NEEDED libvulkan.so.1. All eleven dynamic
definitions match the C headers. All eleven undefined symbols in the DSO are
Vulkan loader entries. The counted draw calls the caller-supplied PFN.

From the bundled source checkout, the native build is one command:

```bash
scaffolding/library/graphics/vulkan/build_graphics_so.sh "$PWD/out" "$TOWER_SDK_ROOT/usr/lib/x86_64-linux-gnu/libvulkan.so.1"
```

For native callers on a conventional SDK installation, add the header directory
to the include path and link `-Lout -ltower_graphics`, adding `-lvulkan` when
the caller also makes Vulkan calls. The release page has a complete C example
command. `results/cc-driver.command` records its successful compiler-driver link
with the explicit sysroot and startup paths needed by host 12.

## Clean replay

Use an empty destination path that does not yet exist and a local Git repo that
contains the bundle prerequisite and its blobs. The pinned bootstrap, complete
resource tree and library sources come from that base plus this bundle. The
prepared native SDK, NVIDIA ICD and physical RTX 3090 are external dependencies.
The original SDK stage lives at `/tmp/tower12/sysroot` on this host.
`toolchain.sha256` and `native-tools.sha256` pin the used executables, loader,
validation layer, ICD manifest and core headers. There is no remote fetch in
the replay. Run from the extracted packet:

```bash
./replay.sh /home/agent/projects/tower /tmp/linux-graphics-fresh
```

This builds twice, compares all nine unmodified provider objects to the frozen
Linux controls, reproduces the link from those bytes, audits the ELF, recompiles
the old device caller IR, links the prior and combined paths, runs the SDK
matrices, checks the GPU captures and failure outcomes, and exercises the
address and thread recording builds. `clean-replay.log` is the transcript.
The first replay compared compressed encodings after both raw streams passed.
Those encodings differed. The corrected replay checks the decompressed capture.

Two independently failing diagnostics are reproducible after the normal replay:

```bash
export OUT=/tmp/linux-graphics-fresh/out RESULTS=/tmp/linux-graphics-fresh/diagnostics
./sanitize-device.sh leaks
# Separate invocation after inspecting the leak result.
./thread-device.sh
```

The full leak diagnostic exits nonzero on the observed report. The GPU TSan
diagnostic propagates the child's failure. `LANE=separate ./thread-device.sh`
runs the prior GPU link under the same runtime.

## Evidence index

| Evidence | Contents |
| --- | --- |
| input-revisions, results/source-diffs, results/create-source | Input commit identities, ABI ownership changes and exact copied image blobs. |
| frozen, frozen.sha256 | Prior ELF objects and DSOs from shader, command, buffer and texture releases. The counted control is the object built from eb5622c4. The previous frame DSO used begin, end (which owns submit) and extracted finish-only. |
| fixture, fixture/original | Frozen host-12 inputs from the 07587159 image release and earlier jobs. The raw capture and raw lifetime event stream came from job aea4af39. linux-tests.tar.gz is the graphics subtree from 07587159. The original transport scripts give source/build provenance for retained verifier and loader probe binaries. |
| results/audit | Header-derived exports, per-object nm, actual ELF and map. All nine native objects exactly reproduced the Linux control hashes. |
| results/sdk, results/record | Eleven-symbol loader trace, per-operation results and the individual checks. The existing C recording suites, C refusal and real C event example used the separate and combined forms. Return/command rows matched. |
| results/gpu, bin | Same frozen device/SDK caller objects linked to separate DSOs and to the single DSO. Independent preload probes record the actual Vulkan calls and forward to the loader. Bindings identify the provider and the driver-facing path. bin/combined and bin/separate are the real measured ELFs. |
| results/gpu/combined-trace | Full synthetic guarded capture compressed with gzip, raw handle/lifetime records, loader binding subset and Tower verifier results. The raw oracle is fixture/raw.bin.gz. Compare uncompressed bytes. |
| results/gpu/{separate,combined}-{1,2,3} | Checked warm comparisons with a fresh device per process. Time columns are wall ns, user µs, system µs and peak RSS KiB. GNU ld 2.40, Clang 19.1.7, Linux EPYC 7282, one caller and one graphics queue. Affinity 0–31, CPU quota 15.36. |
| results/gpu/{separate,combined}-oom | Driver writes its private slot, image creation returns signed −2, process exits 1. First image retired, second never bound, zero output bytes. |
| results/sanitize, results/sanitize-device | Instrumented function bodies, libc pthread and provider link maps, C trapping UBSan and ASan/TSan host checks; full GPU ASan and leak reports. |
| results/thread-device-combined, results/thread-device-separate, results/tsan-second | GPU TSan did not complete. Separate and combined crashed at 0x1048 inside TSan (exit 66). Separate startup failures were recorded independently. |

The RTX 3090 was selected by Vulkan at index 0, queue family/index 0/0, driver
565.57.01, API 1.3.289 and UUID cd3d9791fe794e0b3ec29fc16b74d31c. Five
source images and views remained live across 16 reads. Five transient targets
were also checked. All 189 lifetime events passed the same ownership/ordering
verifier as the raw control. Every successful capture matched 103,158,144
guarded bytes, SHA-256
`140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b`.
Khronos synchronization validation reported zero warnings/errors. Full GPU
LSan reported 4,187 bytes in 15 allocations on each path. Ownership remains
unresolved. CPU TSan and ASan each completed 108 bound-view calls over four
threads. The shipping Draw application and physical Windows are outside this
Linux run with synthetic textures on physical hardware. The per-entry coverage table and full measurements
are in graphics_so_linux.md and the project journal in the source bundle.

The final clean replay returned zero. Both its DSO and its eleven-import SDK
executable reproduced the delivered binary hashes. Host TSan completed on the
22nd clean-replay launch after 21 address-layout startup failures. The replay
also independently verified the 189 raw event kinds and the live handle
relationships. These results and the separate leak/TSan failures are retained.
