### Universal Mac bundle for the guarded GPU-generated draw

Rendering assignment `974ec782-f74f-4809-8648-620fa45a9793` built the Mac
example on host 4. The local implementation `215a9bb9` starts at the assigned
public `495b697d`. During qualification public Win64 integration `cb8d9a5d`
introduced a shared build for the three indirect stages and the native CPU
fixture. Local source `1fbbab1cad84ae5348930ded381897c38f65a1e1` uses that
build, retains the Win64 checker entry and incorporates public `ad792bb4`.
A clean app build with subsequent public inspector changes through `00d8346b`
reproduced the archive. The worker handed off local commits for manager review.

The Finder shader and the indirect shader both use a file named
`triangle.spv`. The first covers the full client and the second covers half.
The Mac entry opens the capture in the caller's working directory, enters
bundle Resources through SDL, then selects the `generated_draw` subdirectory
for the bounded run. The shared window borrows the stream through completion.
The entry rewinds it and invokes the same CPU comparison as the Linux CLI.
The fixed-extent test requests single-density pixels and rejects an unexpected
swapchain extent. The interactive window requests high pixel density and uses
the existing mode, fullscreen and push-color handling. The encoder, descriptor
range, compute-to-indirect dependency, queue submission, fence wait and readback
are the Linux implementation. [Commands and native Mac checks](../scaffolding/examples/macos_window/README.md)

The three Tower stages, CPU fixture and five binary inputs matched public Git
`223edb93fa5ad9feb1126d6fd1195997c3b5a0b5`. The CPU fixture source hashed
to `ed4343593f1be1dfb54a30821c7a8c9e42c5d3140134af397e05fd4003385182`.
The earlier Draw C oracle is `36f61b4b312e41846742985bab4884f99f2c62ed`.
The guarded row sources first appeared in Tower `3dd5f11f`, the child of
`a580e70a`. Their SHA-256 values matched the retained project receipt
(`18284e64a400afa23f2c8427d3cbdb5223a2a2d073e96960e6ee9d85d2ba763b`
rows and `eafff14f025e76b67a99b7f8e79a72fb89691d10034f496390b5e2fe4e456b66`
oracle). A fresh CPU replay copied four 11 22 33 ff pixels across two rows at
pitch 12, preserved the guards, and passed short-pitch, short-span and
short-source rejection. [Draw/Tower contract](draw_tower_rgba8_v1.md)

On Debian 12 x86-64 the documented native build used the checked-in bootstrap
and four build jobs. The resulting compiler SHA-256 was
`63e16d4e182806089769fb0c426ba1d8a521242cdff6135e7e32187feca89b0a`.
The public-input fetch checked SDL 3.2.24, LunarG SDK 1.4.363.1, the Zig 0.14.1
libSystem stub and rcodesign 0.29.0 before extraction. The offline packager
used LLVM/LLD 19.1.7 and SPIRV-Tools 2023.1. Fresh, reused and independent
slice directories produced the identical 6,359,007-byte archive,
SHA-256 `74ed2206547d1036cf99e232babcf1e81feccca6bd5e97723d7012987f80db77`.
The older checksummed b9c95e4b shader kit also built the integrated source.

| Generated module | Stage and Tower entry | Bytes | SHA-256 from extracted app |
| --- | --- | ---: | --- |
| count | compute vertex_count | 516 | `4183cf7286a62dcdebe29cc7d556d99d657b82c782806f1db306212c15a2ebf7` |
| triangle | vertex vertex | 820 | `5a694b3ee348be8f3a2957845acf0976c7564601f500e7c934a2fb9766f030d1` |
| draw_color | fragment pixel | 876 | `419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70` |

The extracted executable and all three vendor libraries contain arm64 and
x86_64. Both LC_MAIN offsets resolve to bundle_main and both executable slices
specify minimum macOS 12.0. Each binds libSystem, SDL and the Vulkan loader.
The app's Frameworks rpath and SDL framework symlinks resolve, and the ICD
manifest resolves to the bundled MoltenVK. All 42 SDL and 72 Vulkan imports
per slice exist in the selected vendors' exports. All six shader modules
passed Vulkan 1.1 validation and their hashes were present in both native
slices. Static checks covered code pages, both executable resource/plist seals,
48 app resource records, 81 SDL records, vendor bytes and license texts.
Each slice relinked once after individual touches of the sample object,
runtime object, libSystem stub, SDL, Vulkan loader and selected runtime IR.
The next invocation was clean in all 12 cases. A runtime touch left the sample
object clean. Repackaging after the touches reproduced the archive.

**Linux control.** A separately linked ELF using the same bundle entry and
extracted resources ran from a different writable directory on the X11
desktop. Adapter 0 was the discrete NVIDIA GeForce RTX 3060 Laptop GPU,
driver 615.71.09, UUID ede38fa85d359c56d65f1daa39181f4c. It used family 0
for graphics and present, FIFO, BGRA8 UNORM (44), and three images per chain.
All 12 fenced frames preserved the guarded command and matched all 2,842,338
pixels over both extents. The 11,372,952-byte capture hashed to
`6f961402d78eb145e792a8b36f4232cd782b9b7d4c750c056e4340e341dbfd3e`.
The ordinary Linux build/run reproduced it, the acquisition recorder passed,
and the Win64 checker compiled to AMD64 COFF. Default and push-color controls
presented three frames each. A substituted fullscreen vertex, altered suffix,
altered small-image alpha, short capture and trailing bytes all exited 1.
Invalid generated-draw options exited 2. The first Linux control link lacked
libgbm. Installing its checked Debian runtime into the test prefix resolved it.

On the same Ryzen 7 5800H (8 cores, 16 hardware threads), packaging ran one
slice and one compiler job at a time. The comparison used the same native
compiler, SPIRV-Tools, LLVM and vendor inputs. A local directory mapped the
compiler to the kit layout required by the old packager. One cold-slice and
one reused-slice sample per recipe gave the following whole-process costs.

| Package | Slices | Wall s | User s | System s | Max RSS KiB |
| --- | --- | ---: | ---: | ---: | ---: |
| Assigned base | Cold | 4.68 | 3.92 | 0.80 | 182320 |
| Assigned base | Reused | 1.89 | 1.42 | 0.50 | 82980 |
| Integrated | Cold | 6.32 | 5.23 | 1.20 | 186020 |
| Integrated | Reused | 3.44 | 2.69 | 0.87 | 97264 |

Reuse still compiles and validates the stages, executes the CPU fixture and
seals the app. The four RGBA reference files contain 3,789,784 bytes before
compression. The packaging measurements exclude SDK download and native
compiler construction. Mac frame times and allocator retention are unmeasured.

On Linux the CPU checker passed ASan with leak detection. The instrumented
window passed the 12-frame comparison with address checks and reproduced the
capture. Full LSan reported 11,168 bytes in six allocations, the same size
and count as the prior X11 swapchain finding. This run did not resolve the
allocator's caller inside the unloaded library. TSan exited 139 during the
container personality check, before window startup. Mac sanitizer execution
and Tower source-level UBSan remain open.

**Native Mac qualification is pending.** Host 4 is Linux and this assignment
had no authorized Mac with a presentable Metal device. Apple codesign and
Gatekeeper assessment, dyld and ICD selection at launch, Finder presentation,
Retina dimensions, fullscreen entry/restoration, compositor capture, the two
MoltenVK swapchains and their actual guarded readback need native runs. No
Mac adapter, completed frame, pixel result or hardware timing was recorded.
