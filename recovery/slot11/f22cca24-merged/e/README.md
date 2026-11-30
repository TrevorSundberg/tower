# Reconciled Win64 counted SDK on slot 11

Assignment `f22cca24-24d8-4369-b934-8f7359fa710f`. The top-level bundle
requires `ea88e0009af4eec24cd64db9d784f843e1413ccc`. Implementation
`1c6fb518` uses the published five-field CountedCalls with the two original
Win64 SDK imports. The review tip is `48e388f3d42f164f27a7ca740fbb8dfd0c7728be`.
See the journal section “Single-tree Win64 counted application with the
published Linux callbacks” for the measured results and limitations.

## Reproduction

From a Tower repository containing the prerequisite, with this packet
extracted to `$packet`, run the following on x86-64 Linux. Set PATH,
MINGW_SYSROOT and MINGW_GCC_LIB per the counted_win64 SDK README. LLVM
19.1.7, glslang 12.0.0 and SPIRV-Tools 2023.1 reproduce the checked
outputs. The packet includes the Win64 Vulkan import library and definition.

```bash
set -euo pipefail
(cd "$packet" && sha256sum -c --quiet SHA256SUMS)
git bundle verify "$packet/review.bundle"
git fetch "$packet/review.bundle" HEAD
out=$(mktemp -d)
mkdir "$out/sdk"
git archive 48e388f3d42f164f27a7ca740fbb8dfd0c7728be | tar -xC "$out/sdk"
bash "$packet/scripts/replay-build.sh" "$out/sdk" "$out/win64"
```

Both PEs built offline from a Git-free export. The host qualification wrapper
in offline.tower denied socket creation and connect in all build children
and tested EPERM before exec. The build script itself consumes the local
source tree and documented tool/SDK inputs. The final replay checked the PE,
object, shaders, provider and input hashes. The separate receiver fetched
the bounded bundle into a fresh repository with only its parent history.

## Comparison and evidence

| Arm | Source and receipts |
| --- | --- |
| Initial published and single-tree comparisons on 447be31a | initial-447be31a/evidence.tar.gz is the original intact checksummed packet. The historical bounded bundle is adjacent. |
| Published merged SDK ea88e000 | before1.sha256, before*-build.log in logs and deps/before-staging.sha256. All original published output hashes matched 447be31a, including the two PEs. |
| Reconciled archive on ea88e000 | after1.sha256, logs/after*-build.log, deps, bin, logs/final-replay.log and the top-level review.bundle. |
| Separate compatibility check on 19fdb086 | tip/ identifies the exact source delta and records the independent release, both imports and depfiles. logs/tip-counted.* and logs/tip-caller.* are the hardware runs. |

The old Win64 recipe staged 31 Tower files and needed an older Git commit
for four of them. The new recipe stages zero. The ordinary driver reads 36
Tower sources and eight persistent linker inputs. The CRT object reads 35
Tower sources, the DLL reads 34 and the complete build uses 49 unique Tower
files. deps/ includes compiler depfiles, relative source hashes, maps,
the actual GNU CRT link response and input hashes, plus eight independent
touch-and-rebuild checks. Host build samples 4–6 per arm record wall, user,
system, peak RSS KiB and exit status. Three serial warm-cache builds with
fresh outputs gave old/new medians of 8.49/8.94 s wall, 8.53/8.97 s CPU
and 128624/131120 KiB RSS. The host was a dual Xeon E5-2699 v4, 88 logical
CPUs, 10.56 CPU quota and one Tower job.

- Win64 ordinary and CRT products are `812002c897e7f96e27ee97de0cf4f74515eb174e6903092dfdf0b8202c5edeab`
  and `5a10708b3c478a1701b92373b6e662f6bcde77bd82e26932e798381522d83170`.
  Both import shader creation (hint 2) and counted recording (hint 3).
  The SDK DLL and import library match the published hashes. The 38-row
  recorder and UBSan harness receipts in reused-abi/ belong to the earlier
  unchanged-provider run.
- Both PEs ran under Wine 8.0 on the discrete Quadro RTX 6000, UUID
  26f60f6cead65faf0253a959b2e93a2d, NVIDIA 615.71.10, family/queue 0/0.
  Exact argv, exit status, output, loader diagnostics and raw bytes for the
  published and current PEs are in logs/{before-ordinary,before-crt,counted,caller}.*.
  The normal arguments were `counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv --external-layer`.
  All four completed the fence and produced identical output with zero
  warning/error callbacks. The host inserted its synchronization validation
  layer. The guest-layer request exited 1 with VkResult −6.
- The independent 112-byte normal oracle includes counts 0/1, both
  20-byte records, 2×2 clear and drawn RGBA8 images, row gaps and guards.
  It hashes to `a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
  Setting only the maximum to zero at both SDK calls changed the second
  image to clear and caused the pixel checker to exit 1. The differing
  capture matched `9d9541d989b15ae92d43eae70b32743be9d15949df48b84d185113d3b6840494`
  in logs/dispatch-1.raw. The debugger matched both calls to the PFN
  returned by the selected logical device. Shader creation, retirement
  and synthetic third-create return −2 are in logs/shader-{0,1}.*.
- The 376-, 381- and corrupted 380-byte fragment files all produced exit 1
  with their specific short, trailing and digest diagnostics on both PEs.
  Bad flags produced exit 2. The individual argv, stdout, stderr and exit
  files are labeled in logs/. CPU pitch/span/short-source controls passed.
- Both published Linux entry files compiled with the documented ordinary
  compiler paths and ran on the same Quadro at both revisions. The external
  app resolved all five functions from the identical DSO. The host logs
  include full ELF binding traces, selection excerpts, argv and binary
  captures. All four 112-byte comparisons and full stdout comparisons
  passed. The raw draw14 refusal and usage return were preserved.
  Missing, short, trailing and same-size corrupted fragments all failed
  before submission on the reconciled external Linux app.
- Focused ASan/leak and TSan passed 1024 reader invocations across four
  pthreads. One focused TSan launch failed at startup before its completed
  run. ASan on the native SDK caller also completed the full capture with
  no selected layer. With resident Vulkan libraries and explicit Khronos
  validation, the oracle matched and LeakSanitizer reported 4023 bytes in
  12 allocations including stacks in the validation layer. This matches
  the prior report. Full-device TSan faulted on a second thread and exited
  66. Win64 sanitizers and physical Windows were unverified.
- During the check the rendering ref advanced to 19fdb086. Its
  counted_capture now imports counted_completion. The source/build delta
  applied cleanly to that exported tree. Both resulting PEs retained both
  named imports, exited 0 and matched the independent oracle. The extended
  controls were run on the requested ea88e000 parent. The coordinator
  owns publication.
