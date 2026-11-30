# Tower rendering candidate validation on Linux x64

The source replay passed. The release gate failed on two reproducible source errors. The local Pages bundle records the build with a one-line diagnostic change to the packaging tool. The rendering manager owns publication.

## Source and replay

| Item | Verified value |
| --- | --- |
| Canonical prerequisite | `56aef33715973a0c058d4f8e71d382bd9721640b` |
| Source HEAD | `7f421589145ff205ae80707d810edf8859607b73` |
| Source tree | `34d499fc41243c0fe1004f0168bd1ec513e5c977` |
| Original commit parent | `f07968304d33166ab47ae7dba538ffbc4decdd5b` |
| Delta size and SHA-256 | 547,680 bytes, `d28cb2ab76803d1377799fbb3b330c0aa62112e959ac52ba9500c58ca2021dc5` |
| Source packet SHA-256 | `a93f158e3e5a0acf1fed248c408029faf5776d1d70c11184d6bce27b8a3a34c6` |

All 100 consecutive fragments matched their declared offsets, byte counts and SHA-256 values. The unnumbered 768-byte probe duplicated the start of fragment 001. A second disposable clone replayed the packet against the prerequisite with `xz -t`, pipefail, `git read-tree`, `git apply --cached --binary --whitespace=nowarn`, `git write-tree` and `git hash-object -t commit -w --stdin`. The checkout was detached and clean. The clone preserves its existing shallow boundary and adds the verified candidate because the original parent is absent. The packet README gives the commands. The dated fragment journal preserves earlier partial receipts. [Final replay](receipts/independent-source-replay.log) and [source packet](candidate-source.tar).

## Release blockers

1. The LLVM/cross build linked both reactors and then failed while compiling the host program that collects the editable project. At line 162 of `scaffolding/tools/compiler_project_files.tower`, both the public bootstrap and the newly built compiler report `Unknown function '__errno_location'`. The old declaration disappeared from the ordinary imports when `tool_files_posix.tower` moved the Linux file-identity implementation behind an alias. The consumer still invokes the unqualified libc function. During error cleanup the shell script also attempted to execute `/prepare_llvm`. That later error obscures the compiler exit. The vendored scripts were restored with the available preparation tool, and the LLVM checkout matched its pinned commit with a clean status. [Build log](build/llvm-cross.log), [bootstrap reproduction](build/project-packager-bootstrap-ordinary.log), [rebuilt compiler reproduction](build/project-packager-build-ordinary.log), [change context](receipts/failure-source-context.log).
2. The owned-path inventory in `playground/tests/module-path-names.test.mjs` fails when resolving `library/graphics/vulkan/osd_checks/readback_abi.tower`. For example, `osd_checks/allocation_memory.tower` imports `readback_abi` as a sibling, while the module is one directory up. The retirement build copies selected fixtures into the parent directory before compilation. The inventory checks them at their checked-in paths. The full Node selection and a separate single-test invocation both produced the failure. [Standalone reproduction](build/module-path-check.log) and [source and staging paths](receipts/failure-source-context.log).

## Build and validation

The checked-in Linux x64 development bootstrap built the compiler and four release reactors. The host ran Debian 12 on AMD EPYC 7282, with 32 visible logical CPUs, a cgroup quota of 15.36 CPUs and a 91,599,405,056-byte memory limit. Tools included Clang/LLVM 19.1.7 for native builds, WASI SDK 34, CMake 4.4.5, Node 22.23.5 and Playwright Chromium. Some host links required binding the packaged Debian startup objects at the system locations with PRoot. Parallel traced Ninja builds failed on this host. Logs preserve those attempts separately from successful invocations. The native configurations and bootstrap flags are in the build input receipt. [Build inputs](receipts/build-inputs.log), [LLVM checkout](receipts/dependency-checkouts.log), [host prerequisites](prior/evidence/prerequisites.log).

- Native CTest passed 90/90 in 189.38 seconds. Native driver and formatter checks passed. The restricted distribution probe confirmed the host Clang dependency. WASI checks passed on 32- and 64-bit guest descriptions, including semantic execution and package contracts. The bootstrap and rebuilt compiler agreed on the compared objects, IR and symbols. The IDE-enabled Wasm fixture passed before the portable reactor was rebuilt with release flags. [CTest](build/native-core.log), [WASI](build/wasi-core.log), [object and IR comparison](build/symbols.log), [IDE](build/ide-tests.log), [relocation](build/distribution.log).
- All five target packs linked. Linux x64 ran on the host and Linux ARM64 ran under QEMU. Windows and macOS outputs have link and export coverage. Browser exports and linked libraries passed. Six SPIR-V modules passed validation, three WebGPU shader outputs matched their references, and the compute driver checked division rejection. This host supplied no physical GPU, Windows, macOS, mobile hardware or Roku device qualification. [Targets](build/target-checks.log), [browser exports](build/browser-exports.log), [shader output](build/shader-targets.log).
- A private copy of the packager declared the missing libc function and packaged the clean source checkout. The recipe includes 846 editable sources, 25 compilation units and 11 support archives. Its sources were checked against the frozen checkout. The four distributed reactor images matched the separately recorded release bytes, including decompression of LLVM and cross. The manifest records the diagnostic-tool patch separately. [One-line patch](receipts/diagnostic-packager.patch), [tool and recipe hashes](receipts/packager-inputs.log), [release image hashes](build/provenance.log).
- Two browser compiler generations rebuilt the edited project and passed the behavior check. All three edited compiler modules had identical hashes across generations. Two workers ran and retired in the first generation, four in the second. The desktop and emulated mobile deployment checks verified the served assets against the local manifest and exercised execution and exports. [Generations](build/compiler-generations.log), [generation measurements](compiler-generations/generation2.json), [loopback report](candidate-loopback/report.json).

## Diagnostic Pages artifact

| Item | Verified value |
| --- | --- |
| Pages parent | `4290907e5d32d2cd01da246a1249bd097c3ed168` |
| Diagnostic Pages HEAD | `fbe3dc9f04822e2d22863840ae75f2c7cffe4222` |
| Diagnostic Pages tree | `6f3af7312f7397cb83dc941cb30e8055814d9925` |
| Bundle SHA-256 | `ddf8db5049c94c7ce4686afab08fffc56ae734af1477f10d2dc4cdb5b914c84f` |
| Deployment manifest SHA-256 | `319995e485f8b446451c9487f554ddb2ec1c4c6f614e3f3ddb327287f712da8e` |

The bundle is incremental against the recorded Pages parent. A fresh receiver with the parent verified the bundle, fetched the diagnostic ref and checked the resulting tree. The tree contains 116 manifest-listed assets plus the manifest. The installer, six downloads, CNAME and .nojekyll retained the parent's blobs and modes. The download provenance remains the parent's. The local bundle stayed on the validation host. The source checkout stayed detached. The shared main pull encountered a pre-existing unstaged change to `scaffolding/library/graphics/vulkan/readback_v1.md`. [Bundle verification](build/pages-bundle.log), [preserved blobs](receipts/preserved-blobs.txt), [deployment manifest](candidate-manifest.json).

## Test suites

| Suite | Result |
| --- | --- |
| Node release checks | 509 passed, 1 failed, 2 skipped across 512 tests. The main invocation ran 504 and the project-worker invocation ran 8. The failure was the owned-source import inventory described above. |
| Supplemental Node fixtures | 2 passed, 0 skipped. The backend source-world and package ownership fixtures both ran with their dedicated exports enabled. |
| Roku simulator | 13 passed, 0 skipped in 387.17 seconds, including the exhaustive 256-value population case. |

The supplemental build reused the idle LLVM build cache with `TOWER_BACKEND_TESTS=ON` and `TOWER_IDE_PACKAGE_TESTS=ON`. The diagnostics used dedicated test binaries in a scratch working directory. All frozen release Wasm digests matched their pre-test receipts afterward. [Node release run](build/node-reactor-tests.log), [project-worker run](build/node-project-workers.log), [supplemental build](build/optional-reactors.log), [fixture run](build/optional-node-fixtures.log), [image comparison](receipts/supplemental-reactors.log), [Roku](build/roku.log).

Playwright finished in 15.9 minutes with 124 desktop passes and 122 Pixel 7 emulation passes. The mobile configuration skipped two desktop-only compiler workbench cases. Both passed on desktop. The run exited 0 and recorded an empty failed-test list. [Full browser log](build/browser.log), [last-run result](browser-results/.last-run.json), [worker records](browser-results/), [browser screenshots](browser-screens/).

The host rechecked the source and nested LLVM checkouts, every numbered fragment and the installed build inputs after the test runs. The diagnostic bundle and source packet also have standalone SHA-256 receipts. The official release remains blocked on the two source errors. Verification of the diagnostic deployment used the loopback server. [Final source checks](receipts/final-source-and-inputs.log), [final asset checks](receipts/final-assets.log).
