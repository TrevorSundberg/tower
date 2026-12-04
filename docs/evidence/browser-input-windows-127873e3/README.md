# Windows canvas input qualification

Assignment `127873e3-9c35-423e-ae11-cefc2ed7d666`, from registered Kinmen manager `2eb15084-1c7a-4d8e-ac8c-3b9653b274e8`.

Tested `8c14067a608e2f14843f91a7b5ab7f43d70aa2ee` and its parent `526bc4e49f3497c2621632eb2bc1614516fd4c48`. The source change adds an optional Wasm call from the generated motion listener when the document locks this canvas, and the guest accumulates, consumes and clears the two unscaled fields. The existing backing-space motion call still runs. See [source comparison](source-diff.txt).

## Reproduction

Run from a Tower checkout containing both revisions. The build script uses the existing Ubuntu WSL workspace and Clang and LLD 19.1.1. Its inputs are the per-revision checked Linux bootstrap and resources. The executable SHA-256 was `fd5d62e608a20b2ac3dc9980312bbe87d21e8c597eabba2ab96b943b2fae298c` at both revisions. Both resource manifests passed `sha256sum -c SHA256SUMS`.

```sh
p=~/tower-browser-127873e3
mkdir -p "$p"/{new,old}
git archive 8c14067a bootstrap/linux-x64 scaffolding/examples/pong | tar xf - -C "$p/new"
git archive 526bc4e49 bootstrap/linux-x64 | tar xf - -C "$p/old"
for v in new old; do (cd "$p/$v/bootstrap/linux-x64" && sha256sum -c SHA256SUMS) || exit; done
bash docs/evidence/browser-input-windows-127873e3/build.sh
"$p/new/bootstrap/linux-x64/towerc" --test "$p/new/scaffolding/examples/pong/platform_session_test.tower" --jobs 1 --test-details
```

On Windows run `node --expose-gc docs/evidence/browser-input-windows-127873e3/host.mjs`. The test passes the generated bindings ordinary EventTarget events with explicitly assigned fields. Pointer lock and focus are simulated DOM state. The Wasm does the accumulation and sampling. Twelve assertions passed in that host, and all five Tower host tests passed. See [host results](host-results.json) and [Tower test output](host-tower-test.txt).

The frozen fractional pair produced locked `(-4.5, 7)` at both backing sizes, with backing deltas `(-4.5, 7)` at 1x and `(-9, 14)` at 2x. With a 2x CSS transform and a backing resize from 1x to 2x between events, backing deltas were `(-3, 4.5)` and absolute position was `(100, 100)`. The host also checked consuming twice, pending input on release and blur, focus and reacquisition on the same owner, unrelated lock and motion targets, nonprimary motion, and the older guest with the new generated bindings in unlocked and captured states.

## Windows desktop coverage

Windows 11 Home 10.0.26200, x64, Core Ultra 9 285K with 24 logical processors. Installed Edge executable version 158.0.4370.45. The command runner rejected direct `Start-Process` of the installed Edge executable with `CreateProcess ... rejected: blocked by policy` before the page opened. There was no browser-originated pointer-lock refusal or real event trace. Trusted movement, browser Escape and click behavior, and browser capture compatibility remain unverified.

On a desktop where Edge can open, serve this directory over loopback with `python -m http.server 18733 --bind 127.0.0.1 --directory docs/evidence/browser-input-windows-127873e3`, visit `http://127.0.0.1:18733/`, and click the gray canvas. The fixture records `fixture.trace`, including pointer-lock ownership, event deltas and `isTrusted`. Use `fixture.size(scale, transform)` to change backing dimensions and CSS scale, and `fixture.sample(label)` to consume a snapshot. `fixture.inject(dx,dy)` provides the separate untrusted fractional control. `fixture.use('old')` selects the predecessor guest with the new bindings. The HTML fixture has no rendering commands or Draw code.

## Host measurement

Node v24.23.0, same Windows executor, 20,000 warmup batches and five alternating samples of 100,000 two-event deliveries plus 100,000 guest samples per mode and version. These are short host measurements. Windows process CPU accounting is coarse at this duration, machine-wide idle was unverified, and RSS and heap readings are process endpoints. Wasm linear memory was 131,072 bytes in both builds. No instrumented ASan or UBSan configuration was used. These runs exercise Wasm's ordinary linear-memory bounds enforcement and the fixture assertions.

| Mode | Parent median wall ms | New median wall ms | Parent median CPU ms | New median CPU ms |
| --- | ---: | ---: | ---: | ---: |
| Unlocked | 11.66 | 12.83 | 15 | 16 |
| Captured, simulated | 10.43 | 13.97 | 16 | 15 |

The full samples include RSS, heap and Wasm memory. Browser delivery and trusted input costs remain unmeasured.
