# Workgroup tile with the integrated texture and history compiler

This Linux x64 development driver and editable Playground were built on host
11 from Tower `1b165b3c21f17482a0a98ee168bc7cb13a2be0dd`. The bundled
source commit requires `342e2e946c358365bb4a2c63d775f71ef018454e` from
the integration history. The combined source at
`359e082ebf428958a32ee31f6a863b4d916aff01` uses the compiler manager's
identical static Vulkan call-site fix. The browser carries the corresponding
builtins, editable build recipe, frontend, LLVM and cross reactors.

## Restore and run

From the root of a Tower checkout with Bash, Git, Node and a WebGPU browser,
run the following commands.

```bash
set -euo pipefail
kit=$PWD/distributions/workgroup_tile/integrated
stage=$(mktemp -d)
(cd "$kit" && sha256sum -c SHA256SUMS)
git bundle verify "$kit/build-source.bundle"
git fetch --no-tags "$kit/build-source.bundle" refs/qualification/df59fce3-driver-build
src=$(git rev-parse FETCH_HEAD)
test "$src" = 1b165b3c21f17482a0a98ee168bc7cb13a2be0dd
mkdir -p "$stage/browser/dist" "$stage/linux-x64" "$stage/source"
git archive "$src" playground scaffolding | tar xf - -C "$stage/source"
base=9cdf1b716b9e6d0ca683aea7b6ee2140a9428d84
git cat-file -e "$base^{tree}" || git fetch origin "$base"
mapfile -t shared < "$kit/pages-files.txt"
git archive "$base" "${shared[@]}" | tar xf - -C "$stage/browser/dist"
tar xf "$kit/browser-overlay.tar.gz" -C "$stage/browser/dist"
(cd "$stage/browser/dist" && sha256sum --quiet -c "$kit/browser.SHA256SUMS")
tar xf "$kit/linux-x64.tar.gz" -C "$stage/linux-x64"
echo 'fff9221f621dc0781d8cb80517f359edfcabecb988a94bc141094fb018596e5d  towerc' |
  (cd "$stage/linux-x64" && sha256sum -c -)
mkdir "$stage/browser/scripts"
cp "$stage/source/playground/scripts/serve.mjs" "$stage/browser/scripts/"
echo "$stage"
HOST=127.0.0.1 PORT=4173 node "$stage/browser/scripts/serve.mjs"
```

Select **8×8 workgroup tile** and execute. In `tile/exchange.tower`,
change `lane ^ 32` to `lane ^ 1` and execute. Moving the barrier into
`if lane < 32` must produce the straight-line control-flow diagnostic.
Restoring the accepted edit and then the original source reproduces each
1,804-byte device map with its guards. The CPU oracle and both editor
reactor checks use the replay commands in the [workgroup guide](../README.md#replay-the-checks)
with the printed stage directory. The graphics fixtures in the source tree
include the checked read-only texel load, 3D sampler and history-to-LUT
fragment with their native and WebGPU controls.

The site consists of 201 files, with 149 restored from the published Pages
tree and 52 supplied in the overlay. The full inventory includes the
deployment manifest. SHA-256 of that manifest is
`04de24d9440ec93e6644f0ddcc9ee9b6681bf6e55837fa7f26e1271e04ab6172`.
