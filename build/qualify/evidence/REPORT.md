# Integrated Win64 perspective observer, host 10

**Accepted on Wine hardware.** The ordinary Win64 build at
`1edfd314f519209498e7d86bd0058bc0e8b26f9e` produced game
`9ca17e17c381f47193c55df86d21303f6d9e3312fa9dc190bdf54d88a615d9cb`
and probe `de6c3fbc89c4adbf96259ec4fce72be24bf4cff867074f333f1648f740809991`.
Both builds produced these bytes. The runnable pair, both shader pairs,
SDL runtime and license are in `package/`. Each live test recorded
`launch.sha256`. The full module hashes and capture results are in
`journal.md`. Review commit `4f7bcdb2d67e8e0fd14aabb79e5222ecb49fb20a`
adds the journal entry on parent `de0ac213b4598e00a19c346f0170a25ee101d8e5`.
The executable build tree was pinned before the journal rebase.

| Directory | Actual executable coverage | Result |
| --- | --- | --- |
| hardware | Integrated game and integrated perspective probe, RTX 5060 Ti under Wine | Both exit 0. Three raw crops equal the sealed Quadro files, PID 292, one HWND. |
| flat | Integrated game and integrated flat probe, same adapter | Both exit 0. All three raw crops equal the sealed flat files, PID 332, one HWND. |
| affine | Integrated perspective game under an unfocused X11 overlay carrying the retained affine RGB, integrated probe | Probe exit 1 at (13,6), red 52. All 6144 captured RGB bytes equal the retained negative. |
| affine/recovery | Same game PID 32 after uncovering it, fresh invocation of the integrated probe | Both exit 0. All three recovered raw crops equal the positive hardware run. |
| reference | Retained 8afc933d input fixture and selected capture files | Independent old Linux oracle accepted the three integrated positive crops and rejected the affine control. |
| Native workflow 46467707953 | Sealed 043f6792 pair | Manager-owned native receipt. Native coverage for the exact integrated PEs remains open. |

The host 10 runs used hardware. SwiftShader results in this archive come
from the sealed host 11 receipt. `*.software-diff` list the RGB byte
differences using one-based byte positions and octal byte values.
Hardware traces contain 51 draws, 51 successful submissions and presents,
and 102 successful fence waits per mode. Perspective has three vertices
per draw. The retained perspective predicate returns false on the flat trace
because it stipulates three vertices. The six-vertex test in
`flat/joins.jq` checked the flat trace. `extract.log`, both extracted
modules and the trace are retained in each directory. Startup checks and
post-edit polling can log pixels from the preceding frame before the new
presentation arrives. Each accepted phase ended with the expected crop.

## Rebuild

Use a Linux x86-64 host with LLVM/LLD 19.1.7, Debian's x86_64 MinGW-w64
libraries (GCC 12-posix), SDL3-devel-3.4.20-VC, the Vulkan loader v1.3.239
export definition, and spirv-val. The Git source, exact link commands,
depfiles, SDK/library hashes and tool paths used on host 10 are recorded
in `revisions`, `build-env`, `build-*.log` and `build-inputs/`. The
documented SDK variable setup is in
`scaffolding/examples/vulkan_generated_draw/README.md` in the pinned tree.
SDL SDK ZIP SHA-256 is
`1ec3009655ee37b1f73e52b3b120acc5afd8abaf9532f3303b1bf1dfe91b5969`.
The shader compiler archive has SHA-256
`0e8073097e1736c36c250d783c8c88f4ac6d5b0528638ba905d6d2320821fdf5`.

Start in a Tower repository containing the pinned revision with the SDK
variables set and the normal LLVM tools on PATH. Set E to the absolute
directory containing this report. Use a fresh working directory Q.

```sh
set -eu
export Q=$(mktemp -d)
mkdir "$Q/src" "$Q/kit"
git archive 1edfd314f519209498e7d86bd0058bc0e8b26f9e bootstrap scaffolding playground/examples/downloads/f623ce4d-linux-x64.tar.gz | tar -x -C "$Q/src"
tar -xzf "$Q/src/playground/examples/downloads/f623ce4d-linux-x64.tar.gz" -C "$Q/kit"
export KIT="$Q/kit" TOWERC="$Q/kit/towerc"
for mode in perspective bound-vertex; do
    "$Q/src/scaffolding/examples/build_vulkan_window_win64.sh" "$Q/$mode" "--$mode"
    (cd "$Q/$mode" && sha256sum -c "$E/build-inputs/$mode/package.sha256")
done
```

## Replay captures without a GPU

Extract the evidence into a directory named `evidence` in an empty working
directory. The offline replay uses bash, Netpbm, jq, cmp, od and sha256sum.
The supplied old fixture runs on Linux x86-64. For a direct replay of the
GPU captures, these commands use the same retained raw controls, verifier
and fixed byte offsets as the recorded run. Run `sha256sum -c` first, since
the replay rewrites derived RGB files. The reference inputs were selected
from the 181 validated entries in the sealed 8afc933d archive.

```sh
set -eu
export Q=$PWD
(cd evidence && sha256sum -c --quiet SHA256SUMS)
ln -s evidence/reference sealed
bash evidence/compare
bash evidence/fixed-probes
cmp evidence/affine/original.rgb sealed/negative/affine.rgb
for p in original edited resized; do
    cmp "evidence/hardware/$p.bgrx" "evidence/affine/recovery/$p.bgrx"
done
jq -sf evidence/joins.jq evidence/hardware/bound.jsonl | jq -e '.verified and .waits==2*.frames'
jq -sf evidence/flat/joins.jq evidence/flat/bound.jsonl | jq -e '.verified and .waits==2*.frames'
```

To repeat the live runs on an available 1440×900 X11 desktop, set the
private Wine prefix, display, loader, Vulkan layer paths and library
locations in `wine-env` for that host. The `run-perspective`, `run-flat`
and `run-affine` files record the launch sequences. Use distinct, new
output paths. The last script uses Tk to place the supplied affine PPM
over the game's measured client without taking focus. On host 10 the
initial private Wine setup exited 53 because its staged user32.dll needed
zlib1.dll. Copying the x64 DLL into that prefix's system32 and running
wineboot -u succeeded. The start and repair logs are retained.

At `1edfd314` the common row checker takes an arbitrary extent, while
the Win32 caller requires 64×32 and 192×96. This packet qualifies those
two Wine grants. It makes no performance claim. The worker produced the
local review bundle and evidence for the manager. The public castle ZIP
and publication belong to the manager.
