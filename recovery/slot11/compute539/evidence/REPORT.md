# Host 11 accepted the checked WebGPU u32 compute stage

The Quadro RTX 6000 executed the WGSL produced from the ordinary Tower
compiler's WebGPU compute output. All nine words and both guard regions
matched a separately executed native Tower entry. The final check compared
the actual map result and actual createShaderModule input to archived files.

| Item | Value |
| --- | --- |
| Assignment | 53957b55-f77e-469b-b73b-9121b093b7b4 |
| Review revision | 7852defc1f425e8879a0d4549e9eda081fe7be2c |
| Compiler implementation | ff00d042dfb3a68de124e4fa89c0275183725d17 |
| Browser harness | a9854bfee52d79854596d9171fc6e348ce37ddc8 |
| Original parent | 48c5485b63c36812f9cdad4bc99e5a3289a6d7c5 |
| Public bundle prerequisite | a580e70af42e67d5309c4121737fa9e21652a9dd |
| Sealed producer | 11d4c2fc, 3,889,237 bytes, SHA-256 4de2914ef0019b7d045dd02c05743c3b0f2695fbe8ba792c7acd85d0f80b4a08 |
| Source bundle SHA-256 | 75ecfbf5578e1958288154200ef111b893b7fefb99b17c7797c84ffe9c464931 |
| Standalone ZIP SHA-256 | bc887a7ee351c1a1eb239f9a661f914ea9a4fc9d1dec076a49df361c0fe6d64d |

## GPU and CPU results

Chrome 156.0.8078.108, X11, discrete NVIDIA Quadro RTX 6000, device
0x1e78, Vulkan backend, NVIDIA 615.71.10, fallback false. Flags and ICD
are recorded in hardware.jsonl. Device limits included 256-byte storage
offset alignment, a 134217728-byte maximum storage binding and up to
65535 workgroups per dimension. Each run used a fresh Chromium profile.

Storage usage 140 combines STORAGE, COPY_SRC and COPY_DST. Readback usage
9 combines MAP_READ and COPY_DST. One queue write populated all 304 bytes.
Group 0 binding 0 exposed 36 bytes starting at offset 256. Nine 1×1×1
workgroups indexed u32 words by global invocation x. One command buffer
dispatched and copied all 304 bytes from storage to readback. The queue
completed, the map resolved, and the host retained a copy of the mapped
bytes. Unmap preceded readback, storage and device destruction.

| | Little-endian u32 words in increasing address order, shown in hex |
| --- | --- |
| Input | 00000000 00000001 00000007 0000002a 00000100 7fffffff 80000000 fffffffe ffffffff |
| CPU and device | 00000011 00000000 000000aa 000002df 00001111 80000022 80000011 00000033 00000022 |

Both 0xa5 prefix (256 bytes) and 0x5a suffix (12 bytes) matched the input
and native reference. The 304-byte readback hash is
d8c1664cce6b95e98a467528ee35cd26581f3a7272985190d45204df8869215b.
The standalone archive and retained compiler include the files and commands
needed to regenerate the entire fixture. REPLAY.md covers manual replay.

The real wrong-binding run exited 1 with GPUValidationError identifying
binding 1 as absent, compute storage binding 0 required, minimum size 4.
There was zero dispatch and both buffers and device were released.
The separate default browser run returned no WebGPU adapter on loopback
and exited 1. Mesa llvmpipe identified the default GL compositor.
The hardware run enabled unsafe WebGPU, developer features, Vulkan/ANGLE,
the blocklist override and no Vulkan surface with the NVIDIA ICD.
Minimum enabling flags, other adapters, device loss, GPU-only timings
and a native Vulkan dispatch of this *nine-word* fixture remain open.

## Compiler, regressions and provenance

All 363 checksums in the producer's SHA256SUMS passed. The bundle, complete
driver/resources, example ZIP, converter tarball, browser harness and controls
were checked. The producer's driver demonstrated the previous explicit
compute refusal. Its Vulkan compute control matched both current profiles.
The change admits the existing lowering through driver_prepare and documents
the explicit stage. The checked Foundation program, word_shader and the
assembler/validator retain their original implementation.

Two ordinary clean 51-action builds from the checked-in Linux bootstrap
produced the same 2,307,704-byte executable, SHA-256
348a2de67629e104f56461421dd07b4d6310c6aaa8f48cd11123892763d728f1.
All resource differences were absolute build paths in LLVM ModuleID comments.
The final clean compiler recompiled all three stages in both profiles at
jobs 1/4, matched each depfile for a fixed output name, independently ran
spirv-val and reproduced the WGSL consumed by the browser. The compute
SPIR-V is 588 bytes, SHA-256
0eca6fd3812c2a70c198308bad644a521028027afbc65149685f9e4d9a2dafd1.
The pinned Naga WASI 0.1.0 converter emitted 425 bytes of WGSL with SHA-256
e7302dd5145f222a85565425f2aa4209637ca79c3cc36ce466099441f5d71ee2.
The fragment uniform (908 bytes) and push (876 bytes), both converted
fragments, and the shared vertex (856 bytes) matched retained controls.

The final and prior drivers produced identical 1870-byte Foundation text
at both widths. WebGPU missing/unknown stage, wrong arity, hidden entry and
unsupported division preserved both published files. Each profile rejected
eight fragment signatures, four fragment control cases and a missing nested
return at both widths. Four rounds of two concurrent four-worker compute
producers retained the expected binary and depfile.

ASan/LSan and TSan each completed four ordinary CLI cases, with the
production allocator and threaded transport linked and instrumented.
There were no findings in completed runs. There were 32 separately logged
TSan personality startup failures. The project provides native address and
thread sanitizer profiles. Source UBSan and browser instrumentation were
unavailable in this matrix.

On dual Xeon E5-2699 v4, 88 logical CPUs, 10.56 CPU quota, CPUs 18–21,
Linux x64 Release LLVM 19, warm inputs, one warmup and three samples:

| Input, frontend jobs | Prior Vulkan median seconds | Current Vulkan | Current WebGPU |
| --- | ---: | ---: | ---: |
| Original, 1 | .35 | .39 | .37 |
| Original, 4 | .43 | .48 | .42 |
| Plus compiler.units.entities, 1 | 1.79 | 1.77 | 1.68 |
| Plus compiler.units.entities, 4 | 1.80 | 1.77 | 1.85 |

Six alternating small Vulkan pairs gave median seconds .370/.350 at jobs 1
and .435/.460 at jobs 4. Timings varied in both directions. No scaling
benefit was established. Serial peak heap rose by 16 bytes at each size
to 20,328,985 and 209,892,204 bytes. See perf/ for CPU, RSS, voluntary and
involuntary switches, allocation traces, commands and every sample.

The legacy raster fixture sources matched their original 3dd5f11f Git blobs.
legacy/ includes the checksums, prior Vulkan transcript and contract for
Tower a580e70a and Draw 36f61b4b312e41846742985bab4884f99f2c62ed.
That prior 2×2 check used 17/34/51/255, CPU pitch 12 and guarded rejection
of a short pitch or span. The historical pixel evidence belongs to that run.

The authorized checkout and the Tower GitHub commit lookup did not resolve
f6967b9e (HTTP 422). The manager supplied its equivalence to the compiler
inputs at 48c5485b. The original 48c5485b and ee475c75 objects, their
relationship and compiler inputs were independently verified. A separate
local main restored source.bundle on the public base, verified the original
parents, rebuilt the compute output with the bundled compiler and compared
it to the producer's control. This worker made focused local commits.
Remote publication and integration are owned by the manager.
