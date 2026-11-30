# Win64 strict profile and counted raster on slot 11

At parent c04f0ec8370d3cce3549214551cc90b7f78ab74e, all four PEs returned 2 for `draw14 --external-layer` without a Vulkan call. At candidate 2ad020075a83d6b7cbb899c89317adf9b8bc12b0 they selected the real Quadro RTX 6000 and returned 1 with the exact diagnostic below.

    strict Draw predicate requires original feature inventory; unsupported by this control

The guest requested Vulkan 1.3. Index 0 reported physical API 1.4.351 (4211039), vendor/device 10de:1e78, driver 615.71.10, UUID 26f60f6c-ead6-5faf-0253-a959b2e93a2d and PCI 0000:89:00.0. GDB followed the two enumerations and both property queries to the selected handle. It matched the resolved debug messenger creation and destruction procedures and handles, observed the same owning instance at destruction and read zero warnings/errors after destruction. Breakpoints on format query, device creation, shader module creation, CRT fopen and queue submission stayed armed from instance creation through exit. The complete Wine thunk sequence independently ends after the two property queries with messenger and instance destruction. This qualifies the strict refusal on hardware. Full strict Draw rendering and native Windows/WDDM execution remain open.

## Inputs and execution

The 5,682-byte strict.bundle matches SHA-256 301af216a187835f52fda3a06a8327fc79c04c26685942c990be647e64effcdd. Both source bundles passed git bundle verify before their respective HEAD fetches in the replay. See source.txt, bundle-verify.txt, source.diff and replay.log. The c04f0ec8 binaries used here came from the verified recovery archive a89a3de3 (digest in recovery.sha256). The earlier queue-family archive 4041bb03 had digest 0edc76608fcd87cc1bff154b4cc39c890726226d934b8770bd9341ef69a64918. Its provenance and product list are in prior-4041. The checksummed recovery preserves the actual earlier inputs.

Each build used the distributed Linux x64 Tower compiler, LLVM 19.1.7, the frozen MinGW inputs and one compiler job. Five imports used the published SDK entry. Two imports used the README's single source substitution in a second export. The two startups used the ordinary Tower executable and the CRT caller respectively. The candidate/parent product hashes, import names and depfiles are in products.sha256, parent-products.sha256 and each run's products/. Both builds matched the four assigned candidate hashes. Each used the same DLL, SHA-256 8fc64f24fd5491d129494dc6645be46680b87067e2288ac45f3614f242096ed7.

This was Wine 8.0 on Linux x86-64, one PE at a time, one GPU queue (family 0, queue 0). The host had a Xeon E5-2699 v4, 88 logical CPUs, cgroup quota 10.56 CPUs. Each run records tool versions, toolchain hashes, host inventory, build flags, imports and per-process wall/user/system seconds and maximum RSS (KiB) for direct CLI cases. These are correctness runs with Wine tracing.

Both revisions loaded the native Tower graphics DLL and the Wine vulkan-1.dll forwarder, then the builtin system32 winevulkan.dll. The counted probes followed dispatch into the NVIDIA ICD. The strict replay captured live process mappings for the prepared host libvulkan.so.1.3.239 and libVkLayer_khronos_validation.so and the system NVIDIA libGLX_nvidia.so.615.71.10. See vulkan-1.exports, loaded.sha256, matrix/*.err and replay/logs/*-strict.out. External mode requested zero guest layers and VK_EXT_debug_utils. Both a chained callback and a separately installed messenger used the application counter. The host synchronization-validation setting is in the captured environment.

## Controls

Each run made 128 direct CLI invocations, 16 per PE and revision. The primary and clean replay produced byte-identical stdout, guest call names, exit statuses and readbacks. See each matrix/status.tsv. Each *.argv and *.env records its invocation. Files *.out and *.err retain the original streams, *.status records the propagated process exit, and *.thunks lists guest Vulkan calls separately from proc-address lookups. Successful counted invocations in each revision also matched the historical stdout byte-for-byte.

| Route | Observed on slot 11 |
| --- | --- |
| Implicit manifest with external switch | Both candidate modes inserted the host Khronos instance layer. Counted also inserted the device layer, signaled the fence and exited 0. Strict exited 1 after selection with zero warning/error callbacks. |
| Disabled implicit manifest | The disable variable removed Khronos instance and device insertion. Counted still exited 0 with matching bytes. Strict reached the same refusal. Both installed and retired the guest messenger. |
| Forced explicit host manifest with external switch | The loader inserted Khronos and printed two force-enable warnings. The Wine guest counter stayed at zero. Counted exited 0. Strict exited 1 at its predicate. |
| Explicit guest layer (omit switch) | Plain draw14 and three-path counted both returned 1 at vkCreateInstance, VkResult=-6. Wine reported explicit layer loading unsupported. No messenger or physical selection followed. |
| Invalid candidate CLI | Repeated switches, each of the three shader slots, a switch followed by an extra argument, a shader path after the strict switch and a leading switch all returned 2 before instance creation. Each diagnostic is in matrix/. On the parent a switch in any of the three required shader slots still reached the explicit guest instance request and returned -6, process status 1. |

The guide was run from its first build command through its final loader grep using the prepared toolchain paths. The Windows PE emits CRLF. Both runs kept strict.log raw, piped it through `sed 's/\r$//'` to strict.lf and applied the original exact grep to that copy. The exact diagnostic grep on the raw file returned 1. Each corrected guide wrapper returned 0 after observing a counted exit of 0 and a strict exit of 1. The complete expanded command is guide.sh in each result. The guest status from the debugger is in logs/*-strict.out, separate from the GDB wrapper status in *.status. Accepted mapped/destination probes have wrapper exit files and an inferior exit transcript.

## Fence and bytes

For every PE at each revision, the debugger matched the guest and NVIDIA submissions and successful fence waits before taking the maps. The guest and ICD each returned the same 80 bytes, SHA-256 2c942741acc1bea10c77699bff5cca4caeace9305dee698a0d898db17b50b556. Counts were 0 then 1 with the five command fields (3, 1, 0, 0, 0) in each record. The 16-byte tight images at offsets 24 and 64 held four copies of 112233ff and 4080bfff respectively. Each CPU destination had two 8-byte rows at offsets 4 and 16, row pitch 12, and A5 guards. All four in-memory comparisons (24/32/24/32 bytes) and the decoded PE stdout matched the 112-byte reference, SHA-256 a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6. Raw references are fixtures/expected80 and fixtures/expected.raw. Captures are logs/*.guest80, *.native80, *.part[0-3] and *.bytes.

Both CPU fixture sources matched 3dd5f11fabb4b08cce2a12f2ef8109a277b35380, whose parent is a580e70af42e67d5309c4121737fa9e21652a9dd. The CPU oracle was rebuilt in each export and matched the recovered CPU binary. It rejected pitch 7, span 19 and source length 263 with guards intact, and checked distinct rows at source pitch 256. See check/cpu.out, verify1.log and controls-replay.log. Draw C reference provenance is 36f61b4b312e41846742985bab4884f99f2c62ed in the prior contract excerpt.

## Clean replay

Start in the extracted packet on the prepared slot. The replay reads the slot's existing Tower object store, verifies and applies both bundles in a new checkout, rebuilds both PE pairs, sets up a fresh prefix and X server, and executes the guide, route matrix, debugger and byte checks. It needs the slot's prepared host SDK and debugger paths in commands/prepare.sh. The recovery archive supplies the pinned cross-link inputs, parent PEs and existing observation scripts. The commands below also run the independent CPU/control checks.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
reader=/tmp/rgba4fbc/git
packet=/home/agent/.local/share/kinmen/evidence/2eb15084-1c7a-4d8e-ac8c-3b9653b274e8/a89a3de3-52f7-47b6-aed4-7e78821c4bb8.tar.gz
work=$(mktemp -d)/clean
bash commands/replay.sh "$reader" "$work" "$packet"
bash commands/check-controls.sh "$work/run" "$work/recovery"
```

The primary run and the independent replay both completed. replay.log and replay/*.wrapper-status record the replay results. compare.log records the cross-run comparisons. The primary guide wrapper's first setup stopped before building because SDK was unexported. The first retry found the prefix's Wine server still running. After draining that server and exporting the prepared paths, the complete guide passed. The CPU verification wrapper also initially used a path variable shadowed by the environment script. The corrected check passed twice. Temporary Wine prefix initialization emitted service/32-bit component messages. All application and debugger statuses are retained. The primary strict debugger took its mapping snapshot after teardown; the replay also took a snapshot with the messenger live. This was a read-only review. The existing shared main commit and worktree were preserved.
