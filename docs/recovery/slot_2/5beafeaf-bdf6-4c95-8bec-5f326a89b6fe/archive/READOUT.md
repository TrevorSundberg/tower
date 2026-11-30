# Tower public deployment check · host 2 · 2026-11-30 UTC

The stock verifier exited 0 against https://tower-lang.org/ with the published Pages artifact in its own playground/dist. The verifier ran on the assigned Linux worker. Worktree HEAD was 8e032d12ba2095a6e5297b949113244fcab74e00. Source, lockfile, helpers and test fixture came from a Git archive of the build revision. This was a read-only review. All outputs were isolated from tracked files.

|Identity|Observed value|
|---|---|
|Tower revision in independent and live receipts|2b20c284460e355dc07af26faaa1e51f92e5b77a|
|Jenkins archive SHA-256 recorded in both receipts|1f9ccbba80c6191345eaf2dc080894c8cb224377e54e4a42a8413593539d8162|
|Pages publish run / workflow head|46343881941 / 26bea5b374203f3d087d2e395ac443120bf74cec|
|github-pages artifact / ZIP length|15343780416 / 94,996,934 bytes|
|GitHub API and measured ZIP SHA-256|dd1f8876ffda1e0cd147577f524940d8ac699a7270c3bb516c2d6a8e81a0182c|
|Measured inner artifact.tar SHA-256|534816be46df871adc57590cb5186bada5948e543358c58853d243234dd2a961|
|Manifest SHA-256|fb8daac8685527b20b56f72c438d3cff5a35e66ea708986cae82f4c00b01a322|
|kinmen-build.json SHA-256|8a1cdee2c2e9e39ccd5bb690c805efc6b3cf8e8e1e9934c93b7b085e0c8e918c|

GitHub's prepare and publish jobs, including their upload and deployment steps, succeeded. The Jenkins SHA is an attestation carried inside the checked Pages artifact. The separately measured hashes above cover the Pages ZIP, its inner tar, the receipt and the manifest. Public artifact inventory, workflow and job metadata are enclosed.

All 149 manifest entries matched the files extracted from artifact.tar. The verifier checked the manifest itself and 148 listed HTTP assets. It excludes the .nojekyll hosting marker. An additional ordinary GET of that marker returned HTTP 200 and the same empty file. A separate HTTP comparison includes all 151 distribution files, counting the manifest and the publisher's kinmen-build.json. all-151-distribution-files.tsv records path, artifact SHA-256, observed SHA-256, HTTP status, MIME and size. Expected bytes always came from GitHub's artifact.

The HTTP apex, HTTPS www and legacy trevorsundberg.github.io/tower/ URLs each returned one 301 to https://tower-lang.org/, then 200 and the exact artifact index.html. Headers and response hashes are enclosed. Ordinary and cache-busted receipts and manifests agreed before and after the browser run. Timestamped samples cover the active run, including desktop/mobile contexts, target detection and the real Linux check. checkpoint-brackets.tsv maps the 30 stock screenshot file times and final report to the closest completed preceding and started following release observations. All sampled receipts and manifests compare byte-for-byte with the artifact. The latest public artifact observed was 15343780416.

The initial unmodified run matched all stock assets, then exited 1 at verify-deployment.mjs line 41. The Chromium process exited 127 loading libnspr4.so. stock.stderr and stock.time preserve that run. The retry used the existing Debian browser libraries listed in sysroot-packages.txt. The same headless-shell binary, source, lockfile, fixtures and artifact ran throughout. stock-ui.stdout, stock-ui.stderr, stock-ui.exit, stock-ui.time and ui/report.json are the completed stock run. Effective Playwright was 1.65.1, browser revision 1255, Chrome Headless Shell 159.0.8154.6, Node v24.22.3 and npm 11.19.1. The run took 65.30 s wall on the Ryzen 5 3600 with 12 logical CPUs visible.

Stock Desktop Chrome at 1440 × 1000 and emulated Pixel 7 at 393 × 851 both passed. The three initial execution panes returned 42. The increment example returned 5, 6, 7, 7, 9. Inference returned 42, true, 43, 42. The multi-file import returned 42, saved in the browser, survived reload and matched the downloaded project. The native outputs covered Windows x64, Linux x64/ARM64 and macOS x64/ARM64. Raw/optimized C, Roku output, bytecode download, syntax and diagnostic spans, project migration, restore, editor completion and compiler project selection/cancellation all passed. Both recorded page-error arrays were empty. Emulated Windows selected its detected target alongside Wasm, emulated Android selected Wasm, and the real Linux x64 context selected Wasm and Linux x64. Exact per-assertion observations are in the timestamped Playwright API log.

The production behavior review used the verifier and its referenced source at the frozen revision. Static asset requests use GET. Edits, migrations and restore use localStorage and the project's IndexedDB in fresh Chromium contexts. The file input imports a local buffer, Save creates a blob download, and rebuild/cancel operates on a browser worker through postMessage and terminate. The verifier writes copied downloads, screenshots and JSON under its local build directory. The production receipt and manifest agreed across the actions. These checks exercised the playground UI on Chromium; the native downloads were inspected by the stock verifier, with no execution of those files.

## Commands

Run in a dedicated scratch directory with a Git checkout containing the tested commit. The transport commands below show the main inputs and the normal verifier entry point. The enclosed snapshot.sh records the ordinary or cache-busted live receipt and manifest and timestamps each pair.

```bash
set -euo pipefail
revision=2b20c284460e355dc07af26faaa1e51f92e5b77a
git archive "$revision" playground | tar xf -
curl -fsSL https://api.github.com/repos/TrevorSundberg/tower/actions/artifacts/15343780416 -o artifact.json
curl -fsSL https://nightly.link/TrevorSundberg/tower/actions/artifacts/15343780416.zip -o pages.zip
test "$(stat -c %s pages.zip)" = "$(jq -r .size_in_bytes artifact.json)"
echo "$(jq -r '.digest|split(":")[1]' artifact.json)  pages.zip" | sha256sum -c -
unzip -l pages.zip
unzip -p pages.zip artifact.tar | tar tvf -
mkdir -p playground/dist
unzip -p pages.zip artifact.tar | tar xf - --no-same-owner --no-same-permissions -C playground/dist
(cd playground/dist && jq -r '.assets|to_entries[]|.value+"  "+.key' deployment-manifest.json | sha256sum -c -)
cd playground
npm ci --no-audit --no-fund --prefer-offline
export LD_LIBRARY_PATH=/tmp/tower-90a02738/sysroot/usr/lib/x86_64-linux-gnu
DEBUG=pw:api,pw:browser /usr/bin/time -v node scripts/verify-deployment.mjs https://tower-lang.org/
```

The library path above locates host 2's existing browser prerequisites. The ZIP and dist are reproducible from the artifact while GitHub retains it. This packet contains the bounded records of the checks, including hashes, checkpoints and both process outcomes.
