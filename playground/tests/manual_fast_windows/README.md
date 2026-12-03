# Windows Chromium Fast ABI verification

Assignment `ff6842e6-c0ef-4e67-91f5-5f57b23168c9`, Tower distributed compiler manager. Reactor source was main `0b9ef4feeefcaa6992b2ba1d2b62fa576e621453`, containing `8d97bd9332a2978e9c4145ee02d02a6623a83d6e`. The worker was Windows x64 on an Intel Core Ultra 9 285K, using headless Chromium 159.0.8154.6 and Node 24.23.0 for the loopback transport. The browser required `--no-sandbox` on this worker after Chromium reported executable access denied and its network service failed. The transport serves local project inputs and binds to loopback.

The published receipt for Jenkins #327 was `83438234bb7a3776a1fc6d4345eea2ab684fda67`, which predates the required pin. The Windows worker built the portable reactor in its isolated checkout using WSL2, the checked-in Linux x64 bootstrap and the cached WASI SDK 34. An explicit host Clang path corrected the initial CMake configure failure.

The registered Linux packet from assignment `1f84c1c1-9628-41f1-b539-e869185fa215` was unavailable in the assigned workspace. This run regenerated the optimized packages and fresh LLVM Wasm modules from the checked-in fixtures introduced by `bde3ee75257c82614e7b146d5be7b7f315fad066`. The LLVM producer binary was copied from the prior local qualification artifact for assignment `239bee76-ef57-4681-90d0-8061ea12fca6` and identified by hash. The copied artifact's reported integrated runtime revision was `cfcb4d04b24f56d0c4f8df342074d4353473498f`. The portable reactor exercised by every Fast assertion is the source-matched build described above.

| Artifact | SHA-256 |
| --- | --- |
| Portable reactor | `1cf6fa12905fa4b845363faea5c24187808b6b3d15afe6664cb03c698713920a` |
| LLVM producer | `a0e4b36d05bfef926d20370a79dd24bdf3f1257b90ec317330781342bcaea94a` |
| Bulk-expression Fast package | `35ba930a7feeff856db2867452fca409796d70c1d8465106664a3bf29de46a51` |
| Parity Fast package | `11915adc08c59ca88f0c6a0d9a5e0a9559a68aa83bf86f20eb26f414652019e8` |
| Bulk-expression LLVM Wasm | `7868fe2d9c5df0c428688660c1d7cd4864e38240bd87c6ce9fe79ba43748c421` |
| Parity LLVM Wasm | `316646e6d0ca5809b8187d326ea062bc2d656a4ecf9716bc048f687b327e15e5` |

Both packages use optimization profile 1 and 4-byte guest pointers. Both oracle modules target `wasm32-unknown-unknown`. From the repository root, with the pinned inputs or recorded binaries:

```powershell
wsl bash playground/scripts/build-wasm.sh --ide-test-only -DTOWER_RUNTIME_HOST_CC=/usr/lib/llvm-19/bin/clang
node playground/tests/manual_fast_windows/run.mjs $chromium build/browser-wasi/tower.wasm $llvmReactor
```

The transport prints a unique output directory containing the reconstructed Foundation, generated packages, oracle modules and complete JSON receipts. It requires the Fast export before instantiating Tower, then enables Fast opcodes on the prepared checked package before the first step. Each oracle revision instantiates LLVM guest Wasm afresh. The browser reads the pending row, edge and dispatch tables in pages of 17, including nonzero offsets, checks the displayed tables remain stable, and compares all tables across acknowledgment.

| Fixture | Fresh stdout for accepted revisions | Fast guest dispatches |
| --- | --- | --- |
| Bulk expression | `15\n`, `30\n`, `30\n`, `15\n`, `25\n`, `15\n` | 725, 27, 0, 27, 24, 24 |
| Parity | `1` on all four revisions | 150, 6, 0, 6 |

For the left edit, digit parser occurrence 757 dispatched and occurrence 901 remained reusable. The right edit reversed those results. Add occurrence 823 at PC 555 and subtract occurrence 1001 at PC 631 were identified from their checked reconstructed Foundation expressions. The opposite evaluation's six rows stayed byte-for-byte equal and absent from the dispatch list. Product occurrence 1008 at PC 638 reran on either edit and retained operand IDs 1002 and 1007. The wrong-PC negative control supplied 631 for occurrence 823 and the check rejected it. The parity calculation was fused in optimized Foundation. Occurrence 300 at PC 155 recomputed the bitwise result 49. Occurrences 301, 305 and 312 retained the downstream value, store and stdout write. Identical inputs recorded zero guest dispatches, source rows and write changes. Canceling a completed candidate preserved the accepted tables, receipt and output. Cold guest counts come from Fast PC rows and the recording receipt. The ABI's dispatch table represents repairs.

The left and right edits checked 1,029 recorder rows and 31 or 25 consumer edges, respectively, and each dispatched one recorder operation. The parity edit checked 301 recorder rows and seven consumer edges, with one recorder dispatch. Identical inputs checked 11 and one recorder rows. These counts describe this ABI experiment. It did not measure idle-host performance or qualify control-topology changes, editor integration, original Tower source highlighting, other targets, LLVM repair or compiler self-application. Source offsets resolve against reconstructed Foundation. The optimized Wasm pipeline did not supply an original Tower source map. Initial transport validation exposed two harness errors, a wrong trace field name and a misidentified parity expression. Both were corrected in the published harness.

`result.json` from the primary run has SHA-256 `b5fc062f3dbb2f3add44abd578d184bc1ac9b0410efc66bdbce7671099c2a4d7`. The result includes fixture source hashes, guest and recorder counters, complete operand and dispatch tables, checked source offsets and cancellation evidence. This is independent Windows evidence on regenerated inputs. Replay of the registered Linux packet remains pending.
