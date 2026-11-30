# Host 11 WebGPU RGBA8 hardware acceptance

Assignment `a2de15ed-4e3a-4d86-98ff-7580f66b8473`. Actual tested tip
`8b8f2f75c3c1e160d1dc3c8af1a36410c3c3652c`, tree
`8913ca044ccff57a4e648eddcb1535389d93936e`. Both advertised bundle refs,
`HEAD` and `refs/heads/main`, resolve to this tip. A fresh repository fetched
the published prerequisite `eef7b6ce2d1473cd997a39dacb639bb990b6ccdf`,
verified the bundle and fetched its literal `HEAD`. That prerequisite is
the published journal commit on worker `9560c6599553e0037d909ad9b50505d9e03c5694`.
The registered checkout remained on its existing unpublished
`62323bbe30d9674495563e7396a5f8bc22745151`. The manager owns publication.

## Final executions

| Command or check | Exit | Observation |
| --- | ---: | --- |
| Pinned build and locked npm ci | 0 each | Fresh replay from tested tip, all pinned bootstrap members verified |
| Native NVIDIA without private EGL | 1 | Loader cannot find libEGL.so.1. vkCreateInstance fails with ERROR_INCOMPATIBLE_DRIVER |
| Native NVIDIA with private EGL | 0 | One device, Quadro RTX 6000, discrete, PCI 10de:1e78, Vulkan 1.4.351, NVIDIA 615.71.10 |
| Chromium hardware | 1 | CPU controls passed. requestAdapter returned null after a Dawn wire instance-cancellation warning |
| Chromium software | 0 | Selected SwiftShader Device (Subzero), vendor google, device 0xc0de, Vulkan, SwiftShader driver 5.0.0, CPU, fallback true |
| Synthetic matching physical metadata | 0 | Reached the requestDevice boundary, with zero real devices and zero submissions |
| Thirteen missing, fallback, redacted and inconsistent classification controls | 1 each | See controls-final.txt and the per-case log and exit files |

The software run submitted once, waited for the queue, mapped 264 bytes,
then unmapped and reported clean validation. Staging rows at 0 and 256
were both `112233ff112233ff`. Offset 4 / span 24 / pitch 12 produced
`a5a5a5a5112233ff112233ffa5a5a5a5112233ff112233ffa5a5a5a5a5a5a5a5`.
GNU sha256sum reproduced the active and full guarded digests in
independent-readback.sha256 from the returned bytes. Each short pitch 7,
destination span 19 and source length 263 preserved all 32 A5 bytes. The
separate CPU second row was `8081828384858687` and reached bytes [16,24).
Hardware produced only the CPU control bytes. Hardware queue completion,
mapping, unmapping, validation and readback are blocked at adapter selection.
The native probe enumerated its only physical device and supplies no GPU pixel evidence.

The host has the NVIDIA 615.71.10 kernel module and the matching vendor
libraries. The Debian 12 SDK supplied the pinned compiler/browser dependencies.
Adding only libegl1:amd64=1.6.0-1 to the search path corrected the ICD's
dynamic dependency on the EGL dispatch library. libglvnd0 was already
installed at 1.6.0-1. Driver UUID 9958d588-f504-5b39-a67b-cbb9d3c6688f,
physical UUID 26f60f6c-ead6-5faf-0253-a959b2e93a2d, PCI bus 89:00.0.

The GPU process command line and early mapped libraries are in gpu-process.log.
The filtered /proc GPU-child environment yielded no matching entries in that
snapshot. The parent launch environment is recorded separately. The Chrome
Vulkan loader trace shows the NVIDIA ICD path and the selected physical device
under ANGLE, Chromium and Dawn. The page's actual hardware request printed
`A valid external Instance reference no longer exists.` and returned null.
This is the callback-cancelled result of Dawn wire shutdown. Its underlying
trigger was not exposed by these logs. Hardware acceptance requires a live
browser WebGPU adapter with verifiable identity on this worker.

Chromium 156.0.8078.108 revision 730482a940ce25ae7cf051320d8340e793acf8b9,
V8 15.6.75.63, Node 24.22.3, Playwright 1.65.1. Wasm SHA-256
fefa70df86899b005d323dc603b82091557acde99d1d25d8430e75d5094096fb.
driver-browser.sha256 identifies both Vulkan loaders, manifests, driver
libraries, EGL, Chromium and SwiftShader. compiler-inputs.sha256 covers the
actual depfile, including the Wasm runtime. No hardware or GPU timings.
The repository has no applicable Wasm address, undefined-behavior or thread
sanitizer profile. Wall/CPU/RSS samples measure complete host processes.

## Replay and evidence

Use the published reference as bundle prerequisite. In that checkout run
`git bundle verify /path/to/candidate.bundle` and
`git fetch /path/to/candidate.bundle HEAD`. Check FETCH_HEAD against the
tested tip above. Use the candidate in an isolated checkout. The private
tool setup is in private-sdk.sh and the journal gives both build and replay
commands. From the candidate checkout root on host 11:

```sh
source /tmp/webgpu-a2de15ed/evidence/host-env.sh
export LD_LIBRARY_PATH="$job/egl/usr/lib/x86_64-linux-gnu:$LD_LIBRARY_PATH"
mkdir -p build
bootstrap/linux-x64/towerc scaffolding/library/graphics/webgpu_rgba8_fixture.tower \
  --jobs 1 --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
  --cc clang-19 --target wasm32-unknown-unknown --depfile build/webgpu_rgba8.d -o build/webgpu_rgba8.wasm
npm ci --prefix playground --ignore-scripts --no-audit --no-fund
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json DEBUG=pw:browser \
  timeout 60 node scaffolding/library/graphics/webgpu_rgba8_run.mjs hardware
VK_DRIVER_FILES="$(dirname "$CHROMIUM")/vk_swiftshader_icd.json" DEBUG=pw:browser \
  timeout 60 node scaffolding/library/graphics/webgpu_rgba8_run.mjs software
bash /tmp/webgpu-a2de15ed/evidence/check-controls.sh
```

final-checks.sh collected both real runs independently. Its completion records
evidence collection. The individual .exit files are the mode verdicts. The
three short diagnostic scripts browser-enable-gpu, browser-developer-only
and browser-blink-info each printed a null adapter. Their zero exits report
successful collection of chrome://gpu, never hardware acceptance.

## Other diagnostics

The starting registered pull succeeded. Fetching history through its partial
local repository initially failed because its upload-pack could not lazy-fetch
e2e23e5aae4218c7a3f77ed065e94663c0770741. A depth-three fetch of the authorized
rendering ref in a fresh local main verified the revision and preserved both
existing checkouts. A final unscoped fetch started retrieving unrelated history.
It was stopped (143), its partial pack removed after exit, and the local refspec
narrowed to the assigned rendering ref. The scoped pull/rebase exited 0.

The first edited Tower build rejected unbraced else-if. The corrected build
and final rebuild passed. An attempted independent hex decode lacked xxd
(exit 127). Perl pack decoded the raw stream. An intermediate hand-typed
two-line checksum manifest had a malformed line. The strict recheck used
the Tower-observed digests, followed by independent comparison against both
literal source expectations. See independent-check.log.
