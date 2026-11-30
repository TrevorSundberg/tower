
### Host 12 receiver qualification for the flat-u32 Pages distribution

The supplied flat-u32.bundle was 12,906 bytes with SHA-256
`99666eabae0640827939b0d6ee7b839bb1165f43ce5ca6bfce0f0d744807a3be`.
A fresh depth-one fetch of public ff33a9a3 and the bundle restored commits
7755166, e7fc543 and fafc398a. A local shared clone of the partial checkout
first failed on missing delta bases. The shared checkout's initial pull
refused an existing edit and seven local commits were preserved. The
selected public Pages parent is 63e139e58e364897192bedd700b9520d576be151.

The native tower-driver.o depfile contains backend/spirv_compute.tower via
host/driver_spirv.tower. The editable packager inventories the whole backend
source directory. A first collection against the older host cache lost four
portable and two LLVM/cross export arguments despite reproducing the support
archives. The shipping recipe requires the actual public reactor bytes at
the packager's export-discovery input. The first clean native link also
recorded the host's private LLVM library directory in DT_RUNPATH. The
distribution build requests CMake's standard CMAKE_SKIP_RPATH option so an
installed system LLVM 19 can supply the shared library on another machine.

The release build at `fafc398a653859feb7d5b0dddea296574e6ab664`, tree
`f80bffb49c4edaea9e2861a30537fa265d2d4bc2`, ran
`TOWER_BUILD_JOBS=4 bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1 -DCMAKE_SKIP_RPATH=ON`
with the checked-in 7430bdb3 pin and LLVM 19.1.7. The ordinary
`package_bootstrap` included the pinned LLVM license and 67 verified
payloads. The downloadable archive `downloads/fafc398a-linux-x64.tar.gz`
has SHA-256 `3ec9444eb483a32792052a9a4f28c8636b45c6aa76c424ca1c2cc966a762e57b`.
The ELF is `04a2ef48f0f94c8e37bcdfa9416c70bb6d5ceb8817af29697a9ca339bb5f4914`.
A second extraction ran in an empty environment with Debian Bookworm
libllvm19 1:19.1.7-3~deb12u1 and spirv-tools 2023.1-2, both checked against
APT's package records. The extracted CLI ran the published shader commands
at jobs 1 and 4. Both validated modules and their disassemblies matched the
producer (956 bytes, 5c50568f for vertex and 472 bytes, cd6708d5 for
fragment). The signed i32 pointer failed at both job counts and for both
profiles. Its output and depfile survived each failure. Each installed driver
also compiled six legacy shaders at each job count for both profiles. All
24 outputs matched each other and the reference bytes in the producer's
301-entry inventory. Graph, Fast and linked native execution each returned
42 for both temporal import controls. An initial comparison of installed
resources found nine generated LLVM files with different build paths in
their ModuleID header. Replacing only that exact prefix on line one gave
byte equality in all nine. The remaining resources and license matched.

Host 12 ran Debian 12 on an EPYC 7282 with CPUs 0–31 and a 15.36-CPU quota.
The clean release build took 43.33 s wall, 128.81 s CPU and 796,024 KiB
maximum process RSS. Twelve legacy shader CLI invocations per width per
driver (one trial per fixture and profile, previous then candidate) totaled
3.66/3.59 s wall at one worker and 4.65/4.69 at four. Total CPU seconds
were 3.56/3.52 and 5.09/5.07 respectively. Maxima were 72,712/72,888 and
77,216/77,564 KiB. These are qualification costs with warm OS caches.
Host 4 owns the separate fenced RTX 3060 Laptop GPU run (NVIDIA 615.71.09)
and 2,842,338 matching pixels. Host 12 checked its two readback fixture
sources against 3dd5f11f, a descendant of the a580e70a CPU contract.

Across the 40 paths changed since 317f03fa, the retained portable,
threaded, LLVM and cross build input inventories intersected zero paths.
The sole current import of the changed emitter belongs to the CLI.
The CMake change registers execution tests. The frozen-source project
packager used the verified raw public reactors for export discovery,
the retained support inputs and reversible source-prefix relocation in
depfiles. The full output matched the corrected collection with the
hash-identical retained tool. It took 24.72 s wall, 24.12 s CPU and
332,848 KiB peak process RSS. All 830 source-backed rows matched the
checkout and all 26 generated rows, 25 units, three reactor link plans and
11 support files matched the parent. The sole row change was the emitter.
Project SHA-256 is `39b340a9ba81a01f8f7598b17b302ba18a5d7a821e91c284a987607b53166588`.

The direct Pages child `d34103e2a4b43b68152f2326ab6135b321c3423f` has tree
`b5f50475d18ffec8f26c31042d8e3b1510894a31`. Its 128 assets include 126
byte-identical parent assets, the project and the new native download.
The previous receipt and provenance are nested intact. The installer still
pins fb0f85de; every preceding download retained its Git mode and blob.
The stock loopback verifier checked all 128 HTTP assets, desktop and
mobile each returned 42 with empty error lists, and real Linux selected
Wasm and Linux x64. Its wall/CPU/max RSS were 76.93 s / 44.51 s / 251,816 KiB.
Four downloaded x64/arm64 Linux guests printed 5, 84 and 42.

A clean receiver fetched only the public parent, verified and fast-forwarded
the bounded `deploy.bundle`, passed full fsck, and reproduced the site
archive byte for byte with SHA-256
`0635d3a695bcfc79a2bfcf33b9212dd703d07c0d3de94cbb8547511b5fbcfcbb`.
The 2,299,499-byte bundle SHA-256 is
`f8009579b1b665a75044366824d1b1bf23a7f4138c0269397591f2a8da36aaac`.
Assignment e790e401-90d9-47c4-9fce-ce41da73ddfc on the rendering queue
holds the commands, underlying hashes, receipts and logs. Current public
main e9919da8 contains the source prerequisite. The manager must include
fafc398a in published main alongside this Pages candidate. Hosted delivery,
Jenkins and the independent live Mac task remain separate.
