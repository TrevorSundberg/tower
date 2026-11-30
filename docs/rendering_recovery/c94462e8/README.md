# Combined Playground release handoff

Both Git bundles are local candidates. The rendering manager owns the two-ref publication. The source and site candidates name distinct revisions because the source handoff also records the checks and incorporates concurrent public work.

| Bundle | Ref in bundle | Accepted tip |
| --- | --- | --- |
| deploy.bundle | refs/heads/gh-pages | 58153487a239e092a504aac6187812ba2369b311 |
| source-journal.bundle | refs/heads/combined-pages-c94462e8 | d946cc188f0c4aaceee6e048920e72b06fe03a5a |

The Pages candidate has the sole parent 4883fd51a780702986b46f09c6e9b0c611e41322. The source tip contains public be9a249cdd165cf4424a15b9c24d5f5c73592ff3, editable/site d168a04a236902e29f200ce604a739c03ba6e424 and dated compiler 6626191de7581b4c3d597277fca314b1741093d3. The two verification logs identify the bundle prerequisites and independent receiver checks. The source bundle exposes the assignment branch so importing it cannot move a working main unless the receiver chooses to do so.

## Verify the artifacts

Run `sha256sum --strict -c SHA256SUMS` in the extracted packet. In a Tower clone with the public prerequisites, use `git bundle verify` on both bundles. Fetch the advertised refs locally. Check the resulting commits and parentage against the table and the Pages parent above. From an exported Pages candidate, verify every file with `sha256sum --strict -c /path/to/site.sha256`. To regenerate the pre-receipt archive, run this pipeline in the Pages checkout.

```sh
set -o pipefail
LC_ALL=C tar --exclude=./.git --exclude=./kinmen-build.json --format=gnu --sort=name \
  --mtime=@0 --owner=0 --group=0 --numeric-owner --mode=u=rwX,go=rX -cf - . |
  gzip -n -9 | sha256sum
```

## Audit trail

- `journal-entry.md` contains the measured results and artifact identities. `merge.commit` is the reconstructed manager commit. `prior/` retains the original intake archive verbatim, including both earlier Git bundles, raw depfiles, retired validation outcomes and GPU receipts.
- `project.sh` merged the ordinary source collection with the parent recipe and checked every row. `compare.sh` compares regenerated depfiles individually before checking source ledgers. `native-depfiles/`, `wasm-depfiles/` and `runtime.d` came from the combined checkout and project. `native.log`, `native.time`, `native-images.sha256` and `tools.log` identify the native build, packaging tool and executable comparisons.
- `assemble.sh` shows the standard Tower asset packager, the metadata additions, receipt construction and bounded Pages commit. `site.sha256` includes all 156 files. `receive.log` and `receive-source.log` identify the unshared, depth-limited receivers. Public prerequisites were fetched before the offline bundle checks.
- `controls.sh`, `controls/` and `temporal-browser.mjs` contain the isolated controls. The per-variant driver binaries use the native audit build's installed share directory and standard LLVM 19 dependencies. The included script recreates that link. The editable native test needs the one source file in `native-control-support.sha256` in addition to the materialized recipe and ordinary native link objects. The script leaves the release recipe intact.
- `loopback/` contains the final stock report, screenshots and exports. The two x64 and two arm64 output files record guest execution. `temporal-browser.log` contains the separate desktop and mobile temporal runs. The startup logs record the initial missing Debian libraries. The first arm64 launch used the browser's non-executable download mode and returned 1. Both arm64 binaries ran under qemu-aarch64 after setting the execute bit.
- `compression-check.sha256` and `compression-bytes` record the public parent archive reconstruction at three gzip levels. The initial whole-history Pages fetch was stopped under disk pressure. The subsequent fetch was limited to the two required public snapshots.

The normalized site archive exceeds the packet limit. The Pages bundle and its public parent reproduce it byte for byte. Its size and digest are in `sizes.txt` and `archive.sha256`.
