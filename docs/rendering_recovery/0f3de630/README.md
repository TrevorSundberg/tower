# Bound vertex colors in the packaged Playground

Assignment 0f3de630-91f8-44de-b095-b50ee5c7eef1, rendering queue, host 4.
The source review head is a60bc03a. The published input observed at sealing
was main 30d8c465 and Pages 58153487. The package build is fe196221, an
ancestor of the source review head. The Pages candidate is b4621a9a, an
ordinary one-commit fast-forward. This is a local handoff for manager
publication. The source and browser release identities, timings and limits
are in the appended journal entry and the logs under final/.

## Review the bundles

From a Tower clone containing the recorded public parents, take PACKET as
the absolute extraction directory. The following commands import to local
review refs. A publishing manager must reconcile newer public tips before
using the ordinary atomic release procedure.

```sh
(cd "$PACKET" && sha256sum --strict --quiet -c SHA256SUMS)
git bundle verify "$PACKET/delivery/source.bundle"
git fetch "$PACKET/delivery/source.bundle" refs/heads/rendering/playground-bound-vertex-color:refs/heads/review-vertex-source
git fetch origin gh-pages:refs/remotes/origin/gh-pages
git bundle verify "$PACKET/delivery/pages.bundle"
git fetch "$PACKET/delivery/pages.bundle" refs/heads/gh-pages:refs/heads/review-vertex-pages
git merge-base --is-ancestor 30d8c465 review-vertex-source
git merge-base --is-ancestor fe196221 review-vertex-source
git merge-base --is-ancestor 58153487 review-vertex-pages
git diff --stat 58153487 review-vertex-pages
```

delivery/source.raw, pages.raw and the binary-capable patches give each
changed blob. seven.sha256 identifies every runtime member of the original
ZIP. delivery/site.sha256 covers the complete candidate including manifest
and receipt. delivery/collector.json is the ordinary unaugmented Tower
output. Its provenance wrapper retains the previous receipt and source
identities, and lists the 152 reused assets. inputs/source.sha256 includes
both authoritative Tower shader sources. The translated vertex WGSL retains
the exact trailing blank on its @vertex line from the qualification ZIP.
The source bundle prerequisites are public main commits 30d8c465, d9903786, 87878cdf
and 303ea05e. The Pages bundle requires only 58153487.

## Reproduce the package

Use a fresh checkout of fe196221, LLVM 19 and the public bootstrap. Extract
this packet into build/evidence. The following addresses are Git objects.
The static site is assembled from the public Pages ref.

```sh
set -eu
mkdir -p build/site/tower
export TOWER_BUILD_JOBS=1 TOWER_TOOLS_BUILD="$PWD/build/final-tools"
bash playground/scripts/build-bootstrap.sh --tools package_playground_assets
export PACKAGER="$TOWER_TOOLS_BUILD/bin/package_playground_assets"
export PARENT=58153487a239e092a504aac6187812ba2369b311
export SOURCE=fe1962213e19ca694a6e6200508106605e7abbc7
export DIST="$PWD/build/site/tower" E="$PWD/build/new-ledger"
git archive "$PARENT" | tar -xf - -C "$DIST"
bash build/evidence/commands/assemble.sh
cmp "$E/archive.sha256" build/evidence/delivery/archive.sha256
cmp "$E/site.sha256" build/evidence/delivery/site.sha256
(cd "$DIST/shader_vertex_color" && sha256sum --strict -c "$OLDPWD/build/evidence/seven.sha256")
bash build/evidence/commands/oracle.sh
```

The worker first used a local Tower object store with its tree checked
against the public Git ref. It validated every parent SHA-256 and the
normalized parent archive. A separate shallow GitHub fetch and package
replay reproduced the complete tip independently. delivery/receive.log and
delivery/replay.log preserve the receiver checks. The concurrent main
changes concerned native Mac and Windows observation. The final merged
checkout rebuilt the same collector and reproduced the examples and oracle.

## Reproduce the browser checks

Use the locked Playground npm dependencies and a headed X11 display at 1×
with XCB Pillow. Host 4 used a private TigerVNC 1280×900 display, Openbox,
Playwright 1.65.1 and Debian Chromium 156.0.8078.114. The Debian packages
and host tool details are in browser-download.log, browser-libs.log and
inputs/. Set DISPLAY, XAUTHORITY and CHROMIUM to your display and installed
browser. The LD_LIBRARY_PATH in commands/browser-env.sh is specific to host
4's private Debian library extraction. The checked-in runner supplies the
explicit Vulkan flags. Use loopback servers with the following roots.

```sh
ln -s ../build/site/tower playground/dist
python3 -m http.server 28179 --bind 127.0.0.1 --directory build/site
# Second shell
HOST=127.0.0.1 PORT=28180 node playground/scripts/serve.mjs
# Third shell, from the source checkout
sub=http://127.0.0.1:28179/tower/
root=http://127.0.0.1:28180/
out=build/evidence
node scaffolding/examples/shader_fragment/webgpu_check.mjs "${sub}shader_vertex_color/" build/check-frames "$out/reference" --bound-vertex
node "$out/commands/navigation.mjs" build/site/tower build/check-navigation "$out/reference" "$root" "$sub"
node "$out/commands/probe.mjs" "${sub}shader_vertex_color/" build/check-default.json
node playground/scripts/verify-deployment.mjs "$sub"
TOWER_PLAYGROUND_ASSET_PACKAGER="$PWD/build/final-tools/bin/package_playground_assets" node --test playground/tests/build-packaging.test.mjs
```

navigation.mjs briefly renames colors.bin in the disposable site, checks
the cold 404 and empty frame, restores it and checks recovery. The initial
reload attempt reused the browser cache. A separate failed runner used
the wrong case for the exact button name. Chromium's first profile
directory exceeded the Unix socket path length. Failed runs and the
superseded mobile layout are preserved separately from final/.
reference/native-incomplete.rgba is a CPU reconstruction of the earlier
control, with its published digest prefix. The stock checker compares it
with the actual GPU control. final/captures/ contains the bound modules,
pipeline/encoder trace, screenshots of the browser and desktop, control
and mapped bytes. final/navigation/ contains actual clicks, failure
screenshot, response and console records. Default flags yielded no adapter
on this host. No physical scanout or GPU-only timing was measured.

commands/sanitizers.sh records the ASan and PIE TSan commands. The latter
had a startup personality denial. This non-PIE link completed the TSan
check using the same instrumented objects.

```sh
clang-19 -no-pie -fsanitize=thread build/san/package.thread.o build/san/runtime.thread.o -Wl,-Map,build/evidence/thread-nonpie.map -latomic -o build/san/package-thread-nonpie
TSAN_OPTIONS=halt_on_error=1 build/san/package-thread-nonpie build/san/thread-site scaffolding/examples
```

The initial site copies occupied most of the shared filesystem. Only this
task's copies of verified immutable assets were replaced by hard links.
Writable collector outputs used private files. All trial inputs and all
handoff and archived files were rechecked. Jenkins, hosted checks and
atomic publication are the rendering manager's remaining delivery steps.
