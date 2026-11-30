### Rebuilding the checked-output fix on Linux x64

Slot 11 restored cd4b3472's verified source bundle over a580e70a and
fast-forwarded the retained checkout from 5a4a9eb2 to d941d739. The
5a4a9eb2 development compiler returned zero in two separate runs on disposable
input copies. The shader destination replaced the
import with the exact mix_word module, and the depfile destination replaced
it with the Ninja rule. The new check_driver failed on that compiler.
The documented pinned-bootstrap native build at d941d739 completed all
51 actions and passed the same check_driver.

Both sanitizer configurations then failed to compile instrument_llvm.tower
at line 85. Tower imports expose a defining module's own declarations.
Moving tool_output_distinct into tool_file_identity_linux had removed it
from the interface of tool_files_posix, also used by packaging and linker
tools. A forwarding function in the original module calls the implementation
through a qualified import. Compiling instrument_llvm.tower with the
reviewed compiler then succeeded. Only the instrumentation tool's source
visibility is involved in this build failure.

The corrected build source is 69229ecc5ecfd785ccdf786f0a1524e7effb951a.
The worker archived that commit into a fresh source directory, verified the
checked-in bootstrap and ran `bash playground/scripts/build-native.sh` with
a new cache, LLVM 19.1.7, one outer job and one compiler worker. All 51 actions
completed. The SDK came from the 169 checksummed Debian packages in the earlier
packet. PRoot could read files at a guest-only source alias but failed the
bootstrap executable check there. The successful build used the same neutral
source and cache paths on both sides of PRoot.

On disposable copies, check_driver and 20 additional CLI invocations at four
jobs rejected both destinations with exit 1 before changing the checked files,
prior binary or prior depfile. These covered an imported module and a copied
packaged foundation.tower under direct, dot, symlinked-directory and hard-link
names, plus foundation_syntax.tower and types.tower. Separate destinations
accepted repeated compiles. A Ninja import edit rebuilt once and the next
invocation was clean. Seven native tools that call tool_output_distinct compiled.
The existing file identity test passed at widths one and four against both
source revisions with its hosted libc test runtime. Interpreter selection lacked
strlen and a trial with the generic test allocator lacked its backing provider.

The three SPIR-V modules matched the pilot bytes at widths one and four. The
native and Wasm object controls matched the pinned compiler. On device 0,
NVIDIA Quadro RTX 6000, UUID 26f60f6cead65faf0253a959b2e93a2d, driver
615.71.10, queue 0/0, all three fences signaled. Each eight-word readback
matched the newly linked CPU output and the retained oracle. The Khronos
validation and synchronization layers reported zero warnings/errors. The
separate guarded 2x2 RGBA8 control also passed with pitch 12. The release
directory carries the stripped ELF, runtime/resources, examples, LLVM 19.1.7,
Z3, SPIRV-Tools 2023.1-2, a launcher and host dependency list. Packaging
removed the build directory from nine LLVM ModuleID comments. Every remaining
IR line matched the build output and llvm-as accepted each runtime. With the
compiler environment cleared, the relocated package passed check_driver,
CPU linking, byte comparisons and all three device replays.

Both repaired sanitizer builds exercised the CLI through shader collision,
depfile collision and separate outputs at widths one and four. ASan with leak
detection completed six cases. TSan completed six cases and had 58 separate
personality(ADDR_NO_RANDOMIZE) startup failures. The link maps identify
runtime-allocate.o and tower_work_host.o, which imports host.work_dispatch and
host.work_linux. The altered functions in tower-driver contain sanitizer IR.
External tools, LLVM, Vulkan and the GPU driver were outside instrumentation.
The project provides no Linux Tower UBSan profile here.

Warm, alternating old/new/new/old CLI runs used CPUs 4–7 on the same dual
Xeon E5-2699 v4 host, with 88 logical CPUs and a 10.56-CPU quota. Each sample
replaced existing shader and depfile outputs and checked the SPIR-V against
the oracle. Times include assembly and validation. RSS is the maximum in KiB
across the two runs of each revision.

| Input and workers | 5a4a9eb2 wall seconds / RSS | 69229ecc wall seconds / RSS |
| --- | --- | --- |
| Small, 1 | 0.49–0.50 / 71860 | 0.37–0.38 / 71260 |
| Small, 4 | 0.45–0.55 / 75896 | 0.44–0.49 / 77000 |
| Imported compiler units, 1 | 1.70–1.91 / 258512 | 1.73–1.83 / 258236 |
| Imported compiler units, 4 | 1.85–1.86 / 262364 | 1.77–1.83 / 263332 |

The serial compiler-process glibc heap peaks in bytes were 20329104/20329108
for the small input and 209893302/209893306 for the larger input. Profile
records include user/system time, page faults and context switches. Two samples
per configuration cover compiler latency on this host. GPU throughput was
unmeasured. Packet 4a479901-8815-44b1-aeb8-68f6bc460845 carries the source
bundle over a580e70a and the reproduction commands for compiler-manager review.
