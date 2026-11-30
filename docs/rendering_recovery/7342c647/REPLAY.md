# Host 4 evidence for Mac Actions run 46263404802

The report ZIPs are the two original CI uploads. Inventory and verify the
files with `sha256sum -c SHA256SUMS` after extracting this archive.
`source.bundle` contains the application/workflow change and its project
journal entry based on public 948b5927. Publishing those changes on main
triggers the existing workflow. The Linux results in receipts use the
bundle entry and original fragment-push shaders.

## Independent comparison

Unpack this packet under `build/mac-diag` in the Tower checkout. Unzip the
two reports into separate directories with `python3 -m zipfile -e` or
`unzip`. Verify each embedded capture checksum from its report directory.
The generated_draw directory includes the frozen CPU reference resources.
The five packet files also match dcd640ac:scaffolding/examples/shader_indirect/data.
The prior host 4 evidence 974ec782 contains the same reference resources,
bundle_entry.tower and a separately checked Linux capture. Its package was
received through Tower rendering's own evidence store.

Use the repository compiler, LLVM 19 llc, clang and the included audit
source. The script build-control.sh produces native/runtime.o as part of
its ordinary Linux bundle-entry build, or prepare it directly as below.
Run the checker from the CPU rows directory. Status 0 means all 12 frames
match, 1 means complete with mismatches, and 2 means incomplete or malformed.

```bash
set -eu
d=$PWD/build/mac-diag
tc=$PWD/bootstrap/linux-x64/towerc
"$tc" "$d/inspect.tower" --library --jobs 1 --bedrock "$PWD/scaffolding/bedrock.tower" --foundation "$PWD/scaffolding/foundation.tower" --emit llvm-optimized -o "$d/inspect.ll"
opt-19 -passes=internalize,globaldce -internalize-public-api-list=tower_allocate,tower_deallocate,tower_trap,tower_strict_float_binary,tower_strict_float_from_integer,tower_strict_float_to_integer "$(dirname "$tc")/share/tower/runtime-host-linux-x64.ll" -o "$d/native/runtime.bc"
llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj "$d/native/runtime.bc" -o "$d/native/runtime.o"
llc-19 -relocation-model=pic -function-sections -data-sections -filetype=obj "$d/inspect.ll" -o "$d/inspect.o"
clang-19 -Wl,--gc-sections "$d/inspect.o" "$d/native/runtime.o" -latomic -lm -o "$d/inspect"
cd "$d/native/generated_draw"
"$d/inspect" "$d/receipts/base/frames.bin"
# Each invocation below is expected to fail. Keep its exit and output.
"$d/inspect" /absolute/path/to/original-arm64/report/frames.bin
```

## Linux live control

The scripts assume this checkout's build/mac-diag paths. Extract Debian
Bookworm libvulkan1, libgbm1, libdrm2 and libwayland-server0 with dpkg-deb
under deps (build dependency receipts identify the exact package hashes).
Use the SDL library from 38f34f96's sealed tower-window-linux-x64.tar.gz
under `refs/Tower shaders/lib`. Set the X11 and Vulkan environment for the
local driver. On host 4 run.env records the existing desktop and ICD.

```bash
set -eu
d=$PWD/build/mac-diag
mkdir -p "$d/refs" "$d/xdg"
git archive dcd640ac scaffolding | tar -xC "$d/refs"
bash "$d/build-control.sh" "$d/refs/scaffolding" baseline
bash "$d/build-control.sh" "$PWD/scaffolding" candidate
source "$d/run.env"
for mode in generated-draw trace-reused-staging trace-fresh-staging; do
  mkdir "$d/replay-$mode"
  (cd "$d/replay-$mode" && timeout -k 5s 90s "$d/native/candidate" "--$mode" --adapter 0 && cmp frames.bin "$d/receipts/base/frames.bin")
done
```

receipts/timing has the raw scored runs (round 0 is warm-up).
receipts/negative changes only the GPU tag expression in a private copy,
from `state.frame + 1` to `state.frame`, then recompiles the bundle entry.
The final files record failure with the entire capture intact and a passing
pixel check. The Linux LLDB controls are separate from any macOS evidence.
The linker maps identify the runtime allocator and external SDL/Vulkan libraries.
There is one caller thread and one GPU submission in flight. There is no Tower
worker pool in this path. Source-level UBSan and completed TSan coverage are
unavailable. See the journal and raw sanitizer exits. The original ZIPs contain
no usable Intel application stack. The follow-up awaits a native workflow run.
