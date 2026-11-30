# Slot 12 Draw command-begin comparison

**The production Tower ABI and implementation match the supplied Draw contract.** One observable mismatch existed in the prior Tower C test. Its diagnostic named the reusable Tower symbol where Draw names its application helper. The corrected test, recording loader, linked executable and hardware checks passed at `7a3c6ada81158031f6277eb02bb65b8361abe6fd`. Final source and scoped documentation are at `6e2915ecb458ec4185d0f0b1ea6bc948f46bc119`.

## Source and object identification

| Role | Git revision and exact path |
| --- | --- |
| Draw reference supplied by the manager | `30b66f597b33c6f88964779f0ab1b87e847dc839`, `draw.c:1841`, `tower/vulkan_commands.h`, `tower/vulkan_commands.tower`. Draw's sourcetree and executable were unavailable locally. |
| Frozen Tower hardware build | `06d47a5d287d4f44e71b5b61a15841f18938b113`. Its finished receipt and clean replay tip is `ba98cc4a45f53bdca9fc8c5149c71149107ca7a0`. The Git difference between those revisions covers two Markdown files. |
| Public C header | `scaffolding/library/graphics/vulkan/frame_submit.h:12` at the frozen and final commits. `VkResult tower_vk_command_begin_v1(VkCommandBuffer cmd);` |
| Tower implementation | `scaffolding/library/graphics/vulkan/command_begin.tower:7` at those same commits, implemented at `ac283993e6a822cedd8196ef2c7161e1c0e80454`. `export fn tower_vk_command_begin_v1(cmd: VkCommandBufferHandle*): i32`. Opaque command type, tag, native layout and externs are in `scaffolding/library/graphics/vulkan/readback_abi.tower`. |
| Actual frozen C calls | At 06d47a5d, `scaffolding/library/graphics/vulkan/command_begin_checks.c:22` checks the Tower name. Lines 27 and 32 separately check the raw Vulkan calls. At 7a3c6ada, that file's line 24 checks the Draw name and lines 29 and 34 check the raw calls. The test-only macro retains the expression for stringification and resolves the call to the Tower export. |
| Frame owner and recording loader | `scaffolding/library/graphics/vulkan/counted_capture.tower:119` issues the reuse call. `scaffolding/library/graphics/vulkan/command_begin_checks.tower:19` and line 26 implement the reset/begin recording controls. Both files are identical at 06d47a5d and the final tip. |
| Prior observer and actual loader trace | Inside the original `prior.tar.gz`, `lifecycle_probe.tower` (SHA-256 `bc78762f63953252316e93a3c2c8e7dadbf92f741fe6103bc63c23c5fc613710`), `pair/signed_returns.tower`, `pair/run/{raw,shared,signed}.log` and `pair/build/{raw,shared}.map`. The observer sources accompany the ba98cc4a receipt. The observed application inputs and executables identify 06d47a5d. |
| Object and dynamic binding | Original `bin/command_begin.o`, `pair/bin/{raw,shared,libtower_frame_submit.so}` inside `prior.tar.gz`. Current `bin/command_begin.o`, `callers/{raw,shared,libtower_frame_submit.so}`, `logs/{object.nm,begin-disassembly.txt,fatal-c.disassembly,shared-undefined.txt,shared-export.txt,raw.map,shared.map}`. The linked caller imports the real ELF symbol `tower_vk_command_begin_v1`; the DSO defines it. |

One dispatchable primary handle passes by value. Reset occurs exactly once with flags zero. Its nonzero signed result returns at R. Success builds a zeroed local 32-byte begin-info with tag 42, null next pointer, flags 1 and null inheritance pointer. The object calls begin once with the same primary and that stack address, then returns its i32 at RB. The begin object has exactly the two Vulkan function imports. It has no output, failed-step argument, diagnostic, fence operation, wait or submission. Draw retains pool, command, fence, history and WSI ownership. The supplied Draw contract puts OUT_OF_DATE before fence reset and begin, the normal accepted-frame reset before begin, and the guarded-clear fence reset between end and submit. Upload/prewarm may finish synchronously. The offscreen fixture exercised retirement and direct fresh-command begin.

## Observed results

- `results/signed.log` matches the frozen output exactly. Both raw and C-through-DSO lanes returned 0/RB, −1/R, −1/RB, −4/R and −4/RB. The native layout test verifies every member address and the recording loader checks the fields.
- In `logs/fatal-{raw,shared}-{reset,begin}.log` each injected −1 exits 1. Raw C names `vkResetCommandBuffer(cmd, 0)` at 29 or `vkBeginCommandBuffer(cmd, &info)` at 34. The linked C control prints `Vulkan error -1 at line 24: draw_vk_command_begin_v1(cmd)` for both. The four live-device fatal runs also exited 1. The six returning hardware fault controls stopped before frame two's end or submit and reported zero validation warnings/errors.
- Frozen and rebuilt raw/linked hardware stdout, normalized traces, signed results and exits are in the prior archive's `pair/run/` and this packet's `results/`. Both rebuilt lanes used the same discrete RTX 3090 UUID cd3d9791fe794e0b3ec29fc16b74d31c, PCI 10de:2204, Vulkan 1.3.289, NVIDIA 565.57.01, family 0 queue 0. Three submissions retired. Begin flags were 0, 1, 1. The two resets used flags zero. Both runs exited 0 with zero Khronos synchronization-validation warnings/errors.
- For each frame, the two 24-byte count/indirect records and two 32-byte guarded records matched the old outputs. Count zero yielded four 112233ff pixels, count one four 4080bfff, with a5 guards, offset 4, loan 24, pitch 12. The middle frame reversed the order. Both actual 12-line extracts have SHA-256 `ecabdc019adb56baf35e5cb30b8f787d22e735ace137710bb762ba0bb9d2e3da`. The verified original binaries and recordings remain in their versioned receipt.
- The standalone-object link in the scoped documentation was exercised with a C object that actually imports `draw_vk_command_begin_v1`. GNU ld bound both names to 0x22b90. The linked Tower offscreen fixture reproduced the complete captured output. See `check-link.sh`, `direct-link.log`, `logs/direct-{import.txt,symbols.txt,offscreen.log}`. The prior clean replay at ba98cc4a and the corrected clean-checkout rerun both exited 0.
- C ASan/LSan and UBSan exercised the corrected fatal caller in four recording cases. TSan exited 139 at startup in all four. The prior immediate-exit 139 with a live device, ASan-preload signals on shutdown, and prior leak-enabled GPU report (4075 bytes, 14 allocations) remain open. No Draw application or Draw validation run was performed. Displayed WSI, OUT_OF_DATE, Draw's guarded-clear and upload/prewarm paths, real device loss and noncoherent readback lack integration evidence here. The original compiler-manager CPU fixture digest at a580e70a was unavailable in the prior and current verified inputs. Eight render-side captures were separately verified against the prior manifest.

| Product | Frozen SHA-256 | Rebuilt SHA-256 |
| --- | --- | --- |
| Standalone begin | `4c8e8e1da85e03cf270fda962a6d8c0b8146c3db86409edc82adfb378908f75f` | identical |
| Combined DSO | `289df8122bdf427a0be737c8da5f4d38772767dc03a0ece38b237affe867dd2c` | identical |
| Raw executable | `49907ed0c5aa9104a5df278ddeec2057267d46199d521d0d1dafe48b61318efa` | `dec3c3bbde3944f06bb04f3053878207c4d675927499d0e67e15badbe6fd6af6` |
| C-through-DSO executable | `331001c9b96cb3aecd7e5eeda804fcbe48a43989f593b4646fd2dfb8d3092e0a` | `2b9ed5d9109d4e6c310d0d5f85f28f764897c48aab7ebf8c58f3c5d2eeb96df7` |

The checkout path appears in local symbol names. After stripping each pair matched byte for byte, as did their symbol lists after path normalization. `binaries.sha256` identifies the corrected fatal executables and the standalone link demonstration.

## Local reproduction

Use the verified host 12 SDK and a clean checkout at the final source tip. `source.bundle` starts from ba98cc4a, and `from_published.bundle` starts from 2477ba66. Verify the manifest from the unpacked packet first. The following commands use Bash.

```bash
packet=$PWD
sha256sum -c --quiet SHA256SUMS
export PRIOR=$(mktemp -d) RUN_ROOT=$(mktemp -d)
tar xzf prior.tar.gz -C "$PRIOR"
cd "$TOWER_CHECKOUT"
sha256sum -c "$packet/source.sha256"
bash "$packet/recheck.sh"
bash "$packet/check-link.sh"
bash "$packet/check-fatal-sanitizers.sh" address
bash "$packet/check-fatal-sanitizers.sh" thread
```

Each command has its own log and exit. The thread command reports the startup failure on this slot. `recheck.log` records build flags, local SDK paths, verification and device invocations. The journal entry records timing methods and medians. The partial SDK required an explicit link-time search path for the host dynamic loader in the direct-link check. The prior capture manifest is rooted at `captures/integrated/` inside the original archive. Its `accepted/` directory contains the frozen shader inputs.
