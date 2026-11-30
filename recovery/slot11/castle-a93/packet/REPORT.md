# Win64 castle download for manager publication

Assignment a93eef5f-fc5d-4285-a93b-01341b7a47ae, Tower rendering host 11.
The exact download is `pages/downloads/tower-vulkan-window-60c00e53-win64.zip`,
1,247,379 bytes, SHA-256 `725b291c22177bb4c9a10403ba3079392a7c548171da6de41e2e0bebf8b0fcb8`.
The complete incremental Git bundle is `review.bundle`.

| Ref | Prerequisite | Candidate |
| --- | --- | --- |
| main | 3e71fe4bc114026e6dd09db3edd455e800ba3896 | 7d28494b09b33928241021be722c7e4b17942408 |
| gh-pages | a367211ef9273c7aecbf190dc681dd3f352bafeb | 1af110c6b413254a2c86ab0fbbe0f715b8dbf42b |

Download source integration is `421c19a2b20c3a3b72533494fa5f19d31a6e6ed4`
followed by its journal receipt. The three files under `pages/` are the
complete delta. The final manifest SHA-256 is
`91cd6a63c47b01c6533b2ba69d481e8d79c72f43f874525fc66ab9c52bb1a54e`.
The existing Jenkins receipt remains separate, SHA-256
`46850f1dc23d6115f60567d5a73ac87d02be74c58783648bda374ad25cdd814a`.
Git bundle import into a fresh bare receiver with the two published bases
reproduced both refs and the three supplied files. On a partial clone the
prerequisite source blobs must be available locally to resolve Git's
thin pack deltas. The first import lacked two blobs. Materializing the
base versions of the touched files followed by a new import succeeded.

## Archive assembly and runtime checks

From the published source base, `commands/package` records the exact archive
members, hashes and ZIP command. It uses host 11 paths. For its additional
component notices, `sdl.tar.gz` is the SDL release-3.4.20 codeload tar
(https://codeload.github.com/libsdl-org/SDL/tar.gz/refs/tags/release-3.4.20),
SHA-256 `5cb56d4223a41283f3c2baf6f1263fba171692409ae405a50417a7c8e7e28deb`.
MinGW-w64-common's Debian copyright is
`f27a58667538b6913ea23cb9e07e270922761ebf7c22d94bda7f819aaf08ea08`.
The Debian GCC 12 copyright with its runtime exception is
`da8191658b3452ce9caf31638ba61dab31a38c619fa39df119812e050f592fd3`.
The vendor VC release SDL3.dll and license matched the two extracted members.
The game uses the Windows loader import. The download supplies the original
game and SDL executable code. It also includes a README and notices.
The qualification observer and driver test installation stay private.

The two assembly invocations and the relocation were:

```sh
bash commands/package "$PWD/stage1"
bash commands/package "$PWD/stage2"
unzip -q stage1/download.zip -d 'original extraction'
mv 'original extraction/tower-vulkan-window' 'moved download/Castle on Windows'
unzip -jo placement.zip window_probe.exe -d observer
cp 'moved download/Castle on Windows/SDL3.dll' observer/
```

Host 11 used its unpacked Debian Wine 8.0 x64, a private TigerVNC display
and Openbox. Before starting the successful fresh prefix we created
`wine-prefix/drive_c/windows/system32` and copied the SDK's
`usr/x86_64-w64-mingw32/lib/zlib1.dll` into it. The early prefix initialization
failures are in checks/wineboot-{first,second}.stderr. The SDK and Wine
environment are recorded in commands/wine-env. Start commands/start-desktop
with bash, wait for desktop.ready, run bash commands/test-game, then touch
desktop.finished and join the desktop process. The private observer imports
its own qualified SDL. No Vulkan ICD selection or SDL loader override is set.

The relocated EXE started from an unrelated directory, presented with
no arguments and exited 0 on Alt+F4. Display 1 in desktop mode presented
480 frames. In each case the independent HWND and GDI observer found the
white edge and both alternating castle colors. The adapter was the discrete
Quadro RTX 6000 with NVIDIA 615.71.10, driver ID 4. The single 1440×900
60/1 display returned the identical listing after both cases and after the
exit-1 missing-ID rejection. The first interactive-close harness incorrectly
required the bounded frame count summary. The successful repeat checks the
interactive close and the bounded exit under their respective contracts.
The PE imports, loaded modules, complete game and observer output, CPU,
GPU, OS and resource observations are in checks/.

Native workflow 46426210810 finished with failure at d28e9666. The listing
passed and selected desktop failed while loading the private SwiftShader
DLL. The manager's journal records the separate native software retry at
9a185eeb. No workflow dispatch was made. Native installed-driver execution
of the relocated ZIP and secondary-display placement remain open.

## Playground verification

The local Tower packager was built from e240587f's checked-in bootstrap.
Host 11 supplied LLVM 19 and the Debian libc sysroot via its local SDK.
We used the build-bootstrap.sh --tools package_playground_assets entry
point with TOWER_BUILD_JOBS=1 and TOWER_TOOLS_BUILD=/tmp/castle-a93/toolbuild.
The tool log, binary digest and before/after packaging fixture results
are in checks/. The only concurrent source changes were documentation.

commands/pages records the Tower packager and provenance merge, run from
a local site staged with git archive of the published Pages base. Its
source checkout during staging is the download integration commit.
The final rebase changed only the integrationCommit value in that
provenance record. commands/test-site runs the normal packaging fixture,
the two viewport download tests, and the full local deployment verifier.
All existing downloads remain byte-identical. Manager publication via
the normal atomic push, the hosted GET and manifest comparison, and the
Jenkins revision check remain outstanding.
