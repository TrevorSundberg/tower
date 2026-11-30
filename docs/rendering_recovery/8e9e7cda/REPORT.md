# Four timed screenshots on the host 4 Wayland output

Four live grim captures added four VK_SUBOPTIMAL_KHR presents and four same-size swapchain replacements in **each** output schedule. The two quiet controls returned VK_SUCCESS for every present. The original host 4 trace had 35 live captures and 35 same-size replacements. Its executable, SDL, driver, trace tools and pixel reference all matched these runs.

## Acceptance and experimental conditions

The acceptance check was a matched quiet/capture pair at fixed 640×400 and a second pair at 640×400 → 912×517 → 640×400. Each needed actual Vulkan results, corresponding Wayland buffer generations, a known capture count, current framebuffer evidence at the live capture points and a clean separation between those captures and desktop restoration.

The assigned checkout was 9caf0585f91f74d2e7cd8b23f7fbe879e3b6f7b7. The manifest listed one input, with an empty required-member map. Its 400,421 bytes matched SHA-256 7a28c263521da1af2691145363c10ceae6ab8cb490fe5ba4c51c22f18ae31b69. All 32 indexed members, all 139 in sealed-4e8fb7ab.tar.gz and all 57 in its prior archive passed checksum checks. Decoding the original GFXR reproduced its WSI JSONL byte for byte. The original source-derived pixel and restoration verifier also passed. The historical 240-frame exclusive-mode run had one live capture and lacked recorded WSI results. The four runs below use desktop fullscreen.

The package source was b111f81d2c38e57f621a60f6930fabac9701998e. The public archive from the assigned checkout had Git blob 7a6356399ec622befa5807fa984ffeb7bab8bea4 and SHA-256 811fca8f1d3d118c1fd9646460ae22fcb64358e4298e7297cff8aa1a99b4114d. All 16 package hashes passed. Each live executable matched 260958436e72cd134dfe1b92147870cab855ea1d6a375d270286f2f548dbe664 and the mapped, packaged SDL 3.2.24 matched a7bbfbb34f3218004388f3a70b8e8c4b6132e55d8debc064ccf44512a9618cbf. See the maps and live hashes under each run.

Both /dev/dri/card2 and /dev/dri/renderD129 opened read/write. Sway 1.10.1-2 and wlroots 0.18.2-3 created a private 60 Hz, scale-1, normal-transform HEADLESS-1 through NVIDIA GBM and GLES2 on renderD129. The application's discrete Vulkan device 0 was GeForce RTX 3060 Laptop GPU, PCI 01:00.0, UUID ede38fa85d359c56d65f1daa39181f4c, NVIDIA 615.71.09. Graphics and present both used family 0. Each chain used RGBA8 UNORM, three images and FIFO. Debian bookworm supplied swaymsg 1.7-6, grim 1.4.0+ds-2, Vulkan loader 1.3.239.0-1, GFXReconstruct 0.9.18+dfsg-1 and Netpbm 11.01.00-2. All 64 trixie and 31 bookworm downloaded package checksums matched the original run's inventories. Extraction used private directories.

The four runs executed serially under the host 4 timing lock, in fixed quiet, fixed capture, resize capture, resize quiet order. Each started a new Sway, game, runtime directory and cache. Each ran the released launcher with `--desktop --frames 1080`, GFXReconstruct and client Wayland tracing. The Ryzen 7 5800H had 16 logical CPUs and a 15.36-CPU cgroup quota. The app used one outstanding frame at a time. Pre-run GPU samples recorded 0, 0, 2 and 0 percent utilization, each with 16 MiB used. The host was shared. Other CPU activity, including brief offline evidence inspection, was uncontrolled.

The original trace issued its two mode commands 1,895 and 3,459 ms after launch. Both resize runs targeted those same offsets on an absolute schedule. Observer pre-command marks were 1,901 / 3,463 ms quiet and 1,901 / 3,465 ms capture. All four command replies succeeded. Fixed runs sampled the output at the corresponding deadlines. Every run also sampled output and tree state at the same four observation windows. Capture runs called grim exactly once each at targets 650, 2,490, 4,250 and 5,900 ms. Quiet runs made zero in-game screencopy requests. In every run the other two grim invocations occurred before launching the game and after reaping it.

## Results

Each row includes one 720×450 mapping frame followed by 1,080 fullscreen frames. Frame 0 is the mapping frame. “Same size” counts replacements with unchanged extent. The creation count includes the initial swapchain.

| Run | Live shots | VK_SUCCESS / VK_SUBOPTIMAL_KHR presents | Chains / same size | Wayland buffers | Feedback completions (existing-object updates) | First to last buffer commit |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Fixed quiet | 0 | 1,081 / 0 | 2 / 0 | 6 | 5 (0) | 17,352.660 ms |
| Fixed capture | 4 | 1,077 / 4 | 6 / 4 | 18 | 13 (4) | 17,378.248 ms |
| Resize quiet | 0 | 1,081 / 0 | 4 / 0 | 12 | 7 (0) | 17,298.204 ms |
| Resize capture | 4 | 1,077 / 4 | 8 / 4 | 24 | 15 (4) | 17,399.073 ms |

All 4,324 acquisitions returned VK_SUCCESS. Every present's image index and swapchain agreed with its acquisition. Each non-null client attachment and commit matched that frame's Vulkan generation, extent and slot. All created chains were destroyed in order. The 20 creations succeeded across one persistent xdg toplevel and one drawing surface per run. Every extent-changing creation followed a successful present. Neither acquire nor present returned OUT_OF_DATE or TIMEOUT. In resize quiet, fullscreen frame counts at the three successive sizes were 116 / 96 / 868. In resize capture they were 115 / 96 / 869. The retained original had 114 / 96 / 870, with 12 / 11 / 12 suboptimal presents.

Each live capture added one render-lock acquire/release pair. Sway disabled and resumed its scene direct-scanout path each time. All runs also had the two empty-desktop lock pairs. The scene enabled and disabled direct scanout once each in fixed quiet, five times each in fixed capture, three times each in resize quiet and seven times each in resize capture. The quiet resize mode switches interrupted the scene path without an in-game screencopy lock or suboptimal present.

On all eight suboptimal frames the driver received another DMA-BUF feedback completion on an existing per-surface object between buffer attach and commit. Those were the only eight such intervals. Each was the first game buffer commit after grim reported ready, and the next frame used a new chain at the same extent. All other feedback completions initialized newly requested objects. The last acknowledged configure serial was 9 on all fixed triggers and 9 / 15 / 21 / 21 on the resize triggers. The reported format table size (12,096 bytes), tranche format array length (1,512 bytes) and flags (0) were constant. The logs do not carry all array contents or the driver's internal classification rule.

## Timing and framebuffer checks

The following medians compare the intervals from each triggering client buffer commit to the next commit. The quiet control uses the same four fullscreen frame numbers in its corresponding run. paired.tsv carries the eight individual comparisons, lock/unlock times, screenshot latencies and feedback timings. intervals.tsv includes every adjacent commit, including true size changes.

| Schedule | Trigger frames | Quiet median at those frames | Capture median at those frames | Median reused-chain interval, quiet / capture |
| --- | --- | ---: | ---: | ---: |
| Fixed | 40, 153, 261, 362 | 15.535 ms | 29.344 ms | 16.086 / 16.097 ms |
| Resize | 40, 152, 260, 361 | 15.567 ms | 29.850 ms | 16.051 / 16.248 ms |

Across the full run the capture commit span exceeded quiet by 25.588 ms fixed and 100.869 ms resize. Each condition has one run. These spans include FIFO waits, compositor work and host scheduling. The measurements cover this virtual output. The retained 35-capture trace had a 24.060 ms median same-size replacement interval and 16.043 ms reused-chain median.

All eight complete decoded live framebuffers matched the independently reconstructed, previously sealed pixel references. Both capture runs showed the expected background sequence #209fbf, #df6020, #209fbf, #df6020 around the white castle. Each 640×400 image contained 25,688 white castle pixels and the 912×517 image contained 43,928. The eight comparisons checked 2,263,504 RGB pixels. The game was the visible, focused fullscreen client at each time. Each screencopy request and ready event was bracketed by advancing buffer commits. The Vulkan clear and extent of the last frame before the request, intervening frames and the first after ready matched the actual pixels. Adjacent observations changed color, and the resized capture changed dimensions. The display can repeat a color across adjacent frames, so there is no unique single-frame pixel ID. The two freshness.tsv files retain times, frame numbers and complete decoded-image hashes. Quiet-run freshness evidence consists of the submitted clear colors and advancing commits. Its in-game framebuffer was deliberately unobserved.

All four games, observers and compositors exited 0. The final desktop image was byte-identical to the pre-launch image and the sealed empty desktop. The final output JSON matched pre-launch, and each workspace was empty again. The prior traced compositor had exited 139 after restoration. This test used one SIGTERM followed by a wait and observed no such exit.

The headless compositor logged “Failed to get backend DRM FD” 3 / 7 times in fixed quiet / capture and 5 / 9 in resize quiet / capture. It also logged the unavailable DRM lease backend, inability to raise scheduling priority and GLES2 shader cache messages. GFXReconstruct warned about omitted pNext structure type 1000361000, as in the retained trace. The analysis uses recorded WSI returns and observed compositor pixels. Replay fidelity, physical scanout and the driver's internal reason remain open. No separate SDL event trace was needed to account for the measured replacements. This review produced no production change.

## Rechecking

Extract this packet under a fresh scratch directory named `out` beneath a path held in shell variable `b` (use its absolute path). The following commands reconstruct the three input levels and the tools used for offline verification. They require the assigned Tower Git revision and the recorded Debian packages. The two tool checksum comparisons detect version drift.

```sh
set -eu
(cd "$b/out" && sha256sum -c SHA256SUMS)
mkdir -p "$b"/{packet,prior,old,offline,book,modern,downloads/{modern,book,lists/partial,cache}}
tar -xzf "$b/out/input-f1e252b4.tar.gz" -C "$b/packet"
tar -xzf "$b/packet/sealed-4e8fb7ab.tar.gz" -C "$b/prior"
tar -xzf "$b/prior/input-5a68eddc.tar.gz" -C "$b/old"
for level in packet prior old; do (cd "$b/$level" && sha256sum -c SHA256SUMS); done
bash "$b/out/restore-tools.sh" "$b"
for suite in modern book; do cmp "$b/out/$suite-debs.sha256" "$b/prior/$suite-debs.sha256"; done
bash "$b/out/verify-original-pixels.sh" "$b"
bash "$b/out/analyze.sh" "$b"
bash "$b/out/compare.sh" "$b"
for e in "$b"/out/{fixed,resize}-{quiet,capture}; do awk -f "$b/out/feedback.awk" "$e/game.stderr"; done
```

For a fresh live series prepare a separate scratch root with restored tools, an `external` directory, and a fresh `out` containing run.sh and sway.conf. Extract the public package into `$b/Relocated castle` and check its SHA256SUMS there. Use the launch environment and ordering below on the identified hardware. Each invocation creates its own previously absent run directory and private runtime socket. The decoded WSI, clear values and raw Wayland/compositor logs for this series accompany the four GFXR files. Every chains.tsv row lists generation, chain, width, height, present count, success count, suboptimal count, last present result and next transition.

```sh
flock -w 180 /tmp/tower-host4-timing.lock bash -ec '
  for name in fixed-quiet fixed-capture resize-capture resize-quiet; do
    bash "$1/out/run.sh" "$1" "$name"
  done
' _ "$b"
```
