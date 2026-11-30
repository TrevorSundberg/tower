# Reopening a WebGPU canvas on a destroyed device

Assignment 19cfc1b0-ad71-425a-be0e-990f41431ae1, host 11. On both selected
adapters the fixed presenter emitted exactly `["device-lost"]` on reattach.
Its render callback ran zero times and its submit count stayed at zero.
Reconnect acquired a fresh device, matched the original adapter identity,
waited for its queue and passed the composited-pixel oracle.

| Headed Chromium 156.0.8078.108 | Prior sealed check | New check, old release | New check, fixed release |
| --- | --- | --- | --- |
| Quadro RTX 6000, 0x1e78, NVIDIA Vulkan 615.71.10, discrete, fallback false | 0, passed | 1, `["render-error"]` | 0, `["device-lost"]`, passed |
| SwiftShader Device (Subzero), 0xc0de, Vulkan 5.0.0, CPU, fallback true | 0, passed | 1, `["render-error"]` | 0, `["device-lost"]`, passed |

The previous test destroyed a live presenter's device, checked the loss and
unconfiguration, and reconnected on a fresh device. It never attached a
second presenter to the destroyed device. Host 11 reproduced the missed
loss with the actual updated browser_check.mjs. A second replay counted one
render call in the old helper, which raised the runner's deliberate
"Unexpected frame on a lost device" error before submission. The manager
reported `closed` on its event-loop replay. Host 11 observed `render-error`
on the old helper in both actual browsers.

The current check retained all 21 prior records in order and added
`previously-lost-device` immediately after `destroy-loss`. Both adapters
passed ordinary animation, pause/resume, one-frame step, trusted fullscreen,
Escape, Exit, policy denial, fractional DPR resize, zero/hidden suspension,
fresh-device recovery and double-close. In the new matrix all six
queue-completed screenshot checkpoints per adapter matched the prior geometry
and eight RGBA values, including the moving boat at its frame-dependent
location. The DPR 1.5 backing was 1013 × 570 in a 1101 × 1035 PNG.
scope-comparison.txt names every record and gives previous and current
frame numbers. In a separate regular NVIDIA Chromium window, native Enter
expanded the window from 1000 × 850 to 1440 × 900. OS Escape restored the
original window at (10,10), 992 × 703 viewport and 898 × 505 canvas.

## Source and release

- Checked prior packet `23f3886c-aa3d-4666-8801-b0ff36a54a2b.tar.gz` SHA-256 `b2ccb610a3d92578ba3a5ace56594b76762075f4f07df603bc641b0711444af6`. Its source.bundle SHA-256 is `8fa2be636723e140d20d3c792f96efc0d19cd8614effbd2946d022511d0db20b`. It restored isolated main at `5503dce23651b0a6c34a85ca02b72c0543ebc457`.
- Implementation `8eae283191c532470b6f25c6b7441fb80f35ae26` applies the manager delta. Browser check Git blob `c902e4656715ded1fe7f788258b8b62ea9fbbd49`, SHA-256 `af14b9d9b73524c3a4a7f0edb43943b34ca84151c9113b6269ab958d6b693ef1`. Presenter Git blob `0b07b7877dbf8b56237b953228e7c1ba86d6372f`, SHA-256 `9cfa881f9a1e7a712a5c2291705483fc76ada0ea5e96c1d250ca6382742590c9`.
- Review tip `58ace06aa0a586d23aefd067140b32ce265ba319` adds the journal. review.bundle contains the series from the published base `eef7b6ce2d1473cd997a39dacb639bb990b6ccdf`. The independent restore, bundle verification, fast-forward from 5503dce2, git fsck, tree and source comparisons are recorded in raw/independent-review.log. The manager owns publication.
- Previous served.zip SHA-256 `9895e688373ccf5632e1d125f7e9a1a5d5bb7323ff64b9c9c5d04f7062a1a879`. Updated served.zip SHA-256 `e9647036a489602477c67d32406ac8e20354ae77e170839850aba904e311e168`. Only presentation.mjs differs among the eight files. All eight compare byte-for-byte with their respective source trees. The two archives were extracted into separate folders and served on loopback for the tests.
- Reused original 37,824-byte harbor.wasm SHA-256 `b04193ce328e5e602f2fef5d1befd1a11591ef87d64e4403ea3690352ee6a5c9` and original 721-byte display_checks.wasm SHA-256 `534d6076074c3e57d31e2c0f82e23cbbcf0f684a393b74066fab2a72d7580064`.

## Replay

From this packet, verify `sha256sum --strict -c SHA256SUMS`. Use an existing
Tower checkout containing the published base, or restore the previous packet
using its restore-source.sh. Substitute absolute directories below. On the
isolated checkout, application and test source can be checked with:

```sh
set -eu
packet=$PWD
cd "$SOURCE"
git bundle verify "$packet/review.bundle"
git fetch "$packet/review.bundle" HEAD
git merge --ff-only FETCH_HEAD
test "$(git rev-parse HEAD)" = "$(cat "$packet/REVISION")"
mkdir -p build
cp "$packet/display_checks.wasm" build/
sha256sum --strict -c "$packet/SOURCE-SHA256"
npm ci --offline --prefix playground --ignore-scripts --no-audit --no-fund
```

Use a dedicated X11 desktop and Chromium from the checksummed Debian
packages. previous-worker-environment.md gives the display setup. For this
run, `xargs -a runtime-package-names.txt apt-get download` in a fresh package
directory followed by `sha256sum --strict -c /path/to/runtime-packages.sha256`
verified the runtime subset. Extract these packages with dpkg-deb -x to SDK.
Playwright used the checkout's lockfile. The test host already had its npm
tarballs cached. Set SOURCE, SDK and RAW to absolute directories and export
them with DISPLAY. Use the following in the packet directory, running each
server in its own terminal.

```sh
python3 -m zipfile -e "$previous_packet/served.zip" baseline
python3 -m http.server 8183 --bind 127.0.0.1 --directory baseline/served
python3 -m zipfile -e served.zip extracted
python3 -m http.server 8184 --bind 127.0.0.1 --directory extracted/served
```

Run sequentially with an empty RAW directory. Both old controls must exit 1
at the late-status assertion. Both new runs must exit 0. replay.sh records
and returns the actual child exit code.

```sh
sh replay.sh hardware old-hardware http://127.0.0.1:8183/
sh replay.sh software old-software http://127.0.0.1:8183/
sh replay.sh hardware new-hardware http://127.0.0.1:8184/
sh replay.sh software new-software http://127.0.0.1:8184/
```

The same NVIDIA environment ran the following from SOURCE. Chromium and
xdotool paths are set as in replay.sh.

```sh
d=scaffolding/library/graphics/webgpu_canvas
timeout 60 node "$d/native_window_check.mjs" http://127.0.0.1:8184/ "$RAW/native"
```

raw/new-*.log, .time, .exit and the corresponding capture directories are
fresh, unmodified-runner evidence. raw/old-* uses the same runner against the
old release. raw/sealed-* and raw/native-sealed.* are explicitly reused
observations from the previous packet. raw/native.* is the fresh native
Chromium window check. For detailed late-event counts a supplemental run
used `sed -f observe.sed "$SOURCE/$d/browser_check.mjs" > "$SOURCE/$d/observed_check.mjs"`
and repeated the four replay commands using observe.sh and the
observed- prefix. This adds only a callback counter and a browser console
record of the original event. Its expected failures as well as its passes
are preserved in raw/observed-*.log and .exit.

## Measurements and boundaries

Host 11 ran one fresh-profile browser at a time on a dual Xeon E5-2699 v4
system with 88 logical CPUs and a 10.56-CPU quota. Filesystem caches were
uncontrolled. Each prior/current full validation has one sample. NVIDIA
wall / CPU / peak KiB were 7.67 s / 5.08 s / 221188 and 7.55 s / 5.21 s /
223700. SwiftShader measured 8.22 s / 5.08 s / 220768 and 8.06 s / 4.98 s /
223404. After the recovered pixels passed, the fixed NVIDIA path submitted
60 frames in 1086.1 ms then 60 in 1092.2 ms. SwiftShader submitted 61 in
1071.8 ms then 61 in 1034.6 ms. These are paced wall times including the
queue wait. The archived raw timings also cover failed controls. GPU
timestamps, driver allocation and GC retention counters were unavailable.
The checked browser and Wasm did not supply a sanitizer run. The regression
uses device.destroy(). Portable native desktop awaits its separate Linux
source. Draw URL, offscreen readback and compiler builds are outside this rerun.
