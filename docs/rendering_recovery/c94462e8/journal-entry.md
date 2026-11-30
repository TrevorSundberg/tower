
### Combined bound vertex and variable-read Playground distribution

Assignment `c94462e8-6f05-4dc6-9e2a-f242cd543e54` on host 4 verified
the 9,848,058-byte registered handoff from `a0745bf7`, SHA-256
`5bab4ef0eafc58c1cd207dfed25aaaeadad21030dc2357b0fb2a16c88f1e2ac6`.
All 402 indexed members matched, including the source/journal and Pages
bundles. From `316d9e18` and `fbc2657a`, Git's merge-tree produced
`c21fe8d7e97aa0ed1069132689532a55ad00fdbf`. Writing the supplied raw
commit reproduced `d168a04a236902e29f200ce604a739c03ba6e424`. This clean
checkout supplied the site and editable project. The worker retained the
earlier controls and device receipts in the original evidence packet.

The inventory wrapper called `compiler_project_sources` and
`compiler_project_json_file` from that checkout and returned 810 rows.
Merging them by path with the recipe from Pages `4883fd51` gave 858 unique
rows. All 832 source-backed texts matched the checkout. All 26 generated
texts, the entry, unit list and reactor recipes matched the parent.
`backend/spirv_compute.tower` changed and
`compiler/units/driver_linux_x64.tower` entered the project. Both temporal
library rows matched their served modules. The complete recipe SHA-256 is
`5dfb4ea0afb769b039f318b81aaf0c862285d6993fe84b183dce8b2a7abefd04`.
The path, origin and SHA-256 ledger for all rows hashes to
`ee17c7299bae75f078641286997e959027d7f4a3fa8bc27e8436be670d803721`.

Host 4 used the checked-in Linux x64 bootstrap `7430bdb3`, LLVM 19.1.7
and the ordinary `playground/scripts/build-native.sh` with two Ninja lanes,
one Tower job and `-DCMAKE_SKIP_RPATH=ON`. The clean audit build took
39.94 s wall, 75.89 s CPU and 791,060 KiB peak RSS on an AMD Ryzen 7
5800H with 16 logical CPUs. Each of its 38 full depfiles matched the dated
build after path normalization, including generated wrapper references.
The 440 checkout dependencies matched by SHA-256. Their ledger hashes to
`72327dc7907d24e6c15ff88dac55b1ea8183934a44fdbfe2e103865fbb0365e6`.
The 21 generated native inputs are fingerprinted separately. The native
build rules match the freeze. The fresh ELF and the dated ELF differ
before stripping. GNU strip produced byte-identical files with digest
`0fb65e07ea90928af1b06460aca1f992ab4284a4ff873f9dff95c729f5ca9af5`.

From the materialized final project, the bootstrap compiled all 25 recipe
units plus the retained threaded transport at one job for wasm32. All 26
depfiles matched in full and order. The 414-path ledger matches the reactor
producer's ledger at `86a2627f4312623742798add73ef4d649baf2475d45f5d3417665e23934be742`.
An additional compile checked the generated runtime wrapper and its five
source inputs against the retained row and `317f03fa`. The four shipped
reactors matched their packed and raw digests.

The original `6626191d` download was copied from the retained Git blob.
Its SHA-256 is `660e6f254df4efa597c2e73d774a27bf2e24b54c2f23ede376fdf6a92c681174`
and the compiler hashes to `d3298a0a5659d2cfb68c0a16792cb87445c7ff0fdf4f712aec45d00c1e467a8c`.
The extracted member ledger and all 2,914 source hashes verified at that
revision. The dated download entry includes its build command, predecessor,
package manifest and dependency-ledger identity. Both `174f09b8` temporal
archives, their qualification and all previous downloads remain available.
The original archive's temporal resources retain their own vintage.

The combined site used `build-bootstrap.sh --tools package_playground_assets`
and ran that Tower tool on the assembled directory. Of 153 parent manifest
assets, 152 matched byte for byte. The recipe changed and the dated download
was added. The parent receipt and provenance are embedded in the new manifest.
The earlier rendering handoff used gzip level 6. Reproducing the temporal
parent required GNU tar with sorted paths, epoch, numeric owner/group 0,
normalized modes and `gzip -n -9`. This reproduced its 119,151,040-byte
archive and public checksum before the same normalization was applied here.

| Final loopback candidate | Identity |
| --- | --- |
| Pages commit | `58153487a239e092a504aac6187812ba2369b311` |
| Sole parent | `4883fd51a780702986b46f09c6e9b0c611e41322` |
| Tree | `6295ee0f13106b12cbd21b969e69a29ff3f553ef` |
| Bounded Pages bundle, 2,310,225 bytes | `1bd649649fdc68e1e36115505d79ae72583737a21bef0dc8c90f4372a1672f2f` |
| Pre-receipt site archive, 121,453,449 bytes | `00e30dc9a832ea9041d1bbeb8ab12d38763f6e663a912ab4e3f1091a4bcfe369` |
| Deployment manifest | `9464294098f5434ac3d0c54921f0eabbb5fa730a844be50fabee7b20e7c9d19c` |
| All 156 site files, including manifest and receipt, ledger SHA-256 | `f573bdd8cb745a199e836568d8f2383244416e43bc0b4451ac16029ba34e6688` |

A separate depth-one receiver fetched the public Pages parent, verified the
bundle, fast-forwarded offline, passed full fsck and matched the assembled
tree, every file and the entire pre-receipt archive. The stock
`npm run test:deployment` ran `verify-deployment.mjs` on that final site's
loopback server. Chromium's first launch lacked libnspr4. A private extraction
of the Debian browser libraries resolved its loader dependencies. Playwright
1.65.1 and Chromium 159.0.8154.6 then passed 154 HTTP comparisons, desktop
and Pixel 7 compilation, execution and five native-target downloads each,
with zero page errors. The successful check took 46.60 s wall, 22.55 s CPU
and 331,364 KiB peak RSS. Both x64 and both emulated arm64 Linux downloads
printed 5, 84 and 42. The arm64 rerun set the executable mode on the
download before invoking qemu-aarch64.

An isolated native-driver rebuild consumed the materialized editable rows.
The first attempt exposed one checkout input outside the browser collector,
`tools/tool_file_identity_linux.tower`. Supplying this one fingerprinted
native dependency and the ordinary native link inputs reproduced the sealed
856-byte vertex module in both profiles. Editing only the color input's
SPIR-V location from 1 to 2 changed the driver object and just that
decoration in the disassembly. Both edited modules passed spirv-val and
hashed to `17004dd60723afb9581bf9930edb79e668c6d4aa9de88fb97281e5579e999a23`.
The dated and combined compilers emitted the sealed `5bcb21a7` module.
Separately, changing the shader's clip W from 4 to 3 produced a validated
module with digest `5b69200758acda32e9af141c70353159be2403afb8f679eac0781d5fe58acd2b`.

The variable-read client used the integrated `interleaved` and `internal_reads`
fixture functions. Nine repairs switched suppliers and varied trace length
across fixed stores, checking result bytes, reruns, reader links and cleanup.
It returned 42 using the installed `174f09b8` Linux package. Desktop and
Pixel 7 emulation ran it independently with the final served modules. Graph,
Fast and LLVM/Wasm each returned 42. The evidence preserves prior GPU results
and earlier failed and superseded tests. This package audit adds no GPU run,
runtime change or performance comparison.

Public main advanced through `7117299c` (WebGPU sample and macOS evidence),
`e5124802` (Win32 focus observer) and `be9a249c` (native trial outcome).
The local source handoff retains all three and the assigned merge. The
ordinary collector, both dependency ledgers, Playground sources and build
rules matched the tested freeze after reconciliation. Public Pages remained
at `4883fd51` at the final observation. The rendering manager owns atomic
publication, hosted verification and the Jenkins observation.
