# Tower Pages release handoff, Vast 12

Assignment `9c9a47d6-62f2-445e-8320-322a3aa049fd`, 29 November 2026. The acceptance check requires the ordinary cross-enabled build on the exact repaired source, a usable shipped compiler project, passing release gates on the resulting site and a reproducible fast-forward from the specified Pages parent. The publisher receives a local incremental Git bundle. The frozen source contains the journal entry “Ordinary Pages packager and staged Vulkan fixture imports”. This report records the worker measurements for that entry.

## Artifacts and reconstruction

| Item | Measured identity |
| --- | --- |
| Source commit | `cea29de4f5ac9f24950eaf0d71bf1a88d90e0566` |
| Source tree | `38d8df090b23eb709a6143ce3b87e2701d400005` |
| Pages parent | `4290907e5d32d2cd01da246a1249bd097c3ed168` |
| Pages commit | `f947d9845e8541f9b77618ac0b839d95eb361a82` |
| Pages tree | `3793f192ca05b7868ae10a7326e758c1562252f0` |
| deploy.bundle | 25,725,208 bytes, SHA-256 `3fabd13a2504d57872d10eb3a0a54a42111b110d0c1dab282713d25da163905f` |
| deployment-manifest.json | SHA-256 `044c47d88d3f4caf9edcedebfa501d3bc3fbf6e503666e2045b927a663c0461e` |
| Site before adding kinmen-build.json | 107,608,817 gzip bytes, SHA-256 `7060e5b129964b1d735d388adaa66d89af9f6bade1dcfd6f02f266a35512eb04` |

First verified the three required members and enclosing 56,045,042-byte `c22a7acb` archive against the registered input manifest. The existing isolated base had HEAD `7f421589145ff205ae80707d810edf8859607b73` and tree `34d499fc41243c0fe1004f0168bd1ec513e5c977`. The 8,742-byte source bundle had SHA-256 `8ee7512cd97087d16348198c40fbf32e795cf2be06e0fdee12dee474e4fe931d`. Ran `git bundle verify`, fetched its main into FETCH_HEAD, checked out detached and measured both source identifiers. The workflow's shared-main pull encountered a pre-existing unstaged edit to `scaffolding/library/graphics/vulkan/readback_v1.md`. All subsequent release work used the isolated checkout. Neither shared main nor remote Pages was advanced. [Registered inputs](input-manifest.json) · [measured inputs](receipts/inputs.txt) · [source checkout](receipts/checkout.log) · [final source state](receipts/final-checkouts.txt)

Built with required backends and threads. The final manifest attributes the UI, editable package and newly produced LLVM/cross images to the repaired source. The portable and threaded images, target packs and static asset packaging tool retain their earlier build identity. Each raw image matches the decoded delivered bytes. All 116 asset hashes equal the retained diagnostic site's asset map. The new provenance and build receipt describe the actual producers. The FF commit retains the exact parent blobs and Git modes for the installer, six downloadable archives, CNAME and .nojekyll. [Production build](logs/site.log) · [per-component provenance](deployment-manifest.json) · [build receipt](kinmen-build.json) · [preserved Git blobs](receipts/preserved-blobs.txt)

A new receiver started from only the Pages parent. It verified the bundle, fast-forwarded, checked Git connectivity and exact tree, and verified all 118 files. It regenerated the pre-receipt archive to the same digest and ended clean. To replay locally in a repository containing the parent, use the commands below with the unpacked bundle path. [Fresh receiver log](logs/receiver.log) · [complete replay including every asset and the receipt](commands/receiver.sh)

```sh
git bundle verify /path/to/deploy.bundle
git fetch /path/to/deploy.bundle refs/tower-candidates/pages-cea29de4
git rev-parse FETCH_HEAD 'FETCH_HEAD^{tree}' 'FETCH_HEAD^'
```

## Ordinary build and failure paths

Compiled `scaffolding/tools/package_compiler_project.tower` through `playground/scripts/build-bootstrap.sh --tools package_compiler_project` with the public bootstrap and the retained freshly built native compiler. Both produced the same 161,520-byte executable, SHA-256 `27ec94cea70c5a3239b266c448794bfded9f0af3b261fcb907737edcda6aea56`. Exercised a depfile referring to the absent `scaffolding/compiler/missing_for_packager_receipt.tower`. The packager exited 1, printed the absolute path followed by `No such file or directory`, and kept the error-stage output private. The real depfile retained its input hash. The original attempt lacked the SDK's required absolute Ninja path and was retried with the slot bound. [Compiler and packager hashes](receipts/packagers.txt) · [public build](logs/public-tool.log) · [successor build](logs/successor-tool.log) · [dependency error](logs/missing-dependency-bound.log)

Checked 492 distinct native, 351 portable, 362 threaded and 461 LLVM/cross tracked Tower/bootstrap depfile inputs against the prior commit and working files. The native, portable and threaded builds reported no work. The partial LLVM cache needed 1,735 build steps to relink the two reactors. The first packager invocation then failed because this host lacks `/usr/bin/ninja` at its standard location. Reran the unmodified `TOWER_BROWSER_CROSS=ON bash playground/scripts/build-llvm.sh` with the prepared SDK Ninja bound there and the SDK startup objects at their expected paths. Both targets were current. Packaging and the EXIT trap completed in 57.217 s. Each run used an isolated CRLF copy of LLVM's tracked `llvm/cmake/config.guess`. The file normalized to SHA-256 `104dd279a70e8604f42f5ee1c3c2a3054190e839fc8c288792a615e8131d26d8` during the second tools build. The absolute preparation executable restored its original CRLF digest `9027b63876812b2b7568d27b015cb1a9c933fbc3d51cbc6ec001a1c213d08110` on success and on injected second host-tool build failure (exit 74). The upstream checkout stayed clean. An initial assertion about `config.sub` was corrected after verifying the pinned source contains only `config.guess` at that location. [Cache comparison](receipts/cache-inputs.log) · [initial LLVM run](logs/llvm-cross.log) · [ordinary run](logs/ordinary.log) · [exit 74 and restoration](logs/forced-package-failure.log) · [success and restored bytes](logs/ordinary-wrapper.log)

The shipped editable project contains 846 checked source files, 25 generated unit entries, three link recipes and 11 support files. The recipe occupies 5,702,991 bytes and hashes to `5e8c85fff6d96a66d724eae23be23e7ce13c2fba420ee86e31255e4c9c29346f`. Two successive browser compiler generations at widths two and four rebuilt and linked the edited project, checked the modified semantics, and produced identical sets of 25 objects and three linked Wasm modules. Workers retired 2/2 and 4/4 with none active. [Source SHA-256 inventory](receipts/editable-project-files.sha256) · [generation run](logs/generations.log) · [generation measurements](receipts/generations/) · [objects and module hashes](receipts/desktop-inventory.txt)

The Linux and Windows window example entry points and Tower SDL bindings are:

- `scaffolding/examples/tower_vulkan_window.tower`
- `scaffolding/examples/tower_vulkan_window_win64.tower`
- `scaffolding/library/graphics/native_window.tower`
- `scaffolding/library/graphics/vulkan/sdl3_presentation.tower`

Their standalone build is described in `scaffolding/examples/tower_vulkan_window.md`. No such file, import or SDL symbol was found among the editable files and recipes, the 13 browser examples (16 files), tracked CMake or packaging registrations, retained direct source depfiles, four delivered images, or either generation's objects and modules. The similarly named `compiler/units/backend_native_windows.tower` and `units/backend_native.tower` are compiler backend inputs. [Lookup scopes and hashes](receipts/desktop-inventory.txt) · [depfiles](receipts/cache-inputs.log)

## Counterbalanced packaging measurements

The host had an AMD EPYC 7282, 32 visible logical CPUs and a 15.36-CPU quota. Build parallelism was 15. The comparison used warmed, equivalent release inputs and identical SHA-256 output inventories. Sample order was old, new, new, old. The previous ordinary packager source had failed to compile. Its verified diagnostic binary supplied the executable baseline. Both shell-script versions used the functioning repaired host tools to isolate the script change. [Hardware and versions](receipts/host.txt) · [exact runs](commands/performance.sh) · [wall, CPU, peak RSS and bytes](receipts/performance-summary.txt)

| Path | Before, wall seconds | After, wall seconds | Bytes before → after |
| --- | --- | --- | --- |
| Native project packager | 24.262, 24.015 | 24.159, 24.238 | 161,520 → 161,520 executable |
| Warm build-llvm.sh, including packaging | 56.649, 57.126 | 56.831, 57.198 | 2,947 → 2,971 script |
| 12 packaged output files | | | 68,955,315 → 68,955,315 |

The difference between mean whole-script and standalone times was 32.749 s before and 32.816 s after. The Tower packaging implementation grew from 17,140 to 17,207 bytes. Native packaging peaked at 331,896–332,888 KiB after the repair. Two warm samples establish comparable cost and byte identity on this host.

## Rendering evidence and limits

Both module-path tests pass against the baseline release reactor. For the archived Vulkan fixture, seven flattened files compared byte-for-byte with the old Git sources. The three packet-only helpers have recorded current hashes. The pinned source journal records the manager's historical 10/10 comparison with the sealed Win64 packet. That packet was unavailable for an independent replay here. [Module-path and upgrade checks](logs/module-path.log) · [ten fixture hashes and replay prerequisites](receipts/flat-fixtures.log) · [pinned source evidence](receipts/pinned-rendering-evidence.txt)

Verified the enclosing previous evidence, selected log checksums, unchanged Git inputs and installed release assets before reusing the 90/90 native CTests, 32/64-bit semantic checks, distribution and symbol checks, six SPIR-V validations and three WebGPU reference comparisons. The prior Vulkan record identifies an NVIDIA GeForce RTX 3090 with driver 565.57.01 and a separate Mesa 22.3.6 llvmpipe run. Both signaled the fence, preserved guards and returned two rows of `112233ff112233ff`. The independent Quadro RTX 6000 WebGPU run checked 304 bytes for nine workgroups. The historical window-position failure on NVIDIA/X11 and fractional-scale screenshot issue remain identified with their own revision. This Pages validation exercised Linux Chromium and mobile emulation. Physical-device qualification, GPU performance, macOS/Windows execution and hosted checks were outside this worker run. [Reuse verification](receipts/reused-checks.log) · [device record](receipts/device-record.txt) · [prior host and shader logs](reused/build/)

The changed native packager was compiled with Tower's LLVM address instrumentation and linked with the ASan runtime. The ordinary success path reproduced the exact 12 hashes with leak detection on. The missing-dependency path returned its expected exit and error. The changed function's instrumented reads and allocator link evidence are recorded. The initial instrumented executable faulted at startup. Disassembly showed a repeated shadow read when clang compiled already instrumented IR with ASan again. The completed run used llc to emit the object and clang only to link the ASan runtime. A test-only exec wrapper maps the absolute Ninja binary to this SDK. The serial packaging change added no threaded access. Tower has no native UBSan profile in this checkout. [Positive and negative sanitizer runs](logs/asan-ordinary.log) · [symbols](receipts/asan-symbols.txt) · [initial fault](logs/asan-sdk.log) · [disassembly](receipts/asan-shadow-twice.txt)

## Release gates on the packaged site

A second failure test ran the real native packager under the ordinary LLVM script. Its depfile named the absent `scaffolding/compiler/missing_for_packager_receipt.tower`. Packaging exited 1 and printed the full path and `No such file or directory`. The EXIT trap invoked the absolute `prepare_llvm --restore-scripts` executable. Checksums confirmed restoration of the CRLF fixture and preservation of the original upstream file and production depfile. [Failure and checksums](logs/package-exit-check.log) · [shell trace](logs/package-exit.log)

| Gate | Observed result |
| --- | --- |
| Node, including worker and optional test exports | 502 passed on the production binaries. The two opt-in tests skipped there both passed on the identified test reactors. All eight compiler-worker tests passed. This covers all 512 distinct cases across the three runs. [Production TAP](logs/node.log) · [workers](logs/workers.log) · [opt-in TAP](logs/optional-node.log) · [opt-in binary hashes](receipts/optional-now.txt) |
| Loopback deployment | All 116 assets verified. Desktop and mobile checks passed for the compiler backends, editing, persistence, native downloads, IDE behavior and layout. [Run](logs/loopback.log) · [report and screenshots](receipts/loopback/) |
| Cross-target and native export checks | All five target packs linked. x86-64 Linux ran natively and AArch64 Linux under QEMU. The driver exercised browser-exported executables and linked libraries. Windows and macOS target execution needs another host or compatibility runtime. [Target checks](logs/target-checks.log) · [export checks](logs/exports.log) |
| Portal and installer | Over loopback, the root page, receipt, manifest, installer and all six immutable archives passed. An offline fresh install and reuse succeeded. After intentional damage to the installed license the integrity check rejected the prefix with exit 1. [Run](logs/portal.log) |
| Roku | All 13 simulator tests passed. [TAP](logs/roku.log) |
| Tower IDE service | The test-only reactor built from the repaired checkout and passed `npm run test:ide`. The first invocation on the production reactor diagnosed the absent test export. An attempt to build the separate reactor without the host SDK mapping diagnosed missing `Scrt1.o`. Building every object through the SDK mapping also stopped at the interpreter object without a diagnostic. The completed run built the two host tools with the SDK mapping and the remaining Wasm objects directly with a 64 MiB stack. [Successful build, SHA-256 and tests](logs/ide.log) · [build commands](commands/ide.sh) · [original test diagnostic](logs/ide-production-export.log) · [SDK failure](logs/ide-sdk-startup.log) · [object failure](logs/ide-sdk-object.log) |
| Desktop and mobile application | Playwright completed in 16.0 minutes with two workers. All 124 desktop cases and 122 mobile cases passed. The suite skipped two mobile executions of desktop-only compiler rebuild tests. Both corresponding desktop executions passed. [Application log](logs/apps.log) · [Playwright result and worker lifecycle data](receipts/application/) |

The ordinary Pages release met the local acceptance check. After all gates, the installed release hashes, native depfile, LLVM script, source checkout, deployment file modes and clean receiver all matched their frozen inputs. The original diagnostic Pages bundle served as comparison evidence. The new incremental bundle was built from the ordinary repaired checkout and has the required Pages parent. [Final verification](receipts/post-gate-inputs.txt)

The retained distribution test covers the Linux development package using external LLVM tools. Its restricted-PATH exercise diagnosed missing Clang as expected. A portable toolchain release without that dependency remains unqualified. The manager owns publication, hosted verification and the post-publication Jenkins receipt.
