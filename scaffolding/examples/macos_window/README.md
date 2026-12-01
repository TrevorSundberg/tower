# Tower shader window on macOS

This universal development app targets macOS 12 or later and draws a full-screen
triangle with color bands in a resizable window. It needs a
Metal device on which MoltenVK exposes Vulkan 1.3 dynamic rendering and
presentation to an eight-bit RGBA or BGRA swapchain. The archive includes SDL
3.2.24, Vulkan Loader 1.4.363, MoltenVK 1.4.2 and their notices. Both slices
search `@executable_path/../Frameworks`. The app-local ICD manifest under
`Contents/Resources/vulkan/icd.d` selects the bundled MoltenVK library.

## Launch

[Download the universal macOS shader window (6.38 MB)](https://raw.githubusercontent.com/TrevorSundberg/tower/fe81a5671c1b921bda1b7f5a43de00601df2941f/playground/examples/downloads/tower-shader-window-b63a32f8-macos-universal.tar.gz).
The archive from app source `b63a32f896a3dd8b9c00e6bf05b3751554fb891a` is
6,377,092 bytes with SHA-256
`7d57af55c403265ee60944223a398dc684fd36805cca7a3ec596f49cbd6e15db`.
Its third-party notices are in `Contents/Resources/Notices/`.

Extract the archive and double-click
**Tower Vulkan Window** in Finder. Close the window to quit. Option+Return
(Alt+Enter) toggles fullscreen and restores the previous window size. For a
bounded run from Terminal, start in the archive's directory. Use the
filename below for the GitHub download. If you saved it from the Playground
downloads page, use `Tower-Shader-Window-macOS-universal.tar.gz` instead.

```sh
tar -xzf tower-shader-window-b63a32f8-macos-universal.tar.gz
app="$PWD/Tower Vulkan Window.app"
bin="$app/Contents/MacOS/TowerVulkanWindow"
cd /
VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 "$bin" --frames 120
```

Use `--list-display-modes` to find the `display_id` for the screen you
want. Pass that number to `--display`. Use `--desktop` for desktop
fullscreen, or copy a complete `--exclusive` row from that screen's list.
These examples use display 1 and a timing listed on the Apple silicon runner.

```sh
"$bin" --list-display-modes
"$bin" --display 1 --desktop --frames 120
"$bin" --display 1 --exclusive 1024 576 60 1 --frames 120
```

The download is the tar member of `universal-macos-window` artifact
`15380947634`. On macOS 15.8.2 arm64 it presented 600 frames each in a
window, at the 1024×768 desktop resolution and at the listed 1024×576
exclusive timing. The native report confirmed both shader colors and
restoration of the single Apple Virtual display after each launch.
[Universal app and native qualification](https://github.com/TrevorSundberg/tower/actions/runs/46426210984)

To use the bundled per-draw color shader from the same directory outside the
app, run

```sh
"$bin" --push-colors 2643169 5941784
```

The region to the right of the diagonal alternates between orange and green
every 90 presented frames. The two decimal values encode R, G and B in the
low three bytes of a four-byte fragment push constant. The other two regions
keep their shader-defined colors. Press V to toggle the existing VSync
selection or Option+Return to toggle fullscreen. Use `--frames 180` to bound
a two-color run. Explicit `--shaders` and `--fragment` paths resolve from the
caller's working directory. With explicit stages, use `--push-colors` only for
a fragment expecting this four-byte range at offset zero.

The 120-frame command prints both SPIR-V hashes, `first frame presented` and
`presented_frames=120`. The executable finds the stages through SDL's bundle
Resources path. The usual `--undecorated`, `--desktop`, `--adapter`,
`--present-mode` and `--exclusive W H HZ_NUM HZ_DEN` options are available.
The development signature is ad hoc. Gatekeeper may request local approval.
[Apple's guidance for downloaded apps](https://support.apple.com/en-us/102445)

## Check the GPU-generated indirect draw

From Terminal, use the absolute `bin` path from Launch. Start in a new
writable directory outside the app. The program writes `frames.bin` there
and loads shaders, guarded packets and CPU reference rows from the signed
`Contents/Resources/generated_draw` directory. Select another device by
changing the adapter index. The chosen graphics queue must support compute,
and the surface must allow transfer-source readback and an identity transform.

```sh
capture=$(mktemp -d)
cd "$capture"
(
  set -e
  status=0
  VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 VK_LOADER_DEBUG=driver DYLD_PRINT_LIBRARIES=1 \
    "$bin" --generated-draw --adapter 0 >run.log 2>&1 || status=$?
  cat run.log
  echo "app exit $status"
  test "$status" = 0
  test "$(wc -c <frames.bin | tr -d ' ')" = 11372952
  shasum -a 256 frames.bin
)
```

The compute stage writes the vertex count at byte 256 of the guarded draw
packet. Each extent uses four indirect draws with counts 0, 3, 3, 0 and two
direct controls with counts 0, 3. The app requests a single-density drawable
for this fixed-pixel test and checks the actual swapchain dimensions. The
interactive Finder window still requests a high-density drawable.
[SDL pixel density](https://wiki.libsdl.org/SDL3/README-highdpi)

A successful run exits zero after comparing the entire 284-byte packet and
every pixel of each fenced frame. Expect six frames at 720×450 and six at
511×293, totaling 2,842,338 pixels. The last three result lines should read

```text
checked_frame=11
packet_count=3
matching_pixels=149723
```

The file contains device capture records in attachment channel order. Keep
the capture, process exit and log including device, driver, queue, selected
modules, format, swapchain dimensions and each frame check. A compositor
screenshot is a separate observation. [GPU commands and CPU oracle](../vulkan_generated_draw/README.md#rendering-contract-and-observed-results)

## Edit and rebuild

The app includes the Finder shaders `triangle.tower`, `color.tower` and
`color_regions_push.tower` beside their binaries in `Contents/Resources`. Make a working copy outside the
sealed app. Set `TOWERC` to the absolute path of `build/native/towerc` built below on
x86-64 Linux. Compile and validate the edits, then copy the vertex and selected
fragment to the Mac.

```sh
"$TOWERC" triangle.tower --target vulkan1.1 --shader-stage vertex --entry vertex -o triangle.spv
"$TOWERC" color.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o color.spv
"$TOWERC" color_regions_push.tower --target vulkan1.1 --shader-stage fragment --entry pixel -o color_regions_push.spv
spirv-val --target-env vulkan1.1 color_regions_push.spv
spirv-val --target-env vulkan1.1 triangle.spv
spirv-val --target-env vulkan1.1 color.spv
```

In the Mac directory containing the rebuilt stages, run

```sh
"$bin" --shaders triangle.spv "$(stat -f %z triangle.spv)" "$(shasum -a 256 <triangle.spv | cut -d' ' -f1)" \
                  color.spv "$(stat -f %z color.spv)" "$(shasum -a 256 <color.spv | cut -d' ' -f1)" --frames 120
```

For a double-clickable build of an edit, put the edited Tower files in the
source checkout's `scaffolding/examples/shader_fragment/`, then run the Linux
packager below. It regenerates all three modules, embeds their new byte counts
and SHA-256 identities in the native entry, and seals the app.

## Cross-build

Use the public checkout on x86-64 Linux with the native Tower build
prerequisites, SPIRV-Tools (tested with 2023.1), LLVM/Clang and LLD 19.1.7
including `ld64.lld-19`, `llvm-lipo-19` and `llvm-otool-19`, a glibc C
toolchain, Ninja, curl, 7zz 26, flock and GNU coreutils/tar. The input
fetcher checks the SDL disk image, LunarG SDK, Zig libSystem text stub and
rcodesign tool by SHA-256 before extraction. Allow about 1.2 GiB of scratch
for SDK extraction. Run from the repository root.
[Native compiler build](../../../bootstrap/README.md)

```sh
bash playground/scripts/build-native.sh
example=scaffolding/examples/macos_window
sdk="$PWD/build/mac-inputs"
"$example/fetch_inputs.sh" "$sdk"
PATH="$sdk/bin:$PATH" "$example/package.sh" "$PWD/build/mac-window" \
  "$sdk/SDL3.framework" "$sdk/macOS" "$sdk/libSystem.tbd" "$sdk/notices"
sha256sum build/mac-window/Tower-Shader-Window-macOS-universal.tar.gz
```

The packager runs offline once the inputs are present. It uses the checkout's
native compiler and adjacent Linux and Darwin runtimes. Set `TOWERC` for a
separately built native compiler, or pass an archived shader kit as the sixth
argument for a legacy build. The same Tower CPU fixture used by the Linux
example generates the five packet/input files and four reference images.
All six shader modules pass `spirv-val --target-env vulkan1.1`. The three
generated-draw modules must match the identities checked by the shared
renderer. Each slice retains its Ninja commands and linker depfile in
`build/mac-window/slices`. The universal app retains the original vendor
binaries, notices and SDL framework symlinks.

## Native smoke checklist

Both macOS 15 guests verified the bundled signatures. On Apple silicon the
ordinary draw presented all twelve frames, with intermittent wrong counts and
triangle pixels. Both frame-tagged probes passed. On the Intel guest,
MoltenVK's default Metal argument encoder aborted during instance creation.
Running with `MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS=0` allowed it to present
all twelve frames, with mismatches in three readbacks. Native generated-draw
qualification and physical display testing remain open. [Native captures and debugger reports](https://github.com/TrevorSundberg/tower/actions/runs/46268310039)

1. Record `sw_vers`, `uname -m`, GPU and display details from
   `system_profiler SPDisplaysDataType`, display scaling and refresh. Run
   `codesign --verify --deep --strict --verbose=2 "$app"`, `lipo -archs "$bin"`
   and `otool -L "$bin"`. Keep the commands, exits and diagnostics.
2. Double-click from Finder and confirm the bands fill the client. Run the
   terminal command from `/`. Record selected Vulkan device, driver, UUID,
   format, physical swapchain extent, mode and 120 presentations. Capture
   the presented client area at native pixel resolution. Compare its
   unscaled RGB crop to the Finder shader for that physical extent. Record display color
   transforms if the compositor capture differs.
   Launch the bundled push mode for at least 180 frames. Check the printed
   fragment digest against `419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70`.
   Sample both phases. For x > y expect RGB (225,84,40) then (24,170,90),
   for x < y (20,100,180), and on the diagonal (255,255,224).
3. Drag a corner to resize the window. On Retina compare logical points and
   drawable pixels, including a move between displays of differing scale if
   available. Record extents and check the color bands after each transition.
4. Record floating geometry and monitor. Plain Return should preserve them.
   Hold Option+Return past key repeat, release, and press again. Verify one
   transition per press and restoration of geometry, monitor and decoration.
   Repeat from `--undecorated` and `--desktop`.
5. Minimize, restore, resize and quit. Check that presentation resumes without
   a stale or blank frame. With a supported exclusive timing verify the actual
   display and refresh on entry and restoration on exit. Try
   `--exclusive 1 1 60000 1001 --frames 1` and retain exit 1 plus the
   unavailable-timing diagnostic. Check the desktop timing afterwards.

6. Run the generated draw command on each Mac. Check the loader and dyld
   logs for the app-local SDL framework, Vulkan loader and MoltenVK ICD.
   Retain all 12 frame comparisons, the capture SHA-256 and a second
   `codesign --verify --deep --strict "$app"` result after the run.

[Window and presentation contract](../tower_vulkan_window.md)

## Dispatch the two native checks

The two Mac checks run when their workflow or native check script changes on
main. Each selects adapter 0 by default. To repeat the checks or choose other
adapters, a repository operator can dispatch them from a checkout with GitHub
CLI access.

```sh
gh workflow run macos_window.yml --ref main -f intel_adapter=0 -f arm_adapter=0
gh run list --workflow macos_window.yml --event workflow_dispatch --limit 5
# Use the ID of this dispatch.
gh run watch "$RUN_ID" --exit-status
gh run download "$RUN_ID" --dir macos-reports
```

The workflow builds the application from the workflow revision using the
compiler from `dcd640ac37b163d1839406129ef1766ec4d32d09`. Both runners
receive the same sealed tar. The transport artifact retains its checksum,
both source revisions, compiler digest and tool versions. Each Mac verifies that checksum
before extraction. To repeat on a Mac with GNU coreutils, extract the archive
as above and run the following from the repository, with a fresh report path.

```sh
PATH="$(brew --prefix coreutils)/bin:$PATH" \
  scaffolding/examples/macos_window/check_native.sh "$app" "$(uname -m)" 0 "$PWD/report"
```

Each architecture report records Apple signature checks before and after
launch, slice and dylib inspection, OS and display information, dyld and
loader diagnostics, the launch exit, and any full or partial capture. The
120-second deadline preserves a stalled run as a failure. Inspect the selected
device name, kind, driver, UUID, Cocoa surface, queue families, swapchain
extents and frame comparisons in the same run. A hosted virtual adapter
qualifies only that guest configuration. Physical monitor scanout, Developer
ID signing and notarization require separate evidence.

On each guest, one comparison block runs the following eight modes in table
order. A second block runs them in reverse. Each launch starts a new process
using the same sealed app and adapter. Inspect `report/comparison.env`,
the sixteen numbered directories in `report/`, their sibling check exits and
logs, and the separate default launch in `report/`. The script records the
actual capture hash even for a partial or mismatching stream. Each comparison
launch has a 45-second deadline with a five-second kill grace period.

| Mode | Commands after packet and image copies | Extra CPU work during the fenced mapping |
| --- | --- | --- |
| `--generated-draw` | Ordinary barrier, dedicated graphics submission fence | Ordinary packet and image capture |
| `--generated-draw-shared-fence` | Same commands, acquire and submit share the chain fence | Same capture |
| `--staging-quiet-tag` | Write frame + 1, then the ordinary barrier | Save the four-byte mapped tag. Print and verify all twelve after the last mapping closes |
| `--staging-split-quiet-tag` | Same tag and barrier, separate graphics fence | Same deferred tag check |
| `--staging-host-only` | Ordinary barrier | Log memory flags, visibility, acquired image, slot and the CPU frame + 1. The unwritten tag gap is never read |
| `--trace-reused-staging` | Write frame + 1, then the ordinary barrier | Log the same fields with the observed GPU tag and check it |
| `--trace-shared-fence` | Same as traced reused staging, acquire and submit share the chain fence | Same mapped tag and slot logging |
| `--trace-split-fence` | Same commands, one dedicated graphics fence across resize | Same mapped tag and slot logging |

The last two modes also log the zero-based frame, both process-local fence
handles, acquire and present results, both resets and both waits, and the
graphics submit result. Look in `app.stdout` for all attempts, including
failures. Successful checks write the mapped frame and its two handles to
`fence-pairs.txt`. The split submit handle must stay constant across the
resize and differ from the live acquire handle each frame. Vulkan may
recycle a destroyed acquire handle's value on resize. The two quiet modes
run without fence-call logging.

All eight use one staging allocation across both extents. The tag occupies
offset 284, before the pixels at 512. Only the packet and pixels enter the
capture after its header. The checker consumes all twelve complete records
even when an earlier frame differs. It reports mismatching packet offsets
and bytes, the first wrong pixel and the total wrong pixels in each affected
frame. Invalid structure, a short read or trailing data fails the check.

Compare the two untagged modes within one adapter UUID and process
configuration, in both launch orders. Each successful process must match
all 12 guarded packets and all 2,842,338 reference pixels. Check the quiet-tag
and fence-logging pairs separately on the same guest. If shared
runs reproduce stale tags and opposite full images while split runs pass,
fence reuse is material under that guest configuration. A split failure
shows separation is insufficient under the observed conditions. If both
pass, the original failure did not reproduce in that pair. The existing fresh-allocation
probe can still be run explicitly with `--trace-fresh-staging`.
[Original tagged captures](https://github.com/TrevorSundberg/tower/actions/runs/46268310039)

On an Intel exit 134 the script launches the same binary and arguments
directly under Xcode LLDB in `report/debugger/`, with a 90-second deadline
and a five-second kill grace period. The transcript includes the abort
breakpoint or crash stop, all thread stacks and the loaded images. The
script also collects any new TowerVulkanWindow system crash report. Read
`app.exit` from the direct run and `debugger/lldb.exit` from the debugger.

On Intel the first direct launch retains the bundled driver's default
configuration. Only the sixteen comparison processes inherit
`MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS=0`. The direct launch and its debugger
report stay visible if instance creation aborts again. All sixteen comparisons
run after an ordinary capture mismatch, and any failing check fails the job.
[Native diagnostic run](https://github.com/TrevorSundberg/tower/actions/runs/46267739397)

In the native comparison at `fdfee6f2`, Apple silicon passed all 15 launches.
On the Intel guest with argument buffers disabled, all four tagged launches
using a dedicated submission fence matched the reference before and after
resize. All four paired shared-fence launches failed. The default Intel
launch aborted during instance creation. [Native fence comparison](https://github.com/TrevorSundberg/tower/actions/runs/46283685078)

At `0690ca24`, the ordinary untagged draw passed on Apple silicon with
default driver settings. On the Intel guest it passed in both launch
orders with `MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS=0`. Each of those
processes presented and captured twelve reference frames across a resize.
On Intel the untagged shared-fence control produced incorrect frames in
both orders. With the bundled driver's default setting, Intel still
aborted in Metal argument encoder creation during `vkCreateInstance`.
Two instrumented shared-fence processes also produced stale frames on
Apple silicon. Both complete diagnostic jobs reported failure. [Native untagged results](https://github.com/TrevorSundberg/tower/actions/runs/46290105970)

## Check the interactive window on Apple silicon

The `Apple silicon interactive window restoration` workflow runs on a push
to main that changes its observer or workflow. One macOS 15 ARM guest downloads
`universal-macos-window` artifact 15327128685 from run 46305463011, verifies
the ZIP, inner tar and app signature, and launches the repaired game with
its signed triangle and two-color fragment. Each floating style has its own process. The observer
follows one foreground WindowServer ID on one display throughout each run.
[Workflow](../../../.github/workflows/macos_transitions.yml)

The native Apple silicon run on macOS 15.8.2 restored the decorated
720×450 client to its original position. The borderless client started
at (152,140) with the same size and returned from 1024×768 fullscreen at
(152,112) with a 720×478 drawable. Both game processes exited normally.
The observer failed both runs. SDL logged no repeated Return key-down,
and the observer compared sRGB-converted samples with unconverted shader
values. The nine retained PNGs contain the expected raw shader colors at
both sample points. The table below specifies what a passing run requires.
[Native run and artifacts](https://github.com/TrevorSundberg/tower/actions/runs/46298115348)

| Phase | Expected observation |
| --- | --- |
| Initial and plain Return | Mode 0 (decorated) or 1 (`--undecorated`). Both have the same client placement, drawable and frame before and after the key. |
| First Option+Return | Mode 2. The window covers the desktop and its drawable fills that frame. |
| Repeated Return with Option held | Mode 2 persists across another presentation. SDL receives a repeat on the held key. |
| Release and fresh Option+Return | The same window returns to its original display, client geometry, drawable and decoration. |

`observer.log` records Quartz outer and desktop bounds in backing pixels,
SDL's effective mode, Vulkan's swapchain extent, and the client rectangle
in desktop points derived from those measurements. For a titled window,
the measured vertical inset must match AppKit's titled content-frame
conversion. The borderless window must have zero inset. At each phase the
observer saves two shadow-free compositor PNGs of the foreground game
window. At mid-height, the left sample must be blue (20,100,180), while the
right sample must show both orange (225,84,40) and green (24,170,90).
Each capture must carry the ICC profile of its observed screen. The observer
reads the RGB bytes and requires an exact match to the shader swatches. It
also converts actual and independent expected RGB values from the embedded
profile to sRGB with a tolerance of 12 per channel. The capture log records
the display ID, both profile digests, raw and converted pairs in packed
BBGGRR order. The game must log the same presented push color immediately
before and after the capture. A capture spanning a color change is retried.
Both right-hand colors must pass separately at each of the five window phases.

During the hold the observer posts another ordinary Return down to the same
PID with Option still down. SDL classifies a second down for a held scancode
from the same source as a repeat. The observer reads the game’s own stderr
before release and again after the fresh press. It requires the same SDL
window, input device and Return scancode, three fresh presses, their three
releases, and an Option-modified repeat inside the second press. The check
script rereads the complete event sequence after process exit.
[SDL keyboard classification](https://github.com/libsdl-org/SDL/blob/release-3.2.24/src/events/SDL_keyboard.c)

Each style’s `observer.log` reports geometry and colors by phase and the
three overall results. A displaced restored frame can fail geometry while
its captured pixels and the earlier held repeat pass. The job still fails
if any required observation fails. `controls.log` records the replay of the
nine prior PNGs, the wrong phase color and wrong ICC controls, and rejection
of both original SDL logs with zero repeats.
[Archive controls](check_observer_controls.sh)

On the native macOS 15.8.2 arm64 guest, both styles displayed both expected
colors in all five phases. Each game logged an Option-modified Return
repeat before release and remained fullscreen through another presentation.
The decorated window passed every check. The borderless window kept its
WindowServer ID but returned at (152,114) with a 720×478 drawable after
starting at (152,142) with a 720×450 drawable. Only its geometry check
failed. Both game processes exited normally.
[Sealed-game run](https://github.com/TrevorSundberg/tower/actions/runs/46304799094/job/141477577107)

The archived control for the repaired app is artifact 15333498531 from
job 141527132967. Window 44 in game `0690ca24` restored at (152,112)
with a 720×478 drawable after starting at (152,140) with a 720×450 drawable.
Both styles passed the color and repeat checks. Decorated geometry passed.
The artifact ZIP hashes to `8d57eaba8449a1d56dff9fd460a2ef4b8180921462fd8dbbfd9c5f3bcb6b11a6`.
[Archived borderless failure](https://github.com/TrevorSundberg/tower/actions/runs/46320463415/job/141527132967)

The game at `303ea05e` restores the borderless client size and position on
Cocoa. On the same macOS version, the universal app and a separately linked
arm64 app passed twelve fullscreen round trips. In the universal app the
borderless window returned twice to (152,141) at 720×450. After a corner drag,
it returned twice to (233,198) at 639×393. Both executables also restored
the decorated window. All sixty compositor screenshots contained the expected
shader colors. The separate fence comparison failed on this runner.
[Apple silicon geometry check and report](https://github.com/TrevorSundberg/tower/actions/runs/46305463011/job/141480192257)

The standing transitions check also passed on the repaired app. After
Option+Return entered and left 1024×768 desktop fullscreen, the borderless
window returned to (152,140) with its original 720×450 drawable. The
decorated window recovered the same client size and its 28-pixel title bar.
Holding Return through a repeat kept both windows fullscreen until release
and a fresh press. Both shader colors appeared in each of the five phases
for both styles on the Apple virtual display.
[Native standing check and captures](https://github.com/TrevorSundberg/tower/actions/runs/46325617810/job/141543586960)

The job reads the existing screen recording and event-posting permissions.
A missing grant, missing foreground window, unreceived key or mismatching
capture leaves the check failed with partial evidence. The job hashes
its files in the `arm64-interactive-window-restoration` artifact. Physical
panel scanout, actual keyboard auto-repeat cadence, and moves between
physical Retina and non-Retina displays require a local Mac.
[Quartz event access](https://developer.apple.com/documentation/coregraphics/cgpreflightposteventaccess())
and [screen capture access](https://developer.apple.com/documentation/coregraphics/cgpreflightscreencaptureaccess())

These commands reproduce the Tower object from the repository root on Linux x64.

```bash
(cd bootstrap/linux-x64 && sha256sum -c --quiet SHA256SUMS)
bootstrap/linux-x64/towerc scaffolding/examples/macos_window/transition_observer.tower \
  --foundation scaffolding/foundation.tower --library --emit object \
  --target arm64-apple-macos11 --jobs 1 -o /tmp/macos_transition_arm64.o
cmp /tmp/macos_transition_arm64.o docs/evidence/macos_transition_arm64.o
```

For the native qualification, publish the observer and workflow to Tower
main through the usual project publisher. The path-filtered push starts
`macos_transitions.yml`. Download `arm64-interactive-window-restoration`
from that push even if borderless geometry fails. Inspect both style exits,
the independent verdicts, saved PNGs and the control log.

To reproduce in a logged-in Darwin arm64 session with GNU `gtimeout`, Xcode
CLI tools and existing artifact read access, use a fresh directory outside
the checkout. From the repository root run the following in Bash.

```bash
set -euo pipefail
repo=$PWD
example=$repo/scaffolding/examples/macos_window
work=$(mktemp -d)
cd "$work"
api=repos/TrevorSundberg/tower/actions/artifacts
gh api "$api/15327128685/zip" >app.zip
gh api "$api/15325315236/zip" >prior.zip
shasum -a 256 -c - <<'SUMS'
5fb122409e1bfa9729ce7f18730c2ff6dca40eb3f4a4113d0fed7c88280b2817  app.zip
71670c88722cb99e6355ae7b31b37caa8e5b60261a9f7e976a51673b5f8eb9f5  prior.zip
SUMS
unzip -q app.zip
unzip -q prior.zip -d prior
(cd prior && shasum -a 256 -c SHA256SUMS)
grep -Fx 303ea05ed27aa15b53c500327b9dd43d7cf7d23e app-source.txt
grep -Fx dcd640ac37b163d1839406129ef1766ec4d32d09 compiler-source.txt
echo '74f263fa71d23d33a1a3595ec113736016bd2de6aed0bbcda1da2104bd1e399f  Tower-Shader-Window-macOS-universal.tar.gz' | shasum -a 256 -c -
tar xzf Tower-Shader-Window-macOS-universal.tar.gz
app="$work/Tower Vulkan Window.app"
codesign --verify --deep --strict --verbose=2 "$app"
lipo "$app/Contents/MacOS/TowerVulkanWindow" -verify_arch arm64 x86_64
xcrun clang -arch arm64 -fobjc-arc "$example/quartz_window.m" \
  "$repo/docs/evidence/macos_transition_arm64.o" -framework AppKit \
  -framework CoreGraphics -framework CoreFoundation -framework Foundation -o observe
export PATH="$(brew --prefix coreutils)/bin:$PATH"
result=0
for style in decorated borderless; do
    "$example/check_transitions.sh" "$app" "$work/observe" "$style" "$work/$style" || result=1
done
"$example/check_observer_controls.sh" "$work/observe" "$work/prior" 2>&1 | tee controls.log || result=1
exit "$result"
```

### Minimize and restore on Apple silicon

Command-M minimized the focused, decorated game window on the macOS 15.8.2
arm64 guest. WindowServer reported the window off screen for 16 samples
over 2.153 seconds. MoltenVK recorded no new acquire, submit or present
calls during that interval. Activating Finder and then the game restored
the same 720×450 drawable at its original position. Fresh compositor
captures showed both expected shader colors. The run used the Apple
Paravirtual device and MoltenVK 1.4.2.
[Native minimize run](https://github.com/TrevorSundberg/tower/actions/runs/46312044507/job/141500398880)

The `macos_minimize.yml` workflow runs this check against the signed sample.
Its `arm64-sealed-minimize` artifact contains the SDL events and Vulkan
trace in `decorated/app.stderr`, WindowServer observations in
`decorated/observer.log`, and four PNGs from before and after minimization.

### Exclusive timing on Apple silicon

On the macOS 15.8.2 arm64 guest, the signed game switched the Apple Virtual
display from 1024×768 to 1024×576 at 60 Hz. CoreGraphics confirmed mode ID 2
while the game filled the display at (0, 0). The captured left sample stayed
blue while the right sample switched from orange to green. On graceful quit,
CoreGraphics reported the original mode ID 3 again without a repair. An
unavailable 1×1 request exited 1 before creating a swapchain. Every offered
timing used 60 Hz, so changing refresh rate and physical-panel scanout remain
unverified. [Native exclusive-mode run](https://github.com/TrevorSundberg/tower/actions/runs/46320463429/job/141527132893)

The existing `macos_minimize.yml` job also runs the sealed game's ordinary
`--exclusive W H HZ_NUM HZ_DEN` path. Its separate `arm64-sealed-exclusive`
artifact contains the original CoreGraphics display snapshot, SDL and
CoreGraphics offers, both game processes' streams and exits, two color
captures, and the desktop checks after rejection and graceful quit.

For an ordinary application built from a specific release, the Apple silicon
job in `macos_window.yml` accepts a full `display_modes_revision` commit.
The package job records that application revision and builds the inventory
observer from the workflow revision. The native check launches
`Contents/MacOS/TowerVulkanWindow --list-display-modes` outside the bundle.
It compares every line with a separate SDL reader, keeps both raw integer
refresh fields, and replays the listing with window and Vulkan breakpoints.
It then checks a listed primary-display offer with the Quartz restoration
observer. The `display-report/` directory includes partial observations on
failure. After verifying and extracting a same-run transport on an arm64
Mac, the check can also be run directly.

```bash
(cd transport && shasum -a 256 -c archive.sha256 && tar xzf Tower-Shader-Window-macOS-universal.tar.gz)
PATH="$(brew --prefix coreutils)/bin:$PATH" \
  scaffolding/examples/macos_window/check_display_modes.sh transport display-report
```

`display/offers.log` records the requested rational rate. When several
timings are available, the observer prefers a smaller resolution, then a
refresh-only change, then a larger mode. If SDL offers only the original
timing, the log says so and the game exercises exclusive entry at that
timing. The live window must cover the selected display from its origin
and its Vulkan drawable must match the backing pixels. CoreGraphics can
return a zero refresh rate. In that case the log includes CoreVideo's
nominal period on the active display. Neither measurement observes a
physical panel.

The rejection case requires exit 1 and the game's own
`requested exclusive resolution and refresh unavailable` diagnostic.
The successful case requires the SDL quit event, exit 0 and the original
display identity, mode, bounds and refresh. On failure the wrapper reaps
the child and checks the desktop again. If necessary it attempts to
restore the saved mode for the current session and records the result.
A run that requires repair fails qualification.

To reproduce the observer object on the checked Linux x64 bootstrap:

```bash
(cd bootstrap/linux-x64 && sha256sum --quiet -c SHA256SUMS)
bootstrap/linux-x64/towerc scaffolding/examples/macos_window/exclusive_observer.tower \
  --foundation scaffolding/foundation.tower --library --emit object \
  --target arm64-apple-macos11 --jobs 1 -o /tmp/macos-exclusive.o
cmp /tmp/macos-exclusive.o docs/evidence/macos_exclusive_arm64.o
```

With the verified universal app extracted on a logged-in arm64 Mac, run
the following from the repository root. Supply its absolute path in
`APP`, and put GNU `gtimeout` on `PATH`.

```bash
set -eu
work=$(mktemp -d)
example=scaffolding/examples/macos_window
fw="$APP/Contents/Frameworks"
codesign --verify --deep --strict "$APP"
xcrun clang -arch arm64 -fobjc-arc -F "$fw" "$example/exclusive_quartz.m" \
  docs/evidence/macos_exclusive_arm64.o "$fw/SDL3.framework/SDL3" \
  -Xlinker -rpath -Xlinker "$fw" -framework AppKit -framework CoreVideo \
  -framework CoreGraphics -framework CoreFoundation -framework Foundation -o "$work/observe"
"$example/check_exclusive.sh" "$APP" "$work/observe" "$work/display"
```

### Explicit monitor selection on Apple silicon

The dedicated `macos_display_modes.yml` job pins the ordinary app at
`b63a32f896a3dd8b9c00e6bf05b3751554fb891a`. Its Linux package job uses
the existing workflow compiler and SDK. The Apple silicon job links the
observer against the app's SDL framework. On macOS 15.8.2, SDL display 1
matched CoreGraphics display 1 on an Apple Virtual screen. The game presented
600 frames in each of three modes and restored the 1024×768 desktop after
running at the listed 1024×576 exclusive timing. [Native run and captures](https://github.com/TrevorSundberg/tower/actions/runs/46426210984)

Replay the dedicated workflow or specify the application revision directly.

```bash
gh workflow run macos_display_modes.yml --repo TrevorSundberg/tower --ref main
# Equivalent inputs to the underlying build
gh workflow run macos_window.yml --repo TrevorSundberg/tower --ref main \
  -f display_modes_revision=b63a32f896a3dd8b9c00e6bf05b3751554fb891a \
  -f monitor_selection=true -f bound_vertex=false -f arm_adapter=0 -f intel_adapter=0
```

For direct replay on a logged-in arm64 Mac, extract the matching transport
as above and append `--monitor-selection` to `check_display_modes.sh transport
display-report`. Allow screen recording for the observing process. The
`display-report/monitors` directory records the SDL and CG IDs and bounds,
screen name and backing scale. SDL 3.2.24's Cocoa backend implements
`SDL_GetDisplayBounds` with `CGDisplayBounds`. The observer matches the
entire rectangle to a single NSScreen and reads its NSScreenNumber. Mirrored
or ambiguous bounds fail identification. [SDL Cocoa implementation](https://github.com/libsdl-org/SDL/blob/release-3.2.24/src/video/cocoa/SDL_cocoamodes.m)

The planner chooses the first nonprimary SDL display when available. It
takes the exclusive offer from that ID's listing. Each launch saves its
arguments, stdout, stderr, exit and desktop check. An absent ID must exit
1 before a frame. The default launch omits all placement flags. The two
selected fullscreen launches must fill the requested screen. All three
positive cases require 600 presented frames, the actual adapter and driver
receipt, and two phase-matched PNGs. Fullscreen captures use the display
capture option of macOS screencapture. The decorated control captures the
window. Compare the selected screen's CG mode and backing dimensions to the
game's logical and drawable receipts. Compare every screen's UUID, display
number, bounds and mode to `original.plist` after each exit. A repair fails
the case. The existing primary-display exclusive controls follow a successful
monitor matrix.

A single virtual screen covers explicit selection of the primary. Independent
secondary placement requires a second extended screen. The capture measures
WindowServer output. Physical scanout, panel refresh and refresh-rate
changes require separate evidence. Keep the partial report and its
`SHA256SUMS` for OS refusals or unavailable capture permissions.

## Bound vertex colors on Apple silicon

Build the optional signed candidate in its own output directory with the
ordinary packager. Set `TOWERC` to the published bound-vertex-capable
Linux compiler. The manual `bound_vertex` input of `macos_window.yml`
uses the checksummed bb8ff1d4 download and the existing Apple silicon
runner. It packages the Finder and generated-draw scenes alongside the
flat and unequal-w modules in `Contents/Resources/bound_vertex`.
[Vertex stream layout and GPU ownership](../shader_vertex_color/README.md#native-contract-v1)

```bash
example=scaffolding/examples/macos_window
PATH="$sdk/bin:$PATH" "$example/package.sh" --bound-vertex "$PWD/build/mac-bound" \
  "$sdk/SDL3.framework" "$sdk/macOS" "$sdk/libSystem.tbd" "$sdk/notices"
```

On macOS, extract `Tower-Bound-Vertex-macOS-universal.tar.gz`. Start
the ordinary window in Terminal and press C once to exchange the first
and fourth color words.

```bash
"Tower Vulkan Window.app/Contents/MacOS/TowerVulkanWindow" --bound-vertex --adapter 0
```

For qualification, download the entire `bound-vertex-macos-window`
transport to a logged-in arm64 Mac with Xcode command-line tools, GNU
`gtimeout`, screen recording and event posting. Use the source commit
in `app-source.txt` and a fresh report directory. The observer checks
the main display's unobscured, undecorated client so that window chrome
does not mask corner pixels.

```bash
PATH="$(brew --prefix coreutils)/bin:$PATH" \
  scaffolding/examples/macos_window/check_bound_vertex.sh transport report --three-quarter
```

The optional `--perspective` check also launches the app with
`--bound-vertex --perspective --undecorated --adapter 0`. The perspective
report under `report/perspective/` records the same window before and after
one C press changes vertex 1 from 0.5 to 0.75, then after a corner drag.
The checker uses the Linux pixel-center reference at the measured backing
width and height. Clear RGB and covered green and blue must match exactly.
Interior red may differ from nearest by one code, and all four probe reds
must equal nearest and differ from affine by at least eight codes.
[Unequal-w reference and stream layout](../shader_vertex_color/README.md#perspective-interpolation-with-unequal-clip-w)

The candidate workflow uses `--three-quarter` to run the generated-draw,
flat and ordinary perspective controls, then the scaled scene in
`report/three-quarter/`. Use `--perspective` with the earlier unscaled
transport. Both perspective scenes use the same vertex module. The scaled
scene loads the `three_quarters` fragment entry from `literal_factors.tower`.
The checker verifies both module hashes in the package and the running
game's receipts. It compares the initial, C-edited and resized captures
with the shared three-quarter reference at the observed backing size.
Covered red must be within 5/8 of one code, and the four probes must equal
the nearest code. During the ordinary perspective run, the observer also
requires the scaled checker to reject a verified unscaled probe row.

Each scene report pairs three whole-desktop PNGs and ICC profiles with the
renderer's successful-present receipts, SDL input, MoltenVK entry log,
dyld images and WindowServer PID, window ID, scale and bounds. Every
client pixel is compared at its actual backing extent with the shared
CPU raster oracle. Input bytes are checked by digest at each observed
presentation. The two live buffer handles must stay distinct through the
edit and resize. The driver trace counts update, bind, draw and present
calls. Their parameters come from the checked Tower source. The PNGs
measure composited RGB in the output profile. Offscreen RGBA, physical
panel output and GPU timings require their own evidence.

The rendering manager can run this case independently of the standing
transitions workflow after publishing the reviewed source.

```bash
gh workflow run macos_window.yml --repo TrevorSundberg/tower --ref main -f bound_vertex=true
```

To try the perspective scene on a Mac, extract the app archive inside the
`bound-vertex-macos-window` artifact and run the command below. Press C
to change the middle vertex value, then resize the window. The archive
tested on arm64 has SHA-256
`693e47adf8fbc480812487f4459791e931c6cc065476712fe98940da2db09035`.
[Download the tested package](https://nightly.link/TrevorSundberg/tower/suites/125677501778/artifacts/15399229358)
· [Apple silicon captures and pixel comparison](../../../docs/temporal-opcode-research-journal.md#apple-silicon-window-through-a-perspective-edit-and-resize)

```bash
"Tower Vulkan Window.app/Contents/MacOS/TowerVulkanWindow" --bound-vertex --perspective --adapter 0
```
