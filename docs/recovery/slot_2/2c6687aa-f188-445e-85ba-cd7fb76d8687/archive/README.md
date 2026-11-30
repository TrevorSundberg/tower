# Native display listing on host 2

The two local commits in `review.bundle` apply to public Tower
`cc1c604eca7c2eeca4cc61ce573b65856a42e2f2`. The implementation is
`769f37b75b5fb6e094894aefcbda90b7ad63ad6d` and the journal tip is
`f82a3921a51565476fcdddad7d80641879cf2756`. Inspection and baseline
started at the assigned public revision `1793810e`; the intervening
public changes touched the browser and journal. The Linux game recipe
reproduced the same object and ELF after rebase. The manager owns
publication, packaging, hosted/Jenkins verification and native lanes.

From the extracted packet, run `sha256sum -c SHA256SUMS`. In Tower
use `git bundle verify /path/to/review.bundle` and inspect the two
commits relative to the prerequisite. The journal entry *Discovering
exclusive timings from the native window* summarizes the observations.
The checked test scripts record the actual command arguments.

## Replay

Use a fresh Tower worktree containing the review source. Copy the
extracted packet directory to `build/list_display_modes/evidence`.
The host had x86-64 Debian bookworm, LLVM 19.1.7, glibc and development
tools, TigerVNC, xauth, xrandr, xwininfo and Openbox. The scripts below
run from the repo root. Package versions and digests are in the two
APT plans and inputs-products.sha256. A dated Debian mirror may be
needed once those versions leave the live indexes. The published game
archive supplies only the dual-driver SDL for the new application.

```bash
e=build/list_display_modes/evidence
bash "$e/setup.sh"
. build/list_display_modes/env.sh
bash "$ev/build.sh"
bash "$ev/cross.sh"
```

For the two primary desktops use free private display names. If
`:122` is already occupied, change DISPLAY in env.sh before proceeding.
Use separate terminals from the worktree root, sourcing env.sh in each.
The short runtime path in env.sh uses that working directory. Use
fresh output directories when repeating screenshots.

```bash
touch "$XAUTHORITY"
xauth -f "$XAUTHORITY" add "$DISPLAY" . "$(mcookie)"
Xvnc "$DISPLAY" -geometry 1280x800 -depth 24 -auth "$XAUTHORITY" -nolisten tcp \
  -localhost -rfbport -1 -rfbunixpath "$XDG_RUNTIME_DIR/vnc"
# On that display in another terminal
openbox --sm-disable
# Third terminal
sed "s|^client=.*|client=$lib/weston-desktop-shell|" "$ev/weston.ini.recorded" > "$d/weston.ini"
WESTON_MODULE_MAP="headless-backend.so=$lib/libweston-10/headless-backend.so;desktop-shell.so=$lib/weston/desktop-shell.so" \
  "$deps/usr/bin/weston" --backend=headless-backend.so --shell=desktop-shell.so --width=1280 --height=800 \
  --use-pixman --socket=modes-desktop --idle-time=0 --debug --config="$d/weston.ini"
```

Run `bash "$ev/qualify.sh"`, `bash "$ev/pixels.sh"` and
`bash "$ev/measure.sh"` in sequence on those desktops. The first
qualifies both backends and the 60 MHz fractional modeline. The
second checks an independently captured castle and background pixel
at the stated coordinates on each backend. The third compares five
pairs after warm-up on one and four allowed CPUs using one llvmpipe
worker. For the baseline the ordinary documented build was run at
1793810e; the packet carries that ELF for comparison. Launch
measurements include SDL, software Vulkan and the frame loop.
Hardware presentation and physical scanout remain open.

Use `bash "$ev/sanitize.sh"` followed by `bash "$ev/sanitizer-runs.sh"`
on the private desktops. The attached maps identify runtime.o, libc,
the SDL library and the Vulkan loader. The changed list function is
instrumented in both IRs. The listing itself creates no worker pool.
The dummy SDL driver returned a real non-null empty mode list.
The native Wayland protocol trace includes SDL's initialization of
surfaces, with no application toplevel or committed game buffers.

The ownership control additionally uses two simultaneous Wayland
outputs. From another terminal run the following, then
`bash "$ev/ownership.sh"` in the observing shell.

```bash
WESTON_MODULE_MAP="x11-backend.so=$lib/libweston-10/x11-backend.so;kiosk-shell.so=$lib/weston/kiosk-shell.so" \
  "$deps/usr/bin/weston" --backend=x11-backend.so --shell=kiosk-shell.so --use-pixman \
  --width=640 --height=480 --output-count=2 --socket=modes-pair --idle-time=0 --no-config
```

The fresh Tower observer links around the SDL ABI calls made by the
ordinary application object. It delegates the successful allocations
and frees to SDL, detects a pending per-display allocation before the
next request, checks the final balance and aborts on window creation.
It injects a null second mode query, a valid zero display count and a
null display query separately. Capture logs contain each free and status.

The first headless Weston launch needed an explicit module map. The
kiosk shell refused the alternate drawable while the desktop shell
granted it. That shell also reported a missing optional input-method
helper in the private package extraction. The early ownership fixture's
library-scope mutable state failed Tower compilation. The first
instrumentation check looked for a symbol TSan had inlined; the final
check inspects the instrumented function before that optimization.
The journal, initial failure logs and subsequent passes are included.
