# Linux external Vulkan application · slot 12

**Ordinary source-to-executable works.** The external application builds in
one packaged towerc invocation with the paths to the released graphics DSO,
Vulkan loader and libatomic. The SDK still has sixteen exports. Seven calls
in the application's actual PIE resolve to that DSO. The app uses the
published image owner, clear recorder and guarded row-copy contract. It owns
its submit, fence, readback and retirement. No shader or function-pointer
draw import is needed for a clear.

| Review identity | Value |
| --- | --- |
| Assignment | de888912-9eda-4313-81fc-8ae243cbee02 |
| Public parent | 851e26d8aa6f3b6e492668f4b9c5655184ca2c85 |
| HEAD | 203ff2a394be11b73f6daf0ef8d7de65b59de782 |
| Tree | 2d421f7de851df57f2e96c97338eef9c7e95b90d |
| Bundle member | linux-external-app-de888912.bundle |
| Bundle SHA-256 | c8eeaae92d645ec96e344df0b3392334689857cc4ced7d85e137d5f8fcfe0a32 |
| Compiler | 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896 |
| Foundation | e0caac02144c79f1e255160fd6eae8d0219218ea15967e5cd7730dc6ea2c96a5 |
| Selected Linux runtime IR | 84a9621b33d5b610f427d3a3e4ebd0f1018df3e7d3805c78c21781ac3e9776c9 |
| Graphics DSO | 2d924e642e1820a8651015802bf56c332215178db373709ee80a5f5d91be76bf |
| Vulkan loader | 91dd2cb10ee4de7b77d0624938ff0a7542641e5348708d0d8c42d9404476d152 |
| Direct application ELF | 6a33bb255a2690dc18fa106c2cfe3ad397e6f1977d331162d6545694457f05a0 |

## Reproduce

Restore in a checkout containing the public parent, then run both Bash blocks
under “Build and run an ordinary Tower application on Linux” in
`scaffolding/library/graphics/vulkan/graphics_so_linux.md`. The exact commands
are also in `provenance/guide.sh`. From the restored repository root run
`bash /absolute/path/to/provenance/guide.sh`. The first block builds the
release, copies the two application files outside the tree, invokes towerc
and runs the resulting executable. Set TOWER_SDK_ROOT if the Linux SDK is
extracted, and expose that SDK's tools, shared libraries, ICD and layer paths.

```sh
git bundle verify /path/to/linux-external-app-de888912.bundle
git fetch /path/to/linux-external-app-de888912.bundle refs/tags/linux-external-app-de888912
git checkout --detach FETCH_HEAD
```

The receiver check began with the pinned parent alone, established HEAD's
absence, fetched the bundle, checked its parent and tree and executed the
guide verbatim. It reproduced both application ELFs, DSO and device outputs.
The source bundle introduces a single Tower file and two documentation edits.
The shared checkout had local work and refused the initial pull. All changes
are in a separate detached checkout and are retained for manager review.

## Results

* The input identities are the Git revisions and
  SHA-256 digests above. The historical row-copy and CPU oracle are from the
  rendering commit 3dd5f11f, a direct child of the compiler base a580e70a.
  Both sources match the SDK. Their fingerprints are in
  `provenance/inputs.sha256`. The four RGBA texels are 17,34,51,255 with
  row pitch 12, offsets 4 and 16. Pitch 7, span 19 and a short source failed
  without altering any guard.
* The RTX 3090, Vulkan 1.3.289 / NVIDIA 565.57.01, returned zero validation
  warnings/errors and exited 0. llvmpipe, Vulkan 1.3.230 / Mesa 22.3.6,
  independently did the same with the frozen executable and DSO. Both traces
  captured a successful SDK submit and wait on the same fence. Mapping, copy
  and unmapping preceded SDK retirement of the same view, image and memory,
  then device destruction. Memory dumps matched all 16 mapped bytes and all
  32 guarded caller bytes. Guarded SHA-256 was
  19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374.
* The existing exported-main smoke fails direct executable emission with
  `Link failed: duplicate ELF symbol: main` (exit 1). Its library-mode object
  needs no runtime symbols. The documented object link succeeded and matched
  the output of the retained previously cc-linked smoke. A copy with an
  ordinary top-level entry also succeeded using just the SDK and loader.
  A missing explicit SDK path returned 1. Removing its runtime search
  directory returned 127.
* Ninja consumed the source driver's executable and object depfiles. Separate
  touches of each explicit DSO, a persistent shader-client object and the
  selected runtime IR each rebuilt the executable once, followed by a clean
  run and matching application bytes/output. The object stayed clean throughout.
  towerc itself runs each time. Its object-link mode rejects --depfile.
* Three timed warm builds on the EPYC 7282 used one process at a time on the
  same 15.36-CPU quota. Mean direct/split build times were 0.977/0.990 s at
  one job and 1.077/1.093 s at four. Every program matched its route's
  reference ELF and checked hardware output. CPU, RSS and run timings are in
  the journal table and the individual samples under `profile/`.
* Address-only ASan on the application IR passed on both devices. Unfiltered
  LSan exited 1 with 3,511 bytes in eight allocations. Allocation frames resolve
  inside the pinned validation layer. The published clear fixture recorded the
  same count. TSan failed at startup (139, denied ADDR_NO_RANDOMIZE). Native
  Tower UBSan, noncoherent staging and device loss remain open. The production
  graphics DSO and driver ran uninstrumented.

## Packet contents

`elf/` holds the ELFs, depfiles, dynamic bindings, sixteen exports, application
imports, reference executable and missing-library controls. `device/` holds
independent reference bytes, debugger dumps, matched handle traces, allocator
observations and device logs. `deps/` holds the Ninja rules and single-touch
checks. `san/` includes successful address-only outputs and separate failed
leak and thread reports. `provenance/` includes reviewed sources and patch,
package/tool identities and restored guide commands. `scripts/` and `logs/`
preserve the commands, including failed experiments. File digests are in
`SHA256SUMS`. The entry guide runs independently of this packet's slot paths.
