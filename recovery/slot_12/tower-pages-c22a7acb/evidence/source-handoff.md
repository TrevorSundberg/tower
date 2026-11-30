# Rendering Pages source receipt, host 12

Team 2eb15084-1c7a-4d8e-ac8c-3b9653b274e8 assigned job c22a7acb-85cd-4d11-983b-bbb77ddd69e7. This receipt covers transport at the source gate. Publication belongs to the rendering manager.

## Acceptance and observed inputs

The accepted build source must resolve to commit 7f421589145ff205ae80707d810edf8859607b73 and tree 34d499fc41243c0fe1004f0168bd1ec513e5c977. The public prerequisite is 56aef33715973a0c058d4f8e71d382bd9721640b. The assigned Pages parent is 4290907e5d32d2cd01da246a1249bd097c3ed168. The c28bed47 documentation successor is excluded.

The manifest exposed one producer, 280d4235-7e0d-482c-9b99-fd2dce020127. Its 6,733,341-byte archive and four required members matched their declared sizes and digests. The retained test:deployment log covers 116 parent assets, desktop Chromium and mobile emulation. Prior receipts record the bootstrap and dependency identities, Git modes and preservation hashes for the installer, six downloads, CNAME and .nojekyll. The control bundle, 1,548-byte control delta and raw control commit belong to the public prerequisite. Hashing the raw commit reproduced 56aef337. The receipts and original archive inventory are included here.

The received fragment at byte offset 0 measured 768 bytes with SHA-256 c14aa3b05205bf68a1171289a1133ebf8fbc6528080fd4753f9ba5077d043e11. Its first six bytes match the xz signature. Receipt stops before offset 768. No candidate Git objects or history were imported. The full release tar and the candidate raw commit were absent from the manifest and prior packet. The expected remaining delta length is 546,912 bytes.

A job-scoped binary file route is demonstrated by the producer archive and extracted members named in receipts/job-manifest.json. Supply the release tar as a required binary member of a rendering-team producer evidence packet, and have the coordinator bind it through the consumer assignment's inputs. The currently exposed tools provide no API to read manager messages into files. The probe was decoded explicitly from the current turn. Use the native binary route to keep base64 out of chat.

## Commands and handoff

Input comparison used wc -c and sha256sum --check. Archive inventory used tar tf. The following commands repeat the probe and retained file comparisons from this packet's evidence directory.

    wc -c incoming/probe-0.xz.part
    sha256sum incoming/probe-0.xz.part
    (cd prior/evidence && sha256sum --check SHA256SUMS --ignore-missing)

The full release tar must measure 5,570,560 bytes and hash to 45c784053fb3aba02d3a0733b29d0ed476abb0d359a01841640343f5983cc3c5. Import its bundles in prerequisite order in an isolated checkout and verify the resulting commit and tree. For the alternative delta route the complete 547,680-byte xz must hash to d28cb2ab76803d1377799fbb3b330c0aa62112e959ac52ba9500c58ca2021dc5. With a private index in an isolated repository containing the public prerequisite, run the following only after receiving the complete inputs.

    set -euo pipefail
    git read-tree 56aef33715973a0c058d4f8e71d382bd9721640b
    xz -dc candidate.diff.xz | git apply --cached --binary --whitespace=nowarn
    test "$(git write-tree)" = 34d499fc41243c0fe1004f0168bd1ec513e5c977
    test "$(git hash-object -t commit -w --stdin < candidate-commit.raw)" = 7f421589145ff205ae80707d810edf8859607b73
    test "$(git rev-parse '7f421589145ff205ae80707d810edf8859607b73^{tree}')" = 34d499fc41243c0fe1004f0168bd1ec513e5c977

The shared main pull exited 128 on an existing unstaged change to scaffolding/library/graphics/vulkan/readback_v1.md. Shared HEAD was 30d5c15af6b0e61d2ac9bb3654ea2ea3aeffed50. The shared checkout was preserved. Local object lookup with remote transport disabled reported the candidate commit and tree missing. Git on this host rejected the initial --no-lazy-fetch option. The retry used git -c protocol.allow=never cat-file --batch-check. The optional file utility was absent, so od -A n -N 6 -t x1 recorded the probe signature. Disk was checked with df. No candidate build, performance run, browser qualification or deployment took place. No ref or settings changes were made. This journal entry is external to the frozen checkout for manager integration.

## Subsequent receipt for numbered piece 001 of 100

Host 12 received and decoded the first numbered piece at offset zero. The measured length is 5,500 bytes and SHA-256 is dfaabb0eadccb9742b6f6c9fc79b5ef6200215e931324d18132174c0a6bf507f. The first 768 bytes matched the earlier probe using cmp -n 768. This brings verified coverage to bytes 0 through 5,499. The next offset is 5,500. The outstanding inputs are 542,180 delta bytes and the original raw commit. The assignment manifest still lists only the previous producer evidence. The turn's initial pull again exited 128 on the existing unstaged change.

## Numbered piece 002 of 100

Piece 002 starts at offset 5,500 and occupies 5,500 bytes. Its SHA-256 matches 10168820ba02f1102718fa489ac90a69db08e706ca91c6586c14e38c71cae4b4. Rechecking the saved piece 001 and concatenating pieces 001 and 002 in order produced the 11,000-byte prefix with SHA-256 807db3c6b2eab6ce5fb3eee39cb6d15269e0c3a7695c43e9acb3f398fa188dc1. Next offset 11,000. Remaining 536,680 bytes plus the candidate raw commit.

The active worker session on this host exposes its own thread ID. It identifies a local JSONL record for this conversation. An exact header match in that file, restricted to inbound message records from this rendering manager, allowed programmatic extraction directly into base64 --decode. The initial parser expected sender and payload in one text item and exited nonzero. Reading both text items on the same message resolved it. Only this session's marked delivery was consumed. This is a host-local transport observation. The job manifest remains the native attachment route. No candidate build has run.

## Receipt 003/100
TOWER_RELEASE_7f421589 003/100 11000 5500 fd098c6fd8642bc1b36b47c0fddb746269121b0d99f7ad560a55d1c840b097ea
fd098c6fd8642bc1b36b47c0fddb746269121b0d99f7ad560a55d1c840b097ea  piece-003.bin
Contiguous bytes [0,16500). Prefix SHA-256 10470eaa50b224b9c340deaa6eab19b15bc2587287f1711d728b90aca8af1455
Next offset 16500. Missing 531180 delta bytes and raw candidate commit.

## Receipt 004/100
TOWER_RELEASE_7f421589 004/100 16500 5500 ff2ade16aaf6688f00ba62f843680fd17d77690b707f96f1e631b840b727df5b
ff2ade16aaf6688f00ba62f843680fd17d77690b707f96f1e631b840b727df5b  piece-004.bin
Contiguous bytes [0,22000). Prefix SHA-256 bd7b7ab85153ebe37b2349b2f9f65be621803156627057bf73fcb6adcd01ae4a
Next offset 22000. Missing 525680 delta bytes and raw candidate commit.

## Receipt 005/100
TOWER_RELEASE_7f421589 005/100 22000 5500 5d9a2702a84aad5228941a2f2baeef511a59ad207f5a72fa8479aa53e53fdb99
5d9a2702a84aad5228941a2f2baeef511a59ad207f5a72fa8479aa53e53fdb99  piece-005.bin
Contiguous bytes [0,27500). Prefix SHA-256 5d11b6f94e5abfd81882c514bb1f64a8923a45affb5543d35750de71986f4dfb
Next offset 27500. Missing 520180 delta bytes and raw candidate commit.

## Receipt 006/100
TOWER_RELEASE_7f421589 006/100 27500 5500 1d2515bf08d412398baa7476942b39d72929d5d7399a9b302812c1ec9c81a47d
1d2515bf08d412398baa7476942b39d72929d5d7399a9b302812c1ec9c81a47d  piece-006.bin
Contiguous bytes [0,33000). Prefix SHA-256 6f4f8a2763ba8416bc47fb3cd20b0f852827fbbd97bffa7dbfefa551ae8e461e
Next offset 33000. Missing 514680 delta bytes and raw candidate commit.

## Receipt 007/100
TOWER_RELEASE_7f421589 007/100 33000 5500 9a2882397c9465519f96771e28fe7741267f2c99841caa50d5b3f156175efb7b
9a2882397c9465519f96771e28fe7741267f2c99841caa50d5b3f156175efb7b  piece-007.bin
Contiguous bytes [0,38500). Prefix SHA-256 e8704d6603928d09cf5cfdd1f614f5594b6b9f794254f83d75c3b3804622e3e6
Next offset 38500. Missing 509180 delta bytes and raw candidate commit.

## Receipt 008/100
TOWER_RELEASE_7f421589 008/100 38500 5500 83b93f50b72aca26963a95e7f783c7098b749043b688c3b13eafce11d072f2d5
83b93f50b72aca26963a95e7f783c7098b749043b688c3b13eafce11d072f2d5  piece-008.bin
Contiguous bytes [0,44000). Prefix SHA-256 b6906c7f89df8c86910aa87386900de339e4e1db58d937f9119e89e345b7e70c
Next offset 44000. Missing 503680 delta bytes and raw candidate commit.

## Receipt 009/100
TOWER_RELEASE_7f421589 009/100 44000 5500 7024183dae5c0e78036741dbd51d58ef144efe5ff17f95fe3825a344fe7a1b0a
7024183dae5c0e78036741dbd51d58ef144efe5ff17f95fe3825a344fe7a1b0a  piece-009.bin
Contiguous bytes [0,49500). Prefix SHA-256 8d5f4b5412fbf10a7d094e74285bc58b671ba462c6c02f38f2432403d19e45b6
Next offset 49500. Missing 498180 delta bytes and raw candidate commit.

## Receipt 010/100
TOWER_RELEASE_7f421589 010/100 49500 5500 5440f5b74c955056d80000f80ad9a89a92f2ad3403c92e2913e46c2045100915
5440f5b74c955056d80000f80ad9a89a92f2ad3403c92e2913e46c2045100915  piece-010.bin
Contiguous bytes [0,55000). Prefix SHA-256 80630200a14cf343bec420d9f0d05bf2f2b46110e885762585ba2b6b19e7178b
Next offset 55000. Missing 492680 delta bytes and raw candidate commit.

## Receipt 011/100
TOWER_RELEASE_7f421589 011/100 55000 5500 6885b1055f2d56c95cb5d81b203a6ede55c0d24c54a706a7126b9d12a5702c5b
6885b1055f2d56c95cb5d81b203a6ede55c0d24c54a706a7126b9d12a5702c5b  piece-011.bin
Contiguous bytes [0,60500). Prefix SHA-256 8bb993bbf297705cb9790ccaa132f10190440459c8762113b8203e4f733d065f
Next offset 60500. Missing 487180 delta bytes and raw candidate commit.

## Receipt 012/100
TOWER_RELEASE_7f421589 012/100 60500 5500 c28323ca593a22c1d4f993d1d5ede3cac566c0e0334899465ec633c0fbaee8cf
c28323ca593a22c1d4f993d1d5ede3cac566c0e0334899465ec633c0fbaee8cf  piece-012.bin
Contiguous bytes [0,66000). Prefix SHA-256 b9456abbb50ce786eef95296b8acf7015bf62892d76c6255bf53cadbab4d0132
Next offset 66000. Missing 481680 delta bytes and raw candidate commit.

## Receipt 013/100
TOWER_RELEASE_7f421589 013/100 66000 5500 889a89576c79dbe5226d05aaa3504c0f6aedcc2a4296b0412a6e82563aa4b7b1
889a89576c79dbe5226d05aaa3504c0f6aedcc2a4296b0412a6e82563aa4b7b1  piece-013.bin
Contiguous bytes [0,71500). Prefix SHA-256 b818523d94b6522b99bb968581bd8b6145b29ff4ac54613a1fd05bc8fe4c0af1
Next offset 71500. Missing 476180 delta bytes and raw candidate commit.

## Receipt 014/100
TOWER_RELEASE_7f421589 014/100 71500 5500 c5e622c8e3d173e406b7bc6aa5a7d45840b7b441a6f340e834ec5b0865b3d43e
c5e622c8e3d173e406b7bc6aa5a7d45840b7b441a6f340e834ec5b0865b3d43e  piece-014.bin
Contiguous bytes [0,77000). Prefix SHA-256 008ab096fc4bc20976a8477c7bc73080a1b619952c8473107eb0fcf405b8f01c
Next offset 77000. Missing 470680 delta bytes and raw candidate commit.

## Receipt 015/100
TOWER_RELEASE_7f421589 015/100 77000 5500 700849810dcdc0b8e639459a86f9bb71cff5a710f365dd60c23d404e2cd4a069
700849810dcdc0b8e639459a86f9bb71cff5a710f365dd60c23d404e2cd4a069  piece-015.bin
Contiguous bytes [0,82500). Prefix SHA-256 41e2756413aa1ee0a2da0631f910f2212500cb298e472b09859d391d4f98ccf7
Next offset 82500. Missing 465180 delta bytes and raw candidate commit.

## Receipt 016/100
TOWER_RELEASE_7f421589 016/100 82500 5500 053a0a98c1ca9ec4e3bf4a3768caf66c41d4d0c40fc2f71d4940284534b11c29
053a0a98c1ca9ec4e3bf4a3768caf66c41d4d0c40fc2f71d4940284534b11c29  piece-016.bin
Contiguous bytes [0,88000). Prefix SHA-256 c172e8bfe8b661c22a8da0080e7cf6441304da1abb2bc9d7e84b712d6e7edfd9
Next offset 88000. Missing 459680 delta bytes and raw candidate commit.

## Receipt 017/100
TOWER_RELEASE_7f421589 017/100 88000 5500 2a4f2af6c80c82546121dbf39a7f53e10dce3c59bdefd6fd93dcc8a6f7a4078e
2a4f2af6c80c82546121dbf39a7f53e10dce3c59bdefd6fd93dcc8a6f7a4078e  piece-017.bin
Contiguous bytes [0,93500). Prefix SHA-256 f75ada1ce5d5cf1513dc64616d3da9c22820c6dfd3c5e63c002d0218b1bf6273
Next offset 93500. Missing 454180 delta bytes and raw candidate commit.

## Receipt 018/100
TOWER_RELEASE_7f421589 018/100 93500 5500 038f3a5a1a18b70707d94545015a333e035ad45b8cbf85cd8745491bb694a4c9
038f3a5a1a18b70707d94545015a333e035ad45b8cbf85cd8745491bb694a4c9  piece-018.bin
Contiguous bytes [0,99000). Prefix SHA-256 577f2e170ceb26cc4bcb1249b53fde0812bac546f9f910e1cca2507e8a736b1f
Next offset 99000. Missing 448680 delta bytes and raw candidate commit.

## Receipt 019/100
TOWER_RELEASE_7f421589 019/100 99000 5500 6e351498ba223a91a4a4e847cf5efbfd97b8b4918568cf58f9bb64e684387d45
6e351498ba223a91a4a4e847cf5efbfd97b8b4918568cf58f9bb64e684387d45  piece-019.bin
Contiguous bytes [0,104500). Prefix SHA-256 490f59d151c1e185955e21577f914f6132f70690586a630d01c608a30b21d0e4
Next offset 104500. Missing 443180 delta bytes and raw candidate commit.

## Receipt 020/100
TOWER_RELEASE_7f421589 020/100 104500 5500 af8b884f94ab6888be070b5decea5eaef45e80dc60a3a847b662fe1844f37e4c
af8b884f94ab6888be070b5decea5eaef45e80dc60a3a847b662fe1844f37e4c  piece-020.bin
Contiguous bytes [0,110000). Prefix SHA-256 b16f55158fc59bd17dd35b53275340509d4b7d440bf2427481183810e35fd2fb
Next offset 110000. Missing 437680 delta bytes and raw candidate commit.

## Receipt 021/100
TOWER_RELEASE_7f421589 021/100 110000 5500 51f7738b843473e917478f59753f648a837a76f6f9c1634c9ce79f0853beaed9
51f7738b843473e917478f59753f648a837a76f6f9c1634c9ce79f0853beaed9  piece-021.bin
Contiguous bytes [0,115500). Prefix SHA-256 597427b90c898cb3c715d659b7f767fe151390af2ff0820e666a9117a8d4948b
Next offset 115500. Missing 432180 delta bytes and raw candidate commit.

## Receipt 022/100
TOWER_RELEASE_7f421589 022/100 115500 5500 0116c35719b4fe7a0dfd249a74fb5ccfd07887c1162df0a63b6ac809c57396c4
0116c35719b4fe7a0dfd249a74fb5ccfd07887c1162df0a63b6ac809c57396c4  piece-022.bin
Contiguous bytes [0,121000). Prefix SHA-256 60d1c18926c54ae9be30303cd5f2da5de6bd40e4c543ed538786bdd17ba453a0
Next offset 121000. Missing 426680 delta bytes and raw candidate commit.

## Receipt 023/100
TOWER_RELEASE_7f421589 023/100 121000 5500 c0ac9413e0be3f9a8d799865aabec04b14478945000a8b0dae1ad9efeec567e5
c0ac9413e0be3f9a8d799865aabec04b14478945000a8b0dae1ad9efeec567e5  piece-023.bin
Contiguous bytes [0,126500). Prefix SHA-256 f5ada5e676f26e6af454da025497a7dd21a4b4daa7292c88e7a77df91a0b24dc
Next offset 126500. Missing 421180 delta bytes and raw candidate commit.

## Receipt 024/100
TOWER_RELEASE_7f421589 024/100 126500 5500 c8e7c8b001ac52a916593b7e8d7e4f4dfc57b49ba8b0c3d4944a7fca276e1efa
c8e7c8b001ac52a916593b7e8d7e4f4dfc57b49ba8b0c3d4944a7fca276e1efa  piece-024.bin
Contiguous bytes [0,132000). Prefix SHA-256 7d2231d64856e54af523e3a1c4146510b600921e8cde3a9e138e75c18ebaf6a6
Next offset 132000. Missing 415680 delta bytes and raw candidate commit.

## Receipt 025/100
TOWER_RELEASE_7f421589 025/100 132000 5500 300ef16b401b3a7d0b06e982f1cc85f4424c437652fe083ad4e86d31783c59c0
300ef16b401b3a7d0b06e982f1cc85f4424c437652fe083ad4e86d31783c59c0  piece-025.bin
Contiguous bytes [0,137500). Prefix SHA-256 96404d42d8a2435f9628baac5aad46caaa39b610ebb27095de8f645df4b8397c
Next offset 137500. Missing 410180 delta bytes and raw candidate commit.

## Receipt 026/100
TOWER_RELEASE_7f421589 026/100 137500 5500 aa5d80681d0c8e7d2cec46a34573c1d564c16164576f15760897d502e732957b
aa5d80681d0c8e7d2cec46a34573c1d564c16164576f15760897d502e732957b  piece-026.bin
Contiguous bytes [0,143000). Prefix SHA-256 6c748e143a6e40c7e554778dcae02017b2790eaa7f64b66a7a6bebf2cc2501e5
Next offset 143000. Missing 404680 delta bytes and raw candidate commit.

## Receipt 027/100
TOWER_RELEASE_7f421589 027/100 143000 5500 0f1bb14e3f3fb4ce84a5066d85ead8a9be21de382937b38b4646be7a9fe52fc8
0f1bb14e3f3fb4ce84a5066d85ead8a9be21de382937b38b4646be7a9fe52fc8  piece-027.bin
Contiguous bytes [0,148500). Prefix SHA-256 f479eb5a2ad6b3a54bd939398384df96effc54eef508aeea95ae874330a7713f
Next offset 148500. Missing 399180 delta bytes and raw candidate commit.

## Receipt 028/100
TOWER_RELEASE_7f421589 028/100 148500 5500 d8e78465c0aca577eb36757d52b51d67aee31a25bfcebee4c8f33b824483a0c2
d8e78465c0aca577eb36757d52b51d67aee31a25bfcebee4c8f33b824483a0c2  piece-028.bin
Contiguous bytes [0,154000). Prefix SHA-256 e605c4cd4e57dfeea3dd98d51fa20d35ef82893c6a230d3cd1efb9392693fe1c
Next offset 154000. Missing 393680 delta bytes and raw candidate commit.

## Receipt 029/100
TOWER_RELEASE_7f421589 029/100 154000 5500 b9a44e0558e6ab9fe585016381ce6ce496554b7f4837a92b4d00de00e676895c
b9a44e0558e6ab9fe585016381ce6ce496554b7f4837a92b4d00de00e676895c  piece-029.bin
Contiguous bytes [0,159500). Prefix SHA-256 2c9ae49264d6b2efa7db8ab4805f6c01627cd70566f53a4488aa4e6822a5b48a
Next offset 159500. Missing 388180 delta bytes and raw candidate commit.

## Receipt 030/100
TOWER_RELEASE_7f421589 030/100 159500 5500 6d1db2b9d812a57d3b68803f48a4dcab4c7914ef7d0568eb188467f6057cb42f
6d1db2b9d812a57d3b68803f48a4dcab4c7914ef7d0568eb188467f6057cb42f  piece-030.bin
Contiguous bytes [0,165000). Prefix SHA-256 2597a12a3e7a72d6e2f6ad865e49aad1a7b298c3b2ae8600e8f5d5a9277a472b
Next offset 165000. Missing 382680 delta bytes and raw candidate commit.

## Receipt 031/100
TOWER_RELEASE_7f421589 031/100 165000 5500 928fbe5b5f02e0371506939ff6eb08ec8d9254a43c43fa21a9e7a2829c3d56e6
928fbe5b5f02e0371506939ff6eb08ec8d9254a43c43fa21a9e7a2829c3d56e6  piece-031.bin
Contiguous bytes [0,170500). Prefix SHA-256 7726eabf581f94a897c13e964a3886c16f71153bd683539af6bf676394c95332
Next offset 170500. Missing 377180 delta bytes and raw candidate commit.

## Receipt 032/100
TOWER_RELEASE_7f421589 032/100 170500 5500 c288e70427ee601de14ba62add50e90a8fc915ba336e172edb3c4ae079f35443
c288e70427ee601de14ba62add50e90a8fc915ba336e172edb3c4ae079f35443  piece-032.bin
Contiguous bytes [0,176000). Prefix SHA-256 e6e70460200f44cc09032c97d45c3692205ff7136a09b31d337e522f01a5fab3
Next offset 176000. Missing 371680 delta bytes and raw candidate commit.

## Receipt 033/100
TOWER_RELEASE_7f421589 033/100 176000 5500 234c2977a386375d1c97ebf67f7290d9344f6e0f12e69c906a5b427343962191
234c2977a386375d1c97ebf67f7290d9344f6e0f12e69c906a5b427343962191  piece-033.bin
Contiguous bytes [0,181500). Prefix SHA-256 294aae2ca239710e544c73b0ddd0a9107bdaa0acf8800ede333b8e4ccfd84f98
Next offset 181500. Missing 366180 delta bytes and raw candidate commit.

## Receipt 034/100
TOWER_RELEASE_7f421589 034/100 181500 5500 5ff1bb371003a986898d0864cbe05b0e49de3fe36b5d5c7471b085eba904ebeb
5ff1bb371003a986898d0864cbe05b0e49de3fe36b5d5c7471b085eba904ebeb  piece-034.bin
Contiguous bytes [0,187000). Prefix SHA-256 704f8131335386aa87b45c65f66d33bc6e4d2a51bf45d39dba269c948a4dd733
Next offset 187000. Missing 360680 delta bytes and raw candidate commit.

## Receipt 035/100
TOWER_RELEASE_7f421589 035/100 187000 5500 bbe9e29c0fed3e01beb9febec4c81dc16046016fcf22216fc568a3a6fd4674fa
bbe9e29c0fed3e01beb9febec4c81dc16046016fcf22216fc568a3a6fd4674fa  piece-035.bin
Contiguous bytes [0,192500). Prefix SHA-256 7f0c76e720048b2f208398d1fe21c4b0c74e6733ebe5fec24969cfbd71c1e033
Next offset 192500. Missing 355180 delta bytes and raw candidate commit.

## Receipt 036/100
TOWER_RELEASE_7f421589 036/100 192500 5500 de773620960590cdb8efc121693c4350a60894e6990bc9bd989d8d80fdf15a42
de773620960590cdb8efc121693c4350a60894e6990bc9bd989d8d80fdf15a42  piece-036.bin
Contiguous bytes [0,198000). Prefix SHA-256 151b055e119baa18930997821c477983e59d6b270e3f8718deebf62a41fb4b04
Next offset 198000. Missing 349680 delta bytes and raw candidate commit.

## Receipt 037/100
TOWER_RELEASE_7f421589 037/100 198000 5500 a0d2e9b1a0733dad5058bebc17d84551f322be35b5e00dc089f0d78878ef824f
a0d2e9b1a0733dad5058bebc17d84551f322be35b5e00dc089f0d78878ef824f  piece-037.bin
Contiguous bytes [0,203500). Prefix SHA-256 05ba6b6186d69566cfe74a37c1a35188e513514566e553044db2412218d294b0
Next offset 203500. Missing 344180 delta bytes and raw candidate commit.

## Receipt 038/100
TOWER_RELEASE_7f421589 038/100 203500 5500 13ac48e1c3af865f61ede34c9cc2c7f5620207f509d235f2518760a6ad4f54e6
13ac48e1c3af865f61ede34c9cc2c7f5620207f509d235f2518760a6ad4f54e6  piece-038.bin
Contiguous bytes [0,209000). Prefix SHA-256 6b618cf61230145014f664976cc80573eb1cb21a956c33eed4041e7973f7fd77
Next offset 209000. Missing 338680 delta bytes and raw candidate commit.

## Receipt 039/100
TOWER_RELEASE_7f421589 039/100 209000 5500 cea431930a878d9c3646730eec8d163c3de1b19d3528b85211ba6b7634fbe653
cea431930a878d9c3646730eec8d163c3de1b19d3528b85211ba6b7634fbe653  piece-039.bin
Contiguous bytes [0,214500). Prefix SHA-256 4f1e806036c4aa485c648f6dd758bcc818264cc36b96c63d48b6cded0abd4aeb
Next offset 214500. Missing 333180 delta bytes and raw candidate commit.

## Receipt 040/100
TOWER_RELEASE_7f421589 040/100 214500 5500 312e4789ed620c3fc2fb31f3418ca1df74f25a2b94c79170acef5a6101280a5c
312e4789ed620c3fc2fb31f3418ca1df74f25a2b94c79170acef5a6101280a5c  piece-040.bin
Contiguous bytes [0,220000). Prefix SHA-256 9299d58727dfbd69beb01e1266aa4d158df1b4b4db7b387ab3e5cd3fd05a8596
Next offset 220000. Missing 327680 delta bytes and raw candidate commit.

## Receipt 041/100
TOWER_RELEASE_7f421589 041/100 220000 5500 6ea40ccbf6f9093227264b144f9d41d9c9998d49699d6271c427ff1ad387371f
6ea40ccbf6f9093227264b144f9d41d9c9998d49699d6271c427ff1ad387371f  piece-041.bin
Contiguous bytes [0,225500). Prefix SHA-256 469ec2c3e7dc3295d269ea564287e2d34e279a09d8deb089fa9e7d932aa33982
Next offset 225500. Missing 322180 delta bytes and raw candidate commit.

## Receipt 042/100
TOWER_RELEASE_7f421589 042/100 225500 5500 e46dbfe4bdc82fe8f9dec8d51521b3e4da2cd9dccd95d6b4b2f26c580438c9fc
e46dbfe4bdc82fe8f9dec8d51521b3e4da2cd9dccd95d6b4b2f26c580438c9fc  piece-042.bin
Contiguous bytes [0,231000). Prefix SHA-256 586c5e585814f18d20aecbe25add14649213f6e8bb243c88c470debb51a8edd1
Next offset 231000. Missing 316680 delta bytes and raw candidate commit.

## Receipt 043/100
TOWER_RELEASE_7f421589 043/100 231000 5500 f9199185800f8331f396da24d2f094b4e463f690f58eaa64cd5ede5bf707ebd6
f9199185800f8331f396da24d2f094b4e463f690f58eaa64cd5ede5bf707ebd6  piece-043.bin
Contiguous bytes [0,236500). Prefix SHA-256 6a587f86964657445cc3690e9b8dd7a11e8270ee5457ac32ab0d8664b9513862
Next offset 236500. Missing 311180 delta bytes and raw candidate commit.

## Receipt 044/100
TOWER_RELEASE_7f421589 044/100 236500 5500 c5107c647d76c893502cfca1c1d3e1c34a81a2ab0ade68e7fa4940872e313ac8
c5107c647d76c893502cfca1c1d3e1c34a81a2ab0ade68e7fa4940872e313ac8  piece-044.bin
Contiguous bytes [0,242000). Prefix SHA-256 5304bc7f69f61e15561b55729ce1b2e5ab826f773b351d4c5badffe326adc353
Next offset 242000. Missing 305680 delta bytes and raw candidate commit.

## Receipt 045/100
TOWER_RELEASE_7f421589 045/100 242000 5500 ab98897b837fc61dade6521645333ce281610a4e7775f8be8b6c84c347e76c6b
ab98897b837fc61dade6521645333ce281610a4e7775f8be8b6c84c347e76c6b  piece-045.bin
Contiguous bytes [0,247500). Prefix SHA-256 df686bb1083d68be6136c254102d01ad4b17f5d09aed3a67e35d4646d5265c7f
Next offset 247500. Missing 300180 delta bytes and raw candidate commit.

## Receipt 046/100
TOWER_RELEASE_7f421589 046/100 247500 5500 1669162fc8aace3387355c33686e27f8b52bba430369594ca846511e04a2de16
1669162fc8aace3387355c33686e27f8b52bba430369594ca846511e04a2de16  piece-046.bin
Contiguous bytes [0,253000). Prefix SHA-256 32a593806cab9110a52110af2b72c89fe3d1a46de916c1723cdea13e086cde1f
Next offset 253000. Missing 294680 delta bytes and raw candidate commit.

## Receipt 047/100
TOWER_RELEASE_7f421589 047/100 253000 5500 8d8bcd5653853bcc2ce7ad2b244876a1dc6d24e31aff69b372667a55e1b6d126
8d8bcd5653853bcc2ce7ad2b244876a1dc6d24e31aff69b372667a55e1b6d126  piece-047.bin
Contiguous bytes [0,258500). Prefix SHA-256 d560db231944f60bb3112bbf5193ace918651c9a5d912e3b55fec39fc2d5d573
Next offset 258500. Missing 289180 delta bytes and raw candidate commit.

## Receipt 048/100
TOWER_RELEASE_7f421589 048/100 258500 5500 5d4bb4b023f26de118cb7a115912399accd580e9632ad5a2146ab6ddfb8fc925
5d4bb4b023f26de118cb7a115912399accd580e9632ad5a2146ab6ddfb8fc925  piece-048.bin
Contiguous bytes [0,264000). Prefix SHA-256 e12ef818412505069d674ce0ae4b80a559ae2a1a4e1479bd817ed1a4d2950f6b
Next offset 264000. Missing 283680 delta bytes and raw candidate commit.

## Receipt 049/100
TOWER_RELEASE_7f421589 049/100 264000 5500 888bd46669ded4607165477291ec073477eb0411174ae718ea5d9483ac3d10e7
888bd46669ded4607165477291ec073477eb0411174ae718ea5d9483ac3d10e7  piece-049.bin
Contiguous bytes [0,269500). Prefix SHA-256 87ab05fdd54b9e6fcd73187bbf02e23baa88e30f82c5852b328535ce69cbf89a
Next offset 269500. Missing 278180 delta bytes and raw candidate commit.

## Receipt 050/100
TOWER_RELEASE_7f421589 050/100 269500 5500 f6c9f9e2d8e4bdbe5631a8decbb3f4ea7761de109a4024343fc65fac0a41036e
f6c9f9e2d8e4bdbe5631a8decbb3f4ea7761de109a4024343fc65fac0a41036e  piece-050.bin
Contiguous bytes [0,275000). Prefix SHA-256 73322f3eaf8f72c6d0e5b95fca2caa3e8c177dec95163237156a8d1ed492e8d3
Next offset 275000. Missing 272680 delta bytes and raw candidate commit.

## Receipt 051/100
TOWER_RELEASE_7f421589 051/100 275000 5500 25efa4b5adf80bb3e25575bbf8e99a8f8fb9b9fb5c2961945add6cfa77123005
25efa4b5adf80bb3e25575bbf8e99a8f8fb9b9fb5c2961945add6cfa77123005  piece-051.bin
Contiguous bytes [0,280500). Prefix SHA-256 c0a3c0c1491dc48e8be66e711ca75e752668ecc5b6a355518e91ff34a9095c41
Next offset 280500. Missing 267180 delta bytes and raw candidate commit.

## Receipt 052/100
TOWER_RELEASE_7f421589 052/100 280500 5500 ac9e6df21d1373852f7fdc3753d8ea9739020cce853dfa6ccc911450cd7ba621
ac9e6df21d1373852f7fdc3753d8ea9739020cce853dfa6ccc911450cd7ba621  piece-052.bin
Contiguous bytes [0,286000). Prefix SHA-256 45fd71c4fb34c646ce11f25e1f72e0114fea63d30c27f794614104a76ecb583f
Next offset 286000. Missing 261680 delta bytes and raw candidate commit.

## Receipt 053/100
TOWER_RELEASE_7f421589 053/100 286000 5500 4413faf5173a57517afb88ff7e76ef051ee49b7fc9fb2cd599ec311ac290b34e
4413faf5173a57517afb88ff7e76ef051ee49b7fc9fb2cd599ec311ac290b34e  piece-053.bin
Contiguous bytes [0,291500). Prefix SHA-256 dc2b8d3f8a694fe8e4ed78687129b51f9d9f673ffcaf2fdee6a2f7f392bdfbf5
Next offset 291500. Missing 256180 delta bytes and raw candidate commit.

## Receipt 054/100
TOWER_RELEASE_7f421589 054/100 291500 5500 8889d7c3d281491889f811cbd04d6197705c1484c24a266efa8559bbb88eb7ae
8889d7c3d281491889f811cbd04d6197705c1484c24a266efa8559bbb88eb7ae  piece-054.bin
Contiguous bytes [0,297000). Prefix SHA-256 2a97ce395a185e6960a2918a6c587e66cc2f433e3d0b65988933102f91bba178
Next offset 297000. Missing 250680 delta bytes and raw candidate commit.

## Receipt 055/100
TOWER_RELEASE_7f421589 055/100 297000 5500 aac7468c91baacd7ef336370a6c7917a1bd61fe9d3d670152a8933f625a98a83
aac7468c91baacd7ef336370a6c7917a1bd61fe9d3d670152a8933f625a98a83  piece-055.bin
Contiguous bytes [0,302500). Prefix SHA-256 96a39610fcda32d582a199fc258dc57bc649c9e43a1cc0c3f8ede0f9109030fb
Next offset 302500. Missing 245180 delta bytes and raw candidate commit.

## Receipt 056/100
TOWER_RELEASE_7f421589 056/100 302500 5500 f878ecb040f22ae8312b3b02a0719880b939f2435a820ad32764cd40a9737004
f878ecb040f22ae8312b3b02a0719880b939f2435a820ad32764cd40a9737004  piece-056.bin
Contiguous bytes [0,308000). Prefix SHA-256 38d339266d2651bef69dd09f5a8be1682cdecb86a890aecbd729125ce425eb35
Next offset 308000. Missing 239680 delta bytes and raw candidate commit.

## Receipt 057/100
TOWER_RELEASE_7f421589 057/100 308000 5500 18b5eab509777994ae2ec4ac56d828ff9644894b4430881c4a4bda05ba404c45
18b5eab509777994ae2ec4ac56d828ff9644894b4430881c4a4bda05ba404c45  piece-057.bin
Contiguous bytes [0,313500). Prefix SHA-256 b2a5d7203a2d42985941b2f79f1b2770d9cf94e1ee28902deb9c071402f1a15f
Next offset 313500. Missing 234180 delta bytes and raw candidate commit.

## Receipt 058/100
TOWER_RELEASE_7f421589 058/100 313500 5500 db7c65c9c3dc16cf488bcd528933daf96d51e6266401ecb2626d0c9ebec6c05c
db7c65c9c3dc16cf488bcd528933daf96d51e6266401ecb2626d0c9ebec6c05c  piece-058.bin
Contiguous bytes [0,319000). Prefix SHA-256 54e39c7d2eef5d7dd5bd4047d733b26274351afc29d3d94d0fe808dae35543f6
Next offset 319000. Missing 228680 delta bytes and raw candidate commit.

## Receipt 059/100
TOWER_RELEASE_7f421589 059/100 319000 5500 dc3e766804007b65803ffdf835e6bb8049c196e9b849a8b13ca869be6c481618
dc3e766804007b65803ffdf835e6bb8049c196e9b849a8b13ca869be6c481618  piece-059.bin
Contiguous bytes [0,324500). Prefix SHA-256 2094ea128eb435fa60d3e04dc428be200fcd999686f5f6a2e95efb8c8b8f64dd
Next offset 324500. Missing 223180 delta bytes and raw candidate commit.

## Receipt 060/100
TOWER_RELEASE_7f421589 060/100 324500 5500 817c4714486d65c306aefe400c0948fe9ec3467075ced3cfd7e2d469602e599d
817c4714486d65c306aefe400c0948fe9ec3467075ced3cfd7e2d469602e599d  piece-060.bin
Contiguous bytes [0,330000). Prefix SHA-256 a68511110170335c9772a4fcecf7a290d2858689c3a0c3919ac381ab01fd8e3f
Next offset 330000. Missing 217680 delta bytes and raw candidate commit.

## Receipt 061/100
TOWER_RELEASE_7f421589 061/100 330000 5500 04fc67feee474e7262535a7529423b9feafe2b4da0d1e17deb5cf53f01199dd2
04fc67feee474e7262535a7529423b9feafe2b4da0d1e17deb5cf53f01199dd2  piece-061.bin
Contiguous bytes [0,335500). Prefix SHA-256 f8e120c4754ecaf161eb2f942d09058b63e560b53f23fb336f5859e01a0bf602
Next offset 335500. Missing 212180 delta bytes and raw candidate commit.

## Receipt 062/100
TOWER_RELEASE_7f421589 062/100 335500 5500 bc21f21369ed9399fde6e9e9566d3cb5be69ee1c88906a3c1ed3e9ec171c4776
bc21f21369ed9399fde6e9e9566d3cb5be69ee1c88906a3c1ed3e9ec171c4776  piece-062.bin
Contiguous bytes [0,341000). Prefix SHA-256 994c6a67c21b9ebcecf001657d064e50ffd51f2c1ee22d41c827bd6926a0ed6d
Next offset 341000. Missing 206680 delta bytes and raw candidate commit.

## Receipt 063/100
TOWER_RELEASE_7f421589 063/100 341000 5500 4e9dc88d33e1747c054326296e09e017578fb2fa96041231b9f9532a1637fcd1
4e9dc88d33e1747c054326296e09e017578fb2fa96041231b9f9532a1637fcd1  piece-063.bin
Contiguous bytes [0,346500). Prefix SHA-256 da0ae5b9f3c1f2e955fe4bc9dd4b4cab0d5fcf7b182d0d5cac2b825a714499a7
Next offset 346500. Missing 201180 delta bytes and raw candidate commit.

## Receipt 064/100
TOWER_RELEASE_7f421589 064/100 346500 5500 7dc11c7100d944b600fcd6f01406ea107dcfc976988d4dd6351c2a9ac05cc695
7dc11c7100d944b600fcd6f01406ea107dcfc976988d4dd6351c2a9ac05cc695  piece-064.bin
Contiguous bytes [0,352000). Prefix SHA-256 c7190bd8d625c1e05dc54dd0ec84698a43a8dcbdefbf242a90668140b3ad4416
Next offset 352000. Missing 195680 delta bytes and raw candidate commit.

## Receipt 065/100
TOWER_RELEASE_7f421589 065/100 352000 5500 2c59b03370bd47cc4a84eb7aee012bedd5ecbabb67985326541705bdba3c8398
2c59b03370bd47cc4a84eb7aee012bedd5ecbabb67985326541705bdba3c8398  piece-065.bin
Contiguous bytes [0,357500). Prefix SHA-256 b158d4afd4157bd1dd25b858f629410f166a105426d744ee4476831dc1f43079
Next offset 357500. Missing 190180 delta bytes and raw candidate commit.

## Receipt 066/100
TOWER_RELEASE_7f421589 066/100 357500 5500 61ed32a9d5fd3107d2c0b1f5add9cda9e622d72aaebaadc3166154e244f4ea5d
61ed32a9d5fd3107d2c0b1f5add9cda9e622d72aaebaadc3166154e244f4ea5d  piece-066.bin
Contiguous bytes [0,363000). Prefix SHA-256 65c95a3913ba058023e0b7fa14d005f7cf2172f555fe6c92e484442e4f35459c
Next offset 363000. Missing 184680 delta bytes and raw candidate commit.

## Receipt 067/100
TOWER_RELEASE_7f421589 067/100 363000 5500 0aa49e3e18b9e978c80127c819b0f5ce5954fbf3132987f0563ac28db1954ef3
0aa49e3e18b9e978c80127c819b0f5ce5954fbf3132987f0563ac28db1954ef3  piece-067.bin
Contiguous bytes [0,368500). Prefix SHA-256 d20ab30c9111e3a5308ff22421261e38cd76521b08aa49b47fbbc5eba0c14c89
Next offset 368500. Missing 179180 delta bytes and raw candidate commit.

## Receipt 068/100
TOWER_RELEASE_7f421589 068/100 368500 5500 c26857c84ade0ebeb030507be0361e8c6a6b917b6bdd8f2b3f4ad462a7696ac3
c26857c84ade0ebeb030507be0361e8c6a6b917b6bdd8f2b3f4ad462a7696ac3  piece-068.bin
Contiguous bytes [0,374000). Prefix SHA-256 79dcc437636f5692813a10821b2f7c13ddc8de83705a5f47fe1ac16ac0b75a1a
Next offset 374000. Missing 173680 delta bytes and raw candidate commit.

## Receipt 069/100
TOWER_RELEASE_7f421589 069/100 374000 5500 46a50c156c558be7454a783e2d7633a8c5fcb0149bb92150cbc27db8242aebed
46a50c156c558be7454a783e2d7633a8c5fcb0149bb92150cbc27db8242aebed  piece-069.bin
Contiguous bytes [0,379500). Prefix SHA-256 c1ffa166bee7cf803e44660d687d35631b08de4a1e792db188aa168b21cdd630
Next offset 379500. Missing 168180 delta bytes and raw candidate commit.

## Receipt 070/100
TOWER_RELEASE_7f421589 070/100 379500 5500 24980f1e11ffeefe6f2d5e3d8ddd0cb9e7d55f6022794ba3d0600417d70bfc8e
24980f1e11ffeefe6f2d5e3d8ddd0cb9e7d55f6022794ba3d0600417d70bfc8e  piece-070.bin
Contiguous bytes [0,385000). Prefix SHA-256 034157b76d0a896ca0666d17eb61ccad3290008238dab9e2d845f8486f707cc9
Next offset 385000. Missing 162680 delta bytes and raw candidate commit.

## Receipt 071/100
TOWER_RELEASE_7f421589 071/100 385000 5500 7e081eada82261c6624ae6162d5e4012e4716956b9dab79ea9f4cb10716ed134
7e081eada82261c6624ae6162d5e4012e4716956b9dab79ea9f4cb10716ed134  piece-071.bin
Contiguous bytes [0,390500). Prefix SHA-256 2662b94ad19d20e777fef153f229051efbc60f4663f497b06a04573cbf0f3607
Next offset 390500. Missing 157180 delta bytes and raw candidate commit.

## Receipt 072/100
TOWER_RELEASE_7f421589 072/100 390500 5500 648015dc0cd0dd4ca41200a0e05614c9af2bf8cb87e13c6cae6e744b8bdd6007
648015dc0cd0dd4ca41200a0e05614c9af2bf8cb87e13c6cae6e744b8bdd6007  piece-072.bin
Contiguous bytes [0,396000). Prefix SHA-256 c753bcd333fd191e6e0c394a1095fece05af306e5e97ac8f6ee5866d96dd717b
Next offset 396000. Missing 151680 delta bytes and raw candidate commit.

## Receipt 073/100
TOWER_RELEASE_7f421589 073/100 396000 5500 f6cd9e77be701b2894c81cf27993630069ba54f813216dd80f066b1ea139fa17
f6cd9e77be701b2894c81cf27993630069ba54f813216dd80f066b1ea139fa17  piece-073.bin
Contiguous bytes [0,401500). Prefix SHA-256 8d238f7410defee484595d73fdb2dd6450b124ab2ea2c39e3b6f74d40e067519
Next offset 401500. Missing 146180 delta bytes and raw candidate commit.

## Receipt 074/100
TOWER_RELEASE_7f421589 074/100 401500 5500 4753c9f925a9a28b6a444742cb1b1e220e9361ab37ac76647df7cdbda3535720
4753c9f925a9a28b6a444742cb1b1e220e9361ab37ac76647df7cdbda3535720  piece-074.bin
Contiguous bytes [0,407000). Prefix SHA-256 af77afcb8ff3f693ef5d4d9472ffa7eaea6869dec363cadbb6e74939269835fc
Next offset 407000. Missing 140680 delta bytes and raw candidate commit.

## Receipt 075/100
TOWER_RELEASE_7f421589 075/100 407000 5500 50c73c0e9098935085667577caa68bbfcc9719372ceb4d1fce0317261b7a19cd
50c73c0e9098935085667577caa68bbfcc9719372ceb4d1fce0317261b7a19cd  piece-075.bin
Contiguous bytes [0,412500). Prefix SHA-256 d08a58c7e4e77aea5e759f1dc5f311ce8919d31160ccb1c17ae1b0ec7a5b05dc
Next offset 412500. Missing 135180 delta bytes and raw candidate commit.

## Receipt 076/100
TOWER_RELEASE_7f421589 076/100 412500 5500 5ea6268c53209d475fbc75a1c6722aa714558b6a260f4d03eb651b4f672d1bd7
5ea6268c53209d475fbc75a1c6722aa714558b6a260f4d03eb651b4f672d1bd7  piece-076.bin
Contiguous bytes [0,418000). Prefix SHA-256 910ab6fa5f02938dfb604402130a0fb5623a09dd0e1168d5b59ced1b7f39ad5c
Next offset 418000. Missing 129680 delta bytes and raw candidate commit.

## Receipt 077/100
TOWER_RELEASE_7f421589 077/100 418000 5500 f187bd01113bd7d942a28f58a22c30ca04f2a0070de327f8c585f6007c9ea38c
f187bd01113bd7d942a28f58a22c30ca04f2a0070de327f8c585f6007c9ea38c  piece-077.bin
Contiguous bytes [0,423500). Prefix SHA-256 c5920c7c722bbf7a7e1cd2ab0866a4f118d572fc51f217517c3ef03f9ebef3be
Next offset 423500. Missing 124180 delta bytes and raw candidate commit.

## Receipt 078/100
TOWER_RELEASE_7f421589 078/100 423500 5500 7e6829e314bb59a11274650b74af19134969397482a52d1d15719a574b1518b5
7e6829e314bb59a11274650b74af19134969397482a52d1d15719a574b1518b5  piece-078.bin
Contiguous bytes [0,429000). Prefix SHA-256 ad6e295e6f1b1e6cbbd081c1c4d8c809450da1bbb694f63717d8bac22353ab4e
Next offset 429000. Missing 118680 delta bytes and raw candidate commit.

## Receipt 079/100
TOWER_RELEASE_7f421589 079/100 429000 5500 7d1849b88bcc22c0d6908d132516276f4d17787ce64eebb9e4cc67d5af572872
7d1849b88bcc22c0d6908d132516276f4d17787ce64eebb9e4cc67d5af572872  piece-079.bin
Contiguous bytes [0,434500). Prefix SHA-256 b433dc8f63f0748f649f3d613add59044f963158ca46b37bb81abaeb062aefd2
Next offset 434500. Missing 113180 delta bytes and raw candidate commit.

## Receipt 080/100
TOWER_RELEASE_7f421589 080/100 434500 5500 5fb139a94ba0a9bb73866f092e0957a7578a045d1bf44d7d77c3b037db4d189d
5fb139a94ba0a9bb73866f092e0957a7578a045d1bf44d7d77c3b037db4d189d  piece-080.bin
Contiguous bytes [0,440000). Prefix SHA-256 40f49d9ddddfd6f506ca595aad6ce3dcda896e25abc74e380b4f47a0612fe7f2
Next offset 440000. Missing 107680 delta bytes and raw candidate commit.

## Receipt 081/100
TOWER_RELEASE_7f421589 081/100 440000 5500 dff7afd02b2057340c4e8ed0dea7c77c8279a48daa57d082b11e7cee5da1a854
dff7afd02b2057340c4e8ed0dea7c77c8279a48daa57d082b11e7cee5da1a854  piece-081.bin
Contiguous bytes [0,445500). Prefix SHA-256 4a4eb73daf6015241b024e75d2b8268a76646f5e065b687fbc08e1dfbc3b7299
Next offset 445500. Missing 102180 delta bytes and raw candidate commit.

## Receipt 082/100
TOWER_RELEASE_7f421589 082/100 445500 5500 8007e4e65dbd090b1fe4f7bcbff6d15bc916cc72048f4e46afa7ae0434e74e92
8007e4e65dbd090b1fe4f7bcbff6d15bc916cc72048f4e46afa7ae0434e74e92  piece-082.bin
Contiguous bytes [0,451000). Prefix SHA-256 e270f89aea40fe778f91bde192ebd3f48863b5ce1849998b6d9a66a48837938a
Next offset 451000. Missing 96680 delta bytes and raw candidate commit.

## Receipt 083/100
TOWER_RELEASE_7f421589 083/100 451000 5500 348776214552191d72d6699b68d3acade147c51a3a746552d8c23125df7361a8
348776214552191d72d6699b68d3acade147c51a3a746552d8c23125df7361a8  piece-083.bin
Contiguous bytes [0,456500). Prefix SHA-256 78ff2133af8abd4ab2238bdd1b5eca0afbe90865a6923bad6b5497bd0b84d675
Next offset 456500. Missing 91180 delta bytes and raw candidate commit.

## Receipt 084/100
TOWER_RELEASE_7f421589 084/100 456500 5500 4651e7c997b0ac306aa64b7fee5e82aa9beb4a114141882d22e0ee0da5e82a32
4651e7c997b0ac306aa64b7fee5e82aa9beb4a114141882d22e0ee0da5e82a32  piece-084.bin
Contiguous bytes [0,462000). Prefix SHA-256 5951507eb850eaa22737244cc277a89b4980cc3550c0224d3368b0836969e99f
Next offset 462000. Missing 85680 delta bytes and raw candidate commit.

## Receipt 085/100
TOWER_RELEASE_7f421589 085/100 462000 5500 674ba45661a05900bec9f39b51f9d003a6e824833ed07afe28b58ca0d4807c3d
674ba45661a05900bec9f39b51f9d003a6e824833ed07afe28b58ca0d4807c3d  piece-085.bin
Contiguous bytes [0,467500). Prefix SHA-256 a126a0b8f80568ecd66dc28afb8e5301b9a290c8909ce33b7683593750848541
Next offset 467500. Missing 80180 delta bytes and raw candidate commit.

## Receipt 086/100
TOWER_RELEASE_7f421589 086/100 467500 5500 b66b240a84fd91153a90dca7334ab494e3800f53b68bc0a0fb87f6e726be0ca0
b66b240a84fd91153a90dca7334ab494e3800f53b68bc0a0fb87f6e726be0ca0  piece-086.bin
Contiguous bytes [0,473000). Prefix SHA-256 7859c8a6259c7baae44a330d2be2db3f9668dd6c47c4f554d315c589abe22e4c
Next offset 473000. Missing 74680 delta bytes and raw candidate commit.

## Receipt 087/100
TOWER_RELEASE_7f421589 087/100 473000 5500 9e58ee3f7643c98e18ffbfe9caa830778fea415a77be1b126aa9190969a68694
9e58ee3f7643c98e18ffbfe9caa830778fea415a77be1b126aa9190969a68694  piece-087.bin
Contiguous bytes [0,478500). Prefix SHA-256 d406fae8158300f2f0f1a1802752ab81e6733c032354bef264959484af599432
Next offset 478500. Missing 69180 delta bytes and raw candidate commit.

## Receipt 088/100
TOWER_RELEASE_7f421589 088/100 478500 5500 346a1b195c87c2f856b0b2cfcb212ad401aa4418870bcb302d9c68c5467368fa
346a1b195c87c2f856b0b2cfcb212ad401aa4418870bcb302d9c68c5467368fa  piece-088.bin
Contiguous bytes [0,484000). Prefix SHA-256 b00393324340ada6a844bf591a6a25c0a71441e677a598c3484151177235273f
Next offset 484000. Missing 63680 delta bytes and raw candidate commit.

## Receipt 089/100
TOWER_RELEASE_7f421589 089/100 484000 5500 10d259bc53e9683fc32d1c6e12a82c42d1a4f5822ffa4b93082dc0461dcf0a1f
10d259bc53e9683fc32d1c6e12a82c42d1a4f5822ffa4b93082dc0461dcf0a1f  piece-089.bin
Contiguous bytes [0,489500). Prefix SHA-256 36f01c5e4715f005eca4f80f9ce16d2fb41d36b588ce9e07d808b8c107ae1ebd
Next offset 489500. Missing 58180 delta bytes and raw candidate commit.

## Receipt 090/100
TOWER_RELEASE_7f421589 090/100 489500 5500 89b028ef3614699f1f2b30d47853728a35bfbd6e57854944013de51c25ee930d
89b028ef3614699f1f2b30d47853728a35bfbd6e57854944013de51c25ee930d  piece-090.bin
Contiguous bytes [0,495000). Prefix SHA-256 5b31107a2a4997377b0dc652a71fb060aa46d708b75dbc005ec0503149b3789e
Next offset 495000. Missing 52680 delta bytes and raw candidate commit.

## Receipt 091/100
TOWER_RELEASE_7f421589 091/100 495000 5500 20d8c84ffd2f73f9c0e747b3b39533caa07497a5160e7b2f17ceed68f96f73b9
20d8c84ffd2f73f9c0e747b3b39533caa07497a5160e7b2f17ceed68f96f73b9  piece-091.bin
Contiguous bytes [0,500500). Prefix SHA-256 82d09fadd2fbce098c5b8ec83338b218b99c03715476f003472becd7d2a428ec
Next offset 500500. Missing 47180 delta bytes and raw candidate commit.

## Receipt 092/100
TOWER_RELEASE_7f421589 092/100 500500 5500 512d15034eb25f1e8bd8eb9886bd9ef275f2957f56e93601335415b91ef4278e
512d15034eb25f1e8bd8eb9886bd9ef275f2957f56e93601335415b91ef4278e  piece-092.bin
Contiguous bytes [0,506000). Prefix SHA-256 1873bcee67914006897dca57f1ea4c3e24da5b376fb4eeb66c9afa50ba154792
Next offset 506000. Missing 41680 delta bytes and raw candidate commit.

## Receipt 093/100
TOWER_RELEASE_7f421589 093/100 506000 5500 c8f68827e7858674505cc925f25853ea08d5c9a1a8540f604628d64c398d1bcd
c8f68827e7858674505cc925f25853ea08d5c9a1a8540f604628d64c398d1bcd  piece-093.bin
Contiguous bytes [0,511500). Prefix SHA-256 5f99b4a830a94dec8e99428d6e017e7b7777344fb5ec1ddd118280a88f86a3c4
Next offset 511500. Missing 36180 delta bytes and raw candidate commit.

## Receipt 094/100
TOWER_RELEASE_7f421589 094/100 511500 5500 d6570ac9d68af19392c9bc897e22a15f72901308daa41f2640e940ad7831e2f3
d6570ac9d68af19392c9bc897e22a15f72901308daa41f2640e940ad7831e2f3  piece-094.bin
Contiguous bytes [0,517000). Prefix SHA-256 1cd1ce145952599ac7124d2e0da0b2f706d8296fa72ebc3c2aac1ef8af33ba71
Next offset 517000. Missing 30680 delta bytes and raw candidate commit.

## Receipt 095/100
TOWER_RELEASE_7f421589 095/100 517000 5500 1e60c84ac1f1902c6f49bcf15d3438d6765b02dd7c73539f9bd891c3f5c4ea19
1e60c84ac1f1902c6f49bcf15d3438d6765b02dd7c73539f9bd891c3f5c4ea19  piece-095.bin
Contiguous bytes [0,522500). Prefix SHA-256 c59bacbfd491145f416e2b55d4d8db73a314700fc4c3c7e26926849fe808f77b
Next offset 522500. Missing 25180 delta bytes and raw candidate commit.

## Receipt 096/100
TOWER_RELEASE_7f421589 096/100 522500 5500 b97333dfac1ae7ef73a3415e3986a189ae2a68f5a85997699c7b1f67c880ebac
b97333dfac1ae7ef73a3415e3986a189ae2a68f5a85997699c7b1f67c880ebac  piece-096.bin
Contiguous bytes [0,528000). Prefix SHA-256 945442f2d06fbc9e6dd48781de54059c0684140f4789a0533b8b723be5657427
Next offset 528000. Missing 19680 delta bytes and raw candidate commit.

## Receipt 097/100
TOWER_RELEASE_7f421589 097/100 528000 5500 6bb3819c3f193b38295fa7881e86b64a6e33c1bcb67255861a11360036cf2232
6bb3819c3f193b38295fa7881e86b64a6e33c1bcb67255861a11360036cf2232  piece-097.bin
Contiguous bytes [0,533500). Prefix SHA-256 d1d0d527012e68d191b9bf82e583cbae3a5f89b16d54d0cbc6fd495ce8de328f
Next offset 533500. Missing 14180 delta bytes and raw candidate commit.

## Receipt 098/100
TOWER_RELEASE_7f421589 098/100 533500 5500 b98c3149500e759784674af1ca651c2f01a9014ee6b05812751300717d66c33f
b98c3149500e759784674af1ca651c2f01a9014ee6b05812751300717d66c33f  piece-098.bin
Contiguous bytes [0,539000). Prefix SHA-256 b7fb2bf20c274e8ba24c3f74c40728bcec5a7cb0530c5b59fccfe27c27bf431d
Next offset 539000. Missing 8680 delta bytes and raw candidate commit.

## Receipt 099/100
TOWER_RELEASE_7f421589 099/100 539000 5500 ecf29cab6b8f7ca051596f88638a0a6ff0c18972eb0ffa2f1a75e7841b8359f0
ecf29cab6b8f7ca051596f88638a0a6ff0c18972eb0ffa2f1a75e7841b8359f0  piece-099.bin
Contiguous bytes [0,544500). Prefix SHA-256 6b15a9ddde37ae56b724a56a12fb7e9759da22c061c0609d0768b95936eb36eb
Next offset 544500. Missing 3180 delta bytes and raw candidate commit.

## Receipt 100/100
TOWER_RELEASE_7f421589 100/100 544500 3180 dc7fe2fe65600139a9e7834f192b8da99af412372ff4837884399b01c41a50f6
dc7fe2fe65600139a9e7834f192b8da99af412372ff4837884399b01c41a50f6  piece-100.bin
Contiguous bytes [0,547680). Prefix SHA-256 d28cb2ab76803d1377799fbb3b330c0aa62112e959ac52ba9500c58ca2021dc5
Next offset 547680. Missing 0 delta bytes and raw candidate commit.

## Complete delta and reconstructed tree
All 100 numbered pieces matched their declared sizes and SHA-256 digests.
547680 incoming/candidate.diff.xz
d28cb2ab76803d1377799fbb3b330c0aa62112e959ac52ba9500c58ca2021dc5  incoming/candidate.diff.xz
Base commit 56aef33715973a0c058d4f8e71d382bd9721640b
Reconstructed git write-tree 34d499fc41243c0fe1004f0168bd1ec513e5c977
git read-tree on the base and git apply --cached --binary --whitespace=nowarn completed in the isolated candidate-source repository.
The xz executable was unavailable (exit 127). Python standard-library lzma decoded the verified XZ stream for git apply.
The raw candidate commit is still required. Git object lookup returned exit 128. Candidate build, browser validation and Pages publication are pending.

## Verified candidate checkout and build
The complete raw commit reproduced 7f421589145ff205ae80707d810edf8859607b73. This commit is a separate shallow boundary in the private validation clone. Its parent f07968304d33166ab47ae7dba538ffbc4decdd5b was unavailable. All 100 fragment offsets, lengths and digests were checked again, and xz -t passed using the packaged xz binary. Streaming the delta to git apply under pipefail produced the required tree. The private index was materialized with checkout-index before the detached checkout. The clean checkout and replay instructions are included in candidate-source.tar.

The development compiler and formatting suites used the checked-in Linux bootstrap, LLVM 19, and CMake from the verified prerequisite toolchain. The base host lacks the Debian startup objects at the driver's ordinary paths. For commands that link a native executable, PRoot exposed Scrt1.o, crti.o and crtn.o from the packaged sysroot. The CMake launcher and individual build logs record the invocations and retries. Native formatting and driver-formatting both passed. The Linux driver compiled six shader fixtures across two targets. spirv-val accepted all six, and all three WebGPU output files matched the checked-in binaries. The compute driver regression also exercised rejection and preservation of existing output. These checks cover shader compilation, not hardware presentation.

The native core run finished all 90 tests in 189.38 seconds. The WASI semantic suite passed at 32 and 64 bits. The object and IR comparison passed for the bootstrap and the rebuilt compiler on all its tested targets. Attempts through PRoot under parallel Ninja are recorded separately from the successful builds. The native executable links used the local startup-object bindings. The five target packs linked, Linux x64 ran directly and Linux ARM64 ran with QEMU. Windows execution requires Wine or WSL interop. macOS execution requires a Mac.

## Final validation report

The final replay, build results and diagnostic Pages artifacts are indexed in [release validation](release-validation.md).
