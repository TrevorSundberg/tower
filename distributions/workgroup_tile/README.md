# Editable workgroup tile

This review build opens **8×8 workgroup tile** in the Playground project
picker. Its checked Tower shader writes one word per lane, synchronizes
the workgroup, then reads a neighbor. The Linux x64 development driver
and both browser shader reactors support the tile and the checked
history-to-LUT fragment.

## Restore the review build

Run in Bash from a Tower checkout with Git history, Node.js and the
Playground dependencies. The browser package restores 156 unchanged
files from the specified Tower Pages revision and supplies the other 38.
The source bundle contains the exact compiler, catalog, tests and examples
used to build the review packages. It uses c42c6cf4 from Tower main as its
Git prerequisite.

```bash
set -euo pipefail
pkg=$PWD/distributions/workgroup_tile
stage=$(mktemp -d)
(cd "$pkg" && sha256sum -c SHA256SUMS)
git bundle verify "$pkg/source.bundle"
git fetch --no-tags "$pkg/source.bundle" refs/qualification/df59fce3-build-input
source_commit=eb897457fab6a378bab7c672731319b7ce6993ee
test "$(git rev-parse FETCH_HEAD)" = "$source_commit"
mkdir "$stage/source"
git archive "$source_commit" scaffolding playground | tar xf - -C "$stage/source"
tar xf "$pkg/linux-x64.tar.gz" -C "$stage"
tar xf "$pkg/browser.tar.gz" -C "$stage"
base=9cdf1b716b9e6d0ca683aea7b6ee2140a9428d84
git cat-file -e "$base^{tree}" || git fetch origin "$base"
mapfile -t unchanged < "$stage/browser/base-files.txt"
git archive "$base" "${unchanged[@]}" | tar xf - -C "$stage/browser/dist"
(cd "$stage/browser/dist" && sha256sum --quiet -c ../SHA256SUMS)
(cd "$stage/linux-x64" && sha256sum --quiet -c SHA256SUMS)
mkdir "$stage/browser/scripts"
cp "$stage/source/playground/scripts/serve.mjs" "$stage/browser/scripts/"
echo "$stage"
HOST=127.0.0.1 PORT=4173 node "$stage/browser/scripts/serve.mjs"
```

Open the printed URL in a WebGPU browser, select **8×8 workgroup tile** and
press **Execute**. In `tile/exchange.tower`, change `lane ^ 32` to `lane ^ 1`
and execute again. The edit exchanges adjacent columns. Put the barrier in
`if lane < 32 { … }` to see the refusal
`workgroup tile requires straight-line control flow`. Remove the conditional
to recover the accepted edit. Restore `lane ^ 32` to exchange rows again.

## Replay the checks

With the server running, set `stage` in a second shell to the printed
directory. Use Debian LLVM 19, clang-19, objcopy, Make and a hardware
WebGPU Chromium installation. The project lockfile supplies Playwright.
Set `CHROMIUM` to the browser executable if using a separate installation.

```bash
set -euo pipefail
ex=$stage/source/scaffolding/examples/shader_compute
TC=$stage/linux-x64/towerc
proof=$(mktemp -d)
npm ci --prefix "$stage/source/playground"
make -C "$proof" -f "$ex/webgpu/Makefile" TOWERC="$TC" CC=clang-19 runtime.o
"$TC" "$ex/tile/cpu.tower" --jobs 1 --library --emit object -o "$proof/cpu.o"
clang-19 -Wl,--gc-sections "$proof/cpu.o" "$proof/runtime.o" -o "$proof/cpu"
"$proof/cpu" > "$proof/original.cpu"
"$proof/cpu" adjacent > "$proof/edited.cpu"
"$proof/cpu" input > "$proof/input.bin"
node "$ex/webgpu_check.mjs" http://127.0.0.1:4173/ --catalog "$proof" --tile
node "$ex/tile/reactor_check.mjs" "$stage/browser/dist" "$proof"
```

The editor replay checks every byte after GPU queue completion, including the
256-byte prefix and 12-byte suffix, on the installed and editor-rebuilt
compiler. Both shader reactors must reproduce the WGSL submitted by the editor.

| 1,804-byte mapped packet | SHA-256 |
| --- | --- |
| Original and restored | `e071a58043997d6d6eb295cd11e0fe243f7b0bfdea50245d07a6841f274f1b17` |
| Adjacent-column edit | `f201f07d900ba7f1edbe77987e323befa8c846df1289139723b9888ccf39f3d3` |

Host 11 observed both hashes on an RTX 4060 Ti using Dawn Vulkan, NVIDIA
620.73.04. The divergent edit produced zero submissions. Each package's
`development.json` records its own build-source identity.

The [integrated review build](integrated/README.md) adds main's graphics
and compute imports, DXIL validation and Metal preparation while preserving
the release pins above.
