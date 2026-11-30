## Editable Win64 window shader package on slot 11

The acceptance run used the extracted tower-shader-demo-win64.zip on the
existing slot 11 Quadro RTX 6000 desktop. The PE loaded a vertex and fragment
module, presented the expected image at both client sizes, and preserved the
resized decorated window across a real Alt+Return. Rebuilding only the vertex
stage changed the image to the independently specified half triangle at both
sizes. Both processes exited 0 following a normal window close.

### Inputs and build identity

The three registered receipts and five required members passed SHA-256 checks.
Their sizes, versions and digests are in inputs/manifest.json. The castle PE
from e711e3be has SHA-256 bc6d1d6c7d57dd64fc539ecf9d86d6accaea8b75c75df39ac871e2a921740fa1.
The tested build used its retained source baseline 2f47f9a7 on an isolated
local main. The full manager commit 31ff2274 was unavailable here. We overlaid
the a031354d closure from the 3de329a6 package, checked all 39 paths against
e/window-inputs.git from that receipt and reverse-checked the supplied
31ff2274 patch against the two Windows files. The resulting build commit is
d952c17a164a3a59b7b9bad68c4971439cf317d1 and its tree is
b7ed3db2ddb049d0aba06b1db7e2e78858cc38f7. The package-only change is
303898d2f2beb3991939a7c422e14440da29f164. Review that commit for the launcher,
Linux rebuild command and user guide on the integrated branch. The preceding
reconstruction commit exists for source provenance.

The stock x86-64 Linux compiler ELF (7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896)
and its pinned resources passed the bootstrap manifest. The reviewed
build_vulkan_window_win64.sh called it with one job, --emit exe and target
x86_64-w64-windows-gnu, using LLD 19.1.7 and the retained Win64 inputs. The
compiler produced AMD64 PE32+ SHA-256
e6bf7bec26d256c74960a6a74550eb81e1638c3e78fcbbd5682eff84ea9cb493.
The PE imports KERNEL32.dll, msvcrt.dll, SDL3.dll and vulkan-1.dll. SDL3.dll
matches the castle package. The entire PE build repeated byte-for-byte from
inputs/pe-build-files.tar.gz with the SDL DLL and notice from the zip and
the same host tools. The raw depfile, input hashes, stock manifest, ELF
headers, PE headers and imports are in inputs/ and logs/.

The ordinary shader driver is the ELF from 0fd50fe9 at Tower
4208fcb653ae5131cd5504587c4d00df0613f27d, SHA-256
b47847b7bae8ce260173a269ba4a1000ab96ab870e8aedef7efcaa5307eccb71.
Both editable stages compiled on x86-64 Linux. Both outputs compared equal
to both registered Linux kits. The zip carries the Linux driver, tools,
runtime resources, libraries and notices. Its Windows launcher reads the two
byte counts and hashes emitted by the rebuild step and passes them to the
existing --shaders entry. It forwards the user's remaining flags. Every
manifest entry passed again after extraction into Final extract/Tower shader
demo. The SHA-256 of the 53,982,217-byte zip is
178828e28fb22dddda54c325fc3a5777c5ad52bbb68dff9d888c8b88439126b4.

### Device and observed output

SDL selected its Windows backend. Wine 8.0 mapped the Win32 Vulkan surface
to Xlib on TigerVNC/Openbox. Adapter 0 was the physical Quadro RTX 6000,
UUID 26f60f6cead65faf0253a959b2e93a2d, NVIDIA 615.71.10. Graphics and
presentation both used family 0. All traced chains used BGRA8 UNORM and
FIFO. The captures crop the mapped client out of the root framebuffer using
its measured absolute geometry. The Tower CPU oracle bytes come from the
0fd50fe9 retained/5117 data.

| Stage pair | 720×450 client | 511×293 client | Vulkan trace |
| --- | --- | --- | --- |
| Original | 324,000 RGB pixels equal | 149,723 equal | 350 draws and successful presentations, 4 chains |
| Half-triangle vertex edit | 324,000 RGB pixels equal | 149,723 equal | 141 draws and successful presentations, 2 chains |

The shader modules extracted from both GFXReconstruct traces compare exactly
to their references. Original vertex has 856 bytes and SHA-256
3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7. Edited
vertex is a31ef9c1cebecc53523a73d47da3e781160614feb41f3671b7409c3c2830b6bd.
Fragment has 532 bytes and is
a0ab209b07aea7bf3569695e5d017a6814f26bbba7c16d191749c1d4bf12b0ad.
The original and edited window PIDs mapped the same extracted PE and SDL DLL.
The traces include 491 successful queue submissions and 982 successful fence
waits. Each created swapchain has a corresponding destruction.

Alt+Return entered 1440×900 desktop fullscreen and restored the 511×293
client at (125,105) with its original frame extents. The restored pixels
compared equal. The WM minimize request took effect. WM_STATE was Iconic,
_NET_WM_STATE contained HIDDEN, and X reported IsUnMapped. After activation
the client was Normal, viewable, and again matched all 149,723 pixels.

Launching the extracted .cmd under Wine cmd.exe from Z:\tmp with --frames 120
reported 120 presentations and exited 0. A missing vertex returned 1 with
"Cannot open control SPIR-V". A changed expected fragment hash returned 1
with "Unrecognized control shader digest". Neither produced a first-frame
message. The existing decorated, undecorated, desktop and exclusive controls
are forwarded. The detailed four-mode Wine matrix belongs to e711e3be.

### Measurement and limitations

Slot 11 had a Xeon E5-2699 v4, 88 logical CPUs in affinity, CPU quota 10.56,
one active game at a time and no forced affinity. The one-job stock PE build
took 2.05 s wall, 1.86 s user, 0.19 s system and 156272 KiB max RSS. After
the pixel checks, two warm order-balanced direct and launcher samples at
6 and 120 frames used identical output. At 120 frames direct process wall
times were 4.29 and 3.29 s. Launcher times were 3.62 and 3.68 s. GNU time
on a Wine cmd parent accounts CPU and RSS differently from direct wine64.
The launcher RSS does not measure the PE working set. Raw wall, CPU, max RSS,
warmup and exact stdout are retained. No throughput or allocation improvement
is inferred. There was no shader compiler, renderer, allocator or worker
implementation change.

The first Linux-to-Wine cmd invocation embedded literal quotes inside one
argument. Wine rejected it. Passing call, the batch path and flags as separate
host arguments reached the batch. The first launcher returned 1 at its pushd
line under Wine. Using "%~dp0." with a separate errorlevel check passed, and
the zip was regenerated before acceptance. Checksum verification used
Python's installed JSON reader after the jq and python command names were
unavailable; ZIP handling used the standard library.

Physical Windows/WDDM, its desktop compositor, monitor timing and scanout
remain open. The trace observes Vulkan on the Wine host side. The archived
pixel comparisons cover RGB on this display. The separate retained controls
supply wider mode and sanitization history. This packaging run did not add
new sanitizer or driver-internal allocation coverage.
