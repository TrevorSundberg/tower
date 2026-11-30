# Flat-u32 compiler distribution for host 12

The local acceptance check passed. A clean receiver with only the public Pages parent and no object alternates imported the candidate, verified 128 assets and reproduced the complete pre-marker site archive. The extracted native driver emitted both flat-stage modules at jobs 1 and 4. The loopback browser report is checks/loopback.json. The journal and raw logs distinguish the producer's GPU run from this release qualification.

| Item | Identity |
| --- | --- |
| Frozen build source | fafc398a653859feb7d5b0dddea296574e6ab664 |
| Public Pages parent | 63e139e58e364897192bedd700b9520d576be151 |
| Candidate commit | d34103e2a4b43b68152f2326ab6135b321c3423f |
| Candidate tree | b5f50475d18ffec8f26c31042d8e3b1510894a31 |
| Candidate ref in deploy.bundle | refs/candidates/e790e401-pages |
| deploy.bundle, 2,299,499 bytes | f8009579b1b665a75044366824d1b1bf23a7f4138c0269397591f2a8da36aaac |
| Deterministic site tar.gz, excluding kinmen-build.json | 0635d3a695bcfc79a2bfcf33b9212dd703d07c0d3de94cbb8547511b5fbcfcbb |
| deployment-manifest.json | f7ab7973711080ad7d378ad0aaf48b5cc3f28abb7e3a7cce3eb9eb9a0b93291e |
| kinmen-build.json | 6a68f9748b18ae1811157328888bacc81102ec0c66cf6a94e3820b76dcb68988 |
| Journal child of frozen source | ec7e2608aca36fb821c77ac7f38ac038b5dc92a0 |
| journal.bundle | 554a9bcd2f7b966e39ebec9f0dd5169b47bbb18033b5f51000162ed8981ca916 |

The archive requested for assignment e790e401-90d9-47c4-9fce-ce41da73ddfc contains the exact member `deploy.bundle` at its root. The producer's input is retained as `inputs/flat-u32.bundle`. The packet contains a separate bounded journal commit for main. The source prerequisite is ff33a9a3da7925634631db28b52b74e5def4fd1d. All 34 source, installer or package revisions selected by the established provenance check are ancestors of the freeze, including the freeze itself. Against public main e9919da804446076fcafbe594caea2db6d9f7c13 the journal integration produced clean merge tree 0cc7d2fd563f2dbe19e0f4d7db66c0a0f9c51784. The frozen compiler inputs and concurrent Mac changes matched their respective parents. This packet includes local qualification only. Publication requires a main containing the freeze. Hosted verification and Jenkins follow the manager's publication.

## Replay from a fresh directory

From the extracted evidence directory with Git, GNU tar, gzip and sha256sum available, run the following.

```sh
set -eu
packet=$PWD
sha256sum --strict --quiet --check SHA256SUMS
git init -q -b main pages
git -C pages fetch --no-tags --depth=1 https://github.com/TrevorSundberg/tower 63e139e58e364897192bedd700b9520d576be151
git -C pages reset --hard FETCH_HEAD
git -C pages bundle verify "$packet/deploy.bundle"
git -C pages fetch "$packet/deploy.bundle" refs/candidates/e790e401-pages
git -C pages merge --ff-only FETCH_HEAD
test "$(git -C pages rev-parse HEAD)" = d34103e2a4b43b68152f2326ab6135b321c3423f
git -C pages fsck --full
test -z "$(git -C pages status --porcelain)"
mkdir site
git -C pages archive HEAD | tar x -C site
(cd site && sha256sum --strict --quiet -c "$packet/checks/assets.sha256")
git init -q -b main source
git -C source fetch --depth=1 --no-tags https://github.com/TrevorSundberg/tower ff33a9a3da7925634631db28b52b74e5def4fd1d
git -C source bundle verify "$packet/inputs/flat-u32.bundle"
git -C source fetch "$packet/inputs/flat-u32.bundle" refs/heads/flat-u32-vulkan-window
git -C source reset --hard FETCH_HEAD
test "$(git -C source rev-parse HEAD)" = fafc398a653859feb7d5b0dddea296574e6ab664
```

For execution on Debian 12 x86-64, install libllvm19 and spirv-tools with APT and its normal dependencies. The tested Debian package records and checksums are checks/libllvm19.record and checks/spirv-tools.record. commands/public-cli.sh tested a clean environment containing only freshly extracted copies of these two authenticated packages and base system paths. The ELF needs libLLVM.so.19.1, libdl.so.2 and libc.so.6. It contains no RPATH or RUNPATH. The package's development.json reports the builder's actual ldd resolution. Use a new directory for extraction.

```sh
mkdir installed
tar -xzf site/downloads/fafc398a-linux-x64.tar.gz -C installed
(cd installed/linux-x64 && sha256sum --strict --quiet -c SHA256SUMS)
cp source/scaffolding/examples/shader_indirect/shaders/flat_*.tower installed/
(cd installed
 for jobs in 1 4; do
   for stage in vertex fragment; do
     entry=vertex
     if [ "$stage" = fragment ]; then entry=pixel; fi
     module="flat_$stage.$jobs.spv"
     linux-x64/towerc "flat_$stage.tower" --jobs "$jobs" --target vulkan1.1 --shader-stage "$stage" --entry "$entry" -o "$module" --depfile "$module.d" || exit 1
     spirv-val --target-env vulkan1.1 "$module" && cmp "$module" "$packet/checks/shaders/$module" || exit 1
   done
 done)
```

Vertex is 956 bytes with SHA-256 5c50568faf0bffbb73041fa643396efa7c6cf8a508d7aa7bb52ca7f4c7064fa9. Fragment is 472 bytes with cd6708d5765719ac37ee7e2b838c243b1fc0ac23f5c6f453481e686059b6e447. The native archive is 3ec9444eb483a32792052a9a4f28c8636b45c6aa76c424ca1c2cc966a762e57b. The accepted Linux package includes its full resource tree. The pre-existing downloads/install.sh still installs its distinct pinned bootstrap. For native executable output the development environment additionally requires matching Clang, the native linker, glibc development files and runtime libraries. There is no GPU or window-system dependency for emitting and validating these modules.

For a source build, use the repository's docker/Dockerfile or the documented Linux x64 native prerequisites, the checked-in bootstrap, the command in journal-entry.md, and the pinned LLVM gitlink's llvm/LICENSE.TXT for package_bootstrap. The repository documents the window's SDL, display and Vulkan driver requirements in scaffolding/examples/vulkan_generated_draw/README.md. For browser packaging set up the documented WASI SDK 34 builds, LLVM sources at the pinned gitlink, Node 22, the locked playground npm dependencies and Playwright Chromium. The tested incremental package operation uses package_compiler_project with the exact shipped reactors for their export lists, then package_playground_assets to hash the overlay on the public Pages parent. commands/final-project.sh, release-stage.sh and receiver.sh retain the actual commands, paths, hashes and byte comparisons. The native compiler, native package tool, release project tool and asset tool used the verified public bootstrap. No private seed is required.

Run the normal loopback gate with the restored site at source/playground/dist, after npm ci in source/playground and installing the matching Playwright Chromium and browser dependencies, using npm run test:deployment in that directory. See logs/loopback.log, logs/browser-guests.log and checks/loopback.json for the measured run on host 12.

## Prior evidence and limits

logs/producer-comparison.log verifies all 301 checksummed producer members. logs/qualify.log records the two-width shader outputs, matched disassemblies, preserved output and depfiles after the signed pointer rejection, and 24 legacy cases compared to both the extracted preceding driver and the producer's reference bytes. logs/native-regression.log records the initial raw runtime comparison failure. logs/verified-native-regression.log checks the nine ModuleID source directory prefixes and executes both retained import controls. The first native package's private runpath and first project collection's missing historical exports are recorded in the journal. The final evidence uses the release outputs. Earlier intermediate hashes in logs/stage.log and logs/package.log belong to their respective trials.

The source was delivered. A dirty shared main rejected the initial pull. The initial shared-clone import failed with 18 unresolved deltas, and checkout through the incomplete alternate also failed to read historical blobs. A fresh read-only depth-one public prerequisite fetch plus the supplied bundle restored every tracked source and the three exact worker commits. The shared worktree and todo.txt were preserved. No source or Pages ref was pushed.
