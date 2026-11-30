# Rendering release delta on host 2

**Disposition.** The literal cross-checkout executable SHA-256 differs. The production compiler reproduces the qualified executable byte for byte when three checkout paths in local ELF symbol names are restored for a diagnostic relink. The stripped production executables match directly. The only changed editable resource in the Linux package is the intended temporal history implementation. All selected functional controls passed on the delivered, unmodified production build.

## Source and build

The input archive and all four required members passed their declared SHA-256 and size checks. The receiver restored 7f421589 and b2707b09 from the registered packets against 56aef337 in an isolated clone inside the assignment worktree. The tracked-file delta from 42af35a8 to cd6fb115 and the union journal plus supplied append produced tree 269b08bc0f0ee3c4232b0252060e9b3483d76e1a. The raw two-parent commit hashed to 6c4c6d35b41a90c16d3a9fa92b454301b44bf55c. HEAD was detached and clean before compilation and after qualification. The previous qualified tree was 00f1d74a2ae564fe72e654275e80e75c57790f87. The outer checkout stayed at 183f194a. The merged snapshot, component packets, full delta and raw commit are enclosed.

On the AMD Ryzen 5 3600, Linux x86-64, the ordinary build-native.sh entry ran the SHA-verified checked-in bootstrap with LLVM/Clang 19.1.7, Release, four Ninja jobs and one bootstrap worker. One empty-cache build enabled the driver and execution CTest groups. It took 23.06 s wall, 73.56 s user, 5.53 s system and 795044 KiB peak RSS. These are single-run build observations.

The first failing case was the literal executable checksum, exit 1. The CTest-enabled build produced b976c77a05e453d2c33701fdd801bd8ffa186d205f1b5f002cc696a57ca0b633. Unlike the prior qualification's driver-test-only setting, the execution-test setting adds tests.backend_pointer_fixture in cmake/TowerBackend.cmake. The generated source and binary of this configuration are in instrumented/. After saving its test registration, the receiver switched both flags off in the same frozen cache. Only tower-backend-native.o and the executable rebuilt. That update took 4.53 s wall. The production compiler in production/ was used for every final control.

| Executable | Bytes | SHA-256 |
| --- | ---: | --- |
| Prior production | 2327632 | c5c3deb70243b74856dfd29907409de556db280551c621fe8e6831b12d59a828 |
| Merged production, original | 2327640 | 65012cfde659a8c217c41a6d389ed42fda6b04c7507ac4bcacaf2868d63c7dc8 |
| Diagnostic relink with prior source paths | 2327632 | c5c3deb70243b74856dfd29907409de556db280551c621fe8e6831b12d59a828 |
| Either production binary after llvm-strip-19 | 2154432 | 9708eb8775d2e910b28e962fdb97e73a71ed1de0ca6849b28111efe544d43b79 |

Three local generic function symbols in tower-compiler-entities.o include the absolute path of scaffolding/library/entity_stage_types.tower. path-control.sh renamed those three symbols on a copy of that object and replayed the normal link with every other input unchanged. cmp passed against the original production executable. The first diagnostic objcopy invocation rejected a tab-delimited symbol list and exited 1. The space-delimited invocation passed. No delivered bytes were replaced by either the relink or the stripped control.

## Changed inputs and delivered files

There are 13 changed tracked paths in source-delta.txt. They cover the watcher and its registration, file sample and profile fixtures, compact history insertion and documentation. Across the 38 recorded production build depfiles, all 440 distinct checkout source inputs have the same Git blob as at b2707b09. The two comparable driver and host depfiles retain the same ordered lists, respectively 81 and 36 tracked inputs plus their generated entry. File-watch integration adds an editable host module for consumers. It is outside the flat installed native library. The CMake delta registers the ordinary watcher compile and execution tests. dependencies.tsv, the depfiles and the Ninja command list identify the measured inputs.

Both native packages have the same 64 regular file paths. Of these, 53 match byte for byte. The executable difference is explained above. Nine runtime IR files differ only in the absolute build directory on their first ModuleID line. These are runtime-host-linux-arm64.ll, runtime-host-linux-x64.ll, runtime-linux-arm64.ll, runtime-linux-x64.ll, runtime-macos-arm64.ll, runtime-macos-x64.ll, runtime-wasm32.ll, runtime-windows-arm64.ll and runtime-windows-x64.ll. Replacing only that directory prefix in that line yields byte-identical pairs.

share/tower/library/temporal_history.tower changed from 36226 to 37833 bytes. Its SHA-256 changed from 307391a00147ffe7526779468a23170513f0e2f3517a11a6780f57a11401da10 to 503b349ae29ba1a7c50d9151834bba587b0936f85870304c3806abe23f984144. Both delivered versions match their own Git revisions. Batches of at least 32 staged inputs use temporary phase/address hints to locate the insertion point while keeping same-phase insertion order. The package manifests give every old and new digest. The first audit script stopped on a sed delimiter in the depfile path normalization. The corrected comparison passed.

## Final controls

Saved CTest registrations point to the ordinary production compiler and the private build directory. production-controls.sh compiles the insertion fixture directly with the merged compiler, links the normal guest-host library, and selects exactly seven registered CTests. This makes the compiler used for the insertion executable explicit. The same script also ran on the initial test-enabled binary. The final selection passed 7/7, comprising Linux watcher compile and execution, compact insertion, and file-frame ordinary object, framed object, link and repair. The watcher ran unprivileged with TEMPORAL_WATCH_NORMAL=1. Compact insertion printed 42 after exercising 5 and 160 calls.

The file-backed guest executed its checked-in checks.tower assertions for effects, outputs, ordered callbacks, rejection and retry. Its 13 stdout lines compared byte for byte against the qualified producer's file-expected.txt, SHA-256 6684cea9e80f8fca2763afe4185b6b07752bd04f6d5bea7f8f50fd217979b6be. The merged tree contains the executable oracle. The standalone stdout file is a retained artifact and its blob is absent from the merged tree. The last trace was “revision=13 calls=123567 sum=536 total=1608”.

The production CLI compiled the same draw_color.tower fragment, entry pixel, once for each target. Vulkan 1.1 matched the retained fixture with SHA-256 419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70. The WebGPU SPIR-V intermediate matched both the retained and checked-in draw_color.spv with SHA-256 cdccd4df66aabd9443d726a0a2a0f9680be27d7eca2cfe442ed336eac0e4f873. Both passed spirv-val --target-env vulkan1.1. Disassembly shows a Vulkan push constant and a WebGPU uniform at set 0, binding 0. These were command-line compilation controls. No adapter was selected and no GPU submission, timing, browser or window run was performed.

The qualified six-stage, float and window suites were not repeated. The release delta exposed no compiler behavior change requiring a source fix. An exact raw checksum across different checkout paths remains a build reproducibility limitation. No source commit, push or deployment was made. The receiving manager owns the release decision.

## Evidence use

From a scratch directory, extract reference/candidate-source.tar and reference/b2707b09-source.tar into transport/, and copy evidence/transport/journal.append and merged.commit there. recover.sh expects a disposable clone in source/ with the recorded public prerequisites. build.sh records the one clean build. production.sh records the incremental production selection. To replay production-controls.sh, preserve the test-enabled build/CTestTestfile.cmake in saved-tests/ before switching options, extract the registered producer's evidence/compiler, evidence/shaders and evidence/file-expected.txt under prior/, and unpack Debian spirv-tools 2023.1-2 under deps/. Commands, environment and original paths are in the logs. The report and journal entry supplied with the source packet are historical inputs. This review's results are recorded only in this evidence archive.
