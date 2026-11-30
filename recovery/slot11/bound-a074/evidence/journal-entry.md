
### Bound vertex color compiler download and editable Playground sources

Rendering assignment a0745bf7-79d1-4adc-abf8-21978192fd55 on host 11 used
the 14,933-byte source.bundle from b24818ca. Its SHA-256 is
56690aa25adfe4622579870a0fedb8b76e8b31cfb9e684d98425ec75f1c56712.
Git verified its public prerequisite 4eb4d966 and supplied review tip
6626191de7581b4c3d597277fca314b1741093d3, tree
eb13d2f3171633e1c64cf08e70403e675a5c770e, implementation f0d22c1c.
Host 11 checked the producer evidence archive against its intake checksum
and its extracted member ledger. The source checkout came from the bundle.
The initial pull in the shared host checkout conflicted while replaying
bebb7951. Aborting restored a26bba27 with all 19 unpublished commits.
Local main checkouts kept the frozen build and journal integration separate.

The established Linux development package procedure used the checked-in
bootstrap (7430bdb3), LLVM 19.1.7 Release, one Ninja lane and one Tower
compiler job. The build command was
`bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1 -DCMAKE_SKIP_RPATH=ON`
with TOWER_NATIVE_BUILD set to a fresh cache. Host 11 was Debian 12 x86-64,
two Intel Xeon E5-2699 v4 sockets, 88 logical CPUs and a 10.56 CPU quota.
GNU time observed 134.71 s wall, 133.45 s CPU and 787548 KiB peak RSS.
This measures a clean packaging build. The comparison against the host 2
binary uses the same inputs and makes no cross-host timing comparison.
The package_bootstrap, package_playground_assets and verify_compiler tools
were built from the freeze using build-bootstrap.sh --tools. The new native
package qualified from a fresh extraction, with 68 checksummed payloads
and 2914 source hashes. The development relocation suite passed and the
restricted lane observed the expected missing Clang. The producer used an
LLVM RUNPATH. Relinking the delivery objects with that RUNPATH reproduced
the stripped producer binary. Installed Tower sources matched the producer,
and the nine runtime IR texts matched after excluding the ModuleID path line.

The editable project contains 858 rows. All 832 source-backed rows matched
the frozen file bytes. All 26 generated rows and all reactor recipes matched
the parent. The rebuilt Tower source collector returned 810 rows. The first
collector compile needed explicit Bedrock and Foundation paths to avoid a
duplicate i32 identity. A preflight that assumed a fixed file set detected a
new compiler/units/driver_linux_x64.tower row. The packaged project includes
it in the ordinary sorted order. The other delta is backend/spirv_compute.tower.
The 25 packaged build units and the selected threaded transport compiled
from the materialized project. Their 414 source file hashes matched the
previous reactor dependency ledger. The 440 native dependency hashes and
the complete development.json are in the packet.

The extracted download emitted the 856-byte bound vertex and the 472-byte
flat fragment for vulkan1.1 and webgpu-spirv at --jobs 1 and 4. All four
bound vertex modules matched 5bcb21a74b862fe326274d4e22037deb10767225887ad22cae506354981adef7.
All 24 candidate modules passed spirv-val --target-env vulkan1.1. The
20 legacy modules matched the retained before/after files and an extraction
of the ebbb0270 download. Each width/profile refused signed_color, preserved
the preceding module and depfile, and the predecessor refused the new vertex.
The package reproduced the reviewed offline WGSL cb12135f. An initial
comparison used the checked-in WebGPU draw_color module as a Vulkan oracle.
The final comparison uses each target's own sealed module. Naga resolved
its input after the command used paths relative to its working directory.

A CPU-only wrapper ran the frozen check_frames calculation against the
producer's complete before/swap capture. Both 2048-pixel frames passed.
The sealed missing-swap control failed at frame 1, (55,12), expected
4281928645, observed 4294286097. The first wrapper launch lacked
libatomic on its loader path. The ordinary legacy frame checker required
its three/zero packet files and CPU reference images in its working directory.
The extracted compiler built that fixture and checker. The generated packet
bytes matched the deployed inputs. The zero-buffer flat and generated-draw
captures each passed 12 packets and 2,842,338 pixels against the new CPU
outputs. The host 2 Vulkan receipt independently records RTX 3060,
driver 615.71.09, signaled fence, coherent staging, zero validation
warnings/errors and both bound-color frames. On-device WebGPU for the new
bound input and the producer's hardware TSan limitation remain open.

Candidate Pages d8b3740183d7e4be694de8a5386c306b4c4777d0 has sole parent
fe3460bc13bb5dcc78680ce638feb905961ad761 and tree
8127d5485627571e2f5604b889854c9f5b5db502. All 150 retained asset digests
match, including the existing shader_indirect page, every prior download,
the installer, the four reactors and the editable project's support files.
The new manifest preserves the parent's build receipt and provenance.
The archive contains downloads/6626191d-linux-x64.tar.gz
(SHA-256 660e6f254df4efa597c2e73d774a27bf2e24b54c2f23ede376fdf6a92c681174).
Its driver hashes to d3298a0a5659d2cfb68c0a16792cb87445c7ff0fdf4f712aec45d00c1e467a8c.
The editable project hashes to 5534684b432764d2c48ec64a76e3df37ea8738edd12f29a4c6eb9e7391615332,
the manifest to 7abb4962468cec842e33ffcd8992555a5ebe9c6cc5aa84c6d3f5995494ba66eb,
and the normalized site archive before the build receipt to
9ae5be022098082d6998abbad6a3d509dae94618a17f0d529d4f129f17a788d0.

The stock loopback deployment check ran on this exact candidate with
Playwright 1.65.1 and Chromium headless shell 159.0.8154.6. The first
launch stopped on a missing libnspr4; the retry supplied the host's
existing Debian browser libraries. All 152 HTTP responses matched,
desktop and Pixel 7 emulation each returned 42 with zero page errors,
and both downloaded Linux x64 executables printed 5, 84 and 42.
The successful run took 99.30 s wall, 55.74 s CPU and 321556 KiB peak RSS.
The rendering manager owns public delivery and the subsequent Jenkins check.

Public main advanced from da8c4744 through 4efed449 to c44c62d0 while
Pages stayed fe3460bc. Local merge 3777c5cc preserves c44c62d0 and the
reviewed build commit. All 440 native dependencies, 414 reactor dependencies,
the collected editable rows and the sealed sample inputs also match that
merge. The development package's full source ledger still names its frozen
build revision. The concurrent native Mac and Windows window changes keep
their own source and test identity.
