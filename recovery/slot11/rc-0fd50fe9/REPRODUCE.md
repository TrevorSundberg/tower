# Reproduce the Linux x64 check

The archive contains a standalone user kit in tower-window-shader-kit-linux-x64.tar.gz. Its README and manifest live at its root. Check the packet SHA256SUMS first, extract the kit to a new directory with spaces, change to "Tower shader kit" and follow README.md. The kit contains the baseline modules. The check recompiles them from source in a cleared environment. Exact edits and byte comparisons are in check-window.sh.

## Compiler source and build

Use a clean local main at a580e70af42e67d5309c4121737fa9e21652a9dd. From that checkout with E pointing to the evidence directory, run

```sh
git bundle verify "$E/rc-source.bundle"
git fetch "$E/rc-source.bundle" main
git merge --ff-only FETCH_HEAD
test "$(git rev-parse HEAD)" = 4208fcb653ae5131cd5504587c4d00df0613f27d
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
env -u TOWER_BOOTSTRAP_COMPILER TOWER_BUILD_JOBS=1 TOWER_NATIVE_BUILD="$PWD/build/release-cache" bash playground/scripts/build-native.sh
```

The shorter replay from an existing d941d739 main uses 5117-source.bundle and increment.bundle in turn. Run git bundle verify, git fetch BUNDLE main and git merge --ff-only FETCH_HEAD for each. source.log records the actual incremental replay. rc-source.bundle contains the same combined commit and its history over a580e70a.

The stock Debian x86-64 build environment had LLVM and Clang 19.1.7, CMake, Ninja and GNU binutils. build-sdk.sha256 and packages.urls pin all 169 Debian build packages. The slot ran the following in a task directory at /tmp/rc-0fd50fe9, using the same absolute source/cache paths inside and outside an unprivileged PRoot. On a normal Debian development system the build command above suffices.

```sh
mkdir -p debs sdk
(cd debs && cut -d"'" -f2 ../e/packages.urls | sed 's/^http:/https:/' | xargs -P8 -n1 curl --retry 2 -fsSLO)
sha256sum -c e/build-sdk.sha256
for p in debs/*.deb; do dpkg-deb -x "$p" sdk; done
ln -s bash sdk/bin/sh
bash e/build.sh
```

build.sh uses the project build-native.sh for each of three distinct caches with one outer build job. The address and thread variants set the stock CMake sanitizer option and a linker map. The normal ELF and resources for the kit come directly from the normal cache. The scripts assume the task directory, its src checkout and e subdirectory. The documented native build copies its last build into src/build/native.

## Package and verify

The 5117 receipt in input-manifest.json supplies evidence.tar.gz. Extract it under ref, verify its SHA256SUMS, then extract its tower-window-linux-x64.tar.gz there. The 4a479901 evidence packet contains e/tower-linux-x64. Set TOOLS_ROOT to this verified directory. In the same build environment run

```sh
bash e/package.sh
bash e/check-compiler.sh
bash e/check-resources.sh
```

package.sh copies the reviewed launcher, redistributable libraries, tools and notices, runs LLVM 19 llvm-strip, compares the nine normalized IR files beyond the ModuleID comment, assembles each IR, builds three factory modules and writes the per-file SHA-256 manifest. It fixes tar order, modes, ownership and timestamps. To repeat only the packaging step use an empty stage directory. check-compiler.sh expects a fresh extraction, empty home and separate scratch cwd. check-resources.sh also checks every depfile against its complete expected rule.

For the CPU/GPU and display checks, the retained slot 11 rendering SDK provides Linux graphics development files, Khronos validation, llc, opt and ld.lld. build-guard.sh compiles the test-only Tower fixture using the new ordinary driver. Copy guard-fixture/scaffolding into harness/ to reproduce its complete depfile closure, or restore the pilot rendering source at a1476cd1127f5b7e8a49f29274badb8cc85d73e0 and copy guarded_dispatch.tower into scaffolding/examples/shader_compute. The shipped user verifier is the unchanged 4a479901 executable. The separate guarded_dispatch binary in this packet checks memory before and after its descriptor range. check-compute.sh runs both, the newly built CPU oracle, and the unchanged 42ae6970 guarded RGBA fixture. The latter verifier is also provided as readback_fixture. For a different SDK installation, update the host SDK and executable locations in the evidence scripts.

The window check uses the slot's X11 desktop and requires xdotool, xprop, xwininfo, xwd and Netpbm. display-env describes its specific display and library environment. The newer validator used the two exact pinned SDK archives in validation-archives.sha256. Copy that file to validation/prior.sha256 and run fetch-validation.sh for 328 and 363 with bash. The former supplies the loader and the latter supplies the validation layer. check-window.sh requires both client and root pixels to match the 5117 CPU reference for each stage pair and extent. It also checks the selected GPU UUID, inserted device layer, module digests, completed frame counts, successful process exits and restored window list. It expects factory shader sources in the editable extraction before starting.

```sh
bash e/build-guard.sh
bash e/check-compute.sh
bash e/check-window.sh
bash e/check-san.sh address
bash e/check-san.sh thread
```

check-san.sh preserves every invocation's stdout, stderr and status. Only the recorded TSan memory-layout/personality startup failure is eligible for retry. Each accepted module must compare with its reference. A rejected shader or collision must leave the installed outputs and inputs byte-identical.
