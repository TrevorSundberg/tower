# Host 12 macOS application handoff

**Download and launch.** Tower-Vulkan-Window-macOS-universal.tar.gz contains
Tower Vulkan Window.app. SHA-256
`4e17bebd8e8917158f7b380f666a88190867fef20ecb141e82c2ccbb56c45dd4`,
6,312,973 bytes. On a Metal-capable macOS 12 or later desktop, extract and
double-click the application, or run the following in Terminal.

```sh
tar -xzf Tower-Vulkan-Window-macOS-universal.tar.gz
open "./Tower Vulkan Window.app"
# Close it before the bounded diagnostic run.
VK_LOADER_SEARCH_ONLY_IN_BUNDLE=1 "./Tower Vulkan Window.app/Contents/MacOS/TowerVulkanWindow" --frames 120
```

The receiver needs a usable Mac desktop, Metal and the system frameworks.
All non-system runtime dependencies identified in the two Mach-O link graphs
and driver manifest are in the app. Public distribution still needs an authorized
Developer ID identity and Apple notarization. This development app has an ad-hoc
signature and Gatekeeper may require per-app approval. LAUNCH.md includes Apple’s
guidance and the commands for native signature, window-mode and pixel acceptance.

**Source.** The worker started on local main at the sealed native presentation
commit 415fb1c616225da5449bf7ff455daf90cde26fe5. Packaging commit
24da1071857a78208677df0312814d25a4679c1a adds the app recipe, manifest,
notices acquisition and documentation. Local tip
63a989b312c5e8a508e35179ba5de7793cbb18e4 also contains the clean replay
journal. source.bundle requires the sealed input commit. cumulative.bundle
requires public SDK d5b5de138311d0f222e3c8b21c5d2a23cc76e523. Fetch the
appropriate bundle with `git fetch /path/to/bundle refs/heads/main`.
The compiler, runtime, renderer, SDL window policy and all Tower program files
are byte-identical to the sealed input. Only local commits were created. The
manager owns publication. The shared checkout had pre-existing work.

**Cross-build.** The Linux release bootstrap compiled the same SDL3 window and
swapchain application to x86_64 and arm64 Darwin object files. It used the matching
macOS runtime LLVM modules, LLVM/LLD 19.1.7 and the Linux x64 bootstrap manifest.
The canonical driver rejects direct hosted Mach-O object linking on this Linux
configuration; the project's Mach-O workflow uses ld64.lld as a reference
linker. The package uses that linker for LC_RPATH support and links the actual
vendor images and Zig 0.14.1's libSystem text stub. No Apple private SDK, foreign
renderer, Win64 build or private Draw code was used.

Both executables are MH_EXECUTE for macOS, minimum 12.0. Each slice imports
libSystem, @rpath/SDL3.framework/Versions/A/SDL3 and @rpath/libvulkan.1.dylib.
LC_RPATH = @executable_path/../Frameworks. The package contains unchanged
macOS-universal vendor binaries from SDL 3.2.24 and LunarG SDK 1.4.363.1
(loader 1.4.363, MoltenVK 1.4.2). The upstream app-specific manifest resolves
../../../Frameworks/libMoltenVK.dylib relative to the ICD directory and declares
is_portability_driver=true. The SDL binary contains the Cocoa Vulkan entry
points. Tower keeps its portability enumeration flag and device portability
subset handling. It requests physical drawable pixels, suspends on minimize
and validates/restores the effective window state on the owning display.

**Observed checks.** The static audit thinned all four delivered images for
both architectures, read load commands and exports, and resolved the app's
29 SDL and 38 Vulkan imports against the corresponding shipped slice. All
other library references were system libraries/frameworks. It verified
the driver's negotiation exports and checked eight complete CodeDirectory
page-hash lists, two app header/resource digest slots per architecture,
27 outer resource records and 81 SDL framework resource records. Mutating
one code byte changed its signed page hash, and a changed notice failed
the outer resource check. The original SDL framework and both Khronos
binaries compare byte-for-byte with the pinned distributions.

The general-purpose rcodesign 0.29 verifier reports empty CMS on the
ad-hoc main and original SDL, while the two vendor-signed Vulkan libraries
pass it. The captured main CMS blob is an eight-byte empty wrapper; the
ad-hoc CodeDirectory, page digests and sealed resource checks above are
reported independently. Native Apple codesign and Gatekeeper remain
unverified. The preliminary recursive re-signing and corrected bundle
signing runs are separate in the logs.

**Reproduction.** inputs/prepare-linux.sh gives the public URLs, published
checksums, embedded SDK component offset and exact extraction commands.
recipe/fetch_notices.sh pins upstream license revisions. inputs/notices holds
the redistributable texts for an offline build. Follow LAUNCH.md and run
recipe/package.sh from the committed source tree. audit.sh takes an extracted
app path and an output directory and uses the Linux LLVM 19 tools and
rcodesign on PATH. replay.sh records the host-12 bundle replay and isolated
Ninja link-input tests. Both clean and warm extracted applications matched
all original app file hashes and symlinks. Archive timestamps can differ.
The two Tower display-mode matcher tests passed. The prior guarded CPU oracle
and rows at 3dd5f11fabb4b08cce2a12f2ef8109a277b35380 retained their
published hashes. The prior Linux evidence belongs to assignment 65015b16
and the public Tower journal records the Draw reference at
7be8d020b07454789195427588712c72ee465637.

**Native qualification.** Host 12 is an AMD EPYC Linux worker. No authorized
interactive Mac receiver was available. The app has zero observed Mac frames.
There is no recorded Mac adapter identity, GPU completion, pixel comparison,
timing or exclusive-mode result. Test Apple silicon and Intel separately.
Collect actual MoltenVK driver and GPU properties, frame and pixel evidence,
Retina/resize/minimize/monitor changes and restore the window and desktop
after any granted fullscreen transition. Darwin sanitizers also need a Mac.
No additional CI run or machine allocation was made.
