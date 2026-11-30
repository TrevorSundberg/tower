# Host 12 release handoff for assignment 69f74be3

The local acceptance check passed for source 11640b37 and Pages parent 893c509d. A receiver initialized with one commit fetched the complete deployment from deploy.bundle, fast-forwarded, matched the tree and reconstructed the dist archive. Both browser projects passed the ordinary loopback gate. The public branch advanced to 66a1eb06. It cannot fast-forward to this particular release candidate. All writes were local.

| Object | Verified identity |
| --- | --- |
| Frozen source | 11640b370fa6762a4169db4b13a42bb1ce8bd077 |
| Source tree | 05f7c63cefe301b444cf8cec351afe789fb82785 |
| Reactor build source | b2707b0953e99e4394f5ea509452bfea5c86f4d9 |
| Base diagnostic distribution | 3889fcc0c7fa21e6e9379a8419a498cc02719e65 |
| Canonical Pages parent used | 893c509dc9f364d40400e739cfaefeb179316e09 |
| Parent tree | 6442d35a9098802ab5d21648f63a45739aaa6ad0 |
| Deployment commit and receiver HEAD | 0a6aa2faaa2846d29e3f6c192999761a772f5edd |
| Deployment tree | 6566253ff88ee1b31b13dc58e23ff179898d2fb8 |
| deploy.bundle | 55,595,602 bytes, SHA-256 1c7d64d3b6a3a1e70e367e5d8c8449431e7893a176d90f237e3bfc279cb410b4 |
| Sorted dist archive before adding its own receipt | 107,674,733 bytes, SHA-256 3512f1e108665f4712f3006cb2d1fcbbe6947a1f7dd3d4c8b2cef5ff15cf49a4 |
| Deployment manifest | 36fdb89c941446f641398b1ad802ff7200bad770db7bb74d2bba2bfd00e7b2ff |
| kinmen-build.json | 8a3b4cbcf4f1e57cc615b5006389346a812fe4cf26533170c4b4dcb6b18e09ad |
| Journal follow-up for manager integration | 10c82f07e61ec9b280cb9af0ef51ab54e55b9281 |

## Source transport and frozen inputs

The registered 75,535,252-byte producer archive and its five required members matched their sizes and SHA-256s. The retained producer directory also passed all 200 entries of the producer's SHA256SUMS. Original core counts and commands, app failure, screenshot, trace and retry are in prior/. The original 3889fcc0 bundle was verified against 7d2fedd5 and imported into an isolated object store. The selected Pages parent was fetched by its full SHA from canonical Tower.

The assignment received current-main.bundle, current-public-main.bundle and current-pages-parent.bundle. Their measured checksums are in receipts/current-transfer.sha256. The 30,720-byte release-source.tar with expected SHA-256 71911618b8f885b1eba46a9879f1f5044375d636300d5a8c25758d63432a775e did not appear in the assignment directory. There is no verification receipt for that transport. The transferred Git history at f94cae7b contains the exact requested 11640b37. From that Git object the worker exported the binary full-index delta from b2707b09, the raw commit and a bounded Git bundle. The supplied merged.patch.gz in this evidence packet is that Git-derived delta. The packet's restore-source.sh applied it with the requested flags, matched the tree, wrote the raw commit and checked out the clean detached target. A second clean b2707b09 checkout independently repeated the restore. Source content and commit identity match the assignment. Source parents and all tracked Git entries are in receipts/.

The shared main checkout had seven unpublished commits, 63 upstream commits, and an existing edit to scaffolding/library/graphics/vulkan/readback_v1.md. Pull with rebase exited 128 on the dirty worktree. A clone of the retained shallow checkout initially failed at a missing historical object during upload-pack. Copying the retained Git directory and checking out the sealed index restored the clean base, preserving the original checkout and its alternates. The handoff journal commit is separate from the release source.

## Native and reactor checks

The retained core cache was regenerated using the selected CMake declarations. All 12 focused owner/direct registrations passed. A second regeneration explicitly pointed the same actual cache at the physical repaired checkout, used its existing service binaries and ran all 90 cases verbosely with two concurrent tests in 85.54 s. receipts/owner-direct-results.json independently checks the number of successful declarations and both line locations for every owner and direct selection. The final core status is zero. Original counts were 22/11/12, corrected owner totals 24/13/14, and direct totals 17/6/7 at both job counts.

The production native cache was preserved. An initial attempt to relink a copied temporal test cache through a PRoot build-directory binding failed at libtower-driver-request-services.so. The full failed command and exit 1 are in logs/temporal.log. Configuring the private copy at its physical path and building the registered test prerequisites succeeded. The existing temporal label ran 36/36 at CTest width three, including watcher compile/run, history/allocation, insertion, removal and pool cases. Test time was 12.02 s. Three earlier process-launch attempts exited 127 because /usr/bin/time was absent. Bash timing was used for the recorded gates.

The dependency audit checked all persistent depfiles in each reactor build directory and Ninja's target-specific input lists. The LLVM directory is a conservative superset for both targets. The full source diff has 15 paths. No changed path was present in any of the four input lists. The receipt checks the hash of each installed raw reactor and also checks the raw bytes obtained by decompressing the distributed asset. All four retain the original source, tree, producer, sizes and hashes. No reactor was rebuilt.

## Site contents and qualification

The first ordinary project-packager invocation exited zero but emitted 852 rows. PRoot directory enumeration exposed the watcher while the packager's statx file-kind check missed it. The explicit watcher check exited 1. The second invocation used the physical checkout and 61 temporary depfile copies with only the absolute scaffolding prefix relocated. Reversing the substitution reproduced every original depfile. The same cached Tower packager, SHA-256 27ec94cea70c5a3239b266c448794bfded9f0af3b261fcb907737edcda6aea56, emitted 853 unique rows in 25.52 s. Source verification checked each of the 827 checkout-backed rows and compared all 26 generated rows against the previous qualified recipe. Exactly one watcher row was added and only the existing history row changed. The three reactor recipes, 25 unit descriptions, and all 11 support outputs matched their diagnostic counterparts.

Both the served history and its recipe row match the checked-out source. The served history also matches canonical Pages. The separately served inventory checks all 54 builtin files. The 120-asset manifest, installed release-input manifest, source-tree inventory, editable inventory and both prior provenance records are in the packet. Source/build identities for the reused compilers, UI, bootstrap, packagers, target packs, six immutable downloads and installer are retained. Parent download modes and Git blob IDs, CNAME and .nojekyll match. The target dist contains exactly 122 files, including deployment-manifest.json and kinmen-build.json. The receiver's tracked file hashes, Git tree, clean status and archive reproduction are in receipts/ and logs/receiver.log.

The loopback verifier exited zero, compared all HTTP resources, exercised all native downloads on both devices and selected Wasm and Linux x64 on the real Linux host. Desktop and emulated Pixel 7 each recorded 42 followed by LF with empty error lists. All four downloaded Linux ELF files printed 5, 84, 42 on separate lines with empty stderr, using native x86-64 and QEMU for ARM64. On the disposable copy, removing library/temporal_history.tower produced HTTP 404. The ordinary verifier exited 1 naming that exact file.

On the restored site the previously timed-out C-source test passed on its first attempt with the normal two-worker configuration and default assertion deadline. Desktop took 9.5 s and emulated mobile took 9.4 s. The earlier failure at the ten-second execution-status assertion remains attributed to the original two-worker run, which saw Updating…. The predecessor's single-worker retry remains separately recorded. The current scoped upgrade suite passed all six browser cases. Two existing Node registrations passed. Calling the production upgrade function twice with the two actual recipes checked all rows for both a saved baseline history and a user-edited history, including the newly added watcher.

Historical backend and compiler-generation gates are identified by source in prior/release-validation.md. The backend images, their dependency checks, the unit recipes, generated sources, target inputs, supporting archives, UI and test drivers retain their hashes. The prior generation and browser suite reports remain results of that earlier distribution. The changed editable recipe and served resource received the focused checks above. Host 12 has an AMD EPYC 7282, 32 visible logical CPUs and a 15.36-CPU quota. This work measured release checks, with no new GPU timing or sanitizer run.

## Receiver replay

Use a new directory containing deploy.bundle or set bundle below to its absolute path. The receiver and positive/negative HTTP commands used on host 12 are in commands/. To reproduce the browser entry points on that host, point the source checkout's playground/dist to the receiver and playground/node_modules to the retained validation checkout's installed dependencies. Both temporary symlinks were removed after all browser jobs drained.

```sh
bundle=$(realpath deploy.bundle)
git init receiver
git -C receiver fetch --no-tags --depth=1 https://github.com/TrevorSundberg/tower 893c509dc9f364d40400e739cfaefeb179316e09
git -C receiver checkout --detach FETCH_HEAD
git -C receiver bundle verify "$bundle"
git -C receiver fetch --no-tags "$bundle" refs/tower-candidates/pages-11640b37
git -C receiver merge --ff-only FETCH_HEAD
git -C receiver rev-parse HEAD 'HEAD^{tree}'
```

The public refs check observed main at 8dc02c4b6360e0af7824b13bdbbaa93390591d28 and gh-pages at 66a1eb06d1e202b538d8ac092ab81b1b3c0bde73. An ancestry check exited 1 for that public Pages tip as an ancestor of this candidate. The evidence qualifies the explicitly assigned parent and source. Publication, hosted verification and Jenkins remain with the manager.
