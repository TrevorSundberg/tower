# Worker review

The acceptance check passed. The review tip is `8e69e20b2ae33f372df92372f8ded900c4f2c903`.
The implementation is `bb8ff1d45efaa8ac37dc4dd78da8fc69dddaf80a` on
published `fdc9fd52ad0cf07d772c6623e1afd7647a069508`. The second commit
records the validation in the project journal. All worker commits are local.
The rendering manager owns publication and its hosted/Jenkins checks.

From a Tower clone containing the prerequisite, run
`git bundle verify /path/to/source.bundle` and
`git fetch /path/to/source.bundle refs/heads/main`. Inspect FETCH_HEAD.
The archive also contains the clean Linux x64 driver and its resources.
Verify with `(cd compiler && sha256sum -c ../clean-compiler.sha256)`.

## Normal entry points

From the reviewed tree on Linux x64 with LLVM 19, Clang, Ninja, CMake,
SPIRV-Tools, a Vulkan ICD and the Khronos validation layer:

```sh
unset TOWER_BOOTSTRAP_COMPILER
export TOWER_NATIVE_BUILD="$(mktemp -d)" TOWER_BUILD_JOBS=1
bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1
export TOWERC="$PWD/build/native/towerc"
s=scaffolding/examples/shader_vertex_color
"$s/check" build/factors-review --factors
for target in vulkan1.1 webgpu-spirv; do
  for entry in quarter three_quarters; do
    for jobs in 1 4; do
      output="build/factors-review/$entry-$target-$jobs.spv"
      "$TOWERC" "$s/literal_factors.tower" --jobs "$jobs" --target "$target" --shader-stage fragment --entry "$entry" -o "$output"
      spirv-val --target-env vulkan1.1 "$output"
      cmp "$output" "/path/to/evidence/merged/$target-$entry-$jobs.spv"
    done
  done
done
```

REPORT.md gives the expected hashes, device results, performance and sanitizer
limits. merged.log and merged-draw contain the final post-rebase device run.
clean-modules contains exact bytes from the clean driver, retranslated WGSL,
and all rejection diagnostics. replay.log and controls/three_quarter_replay.tower
record the independent pixel checks and wrong-image controls. prior holds the
unchanged WebGPU receipt and its registered archive. No new browser was run.

For the exact host-11 shell environment, see host-env.sh (installed SDKs),
build.sh (proot SDK build), check-clean-modules.sh, replay.sh, profile.sh,
paired-draw.sh, depcheck.sh, sanitize-device.sh, check-instrumented.sh and
merged.sh. These logs/scripts retain absolute paths. On this host D was
/tmp/tower-5fb, with evidence at D/evidence, the implementation checkout
at D/src, retained input extracted at D/prior, Naga unpacked at D/naga,
the base source and distribution at D/base and the clean compiler build
under D/frozen/build/native. Build.sh clears the fixture-only LLVM_CONFIG.
D/env was host-env.sh and D/bin contained the two SDK command wrappers.
The three-sample profile measures the checked CLI and entire native process.
The paired follow-up uses alternating order with nine runs per version.

Compiler instrumentation and link maps are in san-address, san-thread,
address.map and thread.map. The PIE and fixed-executable TSan startup failures
remain in the packet. LSan exit 1 and device TSan exit 66 remain open.
