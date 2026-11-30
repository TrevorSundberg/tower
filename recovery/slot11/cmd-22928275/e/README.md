# Slot 11 · Win64 counted application

Assignment 22928275-029d-49dc-b62c-c2c991c676b6. Tested commit
`b96122b0710535a309201bec0905287ca5eadb19`, implementation
`76297ca8e183b86918e9e72013510fd27a5459a3`, bounded parent
`c74de3f0840248a679c4b8d4efa5244566392b67`. The two commits change the
Win64 callback imports and two documents. The build and the provider are
unchanged. The rendering manager owns publication.

## Replay

Extract the packet into an empty directory and run the commands there.
Use x86-64 Linux, an authorized local Tower repository containing the
bounded parent, or the included Git-free source and bootstrap. To fetch the
two commits locally, run `git bundle verify /path/to/review.bundle` and
`git fetch /path/to/review.bundle HEAD` in the repository. FETCH_HEAD
must equal the tested commit. The receiving repository in receiver.log
had only the parent at shallow depth one.

For build-only reproduction with the host toolchain installed, put LLVM
19.1.7 (Clang, opt, llc, LLD, llvm-readobj, llvm-dlltool),
glslangValidator 12.0.0 and spirv-val 2023.1 on PATH. The packaged
Tower executable needs its LLVM shared libraries on the host. The packet
includes all selected static target libraries and the host compiler
resources. Debian package names, versions, direct URIs and hashes for
the worker's tools are in fixtures/packages-sdk.txt and packages-gdb.txt.
The sysroot subset and Vulkan import library are sufficient for both
PE links. Reproduce all eight products per arm as follows.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
packet=$PWD
work=$(mktemp -d)
mkdir "$work/src"
tar xzf fixtures/sdk-source.tar.gz -C "$work/src"
export MINGW_SYSROOT="$packet/inputs/mingw" MINGW_GCC_LIB="$packet/inputs/gcc"
bash scripts/replay.sh "$work/src" "$work/out"
```

For the device, validation and fault qualification on host 11, use the
pinned extracted package directories and a fresh work directory. The script
creates its own virtual display and Wine prefix. It rebuilds both arms
using the packaged compiler and a seccomp filter denying socket and
connect, then executes the GDB, validation, oracle and loader checks.
The device phase needs the worker's GPU, Wine, Xvfb, X authentication
tools, validation layer and ptrace. The build phase runs offline.

```bash
set -euo pipefail
export PREPARED_SDK=/tmp/finish-cce07bd9/sdk
export EXTRA_TOOLS=/tmp/win64-4c63ff5e/tools
bash scripts/replay-device.sh "$(mktemp -d)/check"
```

The ordinary compiler links `application.tower` for
`x86_64-w64-windows-gnu --jobs 1 --emit exe --linker lld-link`.
Tower also compiles `sdk_fixture.tower --library --emit object` and
GNU-flavor ld.lld links its main with MinGW crt2.o. Full argv and compiler
flags are in logs/{base,export}-0.build.log. The immutable original
parent and changed tree were each exported in full with git archive before
building. The reduced source archive is a second verified replay input.
scripts/replay.sh makes the two-import arm from the same current source
with the parent's single sdk_fixture.tower. Both complete source exports
and the reduced archive reproduced all four PEs. The depfiles, target
library and source checksums, CRT linker response and input hashes are
under products/ and deps/. All eight independent touch experiments
(including the Windows runtime) rebuilt just the executable once.
GNU make 4.3 was extracted from the checksummed make.deb solely for this
test. Linker reproduce archives replayed via lld-link @response.txt.

From the directory containing the PE, the three shaders and tower_graphics.dll,
the normal guest command in both arms was

```bash
VK_LOADER_DEBUG=layer VK_LOADER_LAYERS_ENABLE=VK_LAYER_KHRONOS_validation \
VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT \
wine64 ./counted.exe counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv --external-layer
```

Use caller.exe for CRT. Actual process arguments, environment, image paths
and statuses are in logs/*.argv, *.err, *.exit and scripts/env.sh.
The benchmark also ran each PE at the identical path paired/application.exe.

## PE and loader identity

| Arm | bin/ ordinary PE | bin/ CRT PE | Graphics DLL imports |
| --- | --- | --- | --- |
| Control | before-ordinary.exe · 1720fc384e53229f6381180b0be03ebcd4c26349e88f9a0268d3b9e49ca1c5de | before-crt.exe · a8cdb2d5d700304d098a0bcfa03c0ddc2625ca1365d5345e56e7c46614e0071a | shader creation (2), counted recording (3) |
| Combined | counted.exe · 7df0631d1fb1043753eaf70962af056c87c21cc7a45e455986456e8d750487e0 | caller.exe · 3e97e97fee3824ee7fff91f27f6d757705b4b03f80e658be96b5b04a3b59b04f | both plus begin (4), end-for-submit (5), queue submit (1) |

Both SDK import libraries have SHA-256
`2d56f882882f90a67ae8a063899841b0968dc6d35476967eaf1fa53b5d0d945c`.
The sixteen-export DLL loaded beside each executable at
`Z:\tmp\cmd-22928275\e\bin\tower_graphics.dll`, SHA-256
`8fc64f24fd5491d129494dc6645be46680b87067e2288ac45f3614f242096ed7`.
The PE import/export tables and maps are under products/. Wine's
system32/vulkan-1.dll and winevulkan.dll mapped the real host
libvulkan.so.1.3.239, Khronos validation layer and NVIDIA ICD. See
loaded.sha256, logs/maps.out, logs/maps.err and each *-load.err for
the exact loaded paths and hashes. The selected discrete Quadro RTX
6000 was NVIDIA 10de:1e78, driver 615.71.10, API 1.4.351, UUID
26f60f6cead65faf0253a959b2e93a2d, physical device 0, family/queue
0/0. Wine 8.0 and this hardware were used for all PE device observations.

## Outcomes

All four PEs used the selected device's draw-count PFN twice and the
three validated shader modules. The paired command traces checked the
reset flags, begin descriptor, primary, borrowed command slot and
submit descriptor, fresh unsignaled fence, returned queue and loader
arguments. With five imports all three command entry PCs were in the
loaded SDK DLL. With two imports they were in the executable. Submit
tail-jumps to the loader, so its loader return address alone cannot
identify the wrapper. The GDB trace stops first at the wrapper itself.
The exact Wine callers, callee PCs and argument values are in
logs/*-cmd-0.out. The shader/PFN captures and positive/fault controls
are in logs/{shader,dispatch}-* and logs/*-device-{shader,draw}.*.

The signaled fence preceded mapping in all successful processes, with
zero validation warnings/errors. The independent 112-byte oracle is
`a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
It covers counts 0 and 1, two complete 20-byte indirect records, four
112233ff and four 4080bfff RGBA pixels, row gaps and outer guards.
The clamp control exited 1 and matched
`9d9541d989b15ae92d43eae70b32743be9d15949df48b84d185113d3b6840494`.
The fragment shader failure signed −2 left the destination slot empty.
Both PEs rejected short, trailing and digest-invalid shaders, an unknown
option and an unavailable guest layer with the expected diagnostics.
scripts/expected.sh independently constructs the reference. The CPU
row/short-buffer controls ran with the verified 3dd5f11f files. See
oracle-git.txt, recipe-inputs.sha256 and logs/row-controls.out.

| Mode on each combined PE | Real loader operations | Synthetic returns | Ordered signed diagnostics | Process exit | Subsequent guest ownership |
| --- | --- | --- | --- | ---: | --- |
| 0 normal | submit, fence wait, map | none | none | 0 | all four bound memory handles freed |
| 1 failed wait, recover | submit and same-queue drain | wait −1 | wait −1 | 1 | no map, fence destroyed and all four freed after drain |
| 2 submit rejected | neither submit nor wait reached driver | submit −2 | submit −2 | 1 | no drain or map, fence destroyed and all four freed |
| 3 failed wait and drain | submit | wait −1, drain −2 | wait −1, drain −2 | 3 | terminated with resources live, no map/destroy/free after submit |
| 4 uncertain submit and drain | no submit reached driver | submit −4, drain −2 | submit −4, drain −2 | 3 | terminated with resources live, no map/destroy/free after submit attempt |

Fault runs skipped only the indicated guest loader functions at entry.
GDB passed through the inferior's actual exit code. Both terminal paths
flushed the operation names, signed values and retirement diagnostic.
No driver-reported exhaustion or loss occurred. The normalization checks
compare the whole post-fence-creation loader sequence and the identities
of memory handles from bind to free. Raw debugger stdout, loader stderr,
exit and argv are in logs/*-cmd-*. Derived event lists, ordered results,
bound/freed handles and successful raw outputs are under normalized/.
normalized.log summarizes all twelve requested-base traces and ten
additional newer-tip traces. The guest process owns the resources in
the terminal cases until process termination.

## Costs and instrumentation

costs.txt gives same-host sample counts, wall/CPU medians, maximum RSS,
ranges and timestamped stages. Process medians (control → combined) were
0.355 → 0.455 s ordinary and 0.410 → 0.350 s CRT over eight samples.
Complete build medians were 9.390 → 8.930 s over three. Alternating
order, warm caches, one PE at a time, one submitting thread, dual Xeon
E5-2699 v4, 88 logical CPUs, 10.56 CPU quota. Each readback passed.
Six extra ordinary timestamped runs per arm had median reset-to-map
spans below the 1 ms trace resolution. Instance creation through queue
selection had medians of 261 and 186 ms. Per-command GPU times remain
unmeasured. logs/*alloc.out shows the same five Tower allocations and
matching releases in both CRT callers.

The paired native Linux ASan/LSan builds used the same fixture source
and uninstrumented Linux SDK library. With validation off, both exited 0
and matched the pixels. With the libraries resident and validation on
both matched the pixels and reported 4,023 bytes in 12 allocations
under LSan, including Khronos-layer stacks. The leak attribution remains
open. TSan failed first at the ASLR personality check (139), then on a
secondary thread in both arms (66). native/ includes the link maps and
instrumented capture IR. The restored 38-row and begin/frame recorder
executables, including trapping UBSan in their C harnesses, were rerun
under Wine. The ABI harnesses came from slot-11 packets 4c63ff5e and
a7c423bf. The application and GPU driver have no full UBSan coverage.
Win64 ASan runtime is absent from these tools and TSan is unsupported
for this Win64 target. Physical Windows, guest-layer success,
noncoherent memory and driver-generated errors remain unverified.

The first allocator debugger loop counted release stops as allocations.
The corrected observer tests PC and matches all allocation and release
addresses. The first ASan preload put the ICD ahead of the Vulkan
loader and aborted at enumeration; the preserved backtrace and the
repeated runs document the correction. A receiver fetch of unbounded
parent history hit a missing old promisor blob. Fetching only the
required shallow parent allowed a clean independent bundle import.

## Concurrent rendering ref

During checking the rendering SDK advanced to
`b1db999ae7b5d77e9ec261a1f5d0b6f822db6b4b`. A separate Git-free
export with this application's change produced ordinary PE
`0351d864f12acb21d1130103f3745359331df67c4ab8d611a39c40730a953881`
and CRT PE `e390a1d8903e9b145f47ba9545ce3801384d6d65c710d4aea78d070d0e880296`.
Both matched the published DLL and import library, full guarded output,
and all five command/retirement outcomes. tip/ and logs/tip-* contain
that separate Win64 check. Git's three-way merge-tree reported clean.
The review bundle remains bounded at the assigned SDK pin.

The standalone replay-device.sh rebuilt both arms from the packaged subset in a fresh directory and Wine prefix. All twelve normalized event and diagnostic lists and four complete successful debugger captures matched the original run. See replay-receipt/.
