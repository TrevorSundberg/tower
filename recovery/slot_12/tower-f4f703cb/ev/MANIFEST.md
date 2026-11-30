# Native Tower application acceptance on Linux host 12

Assignment f4f703cb-c8cc-43ad-aabc-f974522c9ebe, based on published rendering/linux-vulkan-library-e9a55c1c at f2d6df4b5604b5a66ea58f8772ddf8764ea883d4. The bounded bundle advertises both rendering/linux-vulkan-application-f4f703cb and HEAD at 34ddb8380995c94bd6a0bfe993fbcd92538784ff. Restore it over the base commit. The three commits change the application test directory and journal only. The shared checkout's initial pull failed on its pre-existing readback_v1.md edit. The review checkout was detached and fetched directly from the published base; the pre-existing checkout, packets and unpublished commits were preserved.

## Qualification and replay

The positive run uses an isolated, evidence-only binding derived from the release's seven function signatures and SDK-shaped types. No public binding is supplied in the review commit. The scoped canonical declarations and shared types from slot 11 job 0849da80 were unavailable at handoff. The next acceptance step is to supply that exact module from its reviewed Git checkout, run the same command, and record its ref and hashes. Draw reference ad18ef06908ea1ffbd74d2a45a96f36a652794b9 comes from the base's contract. No Draw sources were accessed.

From this extracted packet, on host 12, run the following with the clean review checkout and the declaration module, which may be in a second checkout. The third path must be new.

```sh
bash ./replay.sh /absolute/path/to/review-checkout /absolute/path/to/imports.tower /tmp/new-application-acceptance
```

To reproduce the private control, use `"$PWD/private_binding/imports.tower"` as the second argument. The script checks the packet, reuses the checked-in release C headers and frozen binaries, and runs the CPU, device, fault, timing and supported sanitizer checks. For CPU only on a matching SDK/toolchain, run the checked-in `check_cpu.sh IMPORTS NEW_OUTPUT_DIR`. With GRAPHICS_SO unset this builds the DSO from source and requires the same digest. This path passed without a previous job packet. The old conflict and all three type-error cases must return nonzero with their expected diagnostics.

## Evidence

* Previous release packet in inputs/ has SHA-256 4399ea3d12fe29c573fcdc6d3f41cbb35e5f08c0d53b258f7c125d2a85e89cf0. Its own SHA256SUMS and those of the nested SDK packet passed. Frozen raw SDK bytes, former C/SDK receipts and previous raw/linked device traces are in frozen/. The aggregate DSO (16 exports) has SHA-256 2d924e642e1820a8651015802bf56c332215178db373709ee80a5f5d91be76bf.
* final/cpu/ contains the module depfile, actual staged sources, independent SDK layout oracle object, ELF imports, full loader log and negative diagnostics. The normal and pre-populated private owner passes both succeeded. The invalid caller in mutation.sh removes only the image success guard and returns 1 with the owner marker. final/diff, final/log and final/exit record that negative. The nine low-level driver bindings in the CPU mock all resolve to the recording executable. The GPU executable contains no CPU mock.
* cases.bin contains eight 96-byte native rows, as defined by CaseRecord. In each row the first two i32 words contain the case and signed result, followed by the u32 decision and alignment padding. The remaining ten u64 words hold original image info, extension, allocation info, observed image info, observed image extension, observed allocation info, observed allocation extension, allocation bytes, bytes charged at bind, decimal event string. The successful row ends in 4294983680, 4294983680, 123456789. Query refusal returns −11 and preserves 19. The capacity case returns 0 with decision 0. ASan and four-owner runs use separate live state per invocation.
* final/results/{c,tower}-trace contains execve argv, direct lazy ELF bindings to the same sixteen-entry DSO, low-level loader bindings, the full compressed guarded readback, raw descriptor/lifetime streams and verifier outputs. Each healthy run compared all 103,158,144 bytes with SDK SHA-256 140d8d6511a77daee97ebd377dfc34c9c90347cf084d0dd4516e5474315d143b. Five uploads, sixteen completed reads, 199 lifetime events, five unique view/image/memory triples retired after completion, zero validation warnings/errors. The external C SDK ledger independently reached zero.
* Device index 0 was NVIDIA GeForce RTX 3090, UUID cd3d9791fe794e0b3ec29fc16b74d31c, bus 0000:81:00.0, 10de:2204, Vulkan 1.3.289, driver 565.57.01, graphics family/queue 0/0 with synchronization2. The argv traces show both retained workloads had only argv[0]. final/oracle/ records the independent original 2×2 index-0 fixture, CPU short pitch/span and padded row controls and guard checks. Malformed and overflowing indices returned 2.
* final/results/ contains bounded whole-process wall/CPU/RSS samples and untouched raw observation streams for each arm. Timing followed a verified hardware readback. One and four CPU owners each ran 20,000 sets of eight cases. The GPU used one graphics queue. Per-process time files use wall ns, user/system μs and peak RSS KiB. The three GPU pairs (C/Tower seconds) were 2.051/2.068, 2.059/2.070, 2.009/2.349. See journal at HEAD for CPU samples and workload limitations.
* Plan miss, allocation refusal and bind refusal each returned 1 in both hardware arms. The verifier consumed their complete cleanup streams; the bind trace observed a prior 25,165,824-byte allocation charge. Real handles were used on hardware. The wide-size, clobbered outputs, sentinel chains and nominal-mismatch cases were confined to CPU compilation/recording.
* Four CPU owners passed ASan/LSan and TSan. Fatal UBSan covered the C layout oracle; ASan/TSan instrumented the Tower code. GPU ASan, synchronization validation and pixel/lifetime checks passed with leak detection disabled. The diagnostic binaries in extra/ exactly match the final build. With leak detection enabled the same GPU ASan executable returned 1, 4,187 bytes in 15 allocations. GPU TSan started after four personality refusals and returned 66 on a nested SEGV. These diagnostics are separate from passed checks. Run `bash device_diagnostic.sh COMPLETED_DEVICE_OUTPUT address|thread NEW_RESULTS_DIR` to reproduce each nonzero status separately. The DSO, frozen fixture, probes and vendor driver retain their release instrumentation.
* review.log contains the expanded commands and primary final matrix. The earlier iteration logs include missing tool paths, the old declaration rejection, source grammar corrections, and strace's default truncated argv string. Inputs stayed fixed within each timed matrix. The final trace explicitly sets strace string size and checks argv. The C layout transport includes release declarations directly and contains no forwarding call.

The retained fixture measures a production-equivalent caller path. Integration in Draw, canonical public declarations, other backends, GPU TSan and the driver/validation leak's attribution are open.

The named bundle restored at the review tip in a separate detached checkout.
The one-command replay from that checkout exited 0 with the isolated split
binding. The two full guarded captures in the Tower traces compared byte for
byte across the primary and restored runs. clean_replay_results.tar.gz retains
the second run's per-arm timings, observation streams and startup failures.
At final ref inspection the assigned base branch had advanced to
8e871ba645f1de6801f08b9742b127ef15dd9938 with one documentation-only commit
describing Draw's own CPU binding. The bundle retains the requested f2d6df4b
prerequisite. That later commit contains no canonical declarations source.
