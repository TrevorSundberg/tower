# Smooth-f32 Vulkan release delivery · host 2 · 2026-11-30 UTC

The frozen distribution passed. Hosted delivery is pending. At 10:32 UTC the public site still served Jenkins build 7146fd9047c043bbbbf9c41221a30ccc3fac6b0d. The latest completed delivery workflow had no successor to upload. The hosted browser verifier requires the matching distribution from a build that actually delivers this release.

## Acceptance and inputs

Qualify deployment 058f8c347e2dabd5501f9738e0c24a0311c290aa for release main 7e7264a788eeb10bdb4d22c51c4b987eb02676f5, then verify the same download and both editable source rows on tower-lang.org. The implementation reference is f623ce4d5f225608bc5af4369044679369c118bd. Delivery requires a functioning desktop/mobile site, the specified native package and all its installed files, and exact vertex and fragment bytes. This is independent of the unequal-w work.

The assignment input manifest lists one 4,730,145-byte archive and no individually required members. Its SHA-256 matched 491355b68d04eddccbdf20935d1b10e71c4bce8c5fdbe11fd483308463f0949d. Checking the producer's own manifest verified all 128 entries. The frozen archive, installed tree, and emitted stages were compared independently with that packet. All Git inputs were fetched from public Tower in a fresh scratch repository. The supplied worktree was at f80e2c305d10766a548083bf0ed0e34f901ccffc. This read-only review used no source edits, commits or deployments.

## Frozen result

The distribution manifest verified all 199 entries totaling 227,069,499 bytes, including .nojekyll. The ordinary verifier checked 199 HTTP assets (the manifest itself plus the 198 served entries). Desktop Chrome and Pixel 7 emulation passed in Chromium 159.0.8154.6 with empty page error lists. The real Linux x64 default-target check also passed. The ordinary verifier used release main sources, with dist pointing at the exact fetched gh-pages tree. The first launch lacked libnspr4.so. The retry used the available local Chromium library sysroot and the unmodified verifier. Both logs and the generated JSON and screenshots are included.

Only the project JSON, manifest, and new download differed from parent 83b41bb39b618133c3e088310c4cc4fe05d8f454. The only changed provenance keys were downloads and smoothVulkanVarying. The runtime binaries and their provenance stayed identical to the parent. In particular the compiler, LLVM, threaded and cross compiler identities remain 69a63b2e6233fd8d3d859bac83d4f98a26554e5b. The receipt embedded in this gh-pages tree is historical and is retained as a separate file.

The new archive downloads/f623ce4d-linux-x64.tar.gz matched 0e8073097e1736c36c250d783c8c88f4ac6d5b0528638ba905d6d2320821fdf5 and the retained producer archive byte for byte. Exactly 72 installed regular files verified. Of 889 editable rows, only the two requested rows changed. Each is unique and matches both the implementation and release Git blobs.

| Editable path | Frozen and implementation SHA-256 | Live SHA-256 |
| --- | --- | --- |
| backend/spirv_compute.tower | f1c0c959cd22d1bb8e0e8178a9235cfdae118ff93d730bee01018c0f0f0c7aa1 | 975844e9eaede4aa513989ef03c5fa316b27b75e599302cd0a4aa5b3ee8e6ca5 |
| host/driver_spirv.tower | fb23feea838cde0846c744559563ad90ad7e0ef8b9b9000c5d443fd897a571d5 | e76d41bb5e433dd84e7bddc8c697db140f70c790fdfa4ad3b831f8cf5feade2c |

The installed CLI compiled the implementation's checked sources with --target vulkan1.1, --jobs 1, and entries vertex and pixel. The first invocation required spirv-as. After unpacking the Debian bookworm spirv-tools package verified against its apt SHA-256, both stages passed. Both matched the producer's modules and device inputs byte for byte and passed spirv-val --target-env vulkan1.1.

| Stage | Bytes | SHA-256 |
| --- | ---: | --- |
| Vertex | 844 | 071cc380331934b29d4eb0b6b2ea0fa6227b2a44a2e9070a2506d1114ad9465f |
| Fragment | 348 | 42b2c8e137924f509b020c2133fcd9133a2542c00d205c6ad6179aee269f4094 |

## Hosted observations and outstanding dependency

Both bare and cache-busted HTTPS GETs yielded the same bodies. The HTTP 200 build receipt names 7146fd9047c043bbbbf9c41221a30ccc3fac6b0d and archive SHA-256 9ba46538ac2eea50a15959a4a41c9d4b803dfd101c6f25bba23ef8340472e413. The live manifest did not list the new download. The exact download returned HTTP 404 (9,379 bytes of HTML). The two source rows extracted from the live HTTP 200 compiler/project.json differ from the qualified rows as shown above. Raw bodies, headers and digests are in hosted/. The file named f623ce4d-linux-x64.tar.gz inside hosted/ contains the raw 404 response.

Run 46392573376 selected and published build 7146fd90. At the manager's push, run 46393840421 prepare job 141762701550 saw “Already live at 7146fd9047c043bbbbf9c41221a30ccc3fac6b0d”. The upload step and publish job 141762769274 were skipped. Every subsequent Pages preparation observed through 10:32 UTC selected the same already-live candidate. Most recently, run 46400797337 at main 778169f38d5ed7ad657f876176e48334ef8300c7, job 141786436694, received candidate HTTP 200, accepted its ancestry and reported that same revision already live at 10:31:33 UTC. Its upload step and publish job 141786513227 were skipped. The run/job API responses and decision lines from the actual preparation logs are included.

Blocked on the normal Jenkins/Pages workflow offering and publishing an eligible successor containing the package and both source rows. There is no hosted pass for this release. Once such a build is live, verify its receipt, retrieve its matching distribution, check the package and editable rows, and run the ordinary hosted verifier against that distribution.
