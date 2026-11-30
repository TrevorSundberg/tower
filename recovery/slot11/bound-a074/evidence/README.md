# Host 11 bound vertex color release handoff

Assignment a0745bf7-79d1-4adc-abf8-21978192fd55. The two Git bundles are
local candidates for the rendering manager. The site and source snapshots
can be verified independently.

| Artifact | Tip | Required public commits | Bundle SHA-256 |
| --- | --- | --- | --- |
| deploy.bundle, refs/heads/gh-pages | d8b3740183d7e4be694de8a5386c306b4c4777d0 | fe3460bc13bb5dcc78680ce638feb905961ad761 | a0613cc04e42de952e96aad826adcb16db35b047e400aa024d2a22ab55ba1fcf |
| source-journal.bundle, refs/heads/main | fbc2657aead9d664fb9dcff01a10bc286e0055f5 | c44c62d01dbe17081a477517020d8cfd17a5fe1e and 4eb4d966c32b80de1a5a7984ade7bc0355f28b04 | 765689ef1f3ff984bfa0bb79cc0579cc6af9d9b0795ffbb132d92ea358ff104a |

The source bundle includes the original reviewed implementation and
6626191de7581b4c3d597277fca314b1741093d3 build source, plus the concurrent
public main through c44c62d0 and the packaging journal. The four-path site
diff uses fe3460bc as sole parent. The new download's tar member ledger is
download-members.sha256, with paths relative to its extracted root.
development.json includes the driver, resources and frozen source hashes.
deployment-manifest.json and kinmen-build.json are the actual delivered files.

## Recheck

From the extracted evidence directory, run `sha256sum --strict -c SHA256SUMS`.
In a Tower checkout containing the public prerequisites, run `git bundle verify`
on each bundle. The exact receipt comparisons and fast-forward checks appear
in receive-pages.sh and receive-source.sh. Both receivers have independent
object stores and no alternates. The source receiver started on the public
main snapshot with the public source parent also available. Hosting and Jenkins
are downstream of manager publication.

## Evidence

- registered-input.json, input-verify.log, input-source.bundle and freeze.txt identify the registered source. The producer's original archive and member index matched. retained/ contains the relevant sealed captures, checksums, original comparison output and device receipt.
- native.time gives the ordinary build command. tool-*.log record bootstrap tool builds. package.sh and package.log end at the outer environment's missing strip binary after writing the package. relocate.sh uses the SDK and verifies the extracted package. compare_link.sh explains the RUNPATH difference by relinking and comparing both stripped images. The restricted environment check observed its specified missing-Clang failure.
- editable.sh, collect_project.tower, project-rows.tsv, units.txt and closure/ cover the source pack. native-inputs.sha256, wasm-inputs.sha256 and qualify.log record dependency and publication-input comparisons. The full package-ledger digest includes unrelated frozen examples and is specific to the frozen source. The source receiver tests the actual native and reactor dependencies again at the integrated tip.
- shader.sh and shader.log exercise the two extracted compiler downloads. The local validator and SPIR-V assembler are from the host Debian SDK. Each bound module and the five sealed controls ran at one and four compiler jobs for both profiles. modules/ contains their SPIR-V files, depfiles and diagnostics, and the offline WebGPU translation. The earlier Vulkan/WebGPU fixture comparison and absolute WASI path failures are retained.
- capture.sh invokes the original Tower CPU pixel calculation on the sealed two-frame sample and its missing-swap control. legacy-frames.sh runs the ordinary frame checker and freshly built CPU oracle against the original zero-buffer captures. The first legacy attempt lacked its oracle files, and the first CPU wrapper launch lacked libatomic on its loader path. The recorded host 2 hardware run remains the Vulkan device evidence.
- assemble.sh, parent-manifest.json, parent-receipt.json and reused-assets.sha256 record the package procedure, four-path update and 150 unchanged assets. loopback/ contains the normal desktop/mobile report, screenshots and downloaded exports. loopback-startup.log records the initial Chromium loader failure. loopback.log and loopback.time record the completed check with the Debian browser libraries. Both downloaded Linux x64 executables were separately executed.
- journal-entry.md is the entry committed to the project journal. source-history.txt identifies the integration and journal commits. final-public-refs.txt records the last observed public refs.
