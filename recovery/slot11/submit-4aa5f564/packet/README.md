# Slot 11 guest Vulkan debug-message qualification

The installed Tower messenger received the application warning once. It filtered the separately submitted info severity. The unchanged counted control received zero messages. The SDK, host and Wine configuration matched across all three runs.

| Counted application | Public submission | Original counter after instance teardown | PE exit |
| --- | --- | ---: | ---: |
| SDK PE | None | 0 | 0 |
| Probe PE, warning | GENERAL 0x100, ID name Tower-4aa5f564-warning | 1 | 1 |
| Same probe PE, info | GENERAL 0x10, ID name Tower-4aa5f564-info | 0 | 0 |

The submitted strings were `Tower 4aa5f564 application warning` and `Tower 4aa5f564 application info`. The positive case reached the actual Tower callback with severity 256 and type 1 before the guest submit returned. The layer emitted no observed validation finding. The host loader's two force-enable notices reached Wine during instance creation and left the guest counter at zero. The loader reported insertion at both dispatch levels in all three runs. The warning stack also traversed the mapped Khronos layer. Exact identities, call origins, limits, reference bytes and the two unsuccessful observer experiments are in [the research journal](JOURNAL.md).

## Review inputs

- Local review commit `2f03766f6b07fbdc5842e4c3d41ab52f82d680f3` adds the isolated test fixture and journal to SDK `2ad020075a83d6b7cbb899c89317adf9b8bc12b0`. The coordinator can fetch the commit from `refs/probe.bundle` after applying `refs/parent.bundle` and `refs/strict.bundle` on the existing `d5b5de13` history. Each bundle advertises its tip as HEAD. The shared checkout stayed at `62323bbe` with its existing unpublished commit. Publication belongs to the rendering coordinator.
- `src/debug_submit_probe.tower` is the exact source in the bundle. The export used for test builds adds the two lines in `products/hook.diff`. The compiled PE still calls the ordinary owner, callback, five SDK imports, counted renderer and exit policy. The release DLL is the reviewed binary. The probe does no callback invocation and has no access to the counter.
- `products/` contains both PEs, both DLLs, the three shaders, the depfile, imports and binary, build-input and host-input SHA-256 lists. The pinned SDK source export reproduced digest `23d3f73b01c592d0031236b482c29a3e78598fab7c40288943b729ade65049fa` with `git archive 2ad02007 bootstrap/linux-x64 scaffolding | gzip -n | sha256sum`. Tower used the checked-in Linux x64 compiler, one build job, default optimization, the GNU x64 Windows target, LLVM 19 and the two receipts' pinned link inputs.
- `audit/` contains every earlier process-log match for the command name, the recorder output, both injected guest traces, the original debugger commands and prior forced and disabled loader controls. The disabled trace from 15badd3b has no Khronos insertion. Both prior sources of callbacks are identified in the journal.
- `logs/` and `replay/` contain the raw argv, environment, process stdout/stderr and status for each plain and observed run. The debugger records live mapping ranges, the source and host descriptors, both resolved function addresses, the first guest submit and the actual callback parameters. At the guest callback, Wine provided a non-null object pointer with zero elements. The observer preserves this detail and never reads from that pointer. Above the Wine dispatcher the host debugger could not unwind the rest of the mixed stack. The guest procedure lookup, return PC, reached entry, registers and stack were observed on the guest side.
- `*.guest80` holds the post-fence bytes from the live guest mapping. `*.part0` through `*.part3` hold the two 24-byte producer records and two 32-byte guarded destinations in comparison order. `*-observe.bytes` is their concatenation. The plain PE's corresponding `*.bytes` decodes the four actual hex outputs. Each equals its reference in `refs/`. The earlier 15badd3b guest and NVIDIA map dumps were already paired. The current experiment reads the guest map.
- `timing/` contains direct whole-process measurements on the same hardware and with the same verified payload. The clean replay used its own checkout export and Wine prefix. No native Windows run or validation-fault experiment was performed. The Win64 target SDK has no ASan, UBSan or TSan runtime for these PEs.

## Replay on the prepared host

From the extracted archive, use a fresh run directory and an empty evidence output. The pre-existing slot 11 SDK and debugger directories used by both receipts are named in `build.sh`. The replay verifies both sealed input archives and manifests, checks both source bundles, rebuilds only the test PE, compares it byte-for-byte, and exercises both the plain and observed routes. It verifies both layer insertions, actual callback arguments and counts, child exits, ordering, mapped bytes and guarded comparison ranges.

```bash
set -euo pipefail
sha256sum --quiet -c SHA256SUMS
work=$(mktemp -d)
bash replay.sh "$work/run" "$work/evidence"
```

`plain.sh` and `observe.sh` contain the complete invocations. The ordinary PE reports the same full stdout as the forced external route in 15badd3b. For the info case, removing the submit-begin and submit-return lines reproduces that full stdout. The warning case adds the callback line and message, reports a final count of one, and returns before the normal success banner. `verify.sh` checks these differences.

The Vulkan API declaration and callback-data valid usage are in the [Khronos command reference](https://docs.vulkan.org/refpages/latest/refpages/source/vkSubmitDebugUtilsMessageEXT.html) and [callback-data reference](https://docs.vulkan.org/refpages/latest/refpages/source/VkDebugUtilsMessengerCallbackDataEXT.html).
