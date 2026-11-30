# Apple silicon explicit monitor selection handoff

Worker ebefe25d-1612-59bb-8555-f51b38437209 delivered source commit
bdf6343a4623e26cce70467b6baf3b06b3a7afd3, based on published Tower
f63d51fe94b0e204ba61bf298d14c7691a2053bf. The source bundle requires
that parent. The patch, parent and check revision accompany it.

The pinned game is b63a32f896a3dd8b9c00e6bf05b3751554fb891a.
The compiler was built from dcd640ac37b163d1839406129ef1766ec4d32d09.
Host 4 is Linux x86-64. Two fresh cross-packages matched exactly. The
archive is 6,377,090 bytes with SHA-256
f102aae24b107aae57793d4050875318f516bf819bbcc0565ed36d2b23c59469.
The executable SHA-256 is ac63436d9d3525e3ad8fe158186861cfbd80802ed848d527f4cf534fb6fa3939.
No Apple silicon result exists for this game revision in the supplied
archives. Run 46405385634 exercised the old game with automatic placement.
The X11 rehearsal and earlier Linux compositor observations do not supply
Cocoa identity, a Mac display capture, Apple's seal verification, adapter
selection or desktop restoration for this app.

## Direct native acceptance

From this packet in a logged-in arm64 macOS 15 session with Xcode command
line tools, GNU coreutils, debugger and Screen Recording permission, run

```bash
shasum -a 256 -c SHA256SUMS
(cd transport && shasum -a 256 -c archive.sha256 inventory.sha256 && tar xzf Tower-Shader-Window-macOS-universal.tar.gz)
PATH="$(brew --prefix coreutils)/bin:$PATH" checks/check_display_modes.sh transport display-report --monitor-selection
```

The check compares the ordinary game's listing and LLDB replay against
the independent SDL reader. Verify the selected and default launches
against original.plist, the SDL-to-CG map, fully covered target screen,
reported logical/drawable and active mode, 600 completed presents, adapter
name, driver and UUID, and phase-matched captures. An absent ID must return
1 before presenting. The observer compares all screens after every exit.
Retain any failed case, including an attempted repair. A single Apple
Virtual display cannot establish independent secondary placement or
physical scanout. The dedicated job hashes partial or completed reports.

## Manager publication and dispatch

After integrating the commit on public main, the existing dedicated workflow
takes no manual parameters. The equivalent manual request directly to the
reusable build is the second command below. Run only one dispatch if the
normal push did not already produce the matching result.

```bash
gh workflow run macos_display_modes.yml -R TrevorSundberg/tower --ref main
gh workflow run macos_window.yml -R TrevorSundberg/tower --ref main -f monitor_selection=true -f display_modes_revision=b63a32f896a3dd8b9c00e6bf05b3751554fb891a -f bound_vertex=false -f intel_adapter=0 -f arm_adapter=0
```

Retain the run URL/SHA, universal-macos-window and macos-window-arm64-report.
Verify transport/app-source.txt and compiler-source.txt, then hash the
downloaded transport and native PNGs. Observe the compiled Objective-C bridge
and native SDL, AppKit and CoreGraphics behavior on that guest. This worker's
origin push URL is read-only.

## Reproduce the universal build

Use the established build dependencies listed in scaffolding/examples/macos_window/README.md.
With both public objects available in the local Tower Git database and a
verified LLVM 19, SPIRV-Tools 2023.1 and DMG-capable 7zz on PATH, run from
the repository root in fresh build directories.

```bash
d=$PWD/build/monitor
mkdir -p "$d"/{compiler,source}
git archive dcd640ac37b163d1839406129ef1766ec4d32d09 CMakeLists.txt cmake scaffolding bootstrap playground/scripts | tar xf - -C "$d/compiler"
git archive b63a32f896a3dd8b9c00e6bf05b3751554fb891a scaffolding | tar xf - -C "$d/source"
TOWER_NATIVE_BUILD="$d/native-cache" TOWER_BUILD_JOBS=2 bash "$d/compiler/playground/scripts/build-native.sh" -DTOWER_COMPILER_JOBS=1
export TOWERC="$d/compiler/build/native/towerc"
example="$d/source/scaffolding/examples/macos_window"
sdk="$d/sdk"
"$example/fetch_inputs.sh" "$sdk"
(cd "$sdk" && sha256sum -c /absolute/path/to/packet/sdk-inputs.sha256)
PATH="$sdk/bin:$PATH" "$example/package.sh" "$d/pkg" "$sdk/SDL3.framework" "$sdk/macOS" "$sdk/libSystem.tbd" "$sdk/notices"
"$TOWERC" scaffolding/examples/macos_window/display_inventory.tower --library --emit object --jobs 1 --target arm64-apple-macos11 --foundation scaffolding/foundation.tower -o "$d/inventory.o"
```

Host 4 recovered the exact SDK dependencies from the prior sealed transport
and fetched the pinned libSystem and signer instead of re-extracting the
entire LunarG installer. The 277 SDK input digests verified. The receipt
manifest, 89 and 294 inner-file checks, all-screen Linux evidence comparison,
build times, Mach-O inspections, workflow lint and merged validation are
included. Compiler binary hashes are host build receipts. Build-source
identity is recorded separately.

The Linux rehearsal links the same bundle entry against public Linux SDL
and uses an SDL-bounds-only bridge for its independent reader. Build/run
commands, checked stdout and timing samples are under rehearsal/. The ASan
run exited 0. TSan startup failed on a denied personality syscall for PIE
and non-PIE. The field-printer C boundary had UBSan coverage. Apple frameworks
and drivers require separate native validation. The fixture/ directory
contains the two CPU oracle sources newly added in 3dd5f11f, with their
verified SHA-256 values. They do not measure selected-monitor presentation.
