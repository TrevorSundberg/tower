## Same-window Wayland FIFO resumption across hidden workspaces

Host 4, rendering assignment `c436bcf8-5e49-5639-954c-e2e1ff4ec614`.
The ordinary shaded SDL3/Vulkan window resumed on both the RTX 3060 Laptop
GPU and llvmpipe. A Sway virtual keyboard switched between workspaces 1
and 3 on HEADLESS-1. The game stayed on workspace 1. HEADLESS-1
(1600×1000 at 1×) and HEADLESS-2 (2160×1440 at 1.5×) stayed active at
60 Hz with identical output rectangles, transforms and modes. Each
hidden screencopy matched the empty output byte for byte.

| Device and compositor | Settled hidden intervals at original / resized extent (s) | Successful draws and presents | Independent hidden close |
| --- | --- | ---: | ---: |
| NVIDIA RTX 3060 Laptop, driver 615.71.09, Sway GLES2 on renderD129 | 0.473, 3.077 / 1.076, 0.628 | 407 | 85.4 ms |
| Mesa 22.3.6 llvmpipe, LLVM 15.0.6, Sway Pixman | 0.470, 3.074 / 1.078, 0.625 | 345 | 45.8 ms |

The intervals in the table measure the running game after focus loss
and before any tracer hold. The trace shows zero frame completions
and zero buffer commits during each interval. The long intervals each
included 58 completed SDL waits with a 50 ms timeout. For the screenshot
at reveal, the observer stopped the tracer while its client was in a
ptrace stop. The compositor continued running. Revealing the workspace
first exposed the retained image with no intervening client commit.
After release, the observer held the client again after exactly one new
buffer commit, sampled the output, then released it for continued play.
Screencopy measures compositor output on these headless outputs.
Layer-free runs also switched workspaces with the client running throughout.

In the hardware long cycle, lines 5050–5056 of `gpu-final/wire` show
the pre-attach frame request for callback 87, the DMA-BUF attachment
and the commit on wl_surface@3. Its matching done is at 5080, followed
by the first resumed commit at 5088 and 29 additional commits by the
later checkpoint. In software the corresponding lines are 3055, 3056,
3059, 3083 and 3091 for callback 65 and the shm buffer, with 30
additional commits. The ledger follows individual requests across ID
reuse. Each cycle kept the same PID, SDL window, Sway container 7,
wl_surface@3, xdg_surface@38, xdg_toplevel@35 and swapchain through
reveal. Both captures recorded one Vulkan surface (2), device (4) and
queue (5), family 0. The acquire, two fence waits, draw submission and
present succeeded for every acquired image. The final queue/device
drain preceded resource retirement. The two independent closes
delivered xdg_toplevel.close on the hidden workspace, retired the
owners and exited 0 inside the six-second bound.

Every pixel of the retained image, first new presentation and later
sample matched the signed full-frame CPU shader oracle on each device.
The 720×450 client at (440,275) had packed RGB SHA-256
`a0ce04c99d9aee7c568b552648c864f8dd4ad106484a12f34bc1f1af0e68715c`.
A compositor resize produced a 511×293 client at (544,353), digest
`9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a`.
Two cycles retained the new placement. Returning to the original size
reproduced the initial geometry and pixels. The NVIDIA game used
R8G8B8A8_UNORM, three images and UUID ede38fa85d359c56d65f1daa39181f4c.
The software game used B8G8R8A8_UNORM, five images and UUID
6d65736132322e332e36000000000000.

V switched FIFO to IMMEDIATE and back on NVIDIA. On llvmpipe, V
refused IMMEDIATE, retained the FIFO chain and resumed. A separate
MAILBOX launch accepted FIFO. In an additional control one live
keyboard sent V immediately before hiding the workspace. Software
committed at wire line 1399, received the key and lost keyboard focus
at 1400–1403, reported refusal while hidden and committed again at
1442 after feedback. On NVIDIA the accepted IMMEDIATE mode continued
committing while hidden (61 commits in the sampled interval). A second
V immediately before hiding accepted FIFO. That hidden interval had
zero commits and the subsequent reveal passed the pixel check. Only
the FIFO intervals count toward the callback-withholding result.

**Provenance and controls.** Both manifest receipts verified, including
their sizes. Neither listed separate required members. The 28040b76
source bundle SHA-256 was
`0f743bddbf0018ec650d17340af0a9f4658d2f33c0532a08dea83eeb458f593b`.
Its advertised main c72c4c4a requires a580e70a and contains 1e981e1b.
Rebuilding the predecessor reproduced its ELF byte for byte. Applying
the supplied decoration diff (SHA-256
`94ab6674925a50e2a5c4a773d83d2ffc2883b128af38dee84615cb1fe49b54aa`)
on isolated main produced 6eac590b19cc2b76d07bf3748629c1cb2e7ea596.
All 39 actual depfile paths and blobs matched the specified closure,
with only native_window.tower at 84dfe4e1 and tower_vulkan_window.tower
at aee77684 differing from the predecessor. The tested x86-64 ELF
SHA-256 is `0c8e88cfd342055c3d91c7d42e9900ed7c959f26d9c0f137f692b64136f4607f`.
The 9decab3b archive supplied the authenticated nested package,
SDL 3.2.24, compiler, runtime, shader modules, compositor setup and
CPU oracle. The 28040b76 removed-output acceptance report and
9decab3b ten-checkpoint baseline pixel report replayed byte for byte.

The independent 2×2 CPU fixture from 3dd5f11f over a580e70a passed
17/34/51/255, pitch 12, guards and invalid pitch, span and source.
Both oracle/row module blobs matched that Git ref. The removed-display
and pending-callback present-mode recording tests also matched the
parent's expected output. The shader screencopies use the separate
full-frame CPU oracle. Host 4 used an AMD Ryzen 7 5800H, 8 cores,
16 threads and a 15.36 CPU quota. The build used one Tower compiler
worker, LLVM 19.1.7 and GNU ld. The software reference used two
llvmpipe workers. The close intervals are observed IPC-to-exit
latencies. This qualification introduced no runtime fix, so there is
no code delta for paired performance or sanitizer measurements.

**Tool limits and rejected trials.** The first compositor launch exceeded
the Unix socket path limit. The private runtime directory was given a
short procfs path. The first short-lived virtual keyboard failed to
deliver V. The accepted trials held it long enough for SDL to bind the
seat and checked both its key event and the resulting mode. NVIDIA
exposed no graphics/present queue pair on Pixman. Sway 1.10.1 on
wlroots 0.18.2 with GLES2 on the assigned render node supported NVIDIA
DMA-BUF presentation. The initial hardware harness incorrectly expected
an IMMEDIATE refusal and retained the genuine acceptance in its log.

The bookworm capture library 0.9.18 omits the newer FIFO latest-ready
feature structure from its recording. The hardware capture's strict
validation check exits 1 because layer 1.3.239 warns about the newer
device extension. The frame, ownership, pixel and retirement checks
completed. Separate hardware runs used the same ELF with Debian Vulkan
loader and validation 1.4.363, sync validation enabled, the private
trixie ELF loader and no capture layer. All four reveals, mode switches,
geometry restoration, displayed pixels and independent hidden close
passed without validation diagnostics. An earlier modern-layer run
reported a deprecated settings spelling. The final run used
validate_sync. The packet preserves each result separately. Physical
monitor scanout and reconstruction of the omitted extension from the
legacy capture remain unverified. The manager owns review and publication.
