# Linux Vulkan twelve-entry package, host 12

Job a3a243ec-a83c-472e-b33a-e49241ac1273. Local source tip
`92f70929f26712511a0485a7c0a977c850b1871f`, tree
`98217cb1638fa5eae11b91cedbddc1bc566ac439`. The Git bundle advertises
HEAD and refs/tags/jobs/a3a243ec-a83c-472e-b33a-e49241ac1273. Its sole
prerequisite is the assigned eleven-entry base
`8edf50ba4dd8902c4ae6a8de23c5c987776873d3`. The job made no pushes.
The original shared checkout had an unstaged readback_v1.md change on
a main seven commits ahead. Its initial pull refused to rebase. All job
commits are in a fresh local checkout on main.

| Input | Provenance |
| --- | --- |
| Eleven-entry release, original C client and nine object digests | rendering/linux-vulkan-library-322c325f, build bef3026f, frozen base 8edf50ba. Checked host-12 packet 322c325f. |
| Preflight Tower source and public header | rendering/vulkan-image-format-preflight-098ed838 at b68b1835. Blobs match implementation 745336fa. The later remote 9d5bff4b documents Draw adoption. |
| Raw SDK controls, retained caller and query verifier | b68b1835 source tree. Checked host-12 packet 098ed838 at 91737041 supplied the original object, standalone DSO, probes, compiled SDK boundary, compressed reference and fixtures. |
| ABI and bootstrap | Common base owns readback_abi. Pinned Linux x64 towerc, SHA-256 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896. source-blobs and the toolchain manifests identify the exact inputs. |

**Library.** Two clean source builds reproduced the 14,976-byte ELF in
release, SHA-256 `652949ebd1103e806b1e55ad5528a7b7b07bb0d338091bf0f62cec6254496ed6`.
A third link with a map compared equal. The nine existing objects match
their individual eleven-entry reference digests. The tenth matches the
original 1,192-byte standalone preflight.o byte for byte. The sole new
loader import is vkGetPhysicalDeviceImageFormatProperties. The twelve
exports appear in results/elf/exports, with SONAME libtower_graphics.so
and the single DT_NEEDED libvulkan.so.1 in release.elf.

**External C ABI.** The frozen sdk-all-combined (SHA-256 9869693d…)
produced the identical twelve rows with the old and new DSO. The new
SDK client, linked with one -ltower_graphics, returned 0 with all fifteen
expected rows. LD_DEBUG traces resolve all twelve entries in the same
new ELF. compiler-driver.sh also linked and ran the public C caller via
the Clang driver. For a real SDK query on index 0, results/sdk contains the
matching raw/new stdout, argv and binding route to the actual Vulkan
loader. Results/matrix and results/standalone/cpu hold the 32-case raw,
original standalone and aggregate query runs. Success, capacity refusal,
the zero/over/exact limits and private-slot clobbers returning −11, −1,
−2 and +1 check signed status and guarded caller outputs.

**Device comparison.** Old and new executables use the same retained
device.o, C fixture, shader SPIR-V and typed verifiers. paired-links.sh
and results/paired-links.log contain the exact two linker invocations.
The old route adds -ltower_preflight and uses the original eleven-entry
DSO. The new route has one Tower dependency, -ltower_graphics. The same
forwarding test wrapper records each caller vkAllocateMemory request size
on FD 12. All Vulkan allocation calls retain their real implementation.
The application resolves preflight, create, view, region building and
upload recording to the released DSO. See results/gpu/new-trace/bindings
and package.bindings for the absolute runtime filenames and probe chains.
The direct C client resolved the query straight from that ELF to
/tmp/tower12/sysroot/usr/lib/x86_64-linux-gnu/libvulkan.so.1.

The device verifier checked the selected physical handle and all five
query input fields against the SDK descriptors. Each complete run
verified ten image creations and views, twenty device allocation requests,
five uploads retired before staging release, sixteen sampled reads and
189 ordered lifetime records. All 103,158,144 guarded bytes equaled the
old raw SDK capture, SHA-256
`140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b`.
The original and both new compressed captures are included. Success
returned 0. Oversize, injected query −11, image −2 and view −2 returned
caller status 1 with the expected diagnostic and release checks in both
links. The oversize lane recorded zero device memory allocations, image
or view creations, uploads or pixels. The driver reported max width
32768 for the requested width 4294967295. The ordinary physical runs
all reported zero synchronization-validation warnings/errors. Hardware
was physical device 0, UUID cd3d9791fe794e0b3ec29fc16b74d31c,
discrete NVIDIA RTX 3090, Vulkan 1.3.289, driver 565.57.01, queue 0/0.
Draw owns shipping application measurements.

**Cost.** See the new journal entry for the paired measurements on EPYC
7282 (16 cores/32 threads, CPU quota 15.36). Raw timing files in results/gpu
and results/bench give monotonic wall ns, user µs, system µs and peak KiB.
Each bench run measured two batches of two million checked calls using the
same recorder. Each timed GPU process had a fresh device, warm files and
all byte/retirement checks. The small overlapping samples permit no
inference of a rendering speedup. The preflight itself retains no heap
allocation. Driver-internal allocations were outside the observer.

**Sanitizers.** All ten aggregate units were instrumented, with the preflight
function excerpt and provider map in results/address and results/thread.
The recording executable used the fixture runtime and four libc pthreads.
ASan/UBSan C boundaries and LLVM ASan or TSan Tower builds each passed
4 × 32 checks per route. Aggregate CPU TSan needed four startup retries.
Hardware ASan with leak detection disabled passed guarded success and
oversize on both raw and common query routes. Full LSan exited 1 on both
with 4,187 bytes in 15 allocations under synchronization validation.
The aggregate with synchronization validation disabled passed the leak,
byte and lifetime checks. Allocation ownership is unresolved. GPU TSan
did not complete a device test. Both initial runs exited 139 at the
runtime personality check. Sixteen aggregate retries also exited 139.
The last raw retry exited 66 at a nested sanitizer SEGV before any image.
Preserved subprocess statuses and stderr distinguish startup, runtime
failures and completed checks. Driver, probes, validation layer and GPU
were uninstrumented. Results/first-client-link.log records a raw-ld
TLS link failure corrected with executable PIE.

**Replay.** Use a clone containing the two source input commits and the
host SDK/ICD described by host.env. On a matching host, run from the
unpacked archive directory with space for temporary outputs.

```bash
sha256sum --quiet -c SHA256SUMS
bash replay.sh /path/to/authorized/tower /new/work
```

The script imports the bounded bundle, rebuilds old and new libraries,
compiles original fixtures and public callers, and runs the ordinary
acceptance and timings. It checks the original 2×2 rendering oracle and
row-copy files from 3dd5f11f and runs their guarded CPU and RTX checks
separately. The first clean replay passed the hardware tests then failed
an unstripped caller comparison. Relocating the source changes three
private symbol names containing absolute paths. results/relocated-clients
holds the symbol tables and stripped digests. The corrected replay compares
both stripped device executables and normalized symbol tables. All release
DSOs, the preflight object and the SDK clients use exact byte comparisons.

To reproduce Clang-driver and instrumentation results on that build, set
the paths below. Run each sanitizer command separately and inspect its exit
status. The full-device leak and race checks have the open results above.

```bash
p=$PWD
w=/new/work
export SRC=$w/src FIXTURE_SRC=$w/fixture-src OUT=$w/controls RESULTS=$w/results
export NEW=$w/one OLD=$w/old
bash "$p/compiler-driver.sh"
bash "$p/instrument.sh"
bash "$p/san-run.sh" address cpu
bash "$p/san-run.sh" thread cpu
bash "$p/san-run.sh" address gpu
bash "$p/san-run.sh" address leaks
bash "$p/san-run.sh" thread gpu
bash "$p/gpu-tsan-retry.sh"
(cd "$FIXTURE_SRC" && bash "$p/no-sync.sh")
```

**Integration.** The eleven-entry reference is frozen at 8edf50ba in this
bundle. During testing its public branch advanced to 51a50ee8, which
adds Draw's eleven-entry shipping receipt to graphics_so_linux.md.
Carry that receipt forward when publishing the new tip. The new twelve-entry
hand-off covers Tower and its external fixtures. The manager owns publication.

The corrected clean replay returned 0 at 92f70929. clean-results holds
its independent raw outputs and results/final-replay.log the complete
invocation trace. The legacy SDK binary, twelve-entry release and the
five-texture hardware result reproduced. The 2×2 readback passed its
short-span, pitch and guard controls with active-byte digest
`f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88`.
