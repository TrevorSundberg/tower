# Linux x64 window shader kit passed on rendering slot 11

The standalone user kit is tower-window-shader-kit-linux-x64.tar.gz (54,195,613 bytes). Its SHA-256 is f50ae27c1689e697283b76d5eba46c06b333fcc61e5eb353118cee8e484451ed. Extract it and follow its README. The release-qualified host was an x86-64 Debian 12 X11 desktop with glibc 2.36, a physical Quadro RTX 6000, NVIDIA 615.71.10 and Vulkan. LLVM requires glibc 2.36. Interactive display requires the system Vulkan loader, a Vulkan 1.3 presentation driver and working SDL desktop libraries. X11 was tested. See the kit's two dependency inventories.

The ordinary stock-bootstrap build used main at 4208fcb653ae5131cd5504587c4d00df0613f27d. Its shipped stripped executable is byte-identical to the equivalently stripped 5117 producer binary (SHA-256 b47847b7bae8ce260173a269ba4a1000ab96ab870e8aedef7efcaa5307eccb71). All 59 resources match outside nine ModuleID path comments. The 138-entry kit manifest covers the compiler, resources, SPIRV-Tools, LLVM/Z3/SDL, notices, editable stages, compute example, 5117 window and supporting files.

| Check | Observed result |
| --- | --- |
| Fresh extraction in a path with spaces | Vertex, fragment and compute matched 5117 at jobs 1 and 4. Six exact depfile rules resolved inside the kit. Loader trace reached the packaged tools and libraries. |
| Edited stages and device presentation | Original, edited vertex and edited fragment each presented 280 frames. All twelve X11 client/root comparisons matched the 5117 CPU oracle before and after resize from 720×450 to 511×293. |
| Compute | Native CPU oracle, packaged device verifier and guarded GPU dispatch agreed on all eight words. Both 256-byte guards remained intact. The separate guarded 2×2 RGBA8 check passed. |
| Output protection | All 12 direct, hard-link and symlink cases preserved imported input and both occupied outputs at jobs 1/4. Stock check_driver also passed. |
| Stock instrumentation | Ten ASan/LSan and ten TSan cases completed at jobs 1/4. Each covered accepted and rejected shaders plus both protected destinations. TSan had 49 separate startup failures at personality(ADDR_NO_RANDOMIZE). |
| Archive source replay | Clean ordinary main fast-forwarded from public a580e70a to the exact candidate using the bounded e/rc-source.bundle. Tracked sources stayed clean. No refs were pushed. |

Window validation layer 1.3.239 reported an unknown presentation extension during the first run. Layer 1.4.363.1 with synchronization validation passed all three unchanged replays. The original diagnostics and startup failures are included. Linux Tower source UBSan, external tools/graphics-stack instrumentation, Wayland presentation, physical scanout and window sanitizer coverage were unverified in this check. No new GPU timings are claimed.

REPRODUCE.md gives commands. e/JOURNAL.md records decisions, failed attempts, limits and earlier quantitative evidence with its host and revision. e/identities.log and e/kit-members.sha256 identify the inputs and files. e/final-check.log records the final comparisons.
