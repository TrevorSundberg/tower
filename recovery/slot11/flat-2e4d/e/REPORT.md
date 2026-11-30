# Host 11 rendering review

Assignment `2e4d5142-5918-4f3e-9a2d-6c01318f0e28` is ready for local
receiver review. Apply **review.bundle** to Tower public
`3c2033db135af26d965ad83d06b5025d39606e18`. Implementation
`c8ae5536d1b8a0260386e5f6841291fe32875fcf` and journal
`ebbb027007966e3e35e8e8374d87166113d0c931` are the two delivery
commits. A separate depth-one receiver fetched that public parent,
verified the bundle, fast-forwarded and checked the sample inventory.
The work started on requested public 10784206. The smaller
assigned-base.bundle preserves that original implementation for attribution.
The original shared checkout remains at a26bba27 with its 19 local commits.
The worker performed no external push, deployment, allocation or CI action.

## Verification

In an extracted packet run `sha256sum --strict -c SHA256SUMS`.
Within a disposable Tower main checkout rooted at the public prerequisite,
use an absolute path for PACKET.

```sh
git bundle verify "$PACKET/review.bundle"
git fetch "$PACKET/review.bundle" main
git merge --ff-only FETCH_HEAD
git rev-parse HEAD
(cd "$PACKET/linux-x64" && sha256sum --strict -c SHA256SUMS)
```

The new Linux x64 review driver and its adjacent resources are in linux-x64.
It needs system LLVM 19, SPIRV-Tools and the native platform dependencies.
The sample README has the build and browser commands. The normal source build
uses the checked bootstrap. Naga is included as its pinned npm tarball.
The package also includes the compiled CPU checker in bin/fixture. Its
`flat-zero`, `flat-four`, `clear` and `triangle` modes take width and height
and write tightly packed RGBA. The command modes emit a complete 284-byte
guarded packet. Verification used the canonical CLI and no private compiler
override. Host-specific shell transcripts refer to the work directories
at measurement time.

## Hardware results

On Chromium 156.0.8078.108, the explicit WebGPU Vulkan adapter was a
discrete Quadro RTX 6000, device 0x1e78, NVIDIA 615.71.10.
Count 3 produced f59136ff at firstVertex 0 and c1f6c6ff at 4, with
112233ff outside the triangle. Both count-0 cases remained clear. Across
720×450 and 511×293 all eight completed packets, guards and 1,894,892
mapped texels matched the existing Tower CPU coverage/fragment arithmetic.
Decoded visible canvas screenshots matched independently. Only the compute
pass bound a resource group. The position-only vertex with the flat
fragment raised GPUPipelineError at render pipeline creation for missing
location 0. Replacing the new vertex WGSL with the ordinary Naga translation
of the original Vulkan module changed the first enabled pixel to f59169ff.
The checker failed at row zero. The browser-default probe had no adapter.

- **final-flat/** holds map bytes, CPU images, unscaled canvas PNGs,
  desktop captures, entry-point shader strings, per-frame calls,
  mismatch/refusal diagnostics, device, launch arguments and completion
  receipts. At each extent frame 0 is disabled at firstVertex 0,
  frame 1 is enabled at 0, frame 2 is enabled at 4 and frame 3 is
  disabled at 4. The matching subdirectory final-uniform contains
  the legacy replay. Hardware measurements were taken after pixel checks.
- **reference/** holds the public Vulkan modules and their WGSL translations.
  **unsigned-control/** contains the deliberately failing device comparison.
  **compat/** covers both profiles, both job counts and all stage fixtures.
  **merged-outputs/** contains the compiled controls on integrated sources
  and results of the six two-process jobs-4 stress trials.
- **source-controls/** and **controls/** record refusal of a signed pointer
  and an unrelated local pointer, including through an imported source.
  The signed signature diagnostic was at line 12 column 1. The local pointer
  refusal was bound to the provider at line 3 column 1. The existing module
  and depfile survived. Copying the flat input pointer through a local
  retained the original module bytes.
- **readback.log** and **rgba8-sources.sha256** document the older 2×2
  validated Vulkan hardware control and verified public CPU sources.
  The raw captured clear and the CPU guards, pitch, span and marker checks
  passed with zero validation warnings/errors.
- **perf.tsv** records paired CLI trials including a warm-up at index 0.
  Fields are fixture, jobs, pair, driver, wall, user, system, RSS KiB,
  voluntary and involuntary switches. **isolated-perf.tsv** repeats the
  jobs-4 Vulkan flat vertex against the assigned-base driver. **paired.json**
  in each successful browser directory contains the same-device direct and
  indirect round trips. The journal gives the medians, RSS and limits.
- **merged-sanitize-address/** and **merged-sanitize-thread/** contain
  compiler link maps, changed-function instrumentation, per-attempt exit
  status and byte-checked outputs. All eight intended tests ran. There
  were 37 additional TSan process startup failures at the restricted
  personality syscall. The earlier assigned-base comparison is separate.
  Source-level UBSan, physical scanout, device loss, other browsers and
  other GPUs were unverified.
- **commits.txt**, **bundle-verify.log**, **receiver.log**,
  **distribution.sha256**, **sample.sha256** and **executables.sha256**
  establish the source and artifact identities. Initial integrated build
  evidence references 5d938be0. The later public main updates changed
  Mac documentation and workflow. The final driver, installed resources,
  fixture and rebuilt shaders matched the hardware-tested bytes.

The first parallel PRoot builds exited nonzero without a diagnostic from
the failing generated object command. The serial retry and clean integrated
build passed. The first fixture link used a sysroot lacking libc.so.6 and
the repeat succeeded with the complete glibc sysroot. A first standalone
Naga command used an absolute path outside its WASI preopen. Running the
documented relative paths from the build directory succeeded. A preliminary
sanitizer evidence collection had no unversioned nm on PATH and was repeated
with LLVM nm. The checked sources and package contain the unchanged Naga
output, including the two stage-attribute trailing spaces flagged by
git diff --check. The hand-written delta passed that check.
