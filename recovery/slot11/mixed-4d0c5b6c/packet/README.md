# Win64 C-owned strict mixed-helper link

Assignment 4d0c5b6c-023c-47c3-beb6-b0da218fc425 passed on rendering slot 11. Two builds from separate Git fetches, each using a fresh bootstrap export and Wine prefix on the same host, produced byte-identical AMD64 COFF objects, PE32+ executables and raw guest stdout. Each Windows child returned 0 and wrote no stderr. The direct Wine executions also returned 0. The expected omission links exited 1 on both builds.

## Inputs and execution

The compiler came from Tower a580e70af42e67d5309c4121737fa9e21652a9dd, tree 0de23470b28432b3633f7c370ea716c67c8bda28. The packaged towerc SHA-256 was 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896. Both exports passed the pinned bootstrap SHA256SUMS. The compiled runtime input was the full bootstrap/linux-x64/share/tower/runtime-windows-x64.ll, SHA-256 4ac2eab59e18338852e967b744f2257c85173731140d568d85ac594d91049326. The same file is included under provenance.

The one-line osd_less and the 144-pair reference transcript came from the verified archive 3f5e1be6-3f24-4f7b-842f-e8f24e416498, SHA-256 babf6fc23d32dade9cc9174b7f03ea75ae924e2efde7e4133a731aaef3454b36. The clear and cutoff bodies are verbatim excerpts of docs/floating-point.md at Tower rendering/draw-scalar-float-3253cbf4 commit 22486ac7eca728334e38edccc7bbfc1266c75c59, blob f90ccbe679296fd7981fd618e81c0129f7c4bd07. assemble.sh checks both input identities and assembles the ordinary one-file library with a single import. The journal excerpt from that commit identifies Draw's reported shadow integration 2658ae56e0b86237d857f9d757703845ecccae40 and bloom integration 8f3fc1d948c9f37a89e0422e856c3d21406db956. The tests exercised the published Tower reproducers.

Each build used one Tower compiler job. Tower and the runtime targeted x86_64-pc-windows-msvc. The C11 caller and normal Debian Clang driver targeted x86_64-w64-windows-gnu, using Clang, opt, llc and LLD 19.1.7 with MinGW-w64 10 CRT and GCC 12 POSIX support. The C comparator retained ordinary float semantics with -O2 -fno-fast-math -ffp-contract=off. Host eb188eb68e5a ran Debian 12 on an Intel Xeon E5-2699 v4. Wine 8.0 ran each PE in a private win64 prefix. result1/host.txt records the host and tools. Both runs used the same SDK, verified independently against the previous receipt's SDK hashes.

## COFF and link

The first compilation emitted mixed.obj. Its symbol listing and disassembly determined the public API list before runtime extraction. It defined all four Tower exports and referenced _fltused, tower_strict_float_binary and tower_strict_float_convert. The C object has relocations to all four exports.

| Tower export | Actual mixed.obj .text evidence |
| --- | --- |
| osd_less | REL32 at 0x19, call to tower_strict_float_binary, operation 10 and width 32 |
| clear_depth_word | REL32 at 0x46, tail jump to tower_strict_float_convert with 0x3ff0000000000000 and widths 64, 32 |
| explicit_quality | REL32 at 0x80, tail jump to the same converter after selecting a binary64 word |
| typed_quality | At 0x90–0xac it compares both integer dimensions and selects the immediate 0x3f800000 or zero with conditional moves. It returns directly, with no call, tail jump or relocation. |

LLVM opt internalized the full runtime except the two required symbols, eliminated dead globals and ran the O2 pipeline. llc produced one 6,099-byte helper object, both.obj. Its two public definitions provide the required symbols. Its only externals are ExitProcess, GetStdHandle and WriteFile.

| Runtime object linked with fixed caller, Tower object and CRT | Link exit | LLD result |
| --- | ---: | --- |
| only-binary.obj | 1 | Undefined tower_strict_float_convert at clear_depth_word and explicit_quality |
| only-convert.obj | 1 | Undefined tower_strict_float_binary at osd_less |
| both.obj | 0 | Linked mixed.exe with entry mainCRTStartup at RVA 0x14d0 and C main at 0x1510 |

The normal driver used crt2.o, crtbegin.o and crtend.o. The explicit libraries were -lmingwex -lmsvcrt -lntdllcrt in that order. The PE imports KERNEL32.dll, msvcrt.dll and ntdll.dll. KERNEL32 supplies the three helper externals, msvcrt supplies _errno, and ntdll supplies only _fltused. result1/link.stderr contains the expanded driver command. The full import table, symbols, link map, module trace and verifier output accompany both runs.

## Guest checks and identity

The C oracle compares against fixed uint32_t words. clear_depth_word returned 0x3f800000. Both cutoff exports returned 0x3f800000 for (800,450) and 0x00000000 for (799,450), (800,449) and (799,449). The 12×12 ordered comparison matrix matched the prior transcript byte for byte, with 44 true, 100 false and zero mismatches. Both input words, the C comparison and the Tower comparison appear on every row of result1/pairs.txt. The file ends with the depth and cutoff words. Each guest.status contains the Windows cmd child status with original line endings. The guest, cmd and direct Wine statuses are recorded separately. Fresh prefix setup emitted the Wine syswow64/rundll32 diagnostic. Guest stderr was empty and all owned servers drained.

| Product | SHA-256 reproduced in both builds |
| --- | --- |
| mixed.obj | 4c2f899a8c94fa15804ef920d4adf82c4e1447f4301c219cf10b36003a3e3b2c |
| both.obj | 8a04d0979528f0af3886d285e10939871835ae16b0589e6b3dc3f109a1a3d619 |
| caller.obj | fb7e86949e29e6b85357204ba34a38b6d482dfe5a0ec09bf9fb290d272338f66 |
| mixed.exe | 20ccc942d757f0a2d57e97aa313fa6e2c7419a563070efdc084bd3c3d1516075 |
| pairs.txt | da8d29130d1e63597a898d16a8f5d3d8d249ef379fb7125f9b2318c91d16dc53 |

expected.sha256 includes both reduced negative-control objects and the optimized client IR. The global manifest also covers raw streams, full compiler and link command traces, per-command statuses, fixture source and retained IR. The opt ModuleID comment contains an absolute input path which varies across builds.

## Reproduce

From the extracted packet, on Debian 12 x86-64 with the host dependencies in result1/host.txt and Debian package access, run the following. Setting SDK to an already verified package root allows reuse. The recorded two builds reused the verified SDK. The prepare script can reconstruct it from the pinned packages on an independent host.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
work=$(mktemp -d)
export RUN="$work/run" SDK="$work/sdk" TOWER_REPO="$work/tower.git"
git init -q --bare "$TOWER_REPO"
git -C "$TOWER_REPO" fetch --depth=1 --no-tags https://github.com/TrevorSundberg/tower "$(cat provenance/tower.commit)"
git -C "$TOWER_REPO" fetch --depth=1 --no-tags https://github.com/TrevorSundberg/tower 22486ac7eca728334e38edccc7bbfc1266c75c59
git -C "$TOWER_REPO" show 22486ac7eca728334e38edccc7bbfc1266c75c59:docs/floating-point.md | cmp - provenance/floating-point.md
bash prepare_sdk.sh
bash replay.sh
```

The earlier comparison-only packet also replayed successfully. While locating the published snippets, a preliminary C-owned probe used osd_less and the published scalar narrow export. Its observations are in preliminary/. A direct fetch of individual changed blobs returned a bad-revision diagnostic. Fetching the advertised rendering branches into a private bare repo supplied the documentation. The final evidence for the requested four-export client is in result1/ and result2/.

The scope was CPU interoperability on this Wine/MinGW slot. Physical Windows, a Microsoft SDK/UCRT link, renderer behavior and performance were outside the run. The shared working tree, index contents and main tip have no project changes from this assignment. A read through the shared partial clone triggered Git's lazy object fetch and automatic packing of repository metadata during source discovery. All tests, fixtures and builds were under /tmp outside the checkout. No commit, deployment or push was made.
