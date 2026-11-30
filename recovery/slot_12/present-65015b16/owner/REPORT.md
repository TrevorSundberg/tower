# Tower Vulkan presentation into an existing window

Host 12, assignment 65015b16-5f39-463a-88e2-b330677969dc. Isolated main is
415fb1c616225da5449bf7ff455daf90cde26fe5. Implementation is d10fd09573686625a1365298c20e504cd13cc330.
The public compiler SDK base is d5b5de138311d0f222e3c8b21c5d2a23cc76e523. The
immediate input was the earlier worker handoff 33075f2479d530ec067692ce2b1ed75da0017778.
The integration facts about Draw came through the rendering manager. The prior Tower
journal identifies the Draw contract revision as 7be8d020b07454789195427588712c72ee465637.
Draw code was outside the checkout. Remote review and publication belong to the manager.

## Open the sample

Run `./run_linux/open_on_host12` on host 12 or `./run_linux/open` on an equipped
Linux x86-64 desktop. Close the window to stop. Use `--frames 120` for a bounded
run. The executable uses the bundled SDL3 3.2.24. The runnable binary, the shared
library and the SDL2 check executable were rebuilt from the cumulative bundle in
a fresh checkout with the release bootstrap. All three matched their qualified
binaries byte for byte. The freshly rebuilt SDL2 client ran 244 frames on the
RTX 3090 and the packaged SDL3 sample ran with the host launcher.

## External owner

Existing-window.md gives the commands and the platform mappings. An owner with
a Vulkan 1.3 instance and a surface can immediately call tower_vk_attach_surface_v1
with that pair and an adapter index. If creating the instance, first pass its
native extensions to tower_vk_create_present_instance_v1. Each clear takes current
drawable pixels, display token, present mode and RGBA. Detach drains and disposes
of the Tower resources. The host owns the window, instance, surface, event loop
and fullscreen policy throughout. The presenter uses a new logical device.
Integrating Draw resources on its pre-existing logical device needs a further
device/queue contract. The C clear entry and ordinary Tower recording callback
are the current interfaces.

The Linux SDK directory contains the four-symbol ELF DSO, its C header and the
separately linked test client. The DSO needs libvulkan.so.1 and libc.so.6 only.
The SDL2 executable links the DSO and SDL2. On an x86-64 desktop with SDL2,
libatomic and a Vulkan 1.3 driver, run
`LD_LIBRARY_PATH="$PWD/linux_sdk${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" ./linux_sdk/sdl2_owner_checks`.
This machine used a private extraction of Debian's unmodified SDL2 2.26.5+dfsg-1.
The sample continues to use its separate SDL3 loader.

## Linux observations

| X11 on TigerVNC with Openbox | NVIDIA RTX 3090 | Mesa llvmpipe |
| --- | --- | --- |
| Vulkan implementation | NVIDIA 565.57.01, hardware, API 1.3.289 | Mesa 22.3.6, CPU software, API 1.3.230 |
| Family, FIFO images | 0 graphics/present, 3 | 0 graphics/present, 4 |
| SDL2 owner | 244 presented frames | 244 presented frames |
| Captured SDL2 drawable | 1440×900 red fullscreen and 384×224 green after detach/restore/reattach | Same two complete pixel matches |
| Standalone SDL3 | 120 frames, 720×450 reference castle match, transition checks passed | Same |
| Offscreen existing contract | Correct guarded RGBA rows, validation zero | Correct guarded RGBA rows, validation zero |

For each driver the EWMH client list gained one window, both captures used the
same X11 ID, and the initial list and display configuration returned after exit.
The test supplied empty/null/missing-surface extension lists, unavailable adapter
and unsupported mode, then retried attachment with the owner's live resources.
Zero height suspended acquisition. The desktop capture and restored-window
capture are real X11 root pixels cropped to the client's coordinates. TigerVNC
was the display server, independent from the Vulkan renderer; physical monitor
scanout was unmeasured. The preliminary SDL3 exclusive experiments using
alternate Xorg dummy timings remain in matcher_milestone.tar.gz. Draw names only
resizable windowed and desktop/borderless fullscreen. Native Windows, Deck,
macOS/MoltenVK, Wayland, separate graphics/present families, and production
Draw integration remain open.

The full X11 PPM hashes were b285ee0df640bb65e5c35ca80f8592d38ccc8a4d180b5e3d6edaca046f66bd36
(red), 60e728b7c7ab21c1723588875748024d92aabdaf89683a3fdb82a9df542edc21 (green)
and a99548d578bd4ab7184a9297e1edec79f2b18770eba6814bf106fccffa055410 (castle).
The oracle fixture files were rechecked using the published SHA-256 receipts
from Tower 3dd5f11fabb4b08cce2a12f2ef8109a277b35380, child of a580e70af42e67d5309c4121737fa9e21652a9dd.
The NVIDIA offscreen stdout matched the original baseline. The project journal
records the before/after process measurements. They include Vulkan startup
and window-manager waits. No hardware timing comparison across drivers is claimed.

ASan address checks completed both adapters. TSan completed the software run.
Unfiltered LSan reported 22,856 bytes on NVIDIA and 1,544 bytes on Mesa.
Preloading the Mesa driver through exit left the 1,032-byte DBus/SDL2 stack.
Proprietary and distribution driver libraries lacked Tower instrumentation.
The source-level UBSan obligation remains open.

## Source and replay

source.bundle contains the full delta from the public SDK. owner.bundle contains
the delta from 33075f24. Both were verified. source.patch and changed-source.tar
give the complete modified files. matcher_milestone.tar.gz preserves the prior
archive (SHA-256 274dc5fd8900a7ac2aceb7783e4378a90af6a86605e7e683dbc0af437c081231),
including its initial milestone, fixture sources, display captures and receipts.

The portable source recipes are README-build.md and Existing-window.md.
commands/ contains the host scripts, results/ their stdout, inputs, pixel hashes,
screenshots, linker depfiles and sanitizer logs. On the original host the working
directory was /tmp/present-65015b16, with src/ as the checkout, this archive
extracted into owner/, and commands/base-env installed as /tmp/present-65015b16/env.
The earlier expanded archives occupied matcher/ and evidence/. Create
owner-work/debs and owner-work/sys before running commands/packages.sh. The host
used the pre-existing public sysroot /tmp/tower12/sysroot. Run build.sh, exercise.sh,
inspect.sh, offscreen.sh, deps.sh, sanitize.sh, mesa-leaks.sh and replay.sh via Bash.
exercise-qualified.log records the final two-driver run. The link-input audit touched
private copies independently. The archived malformed first build attempt occurred
while the separate SDL2 test source was being added; build-qualified.log is the
complete successful release build. The local checkout and Git bundle require no
private Draw source or bootstrap override.
