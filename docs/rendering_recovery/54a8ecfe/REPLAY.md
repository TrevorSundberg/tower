# Tower worker 4, 54a8ecfe-6946-4b4b-b50a-082be15ad877

Source implementation bf5eab732c7fb8ea84a07845d0201b22995d6dd5 builds on
a265dde391301f355a318a624df6ab797208eac6, which contains requested 6679ab6e.
Use pages.bundle over 510097cc6e4c995900a92b10caa3b98828374617.
pages.txt records the candidate, tree and parent, and pages-delta.log is the
complete path delta. The implementation is reachable from the source handoff.
Use the journal for the exact results and remaining publication checks.

## Verify and build

1. Check SHA256SUMS from this packet directory. Verify the source and Pages
   bundles in clones with their recorded public prerequisites. Fetch the named
   bundle refs locally. Serve the content of the candidate Pages tree.
2. For an independent rebuild, check out the implementation and unpack the
   Git archive of 510097cc in playground/dist. Verify all files with the
   parent manifest and run the stock verifier first.
   `node playground/scripts/verify-deployment.mjs https://tower-lang.org/`.
3. Extract playground/dist/downloads/ebbb0270-linux-x64.tar.gz into
   build/shader-route/released. Verify SHA256SUMS from linux-x64 there. Set
   TOWERC to its absolute towerc path, JOBS=1 and NAGA to the pinned
   naga-wasi-cli 0.1.0 bin/naga.mjs. Run the checkout example's rebuild
   script with an absolute output directory. Compare all 18 generated
   files with the originals. rebuild-complete.log contains the commands,
   rebuilt contains all products, and rebuilt.sha256 names the references.
4. Set TOWER_BOOTSTRAP_COMPILER to that released TOWERC and TOWER_TOOLS_BUILD
   to the absolute build/shader-route/tools. Run
   `bash playground/scripts/build-bootstrap.sh --tools package_playground_assets`.
   Use package.sh from the checkout root to package and receipt the candidate.
   Copy this packet's scripts into build/shader-route/evidence before running
   them there. Use a fresh dist per run. The normal build copies the same
   HTML/CSS then runs this Tower packager. A fresh parser-only npm build
   also compared all 20 example assets, index, CSS and examples.json.
   packager-checks.sh separately runs the stock bootstrap and ASan/LSan
   positive, missing-input and symlink-refusal checks.
5. With the candidate in playground/dist and the pinned playground dependencies
   installed, run `npm --prefix playground run test:deployment`. For the UI
   refusal use `cd playground && npx playwright test tests/browser/playground.spec.mjs
   -g 'packaged indirect draw' --workers=1`. The first tests the complete site.
   The second checks the absence of navigator.gpu on both profiles.

## Reproduce the desktop capture

Use the example README's hardware setup and recorder. On this host the
Debian packages in deb.sha256 were extracted in the worktree, Chromium
ran headed on Xvfb :84 at 1280x900x24, and the hardware run selected
/etc/vulkan/icd.d/nvidia_icd.json. browser-env.sh records the worker paths.
Mount the packaged dist directory at a nested path on a loopback server.
The recorded mount was /demos/tower/ on 127.0.0.1:41864. From repository root:

```sh
node build/shader-route/evidence/navigation.mjs http://127.0.0.1:41864/demos/tower/ hardware
env -u VK_DRIVER_FILES node build/shader-route/evidence/navigation.mjs http://127.0.0.1:41864/demos/tower/ defaults
node scaffolding/examples/shader_indirect/check.mjs 'http://127.0.0.1:41864/demos/tower/shader_indirect/?flat' flat-output "$FIXTURE" hardware
node scaffolding/examples/shader_indirect/check.mjs 'http://127.0.0.1:41864/demos/tower/shader_indirect/' uniform-output "$FIXTURE" hardware
```

Use the rebuilt native fixture's absolute path for FIXTURE. Navigation logs
contain the exact clicked URL, fetched sample bytes and visible status. Flat
and uniform directories contain the GPU/Dawn and CDP identities, launch
arguments, consumed shaders, maps, CPU images, decoded-image-checked PNGs,
ordered commands, validation errors, timing samples and retirement traces.
Each flat run includes both first vertices at both extents. No physical
display scanout was measured. Host tooling, LLVM, browsers and node_modules
are outside the site. The manager owns publication, Jenkins and hosted checks.
