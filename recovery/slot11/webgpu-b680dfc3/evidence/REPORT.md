# WebGPU worker 11 · draw-tower-rgba8/v1

**SwiftShader passed. Hardware remains open.** Chromium 156.0.8078.108 fulfilled one WebGPU submission and a 264-byte read mapping on the explicitly requested software adapter. Both mapped rows and the complete guarded destination matched. The hardware request returned no adapter.

## Candidate and provenance

Assignment b680dfc3-caa3-4c42-a76e-a560d54f12c3. Local commit `9560c6599553e0037d909ad9b50505d9e03c5694` has sole parent `a580e70af42e67d5309c4121737fa9e21652a9dd`. The four files under `scaffolding/library/graphics/webgpu_rgba8*` contain the Tower implementation, Tower fixture, WebGPU transport and Chromium replay entry. The registered checkout retained its existing local main `62323bbe30d9674495563e7396a5f8bc22745151`. Work used a separate local main. The manager can import `candidate.bundle` into a checkout containing the parent with `git fetch /absolute/path/to/candidate.bundle refs/heads/main` and review `git show FETCH_HEAD`. The worker made no remote publication.

The supplied 2×2 layout and digest are the oracle for this run. Case-insensitive Git content searches for `rgba8|f02bfdb4|draw-tower-rgba8` returned exit 1 on the supplied base and on advertised Tower rendering tip `87952f72950d8168fc29449d9f0e0bc516e4a7a7`. The latter tree contained only indexed-indirect sources in its graphics directory. Source provenance for the original CPU fixture remains open pending an authorized ref, paths and hashes. The new CPU controls are part of this candidate. Draw revision and Vulkan results belong to the manager's cross-backend contract and were unavailable to this job.

## Readback contract and result

Tower requests one 2×2 2D linear `rgba8unorm` texture with one sample, COPY_SRC and RENDER_ATTACHMENT, and a 264-byte MAP_READ | COPY_DST buffer. The only render pass clears to (17/255, 34/255, 51/255, 1) and stores. Its encoder then copies the same texture into that buffer with a 256-byte row pitch. The browser retains the texture, view and staging object across the single submit, queue completion, mapping and Tower checks. It unmaps before resource destruction. The synchronous Wasm runner starts a new guest for each phase. The host copies the mapped bytes into the readback guest while its source range is valid. Tower validates both source rows before repacking and computes the digest over the repacked active rows.

| Observation | Expected | Observed, software |
| --- | --- | --- |
| Queue submissions / completion | 1 / fulfilled | 1 / fulfilled |
| Map, unmap and validation | 264 bytes, unmapped, clean | 264 bytes, unmapped, clean |
| Staging [0,8) | 112233ff112233ff | 112233ff112233ff |
| Staging [256,264) | 112233ff112233ff | 112233ff112233ff |
| Active SHA-256 | f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88 | f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88 |

The 32-byte destination has offset 4, span 24 and pitch 12. In the following display, vertical bars bound the two active rows.

```text
before  a5a5a5a5 | a5a5a5a5a5a5a5a5 | a5a5a5a5 | a5a5a5a5a5a5a5a5 | a5a5a5a5a5a5a5a5
after   a5a5a5a5 | 112233ff112233ff | a5a5a5a5 | 112233ff112233ff | a5a5a5a5a5a5a5a5
```

CPU controls used first row `112233ff112233ff` and second row `8081828384858687`. The second marker reached [16,24). Destination pitch 7, destination length 19 and source length 263 were each tested independently against a full 32-byte snapshot. Each returned false and preserved every A5 byte. The raw browser stream, decoded guarded buffers, active bytes and independent GNU sha256sum result are included.

## Adapter and host

WebGPU reported vendor `google`, architecture `swiftshader`, device `0xc0de`, description `SwiftShader Device (Subzero)`, backend `vulkan`, driver `SwiftShader driver 5.0.0`, type `CPU` and `isFallbackAdapter=true`. The same invocation recorded the Chromium revision, V8 version, complete launch arguments and CDP GPU information in software-final.log.

The hardware attempt set the NVIDIA Vulkan ICD explicitly. The host reported Quadro RTX 6000, PCI 89:00.0 and NVIDIA 615.71.10. Chromium's GPU process reported missing VK_KHR_surface and VK_KHR_xcb_surface, and requestAdapter returned null. The independent vulkaninfo probe could not resolve vkCreateInstance through the NVIDIA ICD, ending with ERROR_INCOMPATIBLE_DRIVER. Hardware execution requires a working device and ICD visible to the browser process. An on-device pixel check and any hardware timings remain outstanding.

## Replay

From the candidate repository root on Linux x64, supply LLVM 19, clang-19, Node and Chromium. Build with the repository bootstrap, its normal Wasm linker and explicit repository grammars. The replay loads the compiled bytes through the existing playground executeWasm and the lockfile's Playwright. It intercepts only the localhost fixture URL and modules. Set CHROMIUM to the Chromium executable and VK_DRIVER_FILES to the matching installed ICD manifest.

```sh
mkdir -p build
bootstrap/linux-x64/towerc scaffolding/library/graphics/webgpu_rgba8_fixture.tower \
  --jobs 1 --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
  --cc clang-19 --target wasm32-unknown-unknown --depfile build/webgpu_rgba8.d -o build/webgpu_rgba8.wasm
(cd playground && npm ci --ignore-scripts --no-audit --no-fund)
VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json DEBUG=pw:browser \
  timeout 60 node scaffolding/library/graphics/webgpu_rgba8_run.mjs hardware
VK_DRIVER_FILES="$(dirname "$CHROMIUM")/vk_swiftshader_icd.json" DEBUG=pw:browser \
  timeout 60 node scaffolding/library/graphics/webgpu_rgba8_run.mjs software
```

The worker extracted Debian packages into a private prefix. Exact package versions, packages' SHA-256 digests and host variables are included. The checked bootstrap manifest verified in full. Locked tools included LLVM/Clang 19.1.7, Node 24.22.3 and Playwright 1.65.1. The depfile and inputs.sha256 record the source and runtime actually used. The sample counts and resource measurements in build-stats-1/4 cover one warm compile each. One- and four-job builds produced identical Wasm bytes, SHA-256 `73a492a045156754cd4dfd796deb9df510b2d5d4eaf1a733d0af642950eb0f87`. The base lacked this entry point for a before/after comparison. The guest is single-owner and the repository has no supported Wasm ASan/UBSan/TSan profile for this path. Browser validation, byte checks and CPU controls are the execution coverage.

## Attempts and exits

| Attempt | Exit | Evidence |
| --- | ---: | --- |
| Registered git pull --rebase | 0 | Main already up to date, one pre-existing local commit |
| Initial compiler/browser dependency probes | loader failures | Missing libLLVM.so.19.1, then private Chromium needed the pulseaudio directory on LD_LIBRARY_PATH |
| Private Debian extraction and locked npm ci | 0 | apt.log, npm.log, host-env.sh |
| First fixture build | 1 | build-1.log. The Tower grammar reserves the identifier `expected` |
| Renamed the local to `wanted` and rebuilt | 0 | build-2.log |
| First browser launch, hardware requested | 1 | hardware-1.log. Browser.getBrowserCommandLine required --enable-automation, before the fixture ran |
| Corrected launch, hardware requested | 1 | hardware-2.log. CPU controls passed, browser returned no adapter |
| Native Vulkan diagnostic | 1 | vulkaninfo.log |
| Forced SwiftShader replay | 0 | software-1.log |
| Replay after improving device-loss and validation error reporting | 0 | software-2.log |
| First commit attempt | 128 | New local clone lacked Git author identity. Reused the registered repo's existing identity locally |
| Local commit, pull/rebase, bundle verification and git diff --check | 0 | commit.txt, git-inputs.txt, bundle-verify.txt |
| Rebuild and forced SwiftShader replay at frozen commit | 0 | build-final.log, software-final.log |
| Four-job build and byte comparison to one job | 0 | build-jobs4.log, inputs.sha256 |
| Independent digest from the observed destination ranges | 0 | active-verified.txt |

The original launch used replay.mjs with the same arguments as the committed replay entry. Hardware-1 predates addition of --enable-automation. The native diagnosis ran `VK_DRIVER_FILES=/etc/vulkan/icd.d/nvidia_icd.json VK_LOADER_DEBUG=error,warn ../sys/usr/bin/vulkaninfo --summary` from the worker's candidate checkout. Disk availability was 94 GiB before setup and 93 GiB with private tools installed.

The normative texture usage, mapping, and byte layout are specified in the [WebGPU specification](https://www.w3.org/TR/2026/CRD-webgpu-20261116/).
