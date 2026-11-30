# Slot 12 native Vulkan validation qualification

Assignment `dffd6ea4-cff2-4608-b654-cfe90df3d88e`. The bounded Git bundle
requires reviewed SDK `5367d7ef4c419f5059cbb4345f7737b383d9c6c5` and supplies
`f66aff30581aade784e9df6b7afcb51c0d7e62a5`. Its SHA-256 is
`aa70375fa87b775b323b921e1f87ac96cff3f963d6dadd289b48a025f706b271`.
The separate input `inputs/probe.bundle` requires `2ad02007`. The portable
probe in the output tree has the same Git blob as that input. Four test
files and the project journal are the full source delta. Rendering owns
publication. The original shared checkout retained its unstaged readback
document and existing seven local commits.

## Native outcomes

| Configuration and action | Original counter after return | Process exit |
| --- | ---: | ---: |
| Explicit application GENERAL warning / info / no submit | 1 / 0 / 0 | 1 / 0 / 0 |
| Force-enable external Khronos, warning / info / no submit | 3 / 2 / 2 | 1 / 1 / 1 |
| Explicit sync request, overlapping fills / barrier control | 1 / 0 | 1 / 0 |
| Same implicit layer, identical fills, sync on / off | 1 / 0 | 1 / 0 |
| Same implicit layer, transfer barrier, sync on / off | 0 / 0 | 0 / 0 |
| Healthy ordinary counted application | 0 | 0 |
| Missing requested explicit layer | 1 during instance creation, VkResult −6 | 1 |
| Unset action / invalid action / invalid external setting | No instance request | 2 / 2 / 2 |

The installed Khronos library was 1.3.239. NVIDIA ICD selection and all
three manifest files are under `inputs/`. The real device runs selected
RTX 3090, PCI vendor/device 10de:2204, UUID
`cd3d9791fe794e0b3ec29fc16b74d31c`, Vulkan 1.3.289, NVIDIA 565.57.01,
physical index 0, graphics family/index 0/0. The application transport
probe only opens an instance. Commands and loader records distinguish
explicit, implicit and forced layer installation.

The transport emitter is `debug_submit_probe` in the reviewed Tower fixture.
The native call resolved from the owning instance with
`vkGetInstanceProcAddr`, used GENERAL (1), ID 12479,
`Tower-4aa5f564-warning` or `Tower-4aa5f564-info` and severity 0x100 or
0x10. The installed callback observed the warning between submit entry
and return. In the forced controls the loader itself reported two
`Loader Message` warnings, ID 0, severity 0x100/type 1, through the
temporary create-chain descriptor. These count on native Linux. Info
submitted after installation added zero. Layer-search/insertion lines also
appear on stderr. In each traced process, the installed and create-chain
registrations referenced the original user slot. Its last count survived
messenger then instance destruction. `logs/{warning,info,control,forced_*}.gdb`
record the callback address, submitted data, registered pointer, counts,
backtraces and actual process exit.

The independent recording-only emitter is the Khronos synchronization
validator. The second `vkCmdFillBuffer` on bytes [0,4) produced
`SYNC-HAZARD-WRITE-AFTER-WRITE`, ID 0x5c0ec5d6, ERROR/VALIDATION
(0x1000/2). The text names the two transfer writes. Compare
`logs/implicit_{on_overlap,off_overlap,on_barrier}.gdb`. The debugger
matched command and buffer handles within each run and observed pool,
device, messenger and instance release. It checked for queue submission
at both core submit entry points. Only the barrier control inserted a
transfer-write→transfer-write dependency. These tests discarded their
recordings. GDB stage 0 denotes instance creation, 3 denotes the resolved
application submit call, and 4 denotes the second fill.

The healthy executable and its released SO are included solely as frozen
inputs. The ordinary executable rebuilt byte-for-byte. `logs/healthy.gdb`
shows the live submission fence, successful wait and the subsequent host
map. `logs/healthy.mapped.bin` is the direct 80-byte dump (SHA-256
`2c942741acc1bea10c77699bff5cca4caeace9305dee698a0d898db17b50b556`).
`logs/initial/healthy.112` contains both headers and guarded pixel arrays
(SHA-256 `a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`).
`logs/fixture` records shader rebuild/validation and verification of the
row-copy and oracle Git sources. The fixture commit is `3dd5f11f`, child
of `a580e70a`. The retained SDK documents Draw reference `36f61b4b`.
The healthy shader evidence and process timings apply only to this native
Vulkan scope.

## Clean replay on the prepared Linux worker

Use a local Git reader containing the named parent and an unused output
directory. From the extracted packet:

```bash
sha256sum --quiet -c SHA256SUMS
bash commands/replay.sh /tmp/draw14-637672b2/src /tmp/validation-reproduction
```

`logs/replay` is the final clean replay. It fetched the parent alone into a
new repository before applying the bundle, archived the verified tree,
verified the packaged bootstrap, built with the checked-in recipe, and
reproduced the test ELF and all 13 direct process stdout/status pairs.
Raw loader stderr from both runs is included. Exact commands, tool paths,
sysroot, layer configuration, captured streams, original errors and
instrumentation are in `commands/`, `inputs/`, `logs/`, `san/` and
`build/`. `commands/healthy.sh` rebuilds and observes the untouched counted
program. `commands/deps.sh` verifies each persistent link input separately.
Set `WORK` to the reproduction directory before running these scripts.
The fresh output directory requirement protects previous logs. The checked
recipe in the source tree also runs directly from an archive.

## Native costs and open instrumentation checks

`profile/process.tsv` compares the original submission body under a
minimal instance-owner harness with the new entry on the same CPU and
ICD. It checks every stdout byte, stderr and exit. Sample 0 is the warm-up.
Seven subsequent pairs had median wall 0.16–0.17 seconds, median user/system
0.02/0.14 seconds and median peak RSS around 73,100 KiB. The synchronized
barrier test with and without sync validation used identical commands and
stdout. Off/on medians were 0.31/0.34 seconds. Three compiler samples
at one/four jobs include the added recording path. See `JOURNAL.md` and
`profile/median.txt` for memory and compiler costs. These are whole-process
times on an EPYC 7282 (32 logical CPUs, cgroup quota 15.36) with one process
under test at a time.

ASan covered all five normal explicit modes. The info/control/warning
paths and four-thread atomic counter check completed with leak detection.
The sync overlap and barrier runs with leak detection returned sanitizer
status 76, with 3,384 bytes in six allocations and 3,408 bytes in seven
respectively. Raw stacks include the Khronos library. Both runs reproduced
their expected application outcomes with leak detection off. The optimized
Tower callback calls libatomic's `__atomic_fetch_add_4`. Instrumented
IR and ELF link maps include the callback, its callers, the host allocator,
libatomic, Vulkan and the sanitizer runtime. The stress harness used actual
pthreads via libc. TSan completed the native info path and 256 increments
across four pthreads. Full-driver overlap and barrier stopped on SIGSEGV
inside the TSan runtime on a driver thread after main. The separate pre-main
personality refusals are retained. Tower source-level UBSan remains
unavailable with this compiler. These failures keep the aggregate
instrumentation check nonzero. `logs/sanitizer-findings` and
`logs/sanitizer-findings.exit` report that result.

The capture used `commands/sanitize.sh`, `commands/thread_sanitizer.sh`,
then `commands/check_san.sh`. `logs/observer-first/` preserves an obsolete
GDB script and its partial results. The corrected traces explicitly process
intervening callback stops. Two initial Tower parse errors and the initial
baseline import diagnostic are in the build logs. No browser, GPU rental,
release library build or external publication was used for this assignment.
