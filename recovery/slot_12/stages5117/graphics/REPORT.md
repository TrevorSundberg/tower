# Slot 12 two-stage window

**The acceptance check passed.** The selected Tower vertex body determines
the device module and visible coverage. The retained fragment bytes
produce the same bands inside the triangle. The X11 root crop and
the independently decoded DirectColor client capture each matched the
native reference at every pixel of both extents.

| Tower vertex | Client size | Colored pixels | RGB SHA-256 (CPU, root and client) |
| --- | --- | ---: | --- |
| Full-screen | 720×450 | 324000 | a0ce04c99d9aee7c568b552648c864f8dd4ad106484a12f34bc1f1af0e68715c |
| Full-screen | 511×293 | 149723 | 9993a12dd43a35e70f9760953be246468ef270a0f5c00cf659a27fafad92bd9a |
| Half | 720×450 | 162000 | ab09c26db02d19530a3a6617e06e019248fa673b7671ad11b26e1ed1f31b089c |
| Half | 511×293 | 74861 | 27ea3d3c3f337a7359cacc6dd47ad2cacc89b3cbd16c2e16afc231ab8fad89c2 |

The full-screen bytes also match the retained 8be1fb61 client and root
captures. The half-size edit changes two scale literals. The CPU oracle
compares doubled sample centers to the descending edge and excludes ties.
Native calls to both exported bodies check the three x/y/z/w tuples.
A second export in the same compilation reproduced the corresponding edited
module at both worker widths. See e/native-position.log, e/vertex-cases.log,
e/{primary,edited}.foundation, e/qualified.log and the full captures.

**Device.** NVIDIA GeForce RTX 3090, driver 565.57.01, Vulkan 1.3.289, UUID
cd3d9791fe794e0b3ec29fc16b74d31c on the existing X11 display. For each
run, GFXReconstruct's extracted sh8 matches the independently assembled
856-byte vertex module. The full/edited vertex hashes begin 3fd5358a and
a31ef9c1. The extracted sh9 matches the unchanged 532-byte color module
with SHA-256 a0ab209b07aea7bf3569695e5d017a6814f26bbba7c16d191749c1d4bf12b0ad.
Both pipeline creations use Vertex/main/module 8 and Fragment/main/module 9.
Pipelines 19 and 28 are bound for drawing before/after resize. All 280 draw,
acquire, submit, fence completion and present sequences are retained in each
trace. Both final processes exited 0 with no synchronization validation
warning/error. e/trace-check.log and e/qualified.log contain the checks.

**Regression and limits.** The three retained compute sources/entries
reproduced their SPIR-V. Actual new-module GPU readbacks matched all eight
expected little-endian words per case. Both retained fragment sources matched
their assembly and SPIR-V at both widths. Guarded RGBA8, counted-core13,
actual VkResult=-1 allocation denial, mock -2, digest refusals, default
castle capture and all four X11 window modes passed. Negative vertex inputs
returned 1 without a module. A rejected package rebuild preserved both binary
files. e/regression.log, e/check.log, e/controls.log and e/package.log
record the commands. The rendering changes are independent of the production
compiler CLI, Draw sources and sealed bootstrap.

ASan/LSan and TSan passed the four-worker emitter. Window address-only ASan
passed. Leak-enabled window ASan returned 1 for the same 9023 bytes in 12
allocations as the retained case. The mapped immediate callers are in NVIDIA,
validation and libstdc++. Window TSan failed with status 66 on the PIE and
fixed mappings. The second faulting PC lies inside the TSan runtime. Startup
failures are separately retained. The sanitizer summary deliberately returns
nonzero. Source-level UBSan, window race coverage, other hosts and physical
scanout remain open. Hardware timings follow the pixel checks and measure
whole paced processes. e/medians.txt, the raw *.tsv and *.heap files give
host-12 measurements with one warm-up and three measured processes per
case. No GPU latency claim is made.

## Reproduce from the bounded source

The input archive and member match input-manifest.json. Use the retained
private checkout at 0e78d2f24a89570c47c64b40a985e8b07440ac5a as the
prerequisite. The shared workspace had an unrelated tracked edit and its
opening pull refused to rebase. Both commits are on isolated local main.
Implementation 9463f9eaf3bad45c965a4cef95865444efd44013 contains all
runtime and emitter changes. Report tip cf554cf2245b926e3a9e52c035b03276fd0ffad2
adds measured journal results. The rendering manager owns integration.

With the packet extracted, use an empty build location. The build script
requires LLVM 19 opt and llc, GNU x86_64-linux-gnu-ld, SPIRV-Tools and the
Linux x64 sysroot used by the previous packet. Its CLI accepts absolute
paths. The checksummed runtime and SDL DSO come from the package.

```bash
set -euo pipefail
packet=$PWD
sha256sum -c --quiet MANIFEST.sha256
git -C "$CHECKOUT" bundle verify "$packet/source.bundle"
git -C "$CHECKOUT" fetch "$packet/source.bundle" main
git -C "$CHECKOUT" merge --ff-only FETCH_HEAD
tar xzf tower-shaders-linux-x64.tar.gz
(cd tower-shaders && sha256sum -c --quiet SHA256SUMS)
bash e/replay-build.sh "$CHECKOUT" "$BUILD" "$packet/tower-shaders" "$SYSROOT"
(cd tower-shaders && ./open_fragment --frames 120)
```

The clean replay rebuilt all sixteen frontend units, the runtime and window
with the checked-in compiler. Both shader modules, the complete window
binary and the stripped emitter matched. e/clean-replay.log records the
rebuilt window's 24 frames. RUN.md describes source edits and the stage ABI.
The editable archive SHA-256 is
506594f90a1721477ef7bf06021da2fe076d27f62a531ae9db26cc8be918211c.

The host-specific scripts source the included env at the original host-12
work path. The baseline directory was the verified 8be1fb61 packet. The
pilot directory was the verified 42ae6970 prerequisite named in that packet,
used only for its existing compute controls. Raw capture needs the authorized
X11 display, validation layer, GFXReconstruct, X11 tools and Netpbm. The
sanitizer run needs the matching compiler-rt DSOs. The package itself needs
neither validation layers nor capture tools.
