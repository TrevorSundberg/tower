# Current rendering integration qualification on host 4

**Pass for the requested native and shader scope.** The executed source was `f94cae7bf935cde3be6bd117bc6bb81277f68224`, tree `e05bd327394ed63db184c174e3fc362934253196`. Its clean production compiler, extended native guest, installed temporal range library, six profile modules, and selected Graph/Fast and watcher tests passed. The full previous receipt and its guest stdout are in predecessor/.

## Frozen source and build

The two registered archives and all eight required members passed SHA-256 and size checks. The receiver verified all 405 checksums in the sealed predecessor archive (archive SHA-256 `b292f1d312e733164287670f462cf785eb89005616e05bfde9a36f290eedc8e1`). The original registered source transport reconstructed 50addac9 and tree b3afc126. The isolated repository fetched public main, gh-pages and the named prerequisite. Applying the public 183f194a..8dc02c4b non-journal diff and union-merging the journal produced the requested current tree without an additional patch. The raw commit verified, with parents `50addac9ccbe49bf4f1354c30910e679ca861925` and `8dc02c4b6360e0af7824b13bdbbaa93390591d28`. The actual fetched main tip was 440108e5. Testing used the specified detached integration. current-source.log includes the tree and both submodule IDs.

The predecessor cache had already been cleaned up after handoff. One clean production build ran on the current revision. The predecessor executable was retrieved from its sealed archive. A separate CTest configuration and subsequent production restoration used the same current build cache. Build flags and link commands are in production.cache and production.commands. The ordinary build-native.sh entry selected the checked-in bootstrap and resources (bootstrap SHA-256 `7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896`), native Release, four Ninja jobs, one Tower worker, LLVM/Clang 19.1.7, C/C++ Release flags -O3 -DNDEBUG, and both test flag groups OFF.

| Shared-host observation | Wall s | User s | System s | Peak RSS KiB |
| --- | ---: | ---: | ---: | ---: |
| Clean current production build | 24.51 | 73.99 | 5.34 | 791756 |
| Production shader compile, validation and reference checks | 1.38 | 1.09 | 0.29 | 75980 |
| Production inputs, 30 serially scheduled CTests | 11.55 | 10.07 | 1.53 | 220756 |
| Widening probe, IR/relocation checks and refusal controls | 2.87 | 2.41 | 0.45 | 148936 |

Each row is a single GNU time observation on the Ryzen 7 5800H, 8 cores, 16 logical CPUs available, Linux x86-64. Peak RSS is the maximum reported for an observed process. The earlier clean production build on this host at the same checkout path took 24.53 s and 791116 KiB. Neither single run establishes a performance change.

## Production and test identities

| Artifact | SHA-256 |
| --- | --- |
| Delivered production/towerc, 2328232 bytes | 55284a0d75fa29aaf149e6597ed3462d8b52abffd86dfef59723bac083732789 |
| CTest-enabled compiler with backend pointer fixture | e6446f4de8350f497f6b5c965a5478dc827762735cf02258529281f56f66cea0 |
| Selective-entry harness linked with restored production objects | b9d5aee0e51433c7c6756e1a8fc370e238925ea5d4560df2f07184dd0fd6e4ff |
| Current file-frame checks executable | 751f0ff2485d83973d0f3d73458e9254253d4eed51378f6207a169a8a6840a47 |
| Installed library/temporal_ranges.tower | 0962d3890bef80c82de9c2f571ab877f1fb2a377de19a2ae3f13f10de02bf7ee |

The 65-file production package manifest has SHA-256 `2bc2ad1e9a3b1a05402ce98a807e925597def71f411f17b3b6c2fcf485294643`. The only change under share/ relative to the sealed predecessor package was the addition of temporal_ranges.tower. Its installed bytes matched the frozen source. The executable depfile from the independent range/widening client names that installed module.

## Unsigned widening and file-frame repair

The current backend emits a direct zero extension for widening between unsigned integer types. The actual file guest now uses convert(u32, *source). The production ordinary IR for byte_property contains zext i8 to i32 with no tower_trap call. The framed object has six temporal_record_load and four temporal_record_store relocations across its functions. The independent compilation and registered CTest produced identical ordinary and framed objects, respectively `85908d517ba2c9e602c4885c93c9304fa35bbb16f7db29002fa60b404f34e065` and `76e58123d42d0732778a03e49f413d29a807603babe7ea3ae8972ef413481267`.

The unmodified current native controller writes all 256 patterns at unmasked offset 8. It requires callback order 2, 5, 6, checks the historical result against the wider loop index, and compares returns and effect bytes against ordinary execution and the direct model. This loop succeeds silently. The preceding 13-line stdout still matches the predecessor trace, SHA-256 `6684cea9e80f8fca2763afe4185b6b07752bd04f6d5bea7f8f50fd217979b6be`, ending at revision 13, calls 123567, sum 536, total 1608. A direct run also passed, finishing with 25 bytes of 255 on disk. A copied controller that discarded bit 7 in the new assertion exited 1 with “unsigned byte widening” at precisely input 128 after printing the same revision-13 line. The final comparison used the unmodified controller and both current guest objects.

An independent Tower client published each byte through the installed range library, copied it to a mirror, called the exact tracked byte_property guest and checked the returned and stored words against a u32 loop counter. Graph, Fast and native printed 0 through 255 followed by 32640. All three 257-line outputs matched an independently generated integer sequence (SHA-256 `c90f8f48d15e91ac0f56b34257dc27efc48839b49fb742d9ff5aec118f310b36`). The sealed predecessor rejected the new file guest's framed compilation at tower_trap. The current compiler accepted it, while still refusing checked u32-to-u8 and i32-to-u8 conversions and a puts effect under the frame profile. Each refusal returned 1 with its specific callee diagnostic. The first independent probe used “expected” as a local identifier, which Tower reserves. Its source and diagnostic are in first-failures/. The corrected probe used “pattern”. No registered test failed.

## Combined shader and interpreter controls

The delivered production compiler generated all six modules. Every module matched its registered 7732f947 reference and passed spirv-val --target-env vulkan1.1 (Debian SPIRV-Tools 2023.1-2). The two fragments retain distinct resource layouts: Vulkan push constant and WebGPU uniform at set 0, binding 0.

| Stage / entry | Vulkan 1.1 SHA-256 | WebGPU SPIR-V SHA-256 |
| --- | --- | --- |
| Vertex / vertex, 856 bytes each | 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 | 3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7 |
| Fragment / pixel, 876 and 908 bytes | 419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70 | cdccd4df66aabd9443d726a0a2a0f9680be27d7eca2cfe442ed336eac0e4f873 |
| Compute / mix_word, 588 bytes each | 0eca6fd3812c2a70c198308bad644a521028027afbc65149685f9e4d9a2dafd1 | 0eca6fd3812c2a70c198308bad644a521028027afbc65149685f9e4d9a2dafd1 |

All 30 selected CTests passed with the fixture enabled (11.85 s) and again on production inputs (11.55 s), zero skips. The restored compiler and share/ tree matched the clean delivered copy. The registered selective-entry test main used its original link command and production objects. The insertion fixture was compiled and linked with the delivered compiler. Graph and Fast passed at guest widths 4 and 8, including refused initial recordings, selective reruns, rollback and retry. Both engines' 93-line worked-example outputs matched the retained canonical oracle. The 5- and 160-call insertion fixture printed 42. The registered watcher ran as UID 1001 with TEMPORAL_WATCH_NORMAL=1. All 17 event and completion lines after its generated directory name matched the retained independent watcher trace, including permission denial, deletion, recreation, queued rename, overflow-record rescan, restoration and concurrent writer completion. The normal watcher mode uses a supplied overflow record.

## Dependency and release boundaries

The 38 actual native production depfiles selected the same ordered paths as 50addac9. Among their 440 tracked paths the additional public integration changed backend/context.tower and backend/lowering.tower, both inputs to tower-backend-native.o. The installed range module was exercised as a client dependency. The source/include comparison of the earlier 183f194a integration is preserved in the predecessor receipt.

The public 66a1eb06 and 700feb54 editable recipes have identical generated entry texts and unit membership. We intersected the predecessor's recorded Tower-unit input sets with both current diffs and checked the import lines of each affected source. The rendering-only delta relative to 8dc02c4b intersects zero of the scanned portable, shared, LLVM or cross reactor inputs. The public advance from 50addac9 intersects backend/context.tower and backend/lowering.tower in LLVM and cross. The portable and shared sets have no intersection with that public advance. This is a source dependency comparison. Image linking, hosted artifacts, browser execution and the full core suite belong to the distribution worker. No sanitizer pass or on-device timing was rerun on this revision.

Historical hardware evidence remains scoped to b2707b09: RTX 3060 with NVIDIA 615.71.09, FIFO, 900 frames and 1,622,892 pixels matched across five retained captures. The earlier sealed report retains the raw-evidence comparisons and historical selective/watcher measurements. The current tests did not select an adapter or submit a frame.

## Reproduction and delivery

The original source inputs and predecessor transport reconstruct 50addac9 with recover.sh. current-source.sh then reconstructs this report's commit using current.commit. tested-source.tar.gz and frozen-tree.txt also preserve the final tracked snapshot and modes. build.sh, shaders.sh, tests.sh, check-oracles.sh, widen.sh and high-bit-control.sh record exact commands. These scripts run from the scratch directory containing source/, build/ and evidence/. Input archive paths are recorded in input-manifest.json. prior/evidence/ is the extracted enclosed predecessor receipt. deps/ contained the verified local SPIRV-Tools package. All current registrations, stdout streams, diagnostics, resources, binaries and modules have checksums in SHA256SUMS. The assignment checkout was left clean. Publication remains with the manager.
