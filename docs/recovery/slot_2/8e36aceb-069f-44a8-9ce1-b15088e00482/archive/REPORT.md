# Win64 live V qualification

**Passed on host 2 under Wine 8 on the physical NVIDIA GeForce RTX 3060.**
Native Windows/WDDM validation remains open. JOURNAL.md lists the source
reconstruction, selected hardware, each of six real swapchains, all 698
successful matched presents, seven complete client captures, and restored
client bounds. A second trace proves the held and released key kept the
same IMMEDIATE chain. Host timing and physical scanout were outside scope.

**Refusal.** The shipping PE saw both core modes. A distinct test PE limited
the application's enumeration and printed one refusal on a held V. It
presented 233 more times on the original FIFO chain. See refusal/game.log,
refusal/window.gfxr and refusal/retirement.json. The independent upstream
Linux Wayland trace in retained/wayland covers a real FIFO/MAILBOX-only
surface with 68 subsequent presents. verification.log contains the measured
values produced by decoding all four raw traces.

## Run the shipping package

Extract tower-live-v-win64.zip to a writable folder. On a Vulkan-capable
Windows PC run "Open Shader.cmd" from Command Prompt in "Tower VSync".
Focus the window, hold V, release V, press it again, resize, and use
Alt+Enter twice. Run "Open Shader.cmd" --frames 120 for a bounded test.
Logging and expected refusal output are described in the ZIP README.txt.
The shipping PE, SDL DLL, CMD launcher, two Tower stage sources, two SPIR-V
modules, sizes and shader digests travel together. The machine supplies
the display driver and loader. inputs/package.sha256 duplicates the
extracted manifest. probe/mapped.sha256 identifies mapped files on host 2.

## Verify the sealed packet

From the packet directory on x86-64 Linux, supply Bash, jq, rg, coreutils,
Python's zipfile CLI, Netpbm, and gfxrecon-convert/extract 0.9.18. Run

    sha256sum --quiet -c SHA256SUMS
    bash commands/analyze.sh

The check extracts the ZIP afresh, matches module bytes from each trace,
recalculates lifetimes and per-chain counts, replays prefixes at the key
boundaries, compares PNG client pixels with oracle/cpu_rgb, and checks the
restored geometry. GPU handles in retirement.json are capture-local.
The second healthy run used the same extracted launcher with capture
disabled. healthy/ and probe/smoke2.log hold its key sequence and the
separate 120-frame smoke output, respectively. probe/pe.txt records PE
architecture and direct imports. inputs/build-assets.git records the PE Git
blob, Win64 wrapper, recipe and assets.

## Reproduce the PE

Use an isolated checkout with public a580e70af42e67d5309c4121737fa9e21652a9dd
and supply an absolute packet path. The bundle adds the retained Linux
closure, the supplied two-file delta and the owner handoff. With Git,
Bash, rg, Python's zipfile CLI, LLVM 19.1.7 (including lld-link and
llvm-dlltool), and libLLVM.so.19.1 on Linux x86-64, run

    git bundle verify "$packet/source.bundle"
    git fetch "$packet/source.bundle" refs/heads/rendering/win64-live-v-qualification
    git switch --detach FETCH_HEAD
    export W="$PWD/win64-rebuild"
    bash "$packet/commands/rebuild-from-packet.sh"

W must be new. The script checks the supplied SDL assets, verifies all
41 source inputs, builds the exact PE, and compares it byte for byte with
the portable ZIP. inputs/ and retained/ contain the two build kits, the
original source.bundle and upstream reports. The 7595ed75 nested-shader ZIP
was checked in full on receipt. Only its three checksummed inputs are
needed for rebuilding. To replay the original full packaging command,
populate W/old with that ZIP extraction, set P="$W/replay/Tower VSync"
and E="$W/evidence", then run commands/package.sh with Bash.
Repacking may change ZIP metadata. The distributed archive itself is
preserved byte for byte.

## Repeat a mapped-window observation

Host 2 supplied TigerVNC/Openbox on :91, its existing authority file, and
the NVIDIA ICD. probe/debs.sha256 identifies private tools and libraries.
For a new run in the checkout, extract those Debian packages under W/tools
using dpkg-deb -x. commands/env.sh defines private paths. For the relocated
Debian Wine layout, symlink W/tools/usr/lib/wine/wineserver to wineserver64,
create a private W/prefix/drive_c/windows/system32, set prefix mode 0700,
and copy W/tools/usr/x86_64-w64-mingw32/lib/zlib1.dll there before the first
Wine process. Source commands/env.sh with W exported and confirm
"$WINELOADER" cmd /d /c ver. Adjust DISPLAY and XAUTHORITY to the authorized
desktop. Inspect the desktop before focusing the sample. Use one window and
one job at a time.

After rebuild-from-packet.sh, copy the packet's commands and oracle
directories into W/evidence, and extract the exact ZIP into W/replay with
python3 -m zipfile -e. Run the following from the source checkout, using
new output directories and the exported env.sh environment.

    bash "$E/commands/observe.sh" trace
    bash "$E/commands/key-phases.sh" key-phases
    bash "$E/commands/key-phases.sh" healthy
    bash "$E/commands/build-recorder.sh"
    bash "$E/commands/key-phases.sh" refusal

The recorder is a sibling executable with two enumeration call sites routed
through commands/record_unavailable.tower. It preserves the real Vulkan
result and filters the returned mode list at the caller boundary. The
driver-facing trace intentionally still contains IMMEDIATE. The shipping
ZIP always contains the original unfiltered build. A new capture's counts
and handles may differ. Recreate its retirement.json with gfxrecon-convert
and jq -s -f commands/base-trace.jq. The sealed packet verifier compares
its own checksummed data.

For native Windows signoff, use the identical ZIP on WDDM, log loader and
selected adapter/driver identities, exercise the focused inputs and collect
driver calls and actual client captures. Repeat the CPU comparisons with
the measured client dimensions. Record any real refusal together with
continued presents on the previous handle.
