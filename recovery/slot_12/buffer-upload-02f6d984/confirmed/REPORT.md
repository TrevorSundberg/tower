# Host 12 staged buffer upload recorder

Assignment `02f6d984-af93-43f1-ac69-b7eea816b045`. The local main checkout
started from the complete offline `44f2cdf6d29e20f00b8d0ead7c1bfec721c46933`
tree. The rendering manager forwarded the confirmed contract from Draw
`41d8b9badce3e6520d43b798c44cbb7e19b6d57c`, draw.c blob
`7b6ee8f42bbde29790364d3de73a5d75216cbf1d`, lines 1943–1952 and
1954, 1970–1979. Source implementation is `2ebc7ab2f`. HEAD, tree.txt
and commits.txt identify the complete replay input. Source and fixture
work used only the local rendering tree. Draw, compiler, fleet, queue
entry and Windows DLL are outside these changes.

**Ready for local review.** The standalone 1,152-byte object and 13,600-byte
Linux x86-64 DSO are in bin/ with the linked C consumers. The sole public
symbol accepts the primary, staging buffer, destination buffer and logical
byte size by value and returns void. Its complete dependency surface is
vkCmdCopyBuffer and vkCmdPipelineBarrier2. The header, exact field table,
ranges, pointer lifetimes, build/link steps and host results are in
buffer_upload_record_v1.md. These are isolated recording and device tests.
Draw application integration remains open.

## Reproduction

Extract and run the following on the pinned host 12 SDK.

```bash
sha256sum --quiet -c SHA256SUMS
LOCAL_TOWER=/tmp/finish-b820dd37/src REPLAY="$(mktemp -d)" bash replay.sh
```

The replay initializes local main, verifies the base-bounded Git bundle,
checks the final source tree identity and bootstrap/tool hashes, and
builds everything offline. The header compiles in an external C translation
unit. The raw oracle uses SDK initializers. The linked consumer has one
undefined recorder symbol. The trace interposer exports Vulkan calls only
apart from its support functions. recorder-symbols.txt, recorder.disassembly,
link maps, imports and raw observer logs are included. source.bundle applies
to 44f2cdf6. from_calibration.bundle applies to 916cec9f3. The exact initial
job packet is preserved under previous/916cec9f3.tar.gz.

From a clean checkout at HEAD with `e` set to the extracted packet's absolute
path, the standalone commands are:

```bash
export OUT="$(mktemp -d)"
bash "$e/build.sh"
bash "$e/record.sh"
bash "$e/negative.sh"
bash "$e/exercise.sh" raw shared direct
bash "$e/trace.sh"
bash "$e/large.sh"
bash "$e/oracle.sh"
bash "$e/regress.sh"
```

The first replay encountered a missing output directory for the recording
checks before invoking their executable. record.sh now creates it.
replay-missing-results.log and its exit file preserve the failed attempt.
replay.log and replay.exit contain the subsequent fresh replay, including
the final comparisons of both library artifacts, captures and signed finish
responses. The report's earlier GPU measurements used the identical code
tree. The bootstrap rejected hexadecimal constants and unbraced else-if
during development. smallest.log and build-first.log preserve those results.

## Results

| Check | Observed |
| --- | --- |
| Device selection | Vulkan 1.3.289, enabled synchronization2, discrete NVIDIA GeForce RTX 3090, PCI 10de:2204, UUID cd3d9791fe794e0b3ec29fc16b74d31c, driver 565.57.01. Family/index 0/0. |
| Exact 73 bytes | Raw C, C with DSO and C with Tower object each exited 0 after 64 alternating retired trials. Zero Khronos validation warnings/errors. One payload, both capture sizes and all digests are in results/. |
| Full 64 MiB | Raw C and C with DSO each exited 0 after two retired trials. Every byte of both 67,108,880-byte guarded observations matched the independent Tower oracle. The two raw captures are losslessly compressed under results/. Selected destination flags were DEVICE_LOCAL only, with separate coherent staging and readback. |
| Original recording arguments | Probe observed one copy on the original primary and buffers, zero offsets and size 73, then one dependency on that primary. It checked the complete global VkMemoryBarrier2 and VkDependencyInfo and logged both descriptor addresses while live. The recorder returned before end/submit/idle. Each readback used another recording and an explicit transfer-write to host-read buffer barrier. |
| Width and fault isolation | Stand-in recording-only controls checked 1, 73, 67108864 and 4294967369. Both passed. Independent mutated Tower initializers gave distinct exit-3 copy/dependency diagnostics in the recording loader. |
| Existing signed finish and async queue | The raw and linked recording matrix returned −4, −1 and +1 at each end/submit/idle stage with the expected E/ES/ESI prefix. The log matched the reviewed control byte for byte. The prior four-entry DSO reproduced its accepted hash. Both GPU gate runs returned with VK_NOT_READY and later completed both fences after release, exiting 0. |
| Sanitizers | Both recording-only checks and both address-only GPU runs passed under Tower LLVM address instrumentation and C ASan/UBSan. The instrumented recorder and real loader path appear in instrument/. With synchronization validation LSan exited 1 in both device runs, 3408 bytes in seven allocations. The same Khronos layer with synchronization validation disabled passed LSan in both lanes. This comparison does not identify the unsymbolized owner. Final TSan recording and GPU runs exited 139 at its container personality check before main. One earlier recording-only external TSan run exited 0. Full TSan hardware and Tower source-level UBSan coverage remain open. |

For separate instrumentation run `bash "$e/sanitize.sh" address` and
`bash "$e/sanitize.sh" thread` after the standalone commands. Each records
all statuses and returns nonzero for failed checks. Run
`bash "$e/diagnose.sh"` for the separate leak comparison. No actual device
loss was induced. The first/second host recording latency, process wall/CPU,
RSS, before/after large-fixture cost and memory tradeoff are in the source
journal and the original timing files. Sampling used one process, calling
thread and queue at a time on the same AMD EPYC 7282 and RTX 3090. Each
short sample checked 64 transfers and synchronization validation. The two
large captures are independently reproducible from oracle.tower and
results/control-digests.txt.

Final replay at `aa520bf5c1a479bfe34fdf341a647558487701c9` exited 0. clean/ contains the fresh process statuses and matching artifact hashes.
