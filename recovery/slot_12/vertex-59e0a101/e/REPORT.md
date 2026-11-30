# Relocated Linux vertex-color release

Assignment 59e0a101-ac4c-4b35-84c3-262f198dfe4e, host 12. Acceptance passed.
The published flat-only archive was tower-vertex-color-19f80510-linux-x64.tar.gz.
The candidate is release/tower-vertex-color-b4f16158-linux-x64.tar.gz,
1,300,623 bytes, SHA-256 a4224b17192a11e506b2e4c0f48c7162b0006dcde655414e017857937a8384ec.

## Review and integration

The build source is public b4f161586d2125fa63d0b701e6999244a645bd7e, a
descendant of 3e59a792. The original host checkout has seven unpublished
commits and an unrelated unstaged edit. Its initial pull refused the edit.
A separate local main preserved that work. An initial shallow fetch crossed
a concurrent publication and the rebase in the new checkout was aborted.
The final review used full main ancestry. Its dependency is public
cd475b73196d415257aa1ae5bde2946a13391df2. Fresh builds before and after
reconciliation generated identical selected executable, run script and shader bytes.

The 8 KiB source.bundle ends at 46348743440ca3797813dfba29d966fdcebde958.
The complete review.bundle adds the archive at c2bef4ce78994c601ece95dc3926c9dda7453ae2.
For integration use the complete bundle. Both bundles advertise refs/heads/main
and have the same public prerequisite. The release/ file also stands alone
as the publishable input. The final path in Tower is
playground/examples/downloads/tower-vertex-color-b4f16158-linux-x64.tar.gz.
The castle and the historical vertex-color downloads retain their addresses.
The manager owns publication, the hosted check and Jenkins. No worker push.

## Acceptance evidence

The manifest identifies one input with an empty required-member map.
It verified at 2,082,746 bytes and SHA-256
2250ba1fab990a28c8d17d0a122329c4e76b01de6a8656f363a252d89abba059.
All 418 indexed files passed. prior/ contains the selected accepted captures
and extracted stage bytes. The comparison uses the qualified three-quarter
set, pkg-w unscaled control and pkg-flat two-triangle control. The selected
vertex (880 bytes) and fragment (384 bytes) also equal sh21 and sh22 from
the accepted traced hardware pipeline.

A no-argument external launch used the extracted open, run and
tower_vulkan_window --bound-vertex. Six vertices drew two triangles. C
swapped the colors. The candidate matched both prior PPMs and a fresh run
of the original 19f80510 download. With --three-quarter or --perspective,
three vertices drew the unequal-w triangle. The executable, working directory
and mapped lib/libSDL3.so.0 resolve under "Relocated desktop/tower-vertex-color"
in all three live processes. The syscall traces identify both shader opens
for each perspective mode inside that directory. The missing-fragment
control had the real shader in the caller's directory and returned status 1
before presenting. The packager refused a valid unscaled module substituted
for the scaled one, also status 1, and left the output absent.

Host 12 used SDL X11/Xlib, private TigerVNC 1.12.0 at 800x600 with Openbox
3.6.1 and no separate compositing manager. Vulkan selected adapter 0,
discrete GeForce RTX 3090, NVIDIA 565.57.01, UUID cd3d9791fe794e0b3ec29fc16b74d31c,
graphics/present family 0. The FIFO BGRA8 UNORM swapchains had three images.
The X11 checker compiled the ordinary Tower oracle and used the extracted open
from its external capture directory. Each unchanged X11 client received C
and Alt+F4. Both perspective clients were resized to 192x96 after C.
Khronos synchronization validation was confirmed with no reported validation
warning/error. All 22,528 RGB centers passed for the scaled pipeline. The
22,528 unscaled control centers and the 4,096 flat control centers also
passed. The three scaled P6 crops matched the accepted Quadro RTX 6000 run
exactly, including the 192x96 edited crop.

| Frame | Extent | SHA-256 |
| --- | --- | --- |
| Original | 64x32 | dabe328781642713077eabd846f15bbf4f1afa1b42e2fe0f809d45a43911ec05 |
| C | 64x32 | 52e691a22b95414cda41ea0715b2f5887f3ec1a0fd4e6ade9830aa3f0510d683 |
| Resize | 192x96 | 673391afa1fb38f2c449d09cfdd2527a41a5068ad09c1dd1f59a900535bc6fab |

The check covers the virtual X11 desktop. Wayland, physical scanout and GPU
timing were outside this run. The compiler, libraries and synchronization
code were existing inputs. This job adds no sanitizer or runtime benchmark claim.

## Replay

From this extracted evidence directory run `sha256sum -c SHA256SUMS`, then
`bash compare.sh` on Linux x86-64. The replay verifies the download, its 21
payload digests, the two selected SPIR-V files, all eight color crops and
both sets of perspective pixels through the retained compiled Tower oracle.
The final-* directories include X11 root captures, geometry, PPMs, fixtures
and validation logs. Independent recropping uses xwdtopnm, pamdepth 255 and
the absolute client X/Y and width/height in each matching geometry file.

The sample README in the review commit gives prerequisite libraries and
portable build, package, launch and checker commands. Host-specific compiler,
linker and display configuration is in host-env.sh and cc. The published
bb8ff1d4 download matched 1448e04120b9b3e6918282878556b77f4a6cd9d8d541a1085c56b36079c3fe07
and its 74 checks. Set TOWERC to its extracted towerc and SDL3_LIBRARY to
the libSDL3.so.0 extracted from the pinned 5824adeb desktop download.
On this host the first build reached a missing cc, then used the accepted
packet's Clang/LLD driver with the Debian sysroot. The completed ordinary
build uses LLVM 19.1.7. From the review checkout run

```sh
scaffolding/examples/vulkan_generated_draw/build build/vertex-window-factor --three-quarter
scaffolding/examples/shader_vertex_color/linux/package.sh build/vertex-window-factor \
  playground/examples/downloads/tower-vulkan-window-5824adeb-linux-x64.tar.gz ./candidate.tar.gz
mkdir 'Relocated desktop'
tar xzf candidate.tar.gz -C 'Relocated desktop'
export PACKAGED_OPEN="$PWD/Relocated desktop/tower-vertex-color/open"
scaffolding/examples/shader_vertex_color/check_window build/vertex-window-factor build/scaled --three-quarter
scaffolding/examples/shader_vertex_color/check_window build/vertex-window-factor build/unscaled --perspective
scaffolding/examples/shader_vertex_color/check_window build/vertex-window-factor build/flat
```

Two independent packaging stages on EPYC 7282 (32 logical CPUs,
affinity 0–31, one gzip stream) with normal filesystem caching produced
the same archive. Their timings appear in the journal and *.time. To
reproduce the archive without linking, pass the extracted release directory
as the first argument to package.sh.

The local distribution started from public Pages 3fc36ed3 and incorporated the
release, download index and new asset hashes. All 203 hashes passed and
kinmen-build.json compared identical to its base. The normal build packaging
fixture validated 162 and 150 hashes in its two configurations. The existing
desktop-games Playwright test downloaded all five archives from local staging
on desktop and mobile Chromium, checking the new path, suggested filename,
size and SHA-256. See site-packaging.log, staged-assets.log and local-downloads.log.
