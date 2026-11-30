## Win64 focused V on the integrated SDL window

Host 2 qualification 8e36aceb. The acceptance check was a focused key event
in the packaged Win64 window, followed by successful presentation on each
requested, advertised swapchain mode. For a refused mode the window must
report the refusal and continue presenting on its existing chain.

All three producer archives and 20 required members passed size and SHA-256
checks. The 38f34f96 bundle fast-forwarded public a580e70a to 9e44cd22.
The supplied gzip and full-index patch passed their digests before
`git apply --index`. Local source commit
`0496641914a6af19a6b7ec4ad79e298bcab8516c` reconstructs the window
closure identified for desktop 9157b967. The desktop commit object was
unavailable here. Of 41 Linux kit window inputs, 39 matched unchanged.
The other two matched the supplied integrated Git blobs before building.

| Input | Git blob |
| --- | --- |
| Window | `182cf59fc08d4138c207c48eefa018d8c2c67edb` |
| Shader pipeline | `dbf7d736d97817a46aadc5f9953a4ac5ac87651b` |
| Swapchain | `41259a75b8e84a1dc227f29a10a82ee133e93c01` |
| Recording fixture | `fdee09e467c3bb977f7411eb54b974b632864f62` |
| Win64 entry from bb3ab970 | `cd96d8f481730e1a145f5c2f224cd1e7cceccda5` |

The bb3ab970 compiler, import libraries and link recipe built the AMD64 PE
with one job, LLVM 19 and a zero PE timestamp. The SDL3 3.4.20 DLL and CMD
launcher came from the verified 7595ed75 ZIP. Both shader sources and SPIR-V
modules came from 38f34f96. The package manifest passed after fresh
extraction. A clean second build and the evidence-only rebuild reproduced
PE SHA-256 `be3ed9ba1d516c57e4e1f6a4f37f719c661541127f1e558b8c46c62ee54b27f5`
(Git blob `f5e7f9ff9d6f5f28d7af49f1e006ebc5d521b755`).
Portable ZIP SHA-256 is
`37803be73233a8791720f00a154ff945c389f0ac42c6e9685fe92b87ed93a1b9`.

The executable reported SDL video driver `windows` and
`VK_KHR_win32_surface`. Wine 8.0 mapped the loader to libvulkan 1.3.239 and
an Xlib surface on the existing 1440 × 900 TigerVNC/Openbox desktop.
The selected physical device was NVIDIA GeForce RTX 3060, 10de:2504,
UUID 4c279005-76da-6475-d3ee-6f88f8a0699a, proprietary driver 615.71.09.
The evidence includes hashes of the mapped PE, SDL, Windows loader,
winevulkan, host loader, capture layer and NVIDIA DSOs. This was one active
window on a Ryzen 5 3600 with 12 logical CPUs and an 11.52-core quota.

GFXReconstruct 0.9.18 captured the driver-facing creation parameters,
acquisition, draw, two fence waits, submission and presentation. One
instance (19), physical device (20), surface (21), device (22) and shared
family-0 graphics/present queue (23) served all six generations. The sample
reported surface modes 2, 0 and 1000361000. The converter gave no symbolic
name for the third value. This test selected the two named core modes.

| Focused action | Client pixels | Chain | Creation mode | Successful presents |
| --- | --- | ---: | --- | ---: |
| Launch | 720 × 450 | 29 | FIFO | 84 |
| Hold V, release V | 720 × 450 | 38 | IMMEDIATE | 267 |
| Press V again | 720 × 450 | 46 | FIFO | 53 |
| Resize | 511 × 293 | 54 | FIFO | 68 |
| Alt+Enter | 1440 × 900 | 63 | FIFO | 103 |
| Alt+Enter again | 511 × 293 | 72 | FIFO | 123 |

All 698 presents matched the acquired image and chain. Each generation
completed its final present, waited device idle, destroyed its fence and
views, then destroyed its swapchain. Device, surface and instance retired
in order. Each of seven client captures matched all packed RGB bytes from
the retained Tower CPU oracle. Before fullscreen and after restore the
measured client origin was (126, 100), the extent was 511 × 293, and the
left/right/top/bottom frame insets were 1/1/20/5.

A second focused run recorded capture byte offsets before and after each
input while flushing the capture. Decoding those prefixes showed 156
successful presents on the IMMEDIATE chain while V was held past the
660 ms repeat delay. After key-up the same chain had 221. The next press
created FIFO and the run finished with 330 successful presents across
three chains. The extracted launcher also completed a layer-free hold,
release, second press and close with mode logs 2, 0, 2 and exit 0. A
separate layer-free bounded replay presented 120 frames and exited 0.

**Refusal coverage.** The RTX driver advertised IMMEDIATE throughout.
A separate qualification PE returned the enumerated list to the application
with IMMEDIATE filtered out. The trace retained the driver's true list.
One V hold produced one `refused_present_mode=0` and one
`retained_present_mode=2`. Chain 29 completed 274 FIFO presents, including
233 after the refusal query, without recreation. The recorder stayed
outside the portable ZIP. The original display-free Tower fixture also
passed on the integrated sources. Re-decoding the supplied 38f34f96
Linux Wayland/llvmpipe trace reproduced one FIFO chain, 100 presents
and 68 after a real enumeration that lacked IMMEDIATE.

The evidence packet contains `commands/build.sh`, `package.sh`,
`observe.sh`, `key-phases.sh` and `analyze.sh`, the raw captures and
focused-input checkpoints, and owner instructions. Setup failures were
retained. The Debian wineserver launcher used an absolute system path, a
single-string CMD invocation misquoted the filename, the headless loader
needed EGL, and the native fixture link needed GBM. A private wineserver64
link, separate CMD arguments and private Debian libraries resolved these.
The first offline identity filter used a reserved jq identifier and was
corrected before replay. The standalone display-enabled vulkaninfo probe
failed with X11 BadMatch. The selected adapter and live surface were
verified through the sample and mapped Vulkan trace.

Native Windows/WDDM input and presentation, and physical scanout, tearing
and latency, remain open. This qualification introduces no new shipping
VSync logic and makes no performance comparison.
