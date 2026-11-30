# Linux x64 Vulkan compiler review on rendering slot 11

Assignment 4a479901-8815-44b1-aeb8-68f6bc460845 passed the imported-input preservation and ordinary compiler acceptance checks. The bounded source bundle requires a580e70af42e67d5309c4121737fa9e21652a9dd. Its tip is bae60ae2cde8e7088807847bb167dd2467f4b1b0. The executable was built from 69229ecc5ecfd785ccdf786f0a1524e7effb951a. The tip adds the report and updates the example guide. Publication belongs to the compiler manager.

## Replay

Verify the extracted e directory with `sha256sum --check --quiet SHA256SUMS`. The development package is tower-linux-x64. Its README gives commands that run directly after extraction. It includes a second, package-only manifest. The stripped executable bin/towerc has SHA-256 805de547003c9c92913153f13429df73af97da04132d1a35ca6e0ad12d0ee8ba. Invoke the top-level towerc launcher to select the bundled libraries and tools. The device replay also requires a configured Vulkan provider and the Khronos validation layer. The checked values for each dispatch are eight little-endian u32s.

On a clean local main at the prerequisite, with PACKET set to the extracted e directory, run the following to reproduce the source build in the project's documented Linux x64 / LLVM 19 build environment.

```sh
git bundle verify "$PACKET/source.bundle"
git fetch "$PACKET/source.bundle" main
git merge --ff-only FETCH_HEAD
git diff --exit-code a580e70a -- bootstrap todo.txt
TOWER_NATIVE_BUILD="$(mktemp -d)" TOWER_BUILD_JOBS=1 bash playground/scripts/build-native.sh
```

The ordinary build uses the Linux x64 compiler from the repository and verifies its pinned resources. The slot's host had retained the old sources, development binary and runtime SDK. Its earlier native and sanitizer build caches had been removed. restore.log records all 169 restored package checksums. release.log shows the successful clean invocation on an archive of the build revision, and bundle-replay.log shows a fast-forward from the prerequisite alone. The first neutral guest path failed PRoot's executable access check, as recorded in neutral-native.log. Both sides of the successful build exposed the source directory at the same neutral path.

## Evidence map

- input-manifest.json, inputs.log, retained-verify.log and reference-verify.log identify the inputs. baseline.sh and baseline.log exercise the new regression on the previous binary and then exercise both checked-import collisions independently. Each CLI invocation returned zero. The first replacement matched mix.spv. The second was the dependency rule.
- native.log and check-d941.log cover the full original manager fix. Both sanitizer builds initially failed to compile the instrumentation tool. build-address.log and build-thread.log retain the diagnostic. source-repair.diff restores the original tool API. repaired-callers.log covers the seven tool sources. identity-libc.log records the completed regression through the project's selected libc runtime, including the pre-change revision. Earlier selection and link failures are in identity-test.log, identity-retry.log and identity-runtime.log.
- accept.log includes the checked-in check_driver, ordinary CPU and Wasm object controls, the three shader compilations at both widths, CPU links, and strict floating controls. aliases.log checks status 1 and the hashes of all affected files for 20 destination combinations. invalidate.log shows the initial build, no-op, import edit, rebuild, and second no-op. reject.log retains the unsupported-target, selector, output and tool-failure cases.
- Each .gpu file records its own selected device, driver, fence and validation output. word-comparisons.log compares the newly produced CPU and device bytes to the frozen pilot oracle. final-relocate.log repeats check_driver and device comparisons from the final package. The compiler ran with an empty inherited environment except LC_ALL and the system PATH. The device executor used the SDK loader, Khronos validation layer and NVIDIA ICD. rgba.gpu separately records the 2x2 guarded RGBA8 control. rgba-fixture-verify.log verified the two fixture blobs at 3dd5f11f.
- The package retains the runtime from the clean build. Only the ModuleID comments in its nine LLVM runtime files were normalized to basenames. The remaining lines matched byte-for-byte and each file passed llvm-as. Private path scanning covered the full package. The ELF compiler and compiled regression were stripped. The package-only manifest verifies library, tool, executable, fixture and resource bytes.
- profile.tsv records filename, jobs, old/new, wall/user/system seconds, maximum RSS KiB, minor faults, voluntary and involuntary switches. Each old/new/new/old sequence ran with taskset -c 4-7. The four .heap files include glibc measurements for the external tools and the parent compiler. journal.md gives the measured ranges and host context.
- rebuild-address.log, rebuild-thread.log, link maps, object inventories and IR extracts identify the sanitizer builds. The six completed cases per sanitizer cover both destinations plus ordinary replacement at jobs 1 and 4. The 58 TSan startup failures have independent stderr and exit status files. The external shader tools, LLVM, GPU driver and absence of a Tower UBSan profile bound this coverage. Concurrent changes to filesystem names between the checks and publication are outside the frozen-path contract.

The evidence scripts retain their actual slot-local paths. Running the normal compiler from the distributed directory uses only its launcher, adjacent resources and stated host dependencies.
