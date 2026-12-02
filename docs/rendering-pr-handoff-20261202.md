# Tower rendering PR integration handoff, December 2, 2026

The GitHub snapshot contained 124 open Tower PRs, including drafts. Assignment IDs from the rendering queue and its external Windows inventory identified 69 rendering PRs. The table records the exact Git heads. 24 of these heads are ancestors of another listed PR. Each head still has its own review and evidence. The compiler manager coordinates main integration. This handoff is scoped to the snapshot, so check the current main and PR heads before applying it.

## Reviewed overlaps

| PRs | Finding and disposition |
| --- | --- |
| 5 | The merge into policy revision `5fb96e461245c069b064e4d7c0a8a731b9def301` conflicts in `AGENTS.md` and `playground/README.md`. Review commit `74a706ffb752fa161fbfa290d25f5a661c705e79` retains both files from main. Its sole delta from that main is the 95 added journal lines. The added lines compare byte-for-byte with PR 5. |
| 27 / 43, 55 / 66, 59 / 89 | Each pair has identical trees outside `docs/temporal-opcode-research-journal.md`. Preserve both journal entries. One application of each pair's non-journal changes suffices. Verified each pair with a path-limited `git diff --exit-code`. |
| 90 / 115 | Each changes only the journal relative to `c42c6cf4`. They report different experiments. Keep both entries. |
| 110 / 111 / 112 | Use published rendering topic `1eccabf4cf9cb3d8e838e2d3211e77a67a7ef9dd`. The resolved source tree is `17c3024df7c9690c8e6ae0676505305d99889874`. It keeps one WebGPU module import, both frame and typed compute entry points, regenerates all 17 guarded fixture checksums, and installs symbol imports inside the caller-session lifetime. Eight focused Node checks passed. Assignment `470c476f-046c-5646-b372-3d0766c438f4` owns combined runtime qualification. |
| 100 / 102 | Six source conflicts in the two original heads. Assignment `df59fce3-b449-5c41-9ae9-60f0d90852f2` owns the common emitter and its editable Playground build. PR 119 descends from PR 100 and adds bounded frame-uniform access. Preserve that extension in subsequent integration. |
| 108 / 125 / 122 | PR 125 contains PR 108. A test merge of 125 and 122 found eleven conflict regions in `scaffolding/backend/spirv_compute.tower` and two in `scaffolding/library/graphics/shader_package.tower`. Both the sampler-free array-texture kernel and the parameter-block plus indexed storage kernel must retain their stage admission, types and binding metadata. Assignment `a7c95aa1-aeea-4cf3-aaea-d5543b0bc586` owns this reconciliation and comparison against both compiler outputs. |

## Rendering PR heads

The last column shows the nearest open descendants which include the exact head by Git ancestry. An empty entry still requires checking for separately applied patches or identical content. At main `7e1429c9e04c50fe431d673776198627a3e1a5b2`, none of these 69 heads was yet an ancestor. A later main can be checked with `git merge-base --is-ancestor HEAD_TO_CHECK origin/main` after fetching it.

| PR | Reviewed head | Included by |
| ---: | --- | --- |
| [2](https://github.com/TrevorSundberg/tower/pull/2) | `59038bbc84eae17a23f9be96fbfb84954c43f30d` | #36 |
| [3](https://github.com/TrevorSundberg/tower/pull/3) | `e2e7d703d7e03b78598070f6af5fd919a04ddb6d` | — |
| [5](https://github.com/TrevorSundberg/tower/pull/5) | `35d4a2e4aaf898f941902c531dca72f536af0fd7` | — |
| [7](https://github.com/TrevorSundberg/tower/pull/7) | `e68f93bb1797770b5dd7564858a183fe402e6185` | — |
| [8](https://github.com/TrevorSundberg/tower/pull/8) | `48082f2a17d145b760d47be231a0cda726cff01d` | #61 |
| [10](https://github.com/TrevorSundberg/tower/pull/10) | `641f8ecbcf4c421ddfee6dd12ae99c15be8073c4` | #29 |
| [11](https://github.com/TrevorSundberg/tower/pull/11) | `8abb64e9ebe039d1c0407fffec0e31d915eac25f` | #29, #73 |
| [12](https://github.com/TrevorSundberg/tower/pull/12) | `66f30436f072124d8fb7ab3cafc319e1fa5d6632` | #28 |
| [13](https://github.com/TrevorSundberg/tower/pull/13) | `5d3b2b40d221e247a3d6d9bb9e70c8162b7ddf22` | — |
| [14](https://github.com/TrevorSundberg/tower/pull/14) | `ce822325b14b10e0271d9054ca8114f4037c3190` | #35, #39 |
| [15](https://github.com/TrevorSundberg/tower/pull/15) | `8a2d0fa8265951742dfc6cf3f6e5d7d24f20a265` | — |
| [17](https://github.com/TrevorSundberg/tower/pull/17) | `3edb5a3c783ea1c3c037a1eab36e0abc0b731115` | #39 |
| [19](https://github.com/TrevorSundberg/tower/pull/19) | `57dbec2a24b7b2d35d068e526d33119ef5710a79` | #61 |
| [21](https://github.com/TrevorSundberg/tower/pull/21) | `39154ff4ed79739aac4f3fe0e5e322470c812c2c` | #44, #53 |
| [23](https://github.com/TrevorSundberg/tower/pull/23) | `0811556cc50d063b5a80d04efbdf19fdfd975b97` | #53 |
| [24](https://github.com/TrevorSundberg/tower/pull/24) | `8f814eec36e72d9eb40dec9e14c3ae2e813e0260` | — |
| [27](https://github.com/TrevorSundberg/tower/pull/27) | `8a9dce1f26f531da5ae4b63d3029c3837395a2ec` | — |
| [28](https://github.com/TrevorSundberg/tower/pull/28) | `9b2537b9a5a0ef29dfe3748e2d2c6b3ab044a86e` | #52 |
| [29](https://github.com/TrevorSundberg/tower/pull/29) | `85660df8fb67537f1a5e753d97d11d69b3f3a2e4` | #55 |
| [31](https://github.com/TrevorSundberg/tower/pull/31) | `10a302c38a85989bbdf92a2c8b9adf548f98b132` | #55 |
| [34](https://github.com/TrevorSundberg/tower/pull/34) | `93e4913ccc11c2fb09ec5fbba07c0406e0c5e656` | #61, #63 |
| [35](https://github.com/TrevorSundberg/tower/pull/35) | `7c8411cb8bc8ecd0f46b0a08c2c2b5e8e30f30d6` | #59 |
| [36](https://github.com/TrevorSundberg/tower/pull/36) | `546f2c3ec87a58c88b40ba43a6f3abb51f500527` | — |
| [38](https://github.com/TrevorSundberg/tower/pull/38) | `bae693a7656a50da33b869aa6acfa20f68c81db7` | #65, #67 |
| [39](https://github.com/TrevorSundberg/tower/pull/39) | `4a96f318eec4fac1965dc9dfe10c010a8bc4dcd4` | — |
| [43](https://github.com/TrevorSundberg/tower/pull/43) | `a61834b554a563e7479f14098ac04a5383745bdf` | — |
| [44](https://github.com/TrevorSundberg/tower/pull/44) | `a9b48768c35f81cb4d9d80560c61e18d5836d407` | #72, #73 |
| [46](https://github.com/TrevorSundberg/tower/pull/46) | `e1d522c5fc9b5adfcc8102cd92dccad4809e4d36` | — |
| [49](https://github.com/TrevorSundberg/tower/pull/49) | `3d8709ff410a0af05b0760b75f96f6a727dccf78` | — |
| [50](https://github.com/TrevorSundberg/tower/pull/50) | `0f1eda6f0db48a2a5c9f53cb3916b41c025ce294` | — |
| [52](https://github.com/TrevorSundberg/tower/pull/52) | `64b96bfaaf270cd98c9c612e0ef727ec7a7b5e99` | — |
| [53](https://github.com/TrevorSundberg/tower/pull/53) | `52b93cf85e528bacc8ba87f0e20659b79c623f38` | — |
| [54](https://github.com/TrevorSundberg/tower/pull/54) | `7f3f67f909efaef3f6961c5521abcb766e926b16` | — |
| [55](https://github.com/TrevorSundberg/tower/pull/55) | `8333d5c0af3bd99ff2d2d3dc58165e3bdaec46ea` | — |
| [56](https://github.com/TrevorSundberg/tower/pull/56) | `b86ee99b91fcf79ac86f497a908987ec101184f2` | #88 |
| [59](https://github.com/TrevorSundberg/tower/pull/59) | `9df169b9800c6999abde66154e7279d323ddbc09` | — |
| [60](https://github.com/TrevorSundberg/tower/pull/60) | `ae760e5bea9e48d0db0a4291c96f8b0c9028f76f` | — |
| [61](https://github.com/TrevorSundberg/tower/pull/61) | `f1f6d0fdbccf7ba297775ea73bb66ef5f2947218` | — |
| [63](https://github.com/TrevorSundberg/tower/pull/63) | `82027d31dbeb154fb84aad581eb9322ae75a7449` | — |
| [65](https://github.com/TrevorSundberg/tower/pull/65) | `9daf38ddfe0a9dfa82267d8ca72f571efc82cea2` | — |
| [66](https://github.com/TrevorSundberg/tower/pull/66) | `59587b948d533d2a39b620e43228dec2afe13271` | — |
| [67](https://github.com/TrevorSundberg/tower/pull/67) | `7b9de5ab655a4233237fcc29820c0e9b6a46b060` | — |
| [68](https://github.com/TrevorSundberg/tower/pull/68) | `ec573d09d3a7899238e05624d2557b6ee845a554` | — |
| [71](https://github.com/TrevorSundberg/tower/pull/71) | `650d871310d2aea54e324d5f31d57550a6a5ab72` | — |
| [72](https://github.com/TrevorSundberg/tower/pull/72) | `48abcb58cd38c1d557572dc6dfc4df09eb784d22` | — |
| [73](https://github.com/TrevorSundberg/tower/pull/73) | `e9d02bbd194f6a2f88e61f95bf57fa8edcf3ba24` | — |
| [75](https://github.com/TrevorSundberg/tower/pull/75) | `74c5be6588658050ed386680b67ef17a7db2c665` | — |
| [79](https://github.com/TrevorSundberg/tower/pull/79) | `214ca2d1468067884a4c3c3fd96e293c0341854e` | #100 |
| [81](https://github.com/TrevorSundberg/tower/pull/81) | `0c4a1bc73c8e891090d1ec366374615c943e9d80` | — |
| [88](https://github.com/TrevorSundberg/tower/pull/88) | `48e52c50596e70eadcef7141fec83a1934c4aac9` | #110 |
| [89](https://github.com/TrevorSundberg/tower/pull/89) | `13b2e7153e4f837f4c926840a8c6d81647019417` | — |
| [90](https://github.com/TrevorSundberg/tower/pull/90) | `34d347914a784b1c6f2f9fb1379c94099a3bb854` | — |
| [92](https://github.com/TrevorSundberg/tower/pull/92) | `d7b6f26bfdb642c48cafddc977325a316290a8b7` | #112, #113 |
| [94](https://github.com/TrevorSundberg/tower/pull/94) | `56f3d36beb74c383aba0152bfd202f8eb2a047d7` | #111 |
| [96](https://github.com/TrevorSundberg/tower/pull/96) | `511d164e9572c468194366e80ff1c804677aa556` | — |
| [98](https://github.com/TrevorSundberg/tower/pull/98) | `e03345f54cfa5b87a91e90922d430d0b65b82786` | — |
| [100](https://github.com/TrevorSundberg/tower/pull/100) | `4446722947670b21375356964177fd3e705eea97` | #108, #119 |
| [102](https://github.com/TrevorSundberg/tower/pull/102) | `130846fb422cc8867c8b6466fddb3a5b96ae9712` | — |
| [108](https://github.com/TrevorSundberg/tower/pull/108) | `7f50e863378779ef2daba200c454c758dcd44c5c` | #125 |
| [110](https://github.com/TrevorSundberg/tower/pull/110) | `ed3402b9d42463fa4c1e80202e734c836c960c8d` | — |
| [111](https://github.com/TrevorSundberg/tower/pull/111) | `ad392d31b5f4751fccc07deb9a6a66268fe34db4` | — |
| [112](https://github.com/TrevorSundberg/tower/pull/112) | `5468b0cc8c00fdda7cc26e037d26f7e476018686` | — |
| [113](https://github.com/TrevorSundberg/tower/pull/113) | `ef2747aff170a0c0e7b36dcce5cd461548827aab` | — |
| [115](https://github.com/TrevorSundberg/tower/pull/115) | `7da15b0e79115a72bd6878ec2eb96d7664cc4307` | — |
| [116](https://github.com/TrevorSundberg/tower/pull/116) | `f528cfe3a67436da1b95f7c89249d0ea1fcb38bc` | — |
| [119](https://github.com/TrevorSundberg/tower/pull/119) | `4f6020eeddfbc599d4923d7e6b7e9fc10983a6ba` | — |
| [120](https://github.com/TrevorSundberg/tower/pull/120) | `0d99784586134dc58f1a07ee96019b5ebf6f6161` | — |
| [122](https://github.com/TrevorSundberg/tower/pull/122) | `17c3ed55d33695d3053830888d6c033dbe1c4fe5` | — |
| [125](https://github.com/TrevorSundberg/tower/pull/125) | `7df30bbab2ca021d3e5fb832a3df5a0bf1cb8187` | — |

The inventory checks Git content and ancestry. Worker checks remain attached to their specific revisions. Only the successful Jenkins main build and matching hosted revision and archive digest can establish site delivery.
