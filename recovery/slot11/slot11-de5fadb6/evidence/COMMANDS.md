# Replay on the reserved worker

Use a private working directory on the same host. The commands below assume the verified 4fc8af3c archive is extracted to baseline, the retained deployment and SDK are available at site and sdk, and the authorized member is at private/draw.wasm with mode 0600. The HTTP document root is site. Use a new directory for each replay so each browser profile is fresh. Run the browsers sequentially.

Copy this packet's replay directory contents to the working directory. The original REPLAY.md describes how the host and public inputs were prepared. The additional receipts.mjs reads response bodies through CDP and stores only their URL, length and digest. Raw PNGs are captured from the headed browser compositor.

```sh
set -eu
umask 077
(cd baseline && sha256sum --quiet -c SHA256SUMS)
mkdir -p evidence/raw
cp baseline/{build-info.json,kinmen-build.json,expected.sha256} evidence/
manifest="$PWD/evidence/expected.sha256"
(cd site && sha256sum -c "$manifest") >evidence/freeze-check.log
wc -c site/draw.wasm private/draw.wasm
sha256sum site/draw.wasm private/draw.wasm
node abi.mjs c site/draw.wasm
node abi.mjs tower private/draw.wasm
node abi-compare.mjs >evidence/abi-comparison.json
bash host-arm.sh arm c
bash host-arm.sh arm tower private/draw.wasm
bash host-arm.sh live live-tower private/draw.wasm
bash check-controls.sh >evidence/check-controls.log
python3 audit-requests.py live-tower >evidence/requests-live-tower.json
```

Use Bash for the commands above. The complete Chromium flags, query string, browser version, adapter, input events and observed timings are in each raw directory's events.jsonl. The launch wrappers select the retained Chromium, NVIDIA ICD and display. SHA256SUMS at the packet root covers the raw images, JSON, scripts and logs.
