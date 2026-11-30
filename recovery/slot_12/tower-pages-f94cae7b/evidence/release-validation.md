# Host 12 handoff for f94cae7b on Pages parent 66a1eb06

**The assigned local release gate passed.** A fresh receiver fetched only the exact parent, imported deploy.bundle, and fast-forwarded. All 123 tracked files, two receipts, 121 asset hashes, file modes, complete checkout and deterministic archive matched. The restored site passed the browser, export, upgrade and fault controls below. No public ref was updated.

| Object | Verified identity |
| --- | --- |
| Frozen source | f94cae7bf935cde3be6bd117bc6bb81277f68224 |
| Source tree | e05bd327394ed63db184c174e3fc362934253196 |
| Source parents | 50addac9ccbe49bf4f1354c30910e679ca861925 and 8dc02c4b6360e0af7824b13bdbbaa93390591d28 |
| Pages parent | 66a1eb06d1e202b538d8ac092ab81b1b3c0bde73 |
| Parent tree | 8cdfc80e251fbb46ff3d7650f20ec6180de923c5 |
| Deployment and receiver HEAD | 1e30beadcaddd42e3249b217f81cfe4dcb7fe8bf |
| Restored tree | 146b3e6425d69e59705750325b7a9e77b8558b34 |
| deploy.bundle SHA-256, 16,907 bytes | 2772911d44642c2f2ad47b985ef22399568bcee3b519cf97f125fabf6fd6a812 |
| Pre-receipt archive SHA-256, 107,198,663 bytes | 40774d820b9d64ae853083c0ce2853c6c66feb65905bd8d1a96919f0d0b1e173 |
| deployment-manifest.json SHA-256 | cc0e4389a3b804f01ccd295bf6ae3e09e0356075354f3e498b8f5fe29cdc2f56 |
| kinmen-build.json SHA-256 | 429f93ce321c02118dc6482a120dc7a87ab4df2c96c724b771d7977ad6f71da8 |
| Editable project SHA-256 | 417084fbe1c46165c2ac9468005e06a6cfaf63dc3517a58446975997e5a56e56 |
| Separate journal commit | 5379439e9b11df20c4c0c1f7b987ff98385a4d02 |

## Receiver replay

Run this from the evidence directory. The bundle transfers the three changed tree entries and their required objects relative to the named parent. The fast-forward produces the full site.

```sh
bundle=$(realpath deploy.bundle)
git init receiver
git -C receiver fetch --no-tags --depth=1 https://github.com/TrevorSundberg/tower 66a1eb06d1e202b538d8ac092ab81b1b3c0bde73
git -C receiver checkout --detach FETCH_HEAD
git -C receiver bundle verify "$bundle"
git -C receiver fetch --no-tags "$bundle" refs/tower-candidates/pages-f94cae7b
git -C receiver merge --ff-only FETCH_HEAD
git -C receiver rev-parse HEAD 'HEAD^{tree}' HEAD^
(cd receiver && sha256sum -c ../receipts/receiver-files.sha256)
```

The original run fetched the one-commit prerequisite from a private mirror populated by a fresh exact-SHA canonical fetch. commands/receiver.sh includes the complete tag-free import, mode and content verification, and tar/gzip flags. It excluded only .git and the archive's own kinmen-build.json when reconstructing the pre-receipt archive. The restored git tree contains both JSON receipts. The only changes from the Pages parent are compiler/project.json, deployment-manifest.json and kinmen-build.json.

## Input and provenance checks

The registered predecessor archive and five required members matched their receipts. The 200-entry producer manifest also verified. The original 84/90 run, six direct diagnostics, and original browser timeout logs and trace are preserved in prior/. Source transport used current-main.bundle, SHA-256 602723f54415bc8a1a5c492effc8485bd92bbb74bfed4ee62c9110fb9b825229. Its prerequisites were available after restoring b2707b09 and the supplied current-public-main.bundle. Git verified the input, commit, tree and both parents. source/ retains all three source bundles and the independent journal follow-up. The repository's shared main checkout already had an unstaged Vulkan documentation edit and seven unpublished commits. Pull with rebase refused that worktree. The release used the retained private checkout with clean detached source and snapshots of its old caches.

All four archived releaseImages records are identical to the canonical parent's records and name a55a889a. Portable reproduced byte-for-byte with build-wasm.sh. The threaded script's default work-test profile added nine LR test exports, yielding raw SHA-256 72717507eea7ff710afad1ead59078d884f08f0216ecc7ea44bc0bf474fa6518. The production profile reproduced the public bytes with TOWER_WORK_TESTS=OFF. For LLVM and cross the public receipt specifies SDK wasm-ld, bootstrap project objects and the published recipe. The worker compiled all 25 generated entries with the checked bootstrap, current tracked files, one job per unit and four simultaneous units. Linking with the published arguments and support files reproduced both complete raw public images. The local ordinary backend build also completed and supplied the current Ninja graph, object depfiles, exports and generated entries to the packager. Receipts include CMake cache selections, actual link commands, scanned dependency inventories, generated-object hashes, source-blob inventory and exact public input versions. The two changes from a55a889a intersecting the scanned closures belong to the host link_wasi tool. None were changed guest/header inputs. The initial audit incorrectly grouped every Ninja-scanned input with headers and exited on that distinction. The corrected audit records each changed file's owning target and every selected header inventory. The last four Ninja dry runs all reported no work.

| Release image | Tracked source inputs in retained depfiles | Ninja inputs | Identified .h/.hpp/.inc/.def files | Verified raw SHA-256 |
| --- | ---: | ---: | ---: | --- |
| Portable | 352 | 57 | 0 | 457fc7a20726005ea8e112611df17ac9f452f7d1df1354b8446d198401504ec1 |
| Threaded | 359 | 57 | 0 | 8d547034a05118ee426b013495b05bca5c02a244b407b1cab06c54b8ed90023a |
| LLVM | 449 | 3,044 | 2,505 | 47534d12aeaa1df1601bba84f5a87433dc2ef47cf6652c6853a6d0922895e78f |
| Cross | 449 | 3,447 | 2,648 | bab9197a009a103a3ae0e5ccced6d2a8393f6562e18609fa4e892aaaae2d040f |

The LLVM and cross depfile totals use their shared build directory. Their individual Ninja inputs and actual compiler-scanned sources, headers and SDK inputs are recorded separately. Vendor source is pinned to 1e57ee22ca274b663eeb279fd86e7010a8441c99.

## Support and editable project

All public/diagnostic unit declarations and generated rows matched. The new inventory is their union, with 855 unique file records. Each of 829 checkout-backed texts matched the clean source. All 26 generated texts matched both baselines and the inputs to the independent relink. Two new shader-driver paths and nine updated common rows distinguish the final recipe from 66a1eb06. Compared with 3889fcc0, the final recipe adds execution_history, file_watch_linux and temporal_ranges and changes seven common rows. Between the final two baseline inventories there were 16 differing common rows. receipts/source-row-transitions.json lists exact old/new hashes. Every registry entry and its served and editable source was checked against the frozen builtin_modules.txt and actual checkout.

The default host-12 ordinary build produced recipe d2c45128661c17797449bf78f4ea6612df5ae51b0b2cebf6d81dab69b3409914. Four of its support archives differed from the selected public support set. An ar-member comparison isolated two distinct differences duplicated across the LLVM and cross chunks 0 and 1. Member counts and order matched. The raw object fingerprints identified AsmPrinter.cpp.obj and IRSymtab.cpp.obj in the actual vendor build. The locally built LLVM strings include the commit ID, while the published members encode the shorter vendor version. The worker copied each affected input library privately, replaced the single uniquely named member with the exact public member and verified its bytes and the complete member order. The ordinary Tower packager then regenerated the editable project on the physical frozen source, using those two private vendor inputs and the existing Ninja object graph. All 11 resulting support outputs matched the public compiler directory. The unedited project.json matched the manager's expected digest. The package, source and support inventories, ELF tool hash and historical attribution are in receipts/ and deployment-manifest.json. The manifest preserves the parent's selectiveEntryDelivery, rangeLibraryDelivery, unsignedWideningDelivery, original supportBuildReceipt, downloads, installer and other historical provenance. The source commit and source tree now identify f94cae7b. The six downloads, install.sh and its mode, .nojekyll and CNAME were checked against the parent by Git object and mode.

## Release gates

| Gate | Observed result |
| --- | --- |
| Full native core | 90/90 passed in 82.36 s. Formatter/structure/reader owners at one and four jobs returned 24/13/14. Every owner passed temporal_region_test.tower lines 4 and 39. Direct counts were 17/6/7. The receipt lists every selected declaration. |
| Ordinary loopback verifier | 121 HTTP assets, all browser gates, five native targets, desktop and Pixel 7 emulation, outputs 42 LF, empty error lists and the real Linux target default passed. |
| Native output | Four downloaded ELFs printed 5 LF, 84 LF and 42 LF with empty stderr. Linux x64 ran natively and AArch64 ran through QEMU. |
| Regression and upgrades | The prior desktop timeout at the default ten-second execution-status assertion remains recorded. On the restored site the first standard two-worker C-source run passed on desktop in 8.7 s and mobile in 9.3 s. Six scoped browser migration cases, two Node cases and repeated full project upgrades from both baselines passed, including preservation of user edits. |
| Changed builtin and unsigned widening | A Tower client on both devices published each byte 0 through 255, copied it to a mirror and checked its widened value. Graph, Fast and LLVM/Wasm each returned 42 with no page errors. Independent disposable copies hiding temporal_ranges or temporal_history produced HTTP 404. The ordinary verifier exited 1 naming the removed resource in both controls. |
| Edited compiler generations | The stock two-generation test ran from the receiver's recipe, support set and LLVM reactor. The marker edit appeared in both diagnostics. All 25 object hashes and three reactor hashes matched across generations. Two and four workers retired, with zero active after each run. |

The first core build stopped at tower-compiler-semantics.o under PRoot with no compiler diagnostic. Direct Ninja generation using the same flags succeeded. The SDK-bound link and full registered suite then passed. The first ordinary backend run stopped when link_wasi reported an alias under PRoot. The worker checked actual input/output file identity, ran the two links at physical paths and repeated the ordinary entry point successfully. All original logs and statuses remain in logs/ and receipts/. Native driver/Graph/Fast qualification and the full six-shader matrix are separately assigned to 14aa1601. This packet makes no additional device performance or sanitizer claim.

Host 12 used an AMD EPYC 7282 with 32 visible logical CPUs, a 15.36-CPU quota, Clang 19.1.7, WASI SDK 34 and Node 22.23.5. Each gate log records process wall time, user/system CPU, peak RSS and exit status. The public-input packager took 25.71 s with 337172 KiB peak RSS. Independent backend reconstruction took 32.01 s with 893496 KiB. The loopback verifier took 79.12 s with 239220 KiB. Two edited generations took 113.97 s with 2730220 KiB. These are individual warm qualification runs.

At the final recorded canonical read, gh-pages still pointed to the tested parent. Public main had advanced to 440108e5eec211c8e90abf1af14eaa8c97723a93. The diff from 8dc02c4b changes the journal and adds scaffolding/tests/temporal_units/checks.tower. That later revision is outside the source freeze. The manager owns main reconciliation, publication, hosted verification and Jenkins.

The worker installed the selected raw frontend and backend binaries, 12 emitted project files and seven target inputs under the exact check-source checkout's build directory. All entries passed sha256sum -c receipts/installed-release-inputs.sha256. Its playground/dist also passed the complete receiver-file manifest after export from the tested commit. The retained host-default build and earlier b2707b09 production files remain separately identifiable.
