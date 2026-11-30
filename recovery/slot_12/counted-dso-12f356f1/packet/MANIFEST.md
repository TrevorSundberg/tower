# Host 12 counted Vulkan library handoff

Assignment 12f356f1-7809-4dfe-ade6-5a01f4ef922f. Base
`bef3026fc41d02334a2fd3f88f18b8d6e9392abe` of rendering/linux-vulkan-library-322c325f.
Implementation `f812c46a3ea2870f9a0d8f3a66d5858764fe8bd1`. Review HEAD
`5ac33a1e82c44b8e9272164d419d4053f854a7c6`. Separate pair/profile source
`4e4959beff137f27183ee6a4dd07ef2c89ea0627`. The attached incremental Git
bundle advertises the job tag and HEAD and requires the base. Two focused
local commits, no push. The newer package tip adds Draw documentation only.
The shared checkout had an existing readback_v1.md edit and seven local
commits. Its initial pull refused. Implementation and final rebase against
the exact package pin ran on main in a separate clone. The portable
preflight's final clean replay and archive checksum were verified first.
No allocation changes. Publication belongs to the rendering manager.

## Reproduction

Extract this packet. From its directory on Debian x86-64 with the assigned
NVIDIA ICD/driver, Khronos synchronization validation, LLVM/Clang 19.1.7,
GNU ld 2.40 and a Tower repository with the base's objects, run:

```bash
sha256sum --quiet -c SHA256SUMS
# Host 12's LLVM/Vulkan SDK was unpacked at /tmp/tower12/sysroot.
# host/prepare_host.sh contains the original clean-host Debian prerequisites.
# To supply the shader tools if not already installed:
bash prepare-shaders.sh /tmp/counted-shader-tools
export SHADER_TOOLS=/tmp/counted-shader-tools/usr/bin
bash replay.sh /path/to/local/tower /tmp/new-counted-replay
```

The replay checks the bundle, both refs' objects, input hashes, original
CPU recording rows, exact DSO, binary comparisons and all nine device
captures. cpu.sh generates color_frag.h with glslangValidator and builds
the eleven-entry client using the documented C driver recipe. gpu.sh
compiles the shared caller with ordinary Tower --library and links the
same observed.o in the raw and DSO executables. Only the DSO link uses
-ltower_graphics. --wrap=vkGetDeviceProcAddr logs the original return of
the real loader and passes it unchanged to the Tower caller. The SDK
trampoline logs each actual PFN call and forwards all seven arguments.
The unchanged runtime.o from job 322c325f is also identical to the
baseline rebuild. Candidate client and DSO are compiled from source,
without IR surgery. repo-recipe.sh additionally tested the repository's
documented C driver link and all three raw/DSO runs. In results/clean-replay.log
and replay-results/ the final clean replay from the bounded bundle passed.

For the independent reviewed gate control, in a clean checkout at
4e4959be set OUT to a fresh absolute build directory and source host.env.
Run bash baseline.sh, which regenerates and validates all three SPIR-V
files and builds counted_fixture. Run the two --test commands in
counted_features.md at jobs 1 and 4, then run from OUT:

```bash
./counted_fixture counted-core13 shaders/{produce.comp,triangle.vert,color.frag}.spv
./counted_fixture draw14 shaders/{produce.comp,triangle.vert,color.frag}.spv pair  # expected exit 1
```

## Receipts

The fresh DSO is 14816 bytes, SHA-256
`d926aabb989ac25ac3a5aa79dd00b5f557124c39a04855018ac7f678d5efe715`.
SONAME libtower_graphics.so, sole dependency libvulkan.so.1, eleven public
exports. The CPU executable and real device DSO executable loaded
/tmp/counted-dso-12f356f1/out/libtower_graphics.so. Each fresh replay's
binding rows identify its own path and the same contents.

The frozen SDK binary and both rebuilt link forms agree on all 363 stdout
bytes. The documented --vn header contains a global const rather than the
original static const shader array. In the otherwise identical explicit
CRT link, the stripped binaries match byte for byte (db10e30f…). Replaying
the original static header and link also matches the frozen unstripped
client (9869693d…). The documented driver link uses its own startup objects.
The complete twelve rows follow.

```text
shader called result=1 driver=M
shader VkResult result=0 driver=
create image result=0 driver=C
bound view result=0 driver=V
begin result=0 driver=RB
region count result=1 driver=
OSD upload (void) result=0 driver=PUP
buffer upload (void) result=0 driver=TP
counted draw result=1 driver=D
end result=0 driver=E
submit result=0 driver=S
finish result=0 driver=ESI
```

Vulkan selected RTX 3090 discrete hardware, device 0, vendor/device
10de:2204, UUID cd3d9791fe794e0b3ec29fc16b74d31c, device API 1.3.289,
driver 565.57.01, family 0 queue 0. The 4e4959be core13 run on this
device saw all five reported features available. Its device enabled
drawIndirectCount and dynamicRendering only. SDK 1.3.239. Both the
earlier profile's 0/1 capture and the package-base fixture agreed with
the default result. The 4e4959be strict pair refused the loader's API
version. The package-base draw14 probe separately identified device API
below 1.4. This assignment ports the *pair test* to the core13 fixture.

| Input | Count words | Command bytes / max | PFN forwards | Four pixels per sample | Complete observed bytes |
| --- | --- | --- | --- | --- | ---: |
| Full | 0, 1 | 327684 / 16384 | 1, 1 | 112233ff, 4080bfff | 112 |
| Pair | 1, 2 | 44 / 2 | 1, 1 | 51a2f2ff, 91ffffff | 152 |
| Short | 0, 1 | 327683 / 1 then 16384 | 1, 0 | 112233ff, 112233ff | 112 |

Counts and commands use the aliased buffer at offsets 0 and 4 with stride
20. Record zero (3,1,0,0,0) is present in both samples; the pair also
captures (3,1,3,0,0). All readback happened after the queue fence signaled.
Each complete image includes 32 caller bytes, offset 4 and pitch 12, all
guards 0xa5. Commands, output and all guards matched the raw skip/draw
control, direct checked Tower caller, and frozen expectations. Zero
validation warnings/errors on each full run. GPU trace files record
the exact lookup and forwarding addresses for their processes.

results/measure holds three warm-file-cache samples per build width and
link with raw wall nanoseconds, user/system microseconds and peak RSS KiB.
The journal at HEAD gives medians. Work used one RTX queue, one fixture
thread, EPYC 7282, affinity 0–31, quota 15.36. These are end-to-end
diagnostic costs. Individual draw timing, Draw application/strict shader
parity, and full-capacity rendering remain separate. The texture and
Windows matrices retain their earlier coverage.

results/san includes C ASan + trapping UBSan results, TSan startup errors,
dynamic-link maps and instrumented disassembly. Raw and DSO pair/short
passed address/UB checking with leak detection disabled. The unfiltered
pair in both links reported 4075 bytes/14 allocations. Resident-layer
diagnostics reported 4023/12 in both links, with allocation stacks in the
validation layer and libstdc++. The prior counted control had the same
unfiltered total; leak cleanup is open. TSan failed to start (denied
personality, exit 139). The release DSO, Tower caller and driver were
ordinary binaries. sanitize.sh returns nonzero for these outstanding checks.

## File inventory

- HEAD, commits, changed-paths, bundle-heads and the bounded Git bundle identify the complete source changes.
- INPUTS.sha256 pins checkout inputs; source/ contains the counted sources, SDK probes, shaders and relevant contracts extracted from Git.
- results/host.txt, tools.sha256 and shader-packages.sha256 identify the compilers, linker, SDK and host. The Linux compiler SHA-256 is 7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896.
- bin/ contains the observed caller object, executables, actual DSO, generated header and three validated SPIR-V files. frozen/ retains reference binaries, CPU rows, original static-header recipe, and prior checked count, command and caller bytes. The two checked readback/row source hashes match the rendering v1 record. a580e70a has no separate RGBA8 fixture path in its tree.
- results/cpu and results/gpu contain full stdout, captures decoded from actual (post-fence) hex rows, loader logs, PFN traces and link maps. SHA256SUMS covers the contents of the entire packet. replay-results/ contains the independent fresh-build observations.
