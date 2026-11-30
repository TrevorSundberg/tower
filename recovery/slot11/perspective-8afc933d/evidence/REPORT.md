# Win64 perspective window on host 11

Assignment 8afc933d-1689-421d-a52c-74d0755d8bf6. Local integration tip
11460515f3a23e9eef6754c03ee01ebd10246e8a. Package source
043f679295886f8fc350234eea422799186412b5. The review bundle requires
published Tower 3e17e1da3125d7cf43f60638d1e4dbacea37eab9.
pinned-source.bundle preserves the earlier pre-rebase build at 04b39768.
The six sealed package members matched both builds. The staged ZIP SHA-256
is fe9b2dee47770bc37be97e2070d0f373c4c4e21eedd8cf4767da9da23afdcf66.

**Acceptance.** Host 11 ran the Win64 PE on Wine 8, Linux X11, both through
Wine's Vulkan translation on Quadro RTX 6000 (NVIDIA 615.71.10) and through
the Windows SwiftShader ICD (driver ID 10, version 20971520) using the normal
Win32 entry, --bound-vertex --perspective --undecorated --adapter 0 and a
2400-frame failure cap. Both exited by WM_CLOSE with app=0 and probe=0. In
each run the observer verified 2048 + 2048 + 18432 desktop pixels and logged
one foreground HWND throughout. The reference sample reds were 29/60/34/58
before C and 39/81/38/68 after C and resize. GPU RGB matched all three
retained Linux X11 captures exactly and both offscreen base references
with alpha removed. SwiftShader returned nearest red for every covered
sample and passed the same verifier. GPU versus software differences at
adjacent UNORM codes are visible in the raw BGRX and RGB files. Both the
retained Win64 flat frame and an affine substitution failed the perspective
verifier. The unchanged original flat scene passed the updated observer.
The journal at the review tip gives hardware, costs and checker coverage.

**Binding proof.** hardware/bound.gfxr and bound.jsonl record device calls.
Hardware module 39 (880 bytes, fc6e7255…) and module 40 (348 bytes,
42b2c8e1…) were extracted by handle and byte-compared against the two
93740ad6 SPIR-V files. Pipeline 41 bound them for all 42 draws. All 42
acquired swapchain/image pairs, corresponding submits and successful presents
join in frame-joins.json. All 84 fence waits succeeded. The final Windows
SwiftShader layer dumped both complete pCode arrays. PowerShell matched
their module handles, stage and pipeline bindings, and rejected two altered
traces. software-final is the single-setting repeat used for this check.
It has 55 successful presents and 110 successful fence waits. The API dump
is independently inspectable. hardware is the package run used in the journal.
reconciled-wine is the repeat built after rebase. See each status and stdout.

**Run the checks.** In a Tower checkout containing the prerequisite:

```sh
(cd /path/to/evidence && sha256sum -c SHA256SUMS)
git bundle verify /path/to/evidence/review.bundle
git fetch /path/to/evidence/review.bundle refs/heads/main
git diff --stat 3e17e1da FETCH_HEAD
```

Use the SDK settings from scaffolding/examples/vulkan_generated_draw/README.md
and the editable sources at 043f6792. Expand the f623ce4d-linux-x64.tar.gz
under playground/examples/downloads and set TOWERC to its extracted towerc.
The builder uses the repository bootstrap for the PEs. The game calls the
shared native window entry. From a separate working directory the observer
takes the game's Windows PID.

```sh
scaffolding/examples/build_vulkan_window_win64.sh /tmp/win64-perspective --perspective
(cd /tmp/win64-perspective && sha256sum -c /path/to/evidence/package.sha256)
```

From the evidence directory on Linux with the normal tools on PATH:

```sh
gfxrecon-extract --dir /tmp/win64-spv hardware/bound.gfxr
cmp /tmp/win64-spv/sh39 inputs/reference/perspective_vertex.spv
cmp /tmp/win64-spv/sh40 inputs/reference/smooth_fragment.spv
jq -sf joins.jq hardware/bound.jsonl | jq -e .verified
for phase in original edited resized; do
    inputs/reference/fixture "$phase" <"rgb/$phase.rgb" || exit 1
    inputs/reference/fixture "$phase" <"software-rgb/$phase.rgb" || exit 1
done
inputs/reference/fixture original <negative/affine.rgb  # expected exit 1
inputs/reference/fixture original <rgb/flat.rgb         # expected exit 1
```

compare documents the BGRX-to-RGB transport and full reference comparisons.
The recorded commands reference the host working directories; the files
above are included for replay without those directories. oracle4.log and
compiler/ record host LLVM ASan and bounds checks. The serial host verifier
was instrumented. The PE, GDI, driver, TSan, and source-level Tower UBSan
were outside this coverage.

**Native gate.** Host 11 has Linux. No native Windows perspective receipt
was found in the reviewed main or either input archive. The earlier Windows
Server 2022 receipt was for flat shaders. The manager can use the existing
native Windows live window transitions workflow with perspective_only=true
or run the following on a visible native x64 Windows console.

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -PerspectiveOnly -Report windows-perspective
```

Retain checkout and workflow ID, the mapped renderer, game/observer exits,
three raw captures and the detailed shader/WSI log. Native console geometry
and exits remain open. The worker made local commits for review. It performed
no external publication or CI dispatch.
