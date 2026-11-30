# Host 11 Win64 Vulkan qualification

Assignment `0ae93a6e-1247-4d63-83a0-936eefe7071c` ran the published five-import
SDK at `49a7e06f2e0939d59734cf17425b0b36e870d309` against two imports at
`53c0d291d98a2e0f0fcfba6506cc6b726ccab86e`. RESULTS.md gives the command,
queue and mapping observations. checks.log and normalized.log index the
individual signed, ordered traces. Each successful process checked both
counts, both 20-byte commands, both pitched destinations and their guards.
Each of the four 112-byte captures matched SHA-256
`a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.

| Actual PE | SDK | SHA-256 |
| --- | --- | --- |
| bin/counted.exe | Five, ordinary | 163d46f203238c78bd7808c9818e30809f76eecebdcccdb2ead5177e160686e3 |
| bin/caller.exe | Five, CRT | 8610ea13219e08273cfa21b86f6a2c4c01e882f5aaee1806d7bce7d2a9b4c0ae |
| bin/before-ordinary.exe | Two, ordinary | 234e63c0c04b896b57dfe8586ce45892ad79504b44b993b9f798173bf9d5c9b3 |
| bin/before-crt.exe | Two, CRT | ac8de3c770961e3aba47d17fc7192d23bb29d07ec6bb3219531b6d82de574286 |

The worker built each arm from its own Git-free export using the README's
`counted_win64/build.sh`, one Tower job, and the pinned Linux compiler.
The build used LLVM 19.1.7, glslang 12.0.0, SPIRV-Tools 2023.1, the
included MinGW static libraries and fixtures/vulkan-1.lib. The actual
build overrides were MINGW_SYSROOT=$E/inputs/mingw and MINGW_GCC_LIB=$E/inputs/gcc.
The seccomp launcher denied socket creation and connect during the builds.
products/ holds PE tables, SDK DLL objects, link maps, depfiles and their
input hashes. fixtures/sdk-source.tar.gz includes bootstrap/linux-x64 and
the SDK scaffolding tree at 49a7e06f. fixtures/source.sha256 verifies its
regular files after extraction. The exact control import selection is in
fixtures/two_import_control.tower with its Git diff. fixtures/cpu-git.txt
identifies the row and oracle blobs on the first rendering child of
a580e70a. Both matched the tested source. logs/row-controls.out records
the CPU pitch, span and guarded row cases.

## Device and probes

The working directory was bin/. This is the healthy ordinary invocation.
Use each of the four PE filenames above with the same arguments.

```bash
VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json \
VK_LOADER_DEBUG=layer VK_LOADER_LAYERS_ENABLE=VK_LAYER_KHRONOS_validation \
VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT \
wine64 ./counted.exe counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv --external-layer
```

environment.txt and scripts/env.sh select Wine, the host loader, ICD and
layer search paths. session.sh starts a private prefix and display.
host.txt and toolchain.sha256 identify the local installation. products.sha256
covers the actual PEs, adjacent graphics and Vulkan loader DLLs, shaders,
both import libraries and the retained Wine and host loaders. Wine selected
the adjacent vulkan-1.dll as a built-in. Its mapped backing file in the
Wine installation had the same hash. logs/*-load.err records the guest
paths, host layer insertion and device selection. logs/maps.out and
loaded.sha256 record mapped files. nvidia-glcore.sha256 identifies the
ICD implementation reached by the procedure probes.

| Files under logs/ | Observation |
| --- | --- |
| *-load.* | Normal Wine argv, stderr, stdout, status, full guarded bytes |
| *-device-shader.*, *-device-draw.* | DLL entries, verified shader word counts, live device lookup and two counted calls |
| *-cmd-M.* | Public and loader entries, command slot, submit descriptor, queue/fence identity, signed submit/wait/drain controls |
| *-stage-M.* | Actual memory type table, three buffer allocations/binds, returned signed command errors, map/consumer and canary controls |
| *-icd-M.* | NVIDIA ICD lookup and dispatch addresses, ordered hardware driver entries and injected guest results |
| native-*, mapping.log, recording-* | Native sanitizer results, Tower mapping recorder and Win64 recording controls |

The debugger obtained the ICD's device lookup from vk_icdGetInstanceProcAddr.
It registered execution probes on 25 named function pointers returned to the
Khronos layer, including all 12 distinct vkCmd operations in this fixture.
The ordered lists in observed/*-icd-*.events cover those selected functions
and include all 32 recording commands on the completed recording path.
Wine's separate thunk trace supplies resource destruction and handle
identities. A device-procedure lookup alone does not count as a forwarded
call. The ICD object address identifies the native queue or command within
one process. Absolute addresses change across processes. The guest debugger
used module loads, PE export tables and the CRT link map to locate the calls.
The consumer breakpoint was checked in each healthy PE at RVA 0x2990
(ordinary) or 0x2e10 (CRT). The rejected map runs returned before that stop.

| Mode | Guest action |
| ---: | --- |
| 0 | Healthy queue/descriptor trace |
| 1 | Real submit, wait −1, real same-queue drain |
| 2 | Submit −2 |
| 3 | Real submit, wait −1, drain −2 |
| 4 | Submit −4, drain −2 |
| 5 | Reset −1 |
| 6 | Begin −2 |
| 7 | End −4 |
| 8 | Real submit and wait, map −5 |
| 9 | Separate initialized 72-byte output at the DLL's prepare entry, end −4 |
| 10 | Healthy paired allocation/consumer and hardware ICD trace |

The debugger intercepted each selected failure at guest loader entry.
Mode 9 wrote bytes 1 through 72 before the export used its output, then
compared each byte on the return to the caller. It supplied no value to
the application's ordinary rejection runs. Modes 3 and 4 exit before the
application's final validation-count print. All healthy runs and all
normally retiring fault runs reported zero warning/error callbacks.

## Offline replay

On the prepared host 11 worker, extract the packet to a directory and run

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
export PREPARED_SDK=/tmp/finish-cce07bd9/sdk
export EXTRA_TOOLS=/tmp/win64-4c63ff5e/tools
w=$(mktemp -d)/qualification
bash scripts/replay.sh "$w"
```

The two external directories are extracted tool/runtime packages. Their
package manifests are in fixtures/. The NVIDIA driver, ICD JSON, GPU access,
Xvfb, Xauthority and ptrace for an owned child process are required for this
device replay. No Git checkout or network fetch is needed. The replay script
uses a fresh prefix, builds both arms in new directories, compares their PE
and library hashes, and runs every hardware mode above. It fails on an
unexpected driver sequence, resource identity, signed diagnostic, capture
or status. The fresh replay on host 11 reproduced the manifest products,
36 ICD traces, 20 queue traces and 21 staging/command probes. replay-receipt/
retains these fresh raw transcripts and normalized results separately.

For the supplemental native and recording checks on the same prepared host,
run from the packet directory after the device replay.

```bash
export D="$w"
mkdir "$D/native" "$D/e/native"
cp fixtures/cpu.tower "$D/e/fixtures/"
cp -a recording "$D/e/"
bash "$D/e/scripts/native.sh" >"$D/e/logs/native.session" 2>&1
bash "$D/e/scripts/mapping.sh" >"$D/e/logs/mapping.log" 2>&1
bash "$D/e/scripts/session.sh" "$D/e/scripts/recording.sh"
```

Native sanitizer status files are evidence of the individual launches.
ASan/LSan with the validation layer enabled found leaks, and neither TSan
process completed. native/ contains the instrumented caller functions and
link maps. The release graphics provider was uninstrumented. recording/
contains the previous 22928275 ordinary and trapping-UBSan C harnesses, the
current byte-identical provider, and a separate recording vulkan-1.dll.
These four reruns used the recording loader and exited 0. The pe-address
and pe-thread logs are the earlier target capability checks. Only the
native Tower mapping recorder exercised noncoherent visibility.
logs/initial-loader and logs/initial-stages retain unsuccessful probe
attempts. logs/mapping-initial.log records the incomplete sysroot; the
successful recorder link used its startup objects and the system libc.

## Git handoff

pinned-sdk.bundle holds the documentation commit 60bd046e on the tested
49a7e06f. While the worker ran, the rendering coordinator published a new
buffer implementation at a2d79120. The worker kept that tip's build
selection, resolved the README overlap and rebased the documentation for
review. review.bundle has prerequisite a2d79120 and HEAD identifies the
result. Hardware evidence here applies to the four PEs listed above. For
example, in an authorized local checkout containing the respective base

```bash
git bundle verify /path/to/packet/review.bundle
git fetch /path/to/packet/review.bundle HEAD
git diff --stat FETCH_HEAD^ FETCH_HEAD
```

The original shared checkout kept its existing local commit. The isolated
read-only-source clone initially lacked five promised blobs. The worker
restored those exact blobs from the registered checkout and confirmed that
only the two documentation paths changed. The final pull used the published
rendering remote's partial-clone filter and found the review base current.
