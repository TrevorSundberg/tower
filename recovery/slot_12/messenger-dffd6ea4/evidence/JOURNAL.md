
### Native Linux validation messenger and recording-time synchronization check

Slot 12 assignment `dffd6ea4-cff2-4608-b654-cfe90df3d88e` used SDK
`5367d7ef4c419f5059cbb4345f7737b383d9c6c5` and its packaged Linux x64
towerc (SHA-256 `7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896`).
The supplied bundle, SHA-256 `8d730e0975d9d0b82d272f9343a2038142e45d26656e79a723ffe0400049b339`,
contains `2f03766f6b07fbdc5842e4c3d41ab52f82d680f3` and requires
`2ad020075a83d6b7cbb899c89317adf9b8bc12b0`. The test imports its
`debug_submit_probe.tower` verbatim. The SDK's later clear changes are
present. The new entry calls `with_validation_instance`, passes its own
original count slot to the existing atomic callback and reads it after the
owner returns. Explicit mode requests Khronos and synchronization
validation. External mode leaves layer installation and settings to the
host. The application returns 1 on any warning/error or operation failure.

On Linux x86-64 with the pinned LLVM 19 SDK, invoke the checked recipe
from the repository root with a fresh output directory:

```bash
TOWER_SDK_ROOT=/tmp/tower12/sysroot \
VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json \
VK_LAYER_PATH=/tmp/tower12/sysroot/usr/share/vulkan/explicit_layer.d \
scaffolding/library/graphics/vulkan/osd_checks/check_validation_probe.sh /tmp/native-probe-run
```

The original registration had severity mask 0x1100 and type mask 7.
On the explicit route, application `vkSubmitDebugUtilsMessageEXT` sent
GENERAL, ID 12479. The warning (0x100) reached `readback_message` on the
installed messenger, incremented the registered slot from 0 to 1 inside
the call and exited 1. The info (0x10) reached the submit procedure,
returned with count 0 and exited 0. The no-submit control also exited 0.
The application supplied the transport text. Its delivery stack traversed
the validation library and loader. With external force-enable through
`VK_LOADER_LAYERS_ENABLE`, two additional native GENERAL warnings, both
ID 0 and name `Loader Message`, arrived through the create chain before
the messenger existed. Forced warning/info/control ended at 3/2/2, each
exit 1. The loader's ordinary layer-search and insertion records are in
stderr. The observed owner destroyed the acquired messenger with its
creating instance before instance destruction. The slot remained readable
after the destroy returned, with the full count.

The recording-only entry acquired one transfer-destination buffer and
one primary. Both `vkCmdFillBuffer` calls wrote bytes [0,4) of the same
buffer with values 1 and 2. Slot 12 loaded the installed Khronos 1.3.239
SO through a private implicit manifest in both external runs. The sole
configuration difference was `VK_LAYER_ENABLES=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT`
versus unset. During the second fill the enabled layer emitted ERROR
(0x1000), VALIDATION (2), ID `0x5c0ec5d6`, name
`SYNC-HAZARD-WRITE-AFTER-WRITE`, citing the first fill and write_barriers 0.
The callback stack led into the Khronos SO. Enabled/disabled counts were
1/0 and process statuses 1/0. A transfer-write to transfer-write barrier
at transfer stage for the same buffer gave 0/exit 0 with the feature
enabled. The pool and its unsubmitted primary retired before buffer and
device release. The diagnostic cases produced no GPU output.

The untouched ordinary counted application rebuilt to its retained ELF,
SHA-256 `d39323271eef21e7d97cf96e90809a9c699caa622d986193f7d5584e50acea28`.
It used the existing graphics SO and three pinned shader binaries. Physical
index 0 was NVIDIA GeForce RTX 3090, UUID `cd3d9791fe794e0b3ec29fc16b74d31c`,
driver 565.57.01, Vulkan 1.3.289, family 0 queue 0. The submitted fence
returned success before the host map. The 80 mapped bytes hashed to
`2c942741acc1bea10c77699bff5cca4caeace9305dee698a0d898db17b50b556`.
Both count words (0 and 1), indexed commands, four pixels per case
(`112233ff` and `4080bfff`) and pitch-12 guards matched the 112-byte
reference, SHA-256 `a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6`.
The healthy run reported zero callbacks and exited 0. The row and oracle
sources matched fixture `3dd5f11f`, child of `a580e70a`.

After warm-up, seven paired runs of the reviewed submission body in a
minimal native harness and the directly buildable entry reproduced each
mode's stdout and exit. On one EPYC 7282, 32 logical CPUs, quota 15.36,
one application at a time, median process wall seconds were 0.17/0.16
(control), 0.17/0.16 (info), 0.16/0.16 (warning). Each had median user
0.02 s, system 0.14 s and peak RSS near 73,100 KiB. Identical synchronized
recordings with the feature off/on took 0.31/0.34 s and 90,748/91,004 KiB.
Three warm full compile/link pairs reproduced each respective ELF. At one
job the smaller harness and full entry took 0.82/1.12 s and 98,120/125,820
KiB. At four jobs they took 0.93/1.23 s and 103,316/130,512 KiB. These are
process and compile/link measurements. The full entry includes device,
buffer and command recording code.

ASan-instrumented Tower code reproduced all five explicit process outcomes.
Leak checking passed for the transport cases and four pthreads making 256
calls to the original callback. With sync recording, LeakSanitizer reported
3,384 bytes in six allocations for overlap and 3,408 bytes in seven for the
barrier. Allocation stacks include the installed validation SO and command
buffer allocation. TSan completed the info transport and the four-thread
counter check. After reaching main, both device-recording TSan processes
stopped on SIGSEGV on a driver thread. Pre-main TSan personality failures
are recorded separately. Full-driver leak and race qualification remains
open. The pinned frontend provides no source-level Tower UBSan pass.

The packet includes the commands, stream/status files, manifests, original
and corrected debugger observations, depfiles, sanitizer IR and link maps,
timing samples and bounded source bundle. The first debugger script resumed
from a callback at the wrong point inside a conditional command list. The
replacement explicitly drains each callback before reading the return
state. Only the corrected observations contribute to the results above.
The shared checkout's initial rebase stopped at an existing unstaged
readback document. This worker used a local main clone of the retained SDK.
Rendering owns review and publication.

Hiding the explicit layer produced the loader's
`loader_validate_layers: Layer 0 does not exist in the list of available layers`
in the create-chain callback. Instance creation returned −6, the original
counter read 1 and the process exited 1 before a messenger was installed.
Absent/invalid test modes and invalid external-mode configuration exited 2.
A clean Git export rebuilt the test ELF with SHA-256
`a1c787e242b334a8bc9b633c2d2ce7b6f1e56367f2ea311c58c2e39cef62494f`.
All 13 primary stdout streams and exits matched. The three shader sources
recompiled to their pinned SPIR-V bytes and passed spirv-val. In a private
copy, touching the loader, libatomic and selected Linux runtime individually
triggered one executable link apiece, followed by a clean Ninja invocation.
The object output kept its timestamp throughout.
