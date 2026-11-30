# Slot 12 shader-module handoff

Assignment 6ad78267-230b-41f5-98a7-603d93965ba3. Bundle HEAD
`39e33fd4816c73c612b9747b5c0fedbb65694daf` requires the exact counted
revision `fb49e79732e41a69a8080acbc39f4a34077d6e53`. The team Tower reader
fetched rendering/vulkan-counted-raster-fb49e797 at
`4bd679415e655a263062e6da5db33a310b80cf37`, its direct successor.
The three local commits cover the operation and caller (255836f8), checks
(04f593cd) and documentation (39e33fd4). A merge-tree check against the
fetched tip retained the rendering manager's review section. Slot 11's
Windows loader and indexed call are outside the diff. The registered
checkout retains its original HEAD and pending file change.

## Rebuild

In a separate checkout containing the pinned base, set E to the extracted
packet's absolute directory and export it. Commands below use the host 12
SDK paths. On a new Debian bookworm amd64 test host with driver mounts,
prepare_host.sh reconstructs /tmp/tower12 from the listed packages. For
the extra tools, download glslang-tools=12.0.0-2, spirv-tools=2023.1-2
and time=1.9-0.2, check extra-packages.sha256 and extract with dpkg-deb -x.
Add the extracted usr/bin to PATH after sourcing host.env. An existing
equivalent SDK can supply TOWER_SDK_ROOT, PATH, LD_LIBRARY_PATH, layer,
ICD and runtime directory instead. environment.txt identifies tested bytes.

```bash
set -euo pipefail
(cd "$E" && sha256sum -c --status SHA256SUMS)
git bundle verify "$E/shader_module.bundle"
git fetch "$E/shader_module.bundle" HEAD
git switch --detach FETCH_HEAD
test "$(git rev-parse HEAD)" = 39e33fd4816c73c612b9747b5c0fedbb65694daf
sha256sum -c --status "$E/source.sha256"
source "$E/host.env"
export OUT=$(mktemp -d) LVP_ICD=/tmp/tower12/lvp.json
bash "$E/build.sh"
(cd "$OUT" && sha256sum -c "$E/after.sha256" && bash "$E/run.sh")
(cd "$OUT" && VK_ICD_FILENAMES="$LVP_ICD" bash "$E/run.sh")
bash "$E/focused.sh"
```

build.sh executes the counted_draw.md offline compile, spirv-val, pinned
Tower --library compile, runtime internalization/llc and Tower
--link-executable commands. contract.md contains the expanded commands
and the precise word/device/handle ownership contract. The candidate
runner SHA-256 is 7a2f69dc05f7a2e6cd1e362d18435816a39de09beb46a3f4a203eb3cd190adc1.
after.sha256 lists the three SPIR-V digests. The archived runner, shader
bytes and captures are covered by SHA256SUMS. replay-*.log and .exit
are the rebuild and reruns from the advertised final HEAD. The first
attempt to seed an empty replay from the local partial clone failed on
an older missing Git object; the separate reader fetch succeeded.

## Outcomes

| Native entry | Selected adapter | Exit | Observation |
| --- | --- | --- | --- |
| counted-core13 | RTX 3090, NVIDIA 565.57.01, Vulkan 1.3.289 | 0 | One submit, one signaled fence, zero warnings/errors |
| counted-core13 | llvmpipe, Mesa 22.3.6, LLVM 15.0.6, Vulkan 1.3.230 | 0 | Same producer and guarded bytes, one submit/fence, zero warnings/errors |
| missing fragment, wrong vertex digest | RTX 3090 | 1 each | Distinct diagnostics, zero warnings/errors, no submission |
| draw14 | RTX 3090 | 1 | Strict API refusal before device creation |
| shader_module_checks | Synchronous Tower test provider | 0 | Local refusal, private output overwritten on failure, occupied slot preserved, successful creation and single destruction |
| oom_probe | llvmpipe | 1 | Real vkCreateShaderModule returned −1 for validated compute input under allocation denial, zero warnings/errors, no submission |

For both adapters, producer readback yielded u32 count 0 then 1 and
record (3,1,0,0,0). The corresponding four RGBA8 pixels were all
112233ff then all 4080bfff. The outer guards and row gaps in the
32-byte arrays remained a5. The archive contains the actual 24-byte
producer, 32-byte guarded allocation and 16-byte active pixels for
each case on each adapter. All twelve matched the original slot 12
binary controls. Both full logs matched their pinned baselines.

To repeat the negative cases from OUT, invoke counted_fixture draw14, or
substitute missing for the fragment path, or shaders/color.frag.spv for
the vertex path in run.sh. compare.sh contains the exact invocations
and exit/diagnostic checks.

## Measurements and instrumentation

The wall/CPU/RSS samples and sample order appear in compile.time and
runtime.time. The fields after the revision (and compile worker count)
are elapsed, user and system seconds, peak KiB, voluntary and involuntary
context switches and exit. Same host, warm files, serial GPU process
invocations and checked outputs; journal.md gives medians. Zero-count
and one-count captures are the acceptance gate. No GPU timestamps were
collected.

Run bash "$E/sanitize.sh" address and bash "$E/sanitize.sh" thread
separately at repo root with the same OUT, SDK and ICD. The scripts can
exit nonzero on this host. After both builds, bash "$E/focused-sanitize.sh"
uses E and OUT to instrument the standalone test. Use a writable evidence
directory for reruns. The maps and function IR are in the packet. The
normal hardware path passed address-only ASan. Unfiltered hardware
ASan+LSan again reported 4075 bytes in 14 allocations (exit 1).
The isolated ownership test passed unfiltered ASan. The three unfiltered
llvmpipe denial runs showed 512 bytes in one allocation after emitting
VkResult −1. The software strict pre-device and missing-fragment controls
also showed 512/1. The resident-DSO control did not reproduce it. The
address-only denial log matched the ordinary failure. Attribution remains
open. A raw log comparison during the denial experiment failed on the
extra LSan output. Those comparisons are preserved in denial-instrument.log.

TSan encountered a nested SEGV at address 0x1048 (exit 66) on both source
versions; the baseline terminal log places it during device setup. Other
GPU retries and the CPU checks failed sanitizer startup when the container
denied the personality syscall (139). There is no completed TSan run.
The allocation-denial callbacks are stateless. No deliberately malformed
SPIR-V went to a driver. Source-level UBSan, a Windows run, Draw's original
assets and its full Vulkan 1.4 gate remain outside these results.
