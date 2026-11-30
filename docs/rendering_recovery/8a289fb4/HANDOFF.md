# Mac staging comparison, worker 8a289fb4

The two local commits in `source.bundle` are based on public Tower
`be918f3941f0baf3909914f46b1a27f15b4075f1`. The original assignment
base was `e21b2c0a084cca3279452eeefb02bed03f61bec3`. The journal
entry “Separating the GPU frame tag from host logging on the Mac staging
probe” records the experiment, counterbalanced order, Linux measurements,
instrumentation limits and the native qualification still needed.

Verify and inspect from a Tower repository containing the prerequisite.

```sh
sha256sum -c SHA256SUMS
git bundle verify source.bundle
git fetch ./source.bundle refs/heads/rendering/macos-tag-observation
git log --oneline be918f39..FETCH_HEAD
git diff --stat be918f39..FETCH_HEAD
```

The code commit is bfb38472 and the journal commit is b564906f. The
macos_window.yml workflow on main builds and seals one universal archive
and runs both regular direct controls and the two mirrored four-launch
blocks. It triggers on the changed workflow and check script. Publishing
and Apple qualification belong to the rendering manager. Each process
must pass independently. For an existing Mac using GNU coreutils, the
receiver command from the source checkout is

```sh
PATH="$(brew --prefix coreutils)/bin:$PATH" \
  scaffolding/examples/macos_window/check_native.sh "$app" "$(uname -m)" 0 report
```

Keep the default Intel control. For the numbered launches on that guest
use the process-local binding option documented in the workflow. The
actual macOS results in this packet belong to **5843b9ea only**.

## Contents

- `inputs/{arm64,x86_64}.zip` are the original reports from run 46268310039.
  The JSON files contain GitHub's digests. The sealed public resource
  identities are in `inputs/sealed` and `receipts/fixtures.sha256`.
- `package/Tower-Shader-Window-macOS-universal.tar.gz` is the Linux
  cross-build of bfb38472 using compiler source dcd640ac. The local and
  GitHub builds used different LLVM versions. Inspect transport identities
  independently on a future native run. `cross-package.sh` records the local
  layout. The packaged SDK libraries and manifest came from the
  checksum-verified public tar with their framework symlinks intact.
- `receipts/recheck-*` are candidate oracle results for each published Mac
  capture. Their exit codes describe the offline checker. The original app
  exits, debugger transcript, configuration and device receipts remain in the
  ZIPs. The Intel default stream is empty.
- `receipts/linux-route-*` hold actual Linux Vulkan captures using both
  branches of the workflow's shell schedule. The architecture suffix on
  these directories selects the workflow's environment only. The selected
  device in each stdout is NVIDIA. `test-route.sh` extracts the actual shell
  block and frame/trace checks and uses a Linux launcher in place of the Apple
  tools and loader checks. `receipts/route-negative` replays the genuine
  wrong-tag result in slot two and retains all eight statuses.
- `receipts/timing` holds each measured process, its streams and checksum.
  Round 0 was warm-up. The scripts, maps, full sanitizer diagnostics and
  validation-layer logs give the Linux compiler, allocator, transport and
  launch details. The compiler pin was 7430bdb3 for ELF testing. The BSD
  receiver command and Apple's codesign have not run on the candidate.
- `receipts/rejected-legacy-fragment` is the failed exploratory run with
  the older checked-in fragment SPIR-V. `native/generated_draw` is the
  verified payload used for successful comparisons. The local standalone
  rcodesign verify errors and the corresponding already Apple-verified
  control are retained.

## Host 4 replay

Extract under `build/mac-diag` in the source checkout. Use LLVM 19.1.7,
Clang 19, GNU coreutils and the library hashes in receipts. The SDL 3
library came from this team's 38f34f96 Linux deliverable at
`refs/Tower shaders/lib/libSDL3.so.0` under the experiment directory.
Extract Bookworm libvulkan1, libgbm1, libdrm2, libwayland-server0 and the
Khronos validation layer to `build/mac-diag/deps`. The run environment
requires an authorized X11 display and NVIDIA ICD. Use fresh output
directories when rerunning.

```sh
d=$PWD/build/mac-diag
mkdir -p "$d/refs" "$d/xdg"
git archive 5843b9ea scaffolding | tar -xC "$d/refs"
bash "$d/build-control.sh" "$d/refs/scaffolding" baseline
bash "$d/build-control.sh" "$PWD/scaffolding" candidate
source "$d/run.env"
mkdir -p "$d/replay" && cd "$d/replay"
"$d/native/candidate" --staging-quiet-tag --adapter 0
cmp frames.bin "$d/receipts/base/frames.bin"
```

Every passing host 4 stream has SHA-256
`6f961402d78eb145e792a8b36f4232cd782b9b7d4c750c056e4340e341dbfd3e`.
The proposed experiments do not establish a production remedy.
