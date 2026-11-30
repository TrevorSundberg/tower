## Linux driver for the reviewed u32 Vulkan compute target

The rendering pilot at a1476cd1 over d779b775 compiled a checked export in a
standalone process. Its sealed source bundle SHA-256 is
508c640488d6f1b35a5c76e9f6e5c1e3f6ac1a55619e8b11760ffbb9b30fc2fb.
Host 11 verified the bundle and the packet's member checksums before reuse.
The integration base is compiler main a580e70a. The pilot emitter and
word fixtures come directly from that bundle. The compiler-manager review
candidate selects the target with `--target vulkan1.1` and the exported Tower
definition with `--entry NAME`. Its checked program remains owned by the
ordinary driver request during synchronous lowering. The pilot's fixed
eight-byte frontend address profile and u32 storage interface are retained.
SPIRV-Tools assembles private sibling files through argv. A successful
assembly and requested depfile precede renaming the shader into place.

### Slot 11 driver and device evidence

The clean native build of c32779f9078518fde716ba2ab2c7c877f2f997db
used the public Linux x64 bootstrap (SHA-256
7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896) and the
ordinary build-native script with LLVM 19.1.7. The built driver SHA-256 is
e086b22978f0819c6655ba18612bcf624e4665d9c1e8c1245d4d86be220d2e5c.
The driver package includes all 59 adjacent resource files. Both the original
pilot emitter and backend/spirv_compute.tower hash to
a5650e5b619fa02a66bfc35151689062d8985f66385aea649652b6db3301e967.
The compiler project packager already walks backend and host recursively.
The installed shader command uses the separately installed SPIRV-Tools
2023.1 assembler and validator. Both receive Vulkan 1.1 as target environment.
The validator checks the staged module before its publication. See the
[build, invocation and regression commands](../scaffolding/examples/shader_compute/README.md).

In a fresh client directory, one relocated towerc produced both a native
object and a shader from each source. The native objects and a Wasm32 object
compared byte-for-byte with the published driver. Each fresh native harness
used the new driver's object output and ordinary hosted object linker.
The three shader modules and disassemblies compared byte-for-byte with the
producer at one and four workers. All used logical addressing, a GLCompute
entry named main, set 0 binding 0, stride 4 and local size 1×1×1. Editing
`x * 17 + 34` to `x * 19 - 34` changed the constant and add instruction.
The second export lowered to a single add. The table gives the eight
little-endian u32 words observed on the GPU and checked against native Tower.

| Selected body | SPV bytes | Actual words in hexadecimal |
| --- | ---: | --- |
| mix_word | 588 | 00000011 00000000 000000aa 00001111 80000022 80000011 00000033 00000022 |
| edited mix_word | 588 | ffffffed ffffffc2 00000050 000012ed 7ffffff8 7fffffed ffffff8b fffffff8 |
| twice_word | 500 | 00000000 00000002 0000000e 00000200 fffffffe 00000000 fffffffc fffffffe |

Physical device 0 was the NVIDIA Quadro RTX 6000, UUID
26f60f6cead65faf0253a959b2e93a2d, driver 615.71.10, queue family/index 0/0.
The retained SDK provider used a Vulkan 1.3 device for the Vulkan 1.1 modules.
Each submission signaled its fence. All 24 words, including the boundary
inputs, matched, with zero Khronos validation or sync warnings/errors.
The retained RGBA8 provider also passed its guarded 2×2 clear, row pitch 12
and rejection cases. Its two source checksums matched the 3dd5f11f rendering
commit over a580e70a. The rendering contract attributes the Draw CPU oracle
to 36f61b4b312e41846742985bab4884f99f2c62ed.

Division, absent/hidden exports, incorrect signatures and a conditional were
rejected with the producer's messages at both widths. Tests also exercised
target/emit mismatch, missing selector, unwritable destinations, a failing
depfile, a path containing shell metacharacters, missing assembler, assembler
and validator exit 37, and a successful tool that left an empty binary.
The previous shader survived each failure and the scratch directory had no
staging files left. Three pairs of overlapping four-worker requests to one
destination each produced one complete expected shader. A Ninja depfile
included the imported implementation: its edit rebuilt the shader once and
the next invocation was clean. Native optimized and unoptimized compound
float output matched the bootstrap. The strict floating-point fixture returned
zero failures. Public main has no separately selectable permissive floating
profile. Testing a compiler-manager revision providing that mode remains open.

Host 11 has two Xeon E5-2699 v4 sockets, 88 logical CPUs and a 10.56 CPU
cgroup quota. Linux x64 CLI measurements used warm files, a new process each
time, affinity 4–7 and two samples per width. The larger input added an import
of compiler.units.entities. Both measurements included assembly and validation
and checked the resulting SPIR-V. The independent ASan build was finishing
on the shared host. Times are wall seconds and maximum RSS across samples in
KiB. The packet records user/system CPU, faults and context switches per run.

| Input, workers | Pilot wall / RSS | Installed driver wall / RSS |
| --- | --- | --- |
| Small, 1 | 0.38–0.46 / 22480 | 0.35–0.37 / 71876 |
| Small, 4 | 0.42–0.45 / 26096 | 0.43–0.46 / 76448 |
| Larger, 1 | 1.71–1.73 / 209876 | 1.66–2.00 / 258924 |
| Larger, 4 | 1.74–1.77 / 213980 | 1.78–1.97 / 262912 |

The integrated driver loads LLVM. A separate sampled serial larger-input run
found 42860 KiB resident in libLLVM out of 259448 KiB RSS, versus 0 out of
210396 KiB in the pilot. Glibc heap peaks in the integrated compiler process
were 20329196 and 209893414 bytes (small/larger). The retained pilot measured
20063998 and 209628196. This workload showed no consistent four-worker
wall-time gain. Native object compilation at one worker was 0.34–0.38 s in
the new driver and 0.37–0.40 s in the bootstrap. GPU throughput was unmeasured.

The regular build used a user-owned Debian SDK under PRoot. Initial CMake
configuration lacked /bin/sh in the extracted SDK and a parallel PRoot build
failed in host tools. Installing the shell link and using an empty final cache
with TOWER_BUILD_JOBS=1 completed all 51 build steps. The in-tree regression
has a C ABI main and links with the build's guest-host-library.o, after a trial
with the default guest main diagnosed a duplicate symbol. Production and
sanitizer builds used separate caches. Full address and thread instrumented
driver builds each ran mix_word and division through the CLI at widths one
and four. AddressSanitizer with leak detection passed. ThreadSanitizer had
23 shadow-layout startup failures on restricted personality() before the four
completed cases collectively passed. The packet retains their separate logs,
actual link maps, and instrumentation in driver_spirv_output. Tower source UB
instrumentation, the external LLVM/tools and the device driver remain outside
that coverage. No portable bootstrap or deployment is claimed. The
compiler manager owns final public CLI naming, integration and publication.
