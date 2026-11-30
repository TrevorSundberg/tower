# Slot 12 Linux clear retirement

Assignment 523ed590-965a-4490-b8d5-9d270d263f6e. Tested commit
`760be31474419b31dcd429f80870eb4d3384c662`, tree
`748edc823aa905024457d103f82acafec7541558`, one commit above published
`rendering/vulkan-sdk-64d213b2` at
`19fdb086a3cb4b3e59a445d660a7e2013873599c`.
The bundle SHA-256 is
`fa8ac3a567eb4f250883d39995299ed4d335f046bee489339ccf9857c157870d`.
Manager publication is pending. Source scope is Tower rendering only.

## Rebuild from the published SDK

Use Bash, Linux x64, the package next to bootstrap/linux-x64/towerc,
Debian 12 glibc startup objects, LLVM 19.1.7, binutils 2.40, Vulkan
loader 1.3.239 and Khronos validation with synchronization validation.
The replay below checks the source tree, rebuilds both ordinary clear
executables and the DSO, compares their full hashes via cmp, executes
both and compares the CPU recording matrix. The final full stdout
comparisons expect the recorded NVIDIA device and driver. The product
guides also run on llvmpipe. Set VK_ICD_FILENAMES explicitly.
The host's exact toolchain inputs and expanded commands are in
provenance/toolchain.sha256 and logs/replay.

From this extracted packet on slot 12, run

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
source commands/env.sh
export TOWER_SDK_ROOT="$sdk"
bash commands/replay.sh /home/agent/projects/tower "$(mktemp -d)/replay"
```

On another host give replay.sh a complete local clone containing
19fdb086 and a new output directory. On a system install use
TOWER_SDK_ROOT=/ and select LLVM 19 on PATH. For an extracted sysroot
export its loader/runtime library search path, ICD and layer manifests.
For the Win64 build the published prerequisite is also
`ea6ce0274d2de4166d526e2460f56868581b6937`. The build recipe is
`scaffolding/library/graphics/vulkan/osd_checks/tower_client/counted_win64/build.sh`.
commands/windows.sh and logs/win-final record the cross-compile and PE check.
The Vulkan loader import library derives from the checked Khronos
v1.3.239 definition in provenance. win64/staged.sha256 and win64/pe.d
record the complete staged source selection and roots. The f22cca24
archive builder should include the updated readback_clear, readback_abi,
readback_device and readback_completion, use the staged Foundation and keep
counted_fixture, counted_pipeline, counted_record and counted_capture from
the historical fixture. This produced the accepted PE and SDK bytes.

## Executable argv and byte checks

From the packet root on slot 12, after sourcing commands/env.sh

```bash
set -euo pipefail
export LD_LIBRARY_PATH="$PWD/bin:$lib"
export VK_ICD_FILENAMES=/etc/vulkan/icd.d/nvidia_icd.json
cd bin
./raw.after 0
./typed.after
./checks
./two
./counted counted-core13 produce.comp.spv triangle.vert.spv color.frag.spv
./counted_app
VK_ICD_FILENAMES=../provenance/lvp.json ./raw.after 0
VK_ICD_FILENAMES=../provenance/lvp.json ./typed.after
```

The before clear executables take the same arguments. Both pass the native
CPU marker and three rejected copy cases. Tower 3dd5f11f is the direct
child of a580e70a containing those rendering sources. Their bytes match
oracle/readback_rows.tower (18284e64…) and oracle/readback_oracle.tower
(eafff14f…). Draw's C fixture revision is 36f61b4b, as identified in
the published v1 contract. The Linux clears pass a borrowed 32-byte
allocation, offset 4, pitch 12 and span 20. Actual 32-byte hash
19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374
and tight 16-byte hash f02bfdb41309299de61af6a7613ead6e48ee54f0a5bcdab58078f87cf5baeb88.
Both hardware live destination dumps match the actual zero-count guard
array from the prior verified 112-byte counted receipt.

Hardware used the discrete NVIDIA GeForce RTX 3090, API 1.3.289, NVIDIA
565.57.01, UUID cd3d9791fe794e0b3ec29fc16b74d31c. Software used Mesa
llvmpipe 22.3.6, LLVM 15.0.6, API 1.3.230. Each returned 0 with a signaled
fence, matching four 112233ff pixels, intact padding and outer guards,
and zero validation messages, family/queue 0/0. Raw coherent flags
were 6 and 15 respectively. The counted raw and external executables
each matched the historical a49420a8… digest on the RTX. Device or
application matrices outside these paths were not rerun.

## Fault and lifetime evidence

commands/trace-clear.sh runs the production raw and external entries in
GDB. trace/{raw,typed}.{healthy,recover,hostoom,deviceoom,unknown,submitloss,terminal,submit_terminal}
contain the calls and matched handles. The two before traces per entry
show immediate fence release on injected submit −13 and a real device-wide
idle after accepted submit plus injected wait −1.

| Candidate case, both clear entries | Observed operations |
| --- | --- |
| Healthy | Real submit 0, correct fresh fence wait 0, map staging, exact guarded output, cleanup |
| Real submit 0, injected wait −1 | Real idle 0 on the submitting queue, all seven handles released, device destroyed, exit 1 |
| Injected submit −1 or −2 | Loader body skipped, no fence wait, no drain, cleanup, exit 1 |
| Injected submit −4 or −13 | Loader body skipped, no fence wait, real idle 0 on the submitting queue, cleanup, exit 1 |
| Submit −13 or wait −1 followed by drain −2 | Original signed result then −2, SIGABRT before any release |

For every injected failure the debugger rejected a map or device-wide wait
and inspected all 32 borrowed bytes before device destruction or on SIGABRT.
It matched the submitted primary, fence and queue, both distinct memory
allocations and the original pool, buffer, view and image. The external
library's image-retirement arguments matched only that owner's handles.
The submit DSO and loader saw the same queue, descriptor and fence.
trace/chain records both ELF bindings. Undebugged wait/drain interposition
also produced exit 134 and both diagnostics. The nine returning CPU matrix
cases and terminal child passed. Twelve two-queue RTX runs left the other
queue pending until its own semaphore release. The loss and OOM results
are injections. No driver loss or OOM was induced.

## Measurements and limits

The project journal in the tested commit has the complete wall/CPU/RSS table,
host and compiler settings. profile/ holds every sample. Both pre/post hardware
process medians were 0.30 s wall and 0.29 s CPU. Peak RSS raw 91848 → 91836 KiB
and typed 91816 → 91576 KiB. One process and submitting thread at a time,
EPYC 7282 (16c/32t, quota 15.36). Compilation used one or four workers.
Both applications released the 8- and 144-byte Tower allocations in both
revisions. ASan exercised the completion function in each application on
healthy and recovered real submits. The CPU matrix passed with leak checking.
Both baseline and candidate full applications reported 3511 bytes in eight
allocations with LSan, with stacks through the resident validation layer.
TSan exited 139 before main on its personality check. Native Tower UBSan,
noncoherent hardware readback, and genuine device-loss/OOM remain open.
Win64 evidence here is compile/link and byte identity with the accepted
PE. Its actual on-device run belongs to its earlier host 11 receipt.

## Handoff state

The shared main checkout had an existing unstaged edit, so its initial
pull refused. Work stayed in an isolated local main. A final pull from a
stale local remote-tracking ref tried to rebase onto b52de45a and stopped
on a missing historical blob. That isolated rebase was aborted. Pulling
the actual published rendering branch reported current. The parent above
and complete replay verify the result. There were no pushes, rentals or
deployments. Other early harness failures and their corrected runs are
retained in logs/. The archival receipt and integration decision belong
to the coordinator.
