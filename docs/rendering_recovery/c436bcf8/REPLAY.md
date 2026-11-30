# Reproduce the host 4 workspace check

The primary runs are `qualified` (default FIFO, llvmpipe), `gpu-final`
(default FIFO, RTX 3060), `close` and `gpu-close` (separate hidden exits).
`modes2` starts in MAILBOX. `edge-software` and `edge-hardware` send V
and the workspace switch on the same keyboard. `gpu-direct` and
`gpu-direct-close` use the ordinary release launcher without tracing or
layers. `gpu-validation-hardware` and `gpu-validation-close` use the
separate 1.4.363 loader/layer control. The `.log` at packet root is
the shell/supervisor record for its corresponding directory. Inside
each run, `wire` is the raw Wayland client trace, `game.log` is program
stdout, `times` uses wall-clock seconds, and `calls` is the ltrace log
where present. Each `.wire` marker is a line count into `wire`. A
`.frame` contains the line, wl_surface, wl_buffer and extent of the
single new commit at the frozen screenshot. CPU comparison uses the
whole client crop at Sway's recorded position.

Use the two evidence archive paths from `provenance/manifest.json`.
Set P and Q to the 28040b76 and 9decab3b archives respectively.
Use an empty private directory as w. It must allow execution and have
space for the Debian prefixes. OUT below refers to this worker packet
after extraction. Linux x86-64, git, bash, LLVM 19, GNU binutils,
libc development files, jq, rg, openssl and dpkg/apt are needed.
The bookworm base image supplied LLVM and GNU ld in /usr. No system
package installation is required. Source and binaries live under w.

~~~bash
set -euo pipefail
export w=$(realpath "$w") OUT=$(realpath "$OUT")
(cd "$OUT" && sha256sum --quiet -c SHA256SUMS)
mkdir -p "$w"/{p,q,packet,out,tmp}
cd "$w"
cp -a "$OUT/." out
echo "686433ff317d06a1c5004d41f41b781e5d82a65785a1a1ea9ceea894ec02fbaf  $P" | sha256sum -c -
echo "b410e52d1bbe4a3b3c51e98aa6bc1a78e2d1890adfe42e2de6e4312ee3ca33b6  $Q" | sha256sum -c -
tar xf "$P" -C p
tar xf "$Q" -C q
(cd p && sha256sum --quiet -c SHA256SUMS)
(cd q && sha256sum --quiet -c SHA256SUMS)
tar xf q/input/8434cb41.tar.gz -C packet
(cd packet && sha256sum --quiet -c SHA256SUMS)
bash packet/commands/prepare.sh "$w"
(cd 'kit/Tower shaders' && sha256sum --quiet -c SHA256SUMS)
bash packet/commands/tools.sh "$w"
bash packet/commands/modern-tools.sh "$w"
ln -sf /usr/bin/x86_64-linux-gnu-ld sys/usr/bin/x86_64-linux-gnu-ld
test -e sys/usr/lib/x86_64-linux-gnu/libatomic.so.1 || ln -s /usr/lib/x86_64-linux-gnu/libatomic.so.1 sys/usr/lib/x86_64-linux-gnu/libatomic.so.1
export ENVFILE="$w/env"
cp out/provenance/env env
source "$ENVFILE"
ln -s q prev
git clone --local --no-checkout "$TOWER" src
git -C src checkout -B main a580e70af42e67d5309c4121737fa9e21652a9dd
git -C src bundle verify ../out/source.bundle
git -C src fetch ../out/source.bundle refs/heads/main
git -C src merge --ff-only FETCH_HEAD
git -C src merge-base --is-ancestor 1e981e1b HEAD
cp -a kit fixed
while read -r hash f; do
  test "$(git -C src hash-object "$f")" = "$hash"
  cp "src/$f" "fixed/Tower shaders/window_source/${f#scaffolding/}"
done <out/closure.git
bash q/commands/build.sh 'fixed/Tower shaders' build sys
ln -s build fixed-build
(cd 'fixed/Tower shaders' && sha256sum --quiet -c ../../out/provenance/built.sha256)
bash p/cmd/tests.sh "$w" | cmp - out/fixtures.log
bash p/cmd/vsync.sh | cmp - out/vsync.log
bash p/cmd/accept.sh p | cmp - out/parent-acceptance.txt
bash packet/commands/audit.sh "$w" "$w/q/fixed-baseline" | cmp - out/grandparent-replay.txt
~~~

The 39 paths actually opened by the build are in
`provenance/window.d`. Replace the package prefix in that depfile with
`scaffolding/` and compare its paths in order to `dep-paths`.
`closure.git` gives their expected blob IDs. To repeat the predecessor
binary comparison, copy kit to base, populate the same paths using
`git -C src show "c72c4c4a:$f"`, build into basebuild, then compare its
ELF with `p/bin/fixed/tower_vulkan_window`.

Recheck the retained primary runs and launch new ones as follows. Use
fresh names on every live invocation. Changing the compositor binary,
driver or host can change frame counts and object IDs.

~~~bash
for r in qualified gpu-final close gpu-close modes2; do
  bash out/cmd/audit-workspace.sh "out/$r" | cmp - "out/$r/workspace.tsv"
done
for r in qualified gpu-final; do
  bash out/cmd/pixels.sh "out/$r" initial original {short,long,resized,resized2}-{pre,exposed,first,later}
done
bash "$w/out/cmd/trace.sh" out/qualified
# Expected status 1 on the bookworm layer for this NVIDIA capture.
rc=0
bash "$w/out/cmd/trace.sh" out/gpu-final || rc=$?
test "$rc" = 1
rg 'not supported by this layer' out/gpu-final/game.log
bash out/cmd/go-workspace.sh live-fifo fifo
bash out/cmd/go-workspace.sh live-close close
MODE_ARGS='--present-mode 1' bash out/cmd/go-workspace.sh live-mailbox modes
bash out/cmd/gpu.sh live-gpu hardware
bash out/cmd/gpu.sh live-gpu-close close
TRACE=0 LAYERS=0 bash out/cmd/gpu.sh live-gpu-direct hardware
LP_NUM_THREADS=2 timeout -k 3 28 bash out/cmd/edge.sh "$w/fixed/Tower shaders" "$w/out/live-edge" software
ICD=/etc/vulkan/icd.d/nvidia_icd.json RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 LP_NUM_THREADS=2 timeout -k 3 28 bash out/cmd/edge.sh "$w/fixed/Tower shaders" "$w/out/live-edge-gpu" hardware
~~~

For a fresh run, first execute trace.sh to build its `retirement.json`,
then audit-workspace.sh for the traced workspace runs, and pixels.sh
on its recorded checkpoints. Each frozen cycle must show an outstanding
callback, zero hidden commits, matching done before the next attach,
one first commit, unchanged geometry/chain and at least two later
commits. Current wrappers run a fourth cycle and restore the original
size. Earlier accepted controls with three cycles have no resized2 or
original snapshot. The scripts use Sway IPC, wtype, grim, ltrace,
GFXReconstruct and Wayland wire traces as host boundaries. All game,
shader-reference and sampling logic is the existing Tower implementation.

To repeat the additional current-layer hardware check, obtain and
verify the two amd64 Debian packages listed in provenance/host.txt
(libvulkan1 and vulkan-validationlayers 1.4.363.0-1). Extract each
with `dpkg-deb -x` to "$w/newer/sys". The earlier GPU configuration
using bookworm's Vulkan layer does not understand the driver's
FIFO-latest-ready extension. The newer Debian library requires a
newer glibc/libstdc++. The wrapper runs the identical game ELF with
the private trixie loader and uses the supplied SDL and shader files.

~~~bash
mkdir -p 'validated/Tower shaders'
cp -a 'fixed/Tower shaders/'{open,open_fragment,triangle.spv,color.spv,lib} 'validated/Tower shaders/'
install -m755 out/cmd/private-loader.sh 'validated/Tower shaders/tower_vulkan_window'
export ICD=/etc/vulkan/icd.d/nvidia_icd.json RENDERER=gles2 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD129 TRACE=0 LAYERS=0 LP_NUM_THREADS=2
for scene in hardware close; do
  timeout -k 3 55 bash out/cmd/workspace.sh "$w/validated/Tower shaders" "$w/out/live-363-$scene" "$scene"
done
rg 'libVkLayer_khronos_validation.so' out/live-363-hardware/libs.maps
if rg -i 'Validation (Warning|Error)|VUID-|SYNC-HAZARD' out/live-363-{hardware,close}/{wire,game.log}; then exit 1; fi
bash out/cmd/pixels.sh out/live-363-hardware initial immediate original {short,long,resized,resized2}-{pre,later}
~~~

`probe`, `modes`, `nvidia`, `nvidia-egl` and `gpu-validation` retain
the short-socket, keyboard binding, Pixman queue, accepted IMMEDIATE and
deprecated-layer-setting observations. Startup, input and instrumentation
errors from these runs are described in REPORT.md.
