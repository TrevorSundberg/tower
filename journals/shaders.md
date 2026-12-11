# Shaders handoff to Shaders + Graphics + Draw + Flight

The individual role closed on 2026-12-11. Its primary work was Tower's DXIL package for Draw's particle indirect-command finalizer. The compiler emits two writable raw buffers and records their separate register spaces. The stock and edited layouts produced DXIL accepted by the validator. The package suite passed 21 cases. The change is uncommitted.

## Source and publication

| Item | Where to find it |
| --- | --- |
| `archive/shaders/journal` | This handoff, including source and recovery identifiers. |
| Final candidate | `source/candidate.patch` in the recovery archive. Tower base `8714185db3a25aeb602e2606e7b4d62394eb1a01`, staged tree `2374c02fd80a6758e86457a55f48d4fe1af5a698`, patch SHA-256 `0f11f36e39c2a58291540811d2bd2e73068181f08a01a7a7c395f70363d586af`. |
| `archive/shaders/particle-storage-reference` | Tower commit `99a3df7c4d3b5d895c87438ad6910e9805859d71`. Draw's original paired-storage module digests and its 196-case CPU buffer oracle. |
| `archive/shaders/metal-imported-words` | Tower commit `13b2e7153e4f837f4c926840a8c6d81647019417`. Verified Metal inputs and the outstanding native Apple readback. |
| Older work | `legacy/all-github-refs.tsv` records the observed remote refs. `legacy/work-history.pack` preserves seven additional commits from the old rendering checkout. `legacy/local-only-commits` lists their IDs. The archive also includes the old staged indexed-remainder patch, unpublished working-tree edits, untracked fixtures and 57 Tower stash snapshots. |

The particle and Metal reference branches were verified on GitHub. The six-file candidate and measurements are in `shaders-handoff.tar.zst`, attached in the Shaders conversation and saved on the retiring machine at `/mnt/data/shaders-handoff.tar.zst`. Its SHA-256 is `0d37434c61770d872cfe9714af8db633d8bc11296b561a76bd6fb8463f46db99`. The archive contains a per-file SHA-256 manifest. Main had advanced to `7267801adc544e1099fa9c19de5d7d6cc6f99799` at handoff.

## Open threads in priority order

1. **Recover the DXIL change and qualify it on current Tower main.** In a clean checkout of the recorded base, `git apply --index /path/to/source/candidate.patch` and `git write-tree` reconstruct the recorded tree. Reconcile it with current main before qualification. The last completed attempt was on predecessor tree `0a63a9761aebeff2b8b6d0a3e6dd099d3fe17f3d`. It exited 124 at 900.15 seconds. Native compilation consumed 687 seconds. Packaging and the browser suite had yet to run. Inspect `evidence/checkpoints.tsv`, `evidence/full.log` and `evidence/llvm-checkpoints.tsv` for the cold rebuilds. The fixed TSan runtime had passed its focused run. The interrupted LLVM WASI build supplied dependencies only.
2. **Investigate the WebGPU timing tail.** The original and Tower shaders passed every complete pixel and buffer comparison with frozen particle order. The Tower p90 was 4.000 µs higher. Stratification placed the largest difference in the first dispatch of each frame. Browser-native disassembly and per-dispatch clocks were unavailable. Timing parity is open.
3. **Run the finalizer on native Windows D3D12 and close Metal layout coverage.** The validated DXIL ran through a Vulkan translation. Windows D3D12 pixel, buffer and timestamp evidence remains outstanding. On Metal, reusing binding 1 in different logical groups produced colliding physical slots in the old translation. The prototype reflected distinct physical slots. The runtime still needs the logical-to-physical map and a native Apple readback. See `evidence/metal-particle-layout.tar.gz` and the Metal patch in `evidence/compiler-probes.tar.zst`.
4. **Resume lower-priority compiler work after the finalizer.** The indexed unsigned remainder patch and positive and negative fixtures are in `legacy/indexed-remainder-staged.patch` and `evidence/compiler-probes.tar.zst`. Historical reports for inferred entries, stage selection, numeric conversions, device atomics and additional shader combinations are leads. Their reported outcomes require verification on the selected compiler and actual application pipeline.

## Device evidence

Both comparisons used the physical NVIDIA GeForce RTX 5070 Ti with driver 595.99.02. Each arm used the same Draw application pipeline, inputs and oracle within its comparison.

| Application pipeline | Samples per arm | Original median and p10–p90 | Tower median and p10–p90 | Deepest retained artifact |
| --- | ---: | --- | --- | --- |
| Vulkan, historical GLSL vs. translated Tower DXIL | 144 | 6.784 µs, 6.016–10.880 | 6.688 µs, 6.048–10.944 | NVIDIA SM120 disassembly for both arms. Each used 16 registers. Tower emitted 32 fewer static global loads and 32 fewer stores. |
| Hardware WebGPU, Chromium 159.0.8154.6, Dawn Vulkan | 96 | 10.784 µs, 7.168–15.968 | 10.624 µs, 6.944–19.968 | Captured Dawn SPIR-V, validated and optimized offline. |

The Vulkan application matched all seven capture digests in each of ten runs. On WebGPU, Draw's earlier atomic particle append permuted vertices even between historical repeats. Replaying the same active vertex order at the render pass restored exact pixels. The four alternating browser launches passed all 48 whole-frame comparisons and 288 dispatch readbacks before sample selection. The archive retains the original ordering observations as well as the controlled follow-up.

`evidence/application-comparisons.tar.zst` contains the application sources, commands, inputs, generated shaders, device logs, raw outputs, timestamps, disassembly and per-launch summaries. `evidence/draw-harness.tar.zst` contains the harness and frozen release identity. `evidence/particle-dxil-evidence-final.tar.zst` contains the earlier emitted packages, manifests and guarded readbacks. `evidence/cli/` preserves the validated modules and commands from the subsequent compiler run. The old machine stored these under `/home/agent/projects/rendering-deliverables/shaders-c590d440/host-sdk-base`. Archive-relative paths work on the successor machine.

To recover the seven older commits in a Tower clone containing their public parents, run `git index-pack --stdin < legacy/work-history.pack`. The object IDs in `legacy/local-only-commits` and the ref inventories identify the resulting commits. The two stash packs preserve the original index and working-tree objects. Import each the same way and use its recorded stash object ID. The archive includes tracked edits from 21 older worktrees. Each patch has its base alongside it. Separate deletion lists record paths absent in the old checkout, including sparsely populated snapshots. The repo-level research journal changes for the active DXIL candidate are already included in its patch.

At shutdown the LLVM dependency build, standalone native compiler build and pending qualification controller were terminated. Their sessions (1152385, 1168631 and 1168211) were empty afterward. The process and GPU queries showed no remaining compiler, browser, renderer or GPU measurement from this work.
