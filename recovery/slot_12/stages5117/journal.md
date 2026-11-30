
### Linux towerc selects both graphics stages for the retained two-stage window

Rendering slot 12 integrated the reviewed graphics emitter on the compiler
manager's d941d739 correction. The ordinary driver input came from the
bounded 5a4a9eb2 bundle on public a580e70a. The second bundle on the separate
rendering history 0e78d2f2 supplied cf554cf2. Its graphics emitter derives
from compute blob 8508e525, identical to the original backend. The compiler
takes the reviewed emitter blob 81734eda, two Tower sources and the selected
stage from the CLI. The checked program, word_shader body traversal, SPIR-V
tools, validated rename, input guards and depfile remain shared. The Linux
driver defaults to compute. The example documents the exported i16 index /
four-field clip position vertex ABI and u32 pixel-to-packed-RGB fragment ABI.

Evidence packet 5117a30e-3720-48b5-a77b-6a95d3d5b74a includes commands, logs,
module and pixel bytes. The initial pull in the shared workspace refused an
unrelated unstaged change. Work used an isolated main. Both assigned archives
and source members matched their receipts, and fix.bundle matched SHA-256
b2b34ebb7ac9b1a5592c44566a527d8453388467bce12e38cb354c81037e57de
before import. No rendering commit entered compiler ancestry.

Using the pinned Linux x64 bootstrap (7430bdb3), Debian 12 LLVM 19.1.7 and
one outer job, playground/scripts/build-native.sh completed all 51 actions.
The initial PRoot configure needed a /bin/sh link. A two-job build failed
inside Clang register allocation. A clean relocated development package
recompiled both stages with default resource discovery at jobs 1 and 4.
spirv-val --target-env vulkan1.1 and byte comparisons passed. Two imported
Ninja edges each rebuilt once after their respective producer edit. Stage,
entry, operation and external tool failures preserved occupied outputs and
depfiles. The d941d739 regression and additional import/source inode alias
checks passed. Three compute modules retained all 24 CPU and GPU words.
Native and Wasm object and default executable controls matched the pin.

The edited sources and their ordinary-driver files were selected on X11,
NVIDIA RTX 3090, 565.57.01, Vulkan 1.3.289. The three runs each presented
280 frames. GFXReconstruct recovered the exact vertex (sh8) and fragment
(sh9) used by pipelines 19 and 28 across resize. Each draw bound its pipeline.
Root and client buffers equaled their retained native RGB references at every
pixel. At 720×450 and 511×293, full coverage was 324000 and 149723. The
two-literal vertex edit gave 162000 and 74861 with the same fragment. The
fragment edit matched the alternate color buffers at full coverage with
the original vertex. The guarded RGBA8 and counted-core13 controls passed.
The packaged window source closure rebuilt to the exact cf554cf2 executable.

On this AMD EPYC 7282 host, paired pilot/driver runs include assembly and
validation, affinity 4–7, one cache warmup then three samples per configuration.
Median small vertex time was 0.28/0.29 s at one worker and 0.32/0.34 s at
four. Larger imported vertex took 1.53/1.59 s and 1.44/1.52 s. The larger
fragment took 1.52/1.59 s and 1.45/1.51 s. Maximum one-worker larger vertex
RSS was 212172/261288 KiB. An independent sample attributed 42644 KiB to
the ordinary driver's resident LLVM DSO. Serial heap peak was 209679997 /
209945127 bytes. Raw CPU, switches, allocations and hardware checks are in
the packet. These samples measure compilation latency on a shared host.

Both stock sanitizer builds stopped in the inherited instrumentation tool
at instrument_llvm.tower:85 with unknown function tool_output_distinct.
The compiler manager owns repair. A diagnostic PRoot file binding supplied
the direct tool_file_identity_linux import to that helper alone. ASan/LSan
and TSan then instrumented the graphics driver and ran both stages plus a
rejection at jobs 1 and 4. TSan had 41 separate personality startup failures.
The link maps identify runtime-allocate.o and tower_work_host.o, with native
pthread transport. Tower source UBSan, the external tools, window race
coverage and physical scanout remain open. Compiler adoption and release
qualification remain with their respective owners.

The second ordinary build reproduced the stripped compiler across source
paths. The nine runtime .ll files differed only in their leading ModuleID
comment. At the original logical paths the complete unstripped ELF and all
59 resources matched. A comment-length change during replay altered one byte
in tower-driver.o. Correcting the stale u32-only comment while keeping its
source extent restored full identity (e/fixed-final.log and checksums).
