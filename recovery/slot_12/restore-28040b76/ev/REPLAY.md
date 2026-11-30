# Replay on host 12

The root of this archive is the evidence directory. Extract it into a fresh
directory named ev under a private working directory. The retained data can
be checked without launching a compositor. Supply Bash, coreutils, GNU awk
or mawk, ripgrep, jq and the Debian tools identified in host.txt.

~~~bash
(cd "$w/ev" && sha256sum --quiet -c SHA256SUMS)
bash "$w/ev/cmd/accept.sh" "$w/ev" | cmp - "$w/ev/acceptance.txt"
~~~

For rebuilding and live replay, use an authorized local Tower clone
containing a580e70a, and the two archives named in input-manifest.json.
Host 12 used Debian bookworm, the existing LLVM 19.1.7 toolchain at
/tmp/tower12/sysroot and Sway 1.10.1 under a private trixie loader.
The following Bash commands assume the checksum-verified 9decab3b archive
is supplied as PARENT, the Tower checkout as TOWER and the new working
directory as w. Set SDK to the Linux x64 prefix. Keep source paths and their
spaces quoted. No install to the system is needed.

~~~bash
set -euo pipefail
export w SDK
cd "$w"
echo "b410e52d1bbe4a3b3c51e98aa6bc1a78e2d1890adfe42e2de6e4312ee3ca33b6  $PARENT" | sha256sum -c -
mkdir prev packet
tar xzf "$PARENT" -C prev
(cd prev && sha256sum --quiet -c SHA256SUMS)
tar xzf prev/input/8434cb41.tar.gz -C packet
(cd packet && sha256sum --quiet -c SHA256SUMS)
bash packet/commands/tools.sh "$w"
bash packet/commands/modern-tools.sh "$w"
mkdir link-tools
(cd link-tools && apt-get download binutils-x86-64-linux-gnu libbinutils libctf0 libjansson4 time)
for deb in link-tools/*.deb; do dpkg-deb -x "$deb" sys; done
export ENVFILE="$w/env"
# host.env records the actual absolute prefixes. Adjust the first two lines
# for relocation, preserving the SDK, MODERN_SYS, PATH and library settings.
sed -e "1c export w='$w'" -e "2c export SDK='$SDK' MODERN_SYS='$w/modern/sys'" ev/host.env >"$ENVFILE"
source "$ENVFILE"
bash packet/commands/prepare.sh "$w"
(cd 'kit/Tower shaders' && sha256sum --quiet -c SHA256SUMS)
git clone --local --no-checkout "$TOWER" src
git -C src checkout -B main a580e70a
git -C src fetch "$w/ev/source.bundle" refs/heads/main
git -C src merge --ff-only FETCH_HEAD
tip=$(git -C src rev-parse HEAD)
git -C src checkout -B main 42069b79
cp -a kit old
bash ev/cmd/build.sh old
cmp 'old/Tower shaders/tower_vulkan_window' ev/bin/old/tower_vulkan_window
git -C src merge --ff-only "$tip"
cp -a kit fixed
bash ev/cmd/build.sh fixed
cmp 'fixed/Tower shaders/tower_vulkan_window' ev/bin/fixed/tower_vulkan_window
bash ev/cmd/tests.sh "$w" | cmp - ev/tests-integrated.log
bash ev/cmd/vsync.sh | cmp - ev/vsync.log
~~~

Each run name must be fresh. The supervisor sends real virtual keyboard
input to the ordinary open_fragment launcher, checks the Sway view and
reaps ltrace, the game and the private compositor. On the original hidden
run expect status 124, a blocked vkQueuePresentKHR and a killed tracee.
For passing runs require the process exit, screencopy checks and decoded
Vulkan results. A traced launcher's own exit status can be zero even when
the game was killed. first.sh holds only the tracer. The compositor stays
live during the first-frame screencopy. Compare client origins, extents,
full packed RGB and trace ordering across replays. Object IDs, PIDs,
clock readings and FIFO frame counts may differ.

~~~bash
rc=0; bash ev/cmd/go.sh old replay-old remove || rc=$?
test "$rc" = 124 && rg -q 'killed by SIGKILL' ev/replay-old/calls
bash ev/cmd/go.sh old replay-control-old control
bash ev/cmd/go.sh fixed replay-control control
bash ev/cmd/go.sh fixed replay-unrelated unrelated
bash ev/cmd/go.sh fixed replay-migration migration
bash ev/cmd/go.sh fixed replay-visible first
bash ev/cmd/go.sh fixed replay-hidden hiddenmap
TRACE=0 LAYERS=0 bash ev/cmd/go.sh fixed replay-plain hiddenmap
bash ev/cmd/pixels.sh ev/replay-control odd full restored resized
bash ev/cmd/pixels.sh ev/replay-unrelated odd full restored resized
bash ev/cmd/pixels.sh ev/replay-migration migrate-transition migrate-native
bash ev/cmd/pixels.sh ev/replay-visible migrated first-restored first-resized
bash ev/cmd/pixels.sh ev/replay-hidden migrated restored resized
for d in control-old control unrelated migration visible hidden; do
  bash ev/cmd/trace.sh "ev/replay-$d"
done
~~~

The profile uses the signed parent's steady script, alternating binary
order, one warm-up and three paired samples. Each row contains the
variant, wall/user/system seconds, RSS KiB, major/minor faults,
involuntary/voluntary switches and crop digest. Use the shared host
timing lock. The shader oracle is parent/input/cpu_rgb and the fractional
sampler is packet/sample_pixels. Both come from authenticated inputs.

~~~bash
ln -s old rebuilt
for scale in 1 2; do
  timeout -k 4 110 flock -w 30 /tmp/tower-host12-timing.lock bash "$w/prev/commands/profile-steady.sh" \
    "$w/ev/replay-perf-$scale" "$w/old/Tower shaders" "$w/sys" "$w" "$scale"
done
for k in asan tsan; do
  cp -a fixed "$k"
  bash "$w/prev/commands/san-build.sh" "$w/$k/Tower shaders" "$w/$k-build" "$w/fixed-build" "$w/sys" "$k"
done
TRACE=0 ASAN_OPTIONS=detect_leaks=0 bash ev/cmd/go.sh asan replay-asan hiddenmap
~~~

Use detect_leaks=1 and TSAN_OPTIONS=halt_on_error=0:exitcode=66 in
separate invocations to reproduce the reported failures. For baseline
sanitizer controls repeat san-build.sh on copies of old with old-build
as its LLVM input and run the control scenario. libs.maps, allocations.txt,
the linked maps and instrumented function excerpts identify the boundaries.
Layer-free direct-nolayers has the selected device in game.log and the
real xdg close in wire. Traced validation and direct stress runs have
window.gfxr and per-generation retirement results.
