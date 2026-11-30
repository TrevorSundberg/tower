# Host 4 native Wayland replay

Use a Debian bookworm x86-64 worker with Bash, GNU binutils 2.40, LLVM 19.1.7, the x86-64 libc CRT, libatomic, gcc, procfs, ltrace child tracing and the supplied Git prerequisites. Use a fresh work directory. The three producer archives are identified by SHA-256 in input-manifest.json. The original 8e36aceb bundle is included as worker-source.bundle. The local handoff bundle includes the integrated source and two-line fix. Receipts do not assume access to any private worker cache.

Extract this archive into `$r/evidence` and each producer archive into the corresponding `$r/83`, `$r/8e` or `$r/9d` directory. Define `repo` as a local Tower repository with the public prerequisites. The following commands reconstruct the two executables. Use separate output directory names when re-running capture commands. They reject existing runs.

~~~bash
set -euo pipefail
r=$(realpath "$r")
e="$r/evidence"
(cd "$e"; sha256sum --quiet -c SHA256SUMS)
for d in 83 8e 9d; do (cd "$r/$d"; sha256sum --quiet -c SHA256SUMS); done
mkdir -p "$r"/{route,game,build,tmp,original}
tar xf "$r/9d/input/8434cb41.tar.gz" -C "$r/route"
(cd "$r/route"; sha256sum --quiet -c SHA256SUMS)
tar xf "$r/83/tower-window-linux-x64.tar.gz" -C "$r/game"
(cd "$r/game/Tower shaders"; sha256sum --quiet -c SHA256SUMS)
bash "$r/route/commands/tools.sh" "$r"
bash "$r/route/commands/modern-tools.sh" "$r"
git clone --no-checkout "$repo" "$r/source"
git -C "$r/source" fetch "$e/source.bundle" refs/heads/rendering/native-wayland-decoration-host4
git -C "$r/source" switch -C main 68fa4d34e1961135a5bcef45e9711aa2b37c17d7
git -C "$r/source" diff HEAD^ HEAD --stat
bash "$e/build.sh" "$r"
cp -a "$r/game/Tower shaders" "$r/original/"
git -C "$r/source" switch -C main f07c0e4ef4456ff58da2b79506cff46dd6d216d8
bash "$e/build.sh" "$r"
bash "$e/fixtures.sh" "$r"
~~~

The original and fixed executable SHA-256 values are 12cdd6a286d2bc56d6b0fed5a7dfe9d2d80d986b2e82e96e6ff3c2805a507326 and a91b0fa9763d9e66b2960ac36d0aa6f1c6fae483fee65b92cff3a1ddd8090230. The x86-64 kit contains 40 Tower source inputs and one runtime IR input. build-inputs.tsv and integrated-inputs.tsv identify every blob. The initial link attempt missed the private library search path. Setting LD_LIBRARY_PATH to the extracted bookworm library directory repaired it. The package's own rebuild_window command reproduced both executables independently.

## Offline checks

Copy the evidence before replay to preserve the original logs. audit.sh decodes Vulkan, follows every wl_surface buffer commit, compares full output pixels outside the client with the blank output and checks every client pixel. It exits 1 for diverging logical, buffer or visible client extents or a pixel mismatch. The fixed policy case negotiates server-side mode while displaying zero frame pixels. For the castle, castle_rgb.tower evaluates each pixel against the 7×9 tile pattern in either animation phase. Both 511×293 reference hashes agree with the retained Wayland producer's predecessor-captures.txt.

~~~bash
for d in fixed-default fixed-borderless fixed-castle castle-borderless-fixed forced policy raw-fixed; do
  bash "$e/audit.sh" "$r" "$d"
done
for d in default borderless castle-original castle-borderless-original raw-original; do
  rc=0
  bash "$e/audit.sh" "$r" "$d" || rc=$?
  test "$rc" = 1
  test "$(wc -l <"$e/$d/audit.tsv")" = 11
done
for d in raw-original raw-fixed; do bash "$e/check-buffers.sh" "$r" "$d"; done
bash "$e/check-measured-pixels.sh" "$r"
export PATH="$r/sys/usr/bin:$PATH" LD_LIBRARY_PATH="$r/sys/usr/lib/x86_64-linux-gnu" TMPDIR="$r/tmp"
bash "$r/83/commands/audit.sh" >"$r/x11-replayed"
cmp "$r/x11-replayed" "$r/83/phase-audit.log"
~~~

Each capture has the full compositor screenshots, blank screen, output inventory, Sway configuration/IPC results, SDL getter and event logs, complete client Wayland wire log, Vulkan trace, process exit and per-phase line offsets. The present ordinal in audit.tsv joins the buffer commit and the verified ordered present ledger by extent. The gfxr byte counts are separately available in phases. Raw buffer snapshots include rendered and zero slots, stride padding and a Sway mapping with the same inode as the client's file descriptor. The source comparison uses the retained Tower sampler. Compositor-local coordinates serve only to crop its own output. All game instances render on HEADLESS-1 without moving or removing either output.

## Live commands

~~~bash
bash "$e/live.sh" "$r" replay-default open_fragment
bash "$e/live.sh" "$r" replay-borderless open_fragment --undecorated
bash "$e/live.sh" "$r" replay-castle open
bash "$e/live.sh" "$r" replay-castle-borderless open --undecorated
SWAY_CONFIG="$e/forced.conf" bash "$e/live.sh" "$r" replay-forced open_fragment --present-mode 1
WINDOW_APP="$r/original/Tower shaders" bash "$e/live-buffers.sh" "$r" replay-original open_fragment
bash "$e/live-buffers.sh" "$r" replay-fixed open_fragment
SWAY_CONFIG="$e/forced.conf" bash "$e/measure.sh" "$r" replay-timing warm-original warm-game 1-original 1-game 2-game 2-original 3-original 3-game
bash "$e/san-live.sh" "$r" replay-normal-timing warm-original warm-game 1-original 1-game 2-game 2-original 3-original 3-game
bash "$e/sanitize.sh" "$r"
ASAN_OPTIONS=detect_leaks=1 bash "$e/san-live.sh" "$r" replay-lsan asan
~~~

For the last command, expect exit 1 on this host and examine the leak report. ASAN_OPTIONS=detect_leaks=0 completed. Use TSAN_OPTIONS=halt_on_error=0:exitcode=66 and the tsan executable to reproduce the threaded control. Startup can fail before main. The retained status file distinguishes aborts from a completed application reporting a Mesa driver race. Timings exclude tracing and layers. The normal-timing and sanitizer runs use san-live.sh for normal-frame geometry. The fixed-frame timing control uses measure.sh. The harness selects the castle when the sample name begins with castle.

The original fixed-policy control with the compositor running is exact-forced-running.
The exact-forced attempt additionally stopped the compositor to copy shared buffers
during MAILBOX presentation. Acquisition then returned VK_NOT_READY and the game
exited 1 before B. Use live-original.sh for the uninterrupted control. For a
title-strip pixel count, run check-titles.sh with the same arguments as audit.sh.
