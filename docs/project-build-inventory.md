# Project choices outside Tower source

This inventory starts at `be4a656fb` and includes a second pass over the build recipes and manifests at `577b176da` and the live edit migration below. The tables identify which file owns each choice and where a caller can override it.

The [native-opcode project](../scaffolding/tests/native_opcodes/configured/project.tower)
selects its ordinary and retained profiles through Tower imports and module
properties. The [frame profile](../scaffolding/tests/temporal_frame/execution.profile)
is still an input to the direct frame tests and compiler source repair.
The [retained Linux driver](../cmake/TowerDriver.cmake) configures its
platform object and frame ABI bindings through CMake.

### Intgine prediction effects

The [prediction project](../scaffolding/benchmarks/intgine/prediction/project.tower)
selects the scene, boundary and effects guests, Linux targets, ARM64 sysroot,
emulator, input bytes, expected states, stream checks and retained effect
sequence. The [example](../scaffolding/benchmarks/intgine/prediction/README.md#run-the-three-guests-from-tower)
runs from a private directory. The [scenario module](../scaffolding/benchmarks/intgine/prediction/scenarios.tower)
selects the revision sequences, Graph and Fast backends, sample count,
timing boundaries and metrics checks. The [latency module](../scaffolding/benchmarks/intgine/prediction/latency.tower)
shares the 8- and 64-tick sequences, warmup, backend order, fixture
checksums and trace comparisons between the [latency and phase targets](../scaffolding/benchmarks/intgine/prediction/README.md#measure-latency-and-verify-phase-traces).
Jenkins supplies the compiler and retained runner. The optional .NET
adapter builds the C# oracle and passes its path to the same entry.

### Standalone Intgine comparison

The [standalone entry](../scaffolding/benchmarks/intgine/standalone/project.tower)
selects the Linux and macOS x64 and ARM64, Windows x64, WASI and browser Wasm programs, ABI objects and link steps,
arithmetic checks, managed oracle, worker sizes and input revisions.
The [Linux module](../scaffolding/benchmarks/intgine/standalone/linux_checks.tower)
selects the ARM64 sysroot and QEMU runner and generates inputs without .NET.
The [Windows module](../scaffolding/benchmarks/intgine/standalone/windows_checks.tower)
builds the additional COFF imports and selects Wine for PE execution.
The [macOS module](../scaffolding/benchmarks/intgine/standalone/macos_checks.tower)
supplies libSystem imports for the worker and runs prepared Mach-O programs
under Darling in a separate execution step.
The [Wasm module](../scaffolding/benchmarks/intgine/standalone/wasm_checks.tower)
batches the same scenarios for both hosts and compares raw output. It
also selects the WASI SDK thread target, worker capacity and shared
`Simulation` reactor for the largest scene.
The [JavaScript adapter](../playground/scripts/run-wasm-batch.mjs) transports
bytes through TowerWASI and Chromium. The
[packaging module](../scaffolding/benchmarks/intgine/standalone/package.tower)
selects the Windows DLL link and ABI checks, host files, sample inputs
and manifest contents. The
[executable example](../scaffolding/benchmarks/intgine/standalone/README.md#run-from-the-tower-entry)
uses the same project for all seven targets, the .NET comparison and the relocatable package.

### Intgine native checks

The [entry](../scaffolding/benchmarks/intgine/project.tower) selects the
crude-port, fixed-point and prediction programs, their order, Linux x64
target, compiler and deterministic arithmetic. The [direct example](../scaffolding/benchmarks/intgine/README.md#run-the-native-checks-from-tower)
builds and runs them without a build generator. Jenkins queries the same
entry when configuring its existing dependency tracker.

### Compiled-object verification

The [compiled-object entry](../scaffolding/examples/compiled_object/project.tower)
builds a host packager and a static ARM64 reference. Its `check` target
compares the selected object with the embedded section and archive member,
runs the stripped host and compares guest output under QEMU. The Jenkins
language lane runs this [standalone example](../scaffolding/examples/compiled_object/README.md)
directly. The optional Make adapter delegates verification to the same entry.

### Scalar recording project

The [entry](../scaffolding/tests/temporal_scalar/project.tower) selects the
sources, target, execution profiles, recorder, caller links and trace checks.
It uses the same [guest builder](../scaffolding/tools/guest_object_linux.tower)
as the native-opcode and live-edit projects. Follow the [standalone example](../scaffolding/tests/temporal_scalar/README.md)
to run the entire project in an empty output directory. CMake registers
the entry and individual test prerequisites. The Jenkins driver selection
includes all scalar steps.

### WASI reactors

The [reactor module](../scaffolding/tools/wasi_reactor.tower) defines the
memory limits, exports and shared allocator bindings. The maximum is 2 GiB
for each build. This is a growth limit. The initial allocation is smaller.

| Consumer | Stack | Initial memory |
| --- | --- | --- |
| Browser compiler | 2 MiB | 8 MiB |
| [Worker pool test](../scaffolding/tests/work_pool_wasi.tower) | Linker default | 8 MiB |
| Intgine browser workers | 2 MiB | 8 MiB |
| LLVM and rebuilt editable compilers | 8 MiB | 32 MiB |

The [link recipe](../scaffolding/tools/wasi_link_recipe.tower) expands
one private `--tower-reactor` selection into SDK startup and linker arguments.
The worker test and simulation require shared memory. Intgine passes the
same linker words through the SDK driver. The editable compiler uses the
LLVM memory settings and derives its exports from the selected module.
CMake still registers targets, selects the SDK and threaded transport,
applies stripping and tracks the SDK libraries and host import lists.

With WASI SDK 34, Node 22 and the playground's Playwright Chromium installed,
run the worker pool and compiler from the repository root.

```sh
TOWER_WORK_TESTS=ON bash playground/scripts/build-threads.sh
node playground/scripts/test-shared-compiler.mjs \
  build/browser-wasi-threads/tower.wasm \
  build/browser-wasi-threads/tower-work-tests.wasm build/shared-browser.json
```

### Freestanding Wasm heap tests

The [guest project](../scaffolding/tests/guest_wasm/project.tower) selects
the heap, allowed host symbols, required export and declaration count for
each guest. It also compiles and links selected Foundation for wasm32.
The Node adapter holds the source map across that build so failures retain
the original file and position. The [example](../scaffolding/tests/README.md#guest-allocator-abi-and-wasm-memory-growth)
uses the same Tower entry outside CTest. CMake still registers the suites,
builds the ABI objects and supplies the linker and runtime or SDK library.

### Built-in compiler resources

Edit the ordered [Tower declaration](../scaffolding/tools/builtin_module_sources.tower)
and its array length together. The Linux self-build and editable compiler
project import it through [the inventory API](../scaffolding/tools/builtin_module_inventory.tower).
Native CMake runs the [host entry](../scaffolding/tools/list_builtin_modules.tower)
at configure time. It uses the resulting build-directory list to copy resources
and install the optional SCC test kit. A flat library file left over from an
earlier selection still stops configuration. Remove the obsolete build copy or
configure a fresh directory. Nested project resources can coexist with the kit.

The Playground, Pong and standalone shader examples include readers that run
without a host compiler. Regenerate their [text export](../scaffolding/builtin_modules.txt)
from the repository root after changing the declaration. The temporary file
keeps a failed export from truncating the tracked copy.

```sh
mkdir -p build
bootstrap/linux-x64/tower scaffolding/tools/list_builtin_modules.tower -o build/list-builtin-modules
build/list-builtin-modules > build/builtin_modules.txt && cp build/builtin_modules.txt scaffolding/builtin_modules.txt
```

Bootstrap and Playground packaging check every exported name and its position.
The executable check below also checks the built-in prefix of the editable
project. The export accepts LF or CRLF and requires a final line ending.

### Editable compiler tests

The [compiler project entry](../scaffolding/tools/package_compiler_project.tower)
imports the [test source selection](../scaffolding/tools/compiler_project_test_sources.tower)
through its packager. It shares [formatter inputs](../scaffolding/host/ide_format_inputs.tower)
with the IDE. These are file paths because test grammars and invalid examples
need to be available as editable data. They must stay outside the built-in
module set. Run this [example](../scaffolding/tests/compiler_project_sources.tower)
from the repository root on Linux x64 to load the real project without linking
the browser reactors.

```sh
mkdir -p build
bootstrap/linux-x64/tower scaffolding/tests/compiler_project_sources.tower -o build/check-project-sources
build/check-project-sources
```

That packager reads the build files of Ninja and goes together with `build-llvm.sh`. The complete check uses
[package_editable_compiler](../scaffolding/tools/package_editable_compiler.tower), which reads the arguments of the
three links and the depfiles of their objects. `check "site/editable compiler"` packages the project and tests it
on every computer.

An audit from `c619402e2` through `6c7751202` found changes to six external
recipes since the previous inventory. This includes the later branch-local
borrow and Lean last-write checks in the proof recipes.

| Recipe | Choices still outside Tower |
| --- | --- |
| [Driver tests](../cmake/TowerDriver.cmake) and [storage tests](../cmake/TowerStorageTests.cmake) | Expected counts for native values and generic result storage, including the separate direct test. |
| [Core lane](../playground/scripts/check-core-lane.sh) | Selection of deterministic width and native value checks for the driver suite. |
| [Proof tests](../cmake/TowerProofTests.cmake) and [Lean audit](../cmake/TowerLeanAudit.cmake) | Fixture names, export paths, expected results and mutations for 17 additional array, loan, call, branch and saved read cases. |
| [Opcode checks](../scaffolding/tests/native_opcodes/run.sh) | Selection of the `driver_arguments` input, isolated heap profile and serial host. |

Eight WebIDL projects now select their guest and compiler options in executable Tower entries. For example, from the repository root an existing Linux Tower compiler can build and run the linked WebGPU fixture directly.

```sh
mkdir -p build/webidl
bootstrap/linux-x64/tower scaffolding/tests/webgpu/linked_entries/webidl_project.tower -o build/webidl/project
TOWERC="$PWD/bootstrap/linux-x64/tower" TOWER_WEBIDL_OUTPUT=build/webidl/check.wasm build/webidl/project
node scaffolding/tests/webgpu/linked_entries/run.mjs build/webidl/check.wasm
```

[build_pages.tower](../scaffolding/tests/pages/build_pages.tower) selects the programs and target options of the [page checks](browser-programs.md#checks). Settings `TOWERC`, `TOWER_SCAFFOLDING_ROOT`, `TOWER_PAGES_OUTPUT` and `TOWER_BUILD_JOBS`.

The Make targets remain available for packaging and installed examples. They run the same project entry and include the compiler's depfiles. Each guest also records the selected entry, any installed companion, the scaffolding root and the compiler path. A change in these inputs requests a rebuild even when both entries were in the old import graph. The native project executable has a separate depfile for its own imports and bootstrap selection.

The release and platform rows also cover external tool pins and reproduction recipes. Bootstrap provenance, CI runner configuration and the input data of verification fixtures have different consumers from an application entry. Preserve these distinctions when selecting the next migration.

## Bootstrap, release, browser and editor

| File | Choices and definition sites |
| --- | --- |
| [.githooks/pre-commit](../.githooks/pre-commit) | Runs `qualify.py`: directly on Linux x64, elsewhere in a container, followed there by [check.sh](../check.sh) on the same tree. |
| [.githooks/qualify.py](../.githooks/qualify.py) | Selects the Linux release toolchain, pinned checkout, job count, local build directories, full recipe, archive verification and 15-minute limit. |
| [.githooks/pre-applypatch](../.githooks/pre-applypatch) and [.githooks/pre-merge-commit](../.githooks/pre-merge-commit) | Run the same pre-commit checks on applied patches and merges. |
| [.githooks/pre-push](../.githooks/pre-push) | Delegates validation to the tracked pre-commit gate. |
| [.githooks/prepare-commit-msg](../.githooks/prepare-commit-msg) | Runs the pre-commit gate for a merge-backend rebase. |
| [.githooks/check](../.githooks/check) | Compiles [check.tower](../scaffolding/check/check.tower) with the checked-in compiler into a folder for this system in `.git/tower-check`, and starts it. The LLVM folder on Windows, and `clang-19` or `clang` on Linux. |
| [scaffolding/check/landing.tower](../scaffolding/check/landing.tower) | What `sh .githooks/check --land` does, and what the hooks in `.githooks/next` will do. How often they ask for a newer `main`, how often a commit follows it, and how often a landing tries again. |
| [scaffolding/check/landing_rules.tower](../scaffolding/check/landing_rules.tower) | The largest file, the largest checkout, and the file types that stay out of Git. |
| [.github/workflows/macho_linker.yml](../.github/workflows/macho_linker.yml) | Runner, toolchain setup, stages and published artifacts. |
| [.github/workflows/pages.yml](../.github/workflows/pages.yml) | Runner, toolchain setup, stages and published artifacts. Settings `BUILD_URL`, `GITHUB_REF_NAME`, `GITHUB_REPOSITORY`, `GITHUB_RUN_ID`, `READER`, `REVISION` |
| [.github/workflows/published_linker_execution.yml](../.github/workflows/published_linker_execution.yml) | Runner, toolchain setup, stages and published artifacts. |
| [.github/workflows/windows_display_modes.yml](../.github/workflows/windows_display_modes.yml) | Runner, toolchain setup, stages and published artifacts. |
| [.github/workflows/windows_tooling.yml](../.github/workflows/windows_tooling.yml) | Runner, toolchain setup, stages and published artifacts. |
| [.github/workflows/windows_transitions.yml](../.github/workflows/windows_transitions.yml) | Runner, toolchain setup, stages and published artifacts. |
| [.github/workflows/windows_window.yml](../.github/workflows/windows_window.yml) | Runner, toolchain setup, stages and published artifacts. Settings `LASTEXITCODE` |
| [.gitmodules](../.gitmodules) | Pinned LLVM and Binaryen repository locations. |
| [bootstrap/development.json](../bootstrap/development.json) | Bootstrap distribution, target, entry executable, pinned executable and source inventory. |
| [bootstrap/install.sh](../bootstrap/install.sh) | Inputs and local selections `host`, `revision`, `url`, `sums`, `dest`, `fetch`, `files`. Selected sources, tools and products `install.sh` |
| [build.sh](../build.sh) | Settings `TOWER_BUILD_JOBS`, `TOWER_DOCKER_CACHE` |
| [docker/Dockerfile](../docker/Dockerfile) | Build image, distributions, native/cross tools and browser dependencies. Settings `DEBIAN_FRONTEND` |
| [editors/tower/package.json](../editors/tower/package.json) | VS Code engine range, .tower language and TextMate grammar registration, configuration path and grammar-test command.  |
| [editors/tower/language_configuration.json](../editors/tower/language_configuration.json) | VS Code comment delimiters, bracket pairs and automatic-closing behavior for `.tower` files. |
| [editors/tower/syntaxes/tower.tmLanguage.json](../editors/tower/syntaxes/tower.tmLanguage.json) | TextMate scope, file extension and token grammar used by the editor package. |
| [internal.sh](../internal.sh) | Selects native, AddressSanitizer and ThreadSanitizer builds, compiler and WASI reactors, bootstrap comparison, hosted and platform packages, Playwright, Node, linker checks and deployment verification. For the concurrent schedule it assigns the threaded reactor its own prerequisite, starts WASI tests when that reactor finishes, and gates deployment on the site and core. The staged schedule enables early reactors from seven available CPUs and a build budget of at least twelve. Settings `BASH_COMMAND`, `LINENO`, `LLVM_CONFIG`, `MAKEFLAGS`, `MAKELEVEL`, `MFLAGS`, `TOWERC`, `TOWER_BOOTSTRAP_COMPILER`, `TOWER_BROWSER_CROSS`, `TOWER_BUILD_JOBS`, `TOWER_CORE_CTEST_JOBS_FILE`, `TOWER_HOST_WASI_TEST_BUILD`, `TOWER_KERNEL32`, `TOWER_NATIVE_BUILD`, `TOWER_PLAYGROUND_ASSET_PACKAGER`, `TOWER_RELEASE_CHECK_DIR`, `TOWER_REQUIRE_BACKENDS`, `TOWER_REQUIRE_THREADS`, `TOWER_TEST_WASM`, `TOWER_TOOLS_BUILD`, `TOWER_WORK_TESTS`, `WASI_SDK_PATH`. Arguments `--jobs`, `--link`, `--target`, `-DTOWER_IDE_TESTS` |
| [playground/package.json](../playground/package.json) | Scripts build, serve, test, test:ide, test:node, test:roku, test:browser, test:compiler, test:deployment, profile. Dependencies @codemirror/autocomplete, @codemirror/commands, @codemirror/language, @codemirror/state, @codemirror/view, @lezer/highlight. Development dependencies @playwright/test, brighterscript, brs-node, esbuild.  |
| [playground/scripts/build-bootstrap.sh](../playground/scripts/build-bootstrap.sh) | Settings `LLVM_CONFIG`, `TOWER_BOOTSTRAP_COMPILER`, `TOWER_BUILD_JOBS`, `TOWER_TOOLS_BUILD`. Arguments `--target`, `-DCMAKE_BUILD_TYPE`, `-DCMAKE_CXX_COMPILER`, `-DCMAKE_C_COMPILER`, `-DTOWER_BOOTSTRAP_COMPILER`, `-DTOWER_TOOL`, `-DTOWER_TOOLS_ONLY` |
| [playground/scripts/build-llvm.sh](../playground/scripts/build-llvm.sh) | Settings `TOWER_BROWSER_CROSS`, `TOWER_BUILD_JOBS`, `TOWER_LLVM_HOST_BUILD`, `TOWER_LLVM_SOURCE_DIR`, `TOWER_LLVM_WASM_BUILD`, `WASI_SDK_PATH`. Arguments `--target`, `-DCMAKE_BUILD_TYPE`, `-DCMAKE_CXX_COMPILER`, `-DCMAKE_C_COMPILER`, `-DCMAKE_PROJECT_`, `-DCMAKE_TOOLCHAIN_FILE`, `-DLLVM_ENABLE_ASSERTIONS`, `-DLLVM_ENABLE_ZSTD`, `-DLLVM_HOST_TRIPLE`, `-DLLVM_INCLUDE_BENCHMARKS`, `-DLLVM_INCLUDE_EXAMPLES`, `-DLLVM_INCLUDE_TESTS`, `-DLLVM_NATIVE_TOOL_DIR`, `-DLLVM_TABLEGEN`, `-DLLVM_TARGETS_TO_BUILD`, `-DTOWER_BOOTSTRAP_COMPILER`, `-DTOWER_BROWSER`, `-DTOWER_BROWSER_CROSS`, `-DTOWER_BROWSER_LLVM`, `-DTOWER_LLVM_SOURCE_DIR` |
| [playground/scripts/build-native.sh](../playground/scripts/build-native.sh) | Settings `LLVM_CONFIG`, `TOWER_BUILD_JOBS`, `TOWER_NATIVE_BUILD`. Arguments `--target`, `-DCMAKE_BUILD_TYPE`, `-DCMAKE_CXX_COMPILER`, `-DCMAKE_C_COMPILER`, `-DCMAKE_PROJECT_`, `-DLLVM_DIR`, `-DTOWER_BOOTSTRAP_COMPILER`, `-DTOWER_NATIVE` |
| [playground/scripts/build-temporal-receipt.sh](../playground/scripts/build-temporal-receipt.sh) | Settings `WASI_SDK_PATH`. Arguments `--emit`, `--jobs`, `--library`, `--target` |
| [playground/scripts/build-threads.sh](../playground/scripts/build-threads.sh) | Settings `TOWER_BUILD_JOBS`, `TOWER_WORK_TESTS`, `WASI_SDK_PATH`. Arguments `-DCMAKE_BUILD_TYPE`, `-DCMAKE_TOOLCHAIN_FILE`, `-DTOWER_BOOTSTRAP_COMPILER`, `-DTOWER_BROWSER`, `-DTOWER_BROWSER_THREADS`, `-DTOWER_WORK_TESTS`, `-DWASI_SDK_PREFIX` |
| [playground/scripts/build-wasm.sh](../playground/scripts/build-wasm.sh) | Settings `TOWER_BUILD_JOBS`, `WASI_SDK_PATH`. Arguments `--jobs`, `--library`, `--target`, `-DCMAKE_BUILD_TYPE`, `-DCMAKE_TOOLCHAIN_FILE`, `-DTOWER_BOOTSTRAP_COMPILER`, `-DTOWER_BROWSER`, `-DTOWER_IDE_TESTS` |
| [playground/scripts/build_linux_x64.sh](../playground/scripts/build_linux_x64.sh) | Settings `ARCHIVER`, `CLANG`, `LANES`, `LINUX_EDIT_MODE`, `LINUX_EDIT_UNIT`, `LLVM_CONFIG_DIR`, `LLVM_LIBRARY`, `LLVM_RUNPATH`, `OUTPUT`, `SDK`, `SRC`, `TOWER_BOOTSTRAP_COMPILER`, `TOWER_BUILD_JOBS`, `TOWER_LLVM_ROOT`, `TOWER_SYSROOT`. Arguments `--foundation`, `--jobs`, `--sysroot`, `--target`. [Guest targets and imports](../scaffolding/tools/linux_guest_resources.tower) now include both Wasm runtimes. |
| [playground/scripts/c-backend-compiler.sh](../playground/scripts/c-backend-compiler.sh) | Settings `TOWER_SHADER_COMPILER`. Arguments `--jobs` |
| [playground/scripts/cache-llvm-source.sh](../playground/scripts/cache-llvm-source.sh) | Inputs and local selections `revision`, `destination`. Selected sources, tools and products `git.exe` |
| [playground/scripts/check-apple-linkers.sh](../playground/scripts/check-apple-linkers.sh) | Inputs and local selections `cpu`, `key`, `image`. Selected sources, tools and products `check-apple-linkers.sh` |
| [playground/scripts/check-core-lane.sh](../playground/scripts/check-core-lane.sh) | Settings `ASAN_OPTIONS`, `TOWER_BOOTSTRAP_COMPILER`, `TOWER_BUILD_JOBS`, `TOWER_CORE_CTEST_JOBS_FILE`, `TOWER_CORE_TEST_BUILD`, `TOWER_NATIVE_BUILD`, `TOWER_RELEASE_CHECK_DIR`, `TOWER_TSAN_RUNNER`, `TSAN_OPTIONS`. Arguments `--target`, `-DTOWER_BACKEND_TESTS`, `-DTOWER_DRIVER_TESTS`, `-DTOWER_EXECUTION_TESTS`, `-DTOWER_FORMAT_TESTS`, `-DTOWER_SANITIZER`, `-DTOWER_WORK_TESTS` |
| [playground/scripts/check-hosted-elf.sh](../playground/scripts/check-hosted-elf.sh) | Settings `LLVM_CONFIG`, `TOWER_HOSTED_CHECK`, `TOWER_NATIVE_BUILD`. Arguments `--library`, `--link`, `--target` |
| [playground/scripts/check-language-ci.sh](../playground/scripts/check-language-ci.sh) | Settings `CC`, `CLANG`, `REVISION`, `TOWERC`, `TOWER_BUILD_JOBS`, `TOWER_EDITOR_NODE_BIN`, `TOWER_NATIVE_BUILD`, `TOWER_PROJECT_DIR`, `TOWER_PROJECT_TARGET`, `TOWER_SYSROOT`. Arguments `--cc`, `--emit`, `--target` |
| [playground/scripts/check-linux-linkers.sh](../playground/scripts/check-linux-linkers.sh) | Settings `TOWER_BUILD_JOBS`, `TOWER_LINKER_RELEASE_REPOSITORY`, `TOWER_TEST_WASM` |
| [playground/scripts/check-macho-linker.sh](../playground/scripts/check-macho-linker.sh) | Settings `LLVM_CONFIG`, `TOWER_BUILD_JOBS`, `TOWER_NATIVE_BUILD`. Arguments `--emit`, `--library`, `--target`, `--unit`, `-DCMAKE_CXX_COMPILER`, `-DCMAKE_C_COMPILER`, `-DTOWER_BOOTSTRAP_COMPILER`, `-DTOWER_RUNTIME_HOST_CC`, `-DTOWER_TOOLS_ONLY` |
| [playground/scripts/check-platform-handoffs.sh](../playground/scripts/check-platform-handoffs.sh) | Selects Windows tooling, Metal, window, bound-vertex and display packages. Arguments select individual variants. The script defines shared compiler and build inputs, excludes benchmarks, adds the Windows workflow or pinned Metal and bound-vertex archives as applicable, and verifies producer revisions and archive members. `XDG_CACHE_HOME` locates the saved packages. |
| [playground/scripts/check-published-linker.sh](../playground/scripts/check-published-linker.sh) | Settings `TOWER_CROSS_BUILD`, `TOWER_TEST_WASM`, `XDG_CACHE_HOME` |
| [playground/scripts/check-browser.mjs](../playground/scripts/check-browser.mjs) | Runs a set of the browser cases (`--set full`, `reduced`, `smoke`) with the lists in `tests/browser/sets.json`. Settings `TOWER_REQUIRE_BACKENDS`, `TOWER_REQUIRE_GPU`, `TOWER_BROWSER_CHANNEL`, `TOWER_TEST_URL`. |
| [playground/scripts/check-release-browser.sh](../playground/scripts/check-release-browser.sh) | Runs the full set. |
| [playground/scripts/package-macos.sh](../playground/scripts/package-macos.sh) | Settings `CROSS_LIBDIR`, `LLVM_CONFIG`, `TOWERC`, `TOWER_NATIVE_BUILD`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [playground/scripts/package-windows-tooling.sh](../playground/scripts/package-windows-tooling.sh) | Settings `LLVM_CONFIG`, `MAKEFLAGS`, `MAKELEVEL`, `MFLAGS`, `TOWER_BUILD_JOBS`, `TOWER_NATIVE_BUILD`, `TOWER_SHADER_COMPILER`, `XDG_CACHE_HOME`. Arguments `--emit`, `--foundation`, `--library`, `--target` |
| [playground/scripts/receive-windows-ci.sh](../playground/scripts/receive-windows-ci.sh) | Settings `ARCHIVE_SHA256`, `ASSET_ID`, `GITHUB_REPOSITORY`, `REVISION` |
| [playground/scripts/release-browser-skips.json](../playground/scripts/release-browser-skips.json) | Browser case exclusions. |
| [playground/scripts/release-browser-spec.sha256](../playground/scripts/release-browser-spec.sha256) | Approved browser recipe digest. |
| [playground/scripts/setup-wasi.sh](../playground/scripts/setup-wasi.sh) | Inputs and local selections `version`, `archive`, `destination`, `checksum`, `release` |
| [playground/scripts/stage-spirv-tools.sh](../playground/scripts/stage-spirv-tools.sh) | Settings `SPIRV_SDK` |
| [playground/tests/module_path_names_cases/project.json](../playground/tests/module_path_names_cases/project.json) | Saved project for the path-migration check. Opens `old-name.tower`, records the baseline of two files and supplies separate edited and custom sources. |
| [playground/tests/module_path_names_cases/recipe.json](../playground/tests/module_path_names_cases/recipe.json) | Replacement recipe for the same check. Selects `new_name.tower` as the entry and supplies its updated contents. |

## Compiler and test target definitions

| File | Choices and definition sites |
| --- | --- |
| [CMakeLists.txt](../CMakeLists.txt) | Settings `CMAKE_CXX_LINK_EXECUTABLE`, `CMAKE_C_LINK_EXECUTABLE`, `CMAKE_LINK_DEPENDS_USE_LINKER`, `CMAKE_SYSTEM_NAME`, `LLVM_BUILD_LLVM_DYLIB`, `LLVM_BUILD_TOOLS`, `LLVM_DEFAULT_TARGET_TRIPLE`, `LLVM_ENABLE_BACKTRACES`, `LLVM_ENABLE_EH`, `LLVM_ENABLE_LIBEDIT`, `LLVM_ENABLE_LIBXML2`, `LLVM_ENABLE_PIC`, `LLVM_ENABLE_PROJECTS`, `LLVM_ENABLE_TERMINFO`, `LLVM_ENABLE_THREADS`, `LLVM_ENABLE_ZLIB`, `LLVM_ENABLE_ZSTD`, `LLVM_HOST_TRIPLE`, `LLVM_INCLUDE_BENCHMARKS`, `LLVM_INCLUDE_EXAMPLES`, `LLVM_INCLUDE_TESTS`, `LLVM_INCLUDE_TOOLS`, `LLVM_INCLUDE_UTILS`, `LLVM_TARGETS_TO_BUILD`, `TOWER_BROWSER`, `TOWER_BROWSER_CROSS`, `TOWER_BROWSER_LLVM`, `TOWER_BROWSER_THREADS`, `TOWER_COMPILER_JOBS`, `TOWER_LLVM_SOURCE_DIR`, `TOWER_NATIVE`, `TOWER_PARSER_ONLY`, `TOWER_SANITIZER`, `TOWER_SEMANTICS_JOBS`, `TOWER_TOOL`, `TOWER_TOOLS_ONLY`. Targets `tower-builtin-catalog`, `${name}`, `${target}`, `tower-browser`, `tower-parser-tests`, `tower-script-runtime`, `tower-tools`, `tower`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--link`, `--target` |
| [cmake/IdeImports.txt](../cmake/IdeImports.txt) | IDE foreign import names exported by the host. |
| [cmake/TowerAllocatorTests.cmake](../cmake/TowerAllocatorTests.cmake) | Settings `TOWER_ALLOCATOR_TESTS`, `TOWER_ALLOCATOR_WASI_SDK`. Targets `runtime-abi-tests`, `tower-${suite}-benchmark-declaration`, `tower-allocator-${unit}`, `tower-allocator-tests`, `tower-runtime-abi-tests`. Arguments `--foundation`, `--jobs`, `--link` |
| [cmake/TowerBackend.cmake](../cmake/TowerBackend.cmake) | Targets `tower-backend-${flavor}`, `tower-backend-cli-linker`, `tower-backend-hosted-elf`, `tower-backend-linker`, `tower-backend-macho`, `tower-backend-test-main`, `tower-backend-tests`, `tower-backend-wasi-common`. Arguments `--foundation`, `--jobs`, `--library`, `--target` |
| [cmake/TowerBackendSourceTests.cmake](../cmake/TowerBackendSourceTests.cmake) | Targets `tower-backend-response`, `tower-backend-response-tests`, `tower-backend-source`, `tower-backend-source-services`, `tower-backend-source-tests`, `tower-response-platform`, `tower-response-services`. Arguments `--jobs`, `--link` |
| [cmake/TowerCompilerUtilities.cmake](../cmake/TowerCompilerUtilities.cmake) | Settings `TOWER_BACKEND_TESTS`, `TOWER_BOOTSTRAP_COMPILER`, `TOWER_MODULE_TESTS`, `TOWER_UTILITIES_TARGET`, `TOWER_WORK_TESTS`. Targets `tower-compiler-${name}`, `tower-compiler-entities`, `tower-compiler-frontend-units`, `tower-compiler-memory`, `tower-compiler-parser-format`, `tower-compiler-parser-integration`, `tower-compiler-parser-nodes`, `tower-compiler-query-checks`, `tower-compiler-semantics`, `tower-compiler-syntax-host`, `tower-compiler-template-build`, `tower-compiler-utilities`, `tower-shared-graph-components` |
| [cmake/TowerDriver.cmake](../cmake/TowerDriver.cmake) | Settings `TOWER_C_OUTPUT_TESTS`, `TOWER_DRIVER_TESTS`. Targets `check-script-import`, `check-script-native`, `driver-posix-capture`, `retained-unit-driver`, `retained-unit-platform`, `script-${client}`, `script-native-session`, `script-session`, `script-static`, `temporal-frame`, `temporal-source-sites`, `tower-driver`, `tower-driver-${unit}`, `tower-driver-formatting-support`, `tower-driver-tests`, `tower-retained-units`, `tower-script-${client}`, `tower-script-assets`, `tower-script-native-service`, `tower-script-service`, `tower-script-static`, `tower-shader-emission`, `tower-temporal-source-sites`. Arguments `--emit`, `--execution-profile`, `--foundation`, `--jobs`, `--library`, `--link`, `--numeric-semantics`, `--object-target`, `--symbol`, `--sysroot`, `--target` |
| [cmake/TowerDriverLinkTests.cmake](../cmake/TowerDriverLinkTests.cmake) | Settings `TOWER_DRIVER_BROWSER_EXPORTS`, `TOWER_DRIVER_LINK_TESTS`, `TOWER_DRIVER_WASM_ARCHIVE`. Arguments `--foundation`, `--link` |
| [cmake/TowerDriverRequestTests.cmake](../cmake/TowerDriverRequestTests.cmake) | Targets `driver-request-platform`, `tower-driver-request-services`, `tower-driver-request-tests`. Arguments `--jobs`, `--link` |
| [cmake/TowerEntityCreateFaultTests.cmake](../cmake/TowerEntityCreateFaultTests.cmake) | Arguments `--jobs`, `--link` |
| [cmake/TowerExecutionTests.cmake](../cmake/TowerExecutionTests.cmake) | Settings `TOWER_EXECUTION_TESTS`. Targets `capture-host`, `capture-interpreter`, `compiler-source-scans`, `execution-platform`, `temporal-${fixture}-fixture`, `temporal-execution`, `tower-compiler-source-scans`, `tower-execution-services`, `tower-execution-tests`, `tower-measure-type-reachability`, `tower-staged-capture-services`, `tower-staged-capture-test`, `tower-temporal-${fixture}-tests`, `tower-temporal-execution-tests`, `tower-type-reachability-profile`. Arguments `--emit`, `--foundation`, `--jobs`, `--link`, `--no-optimize` |
| [cmake/TowerFormatTests.cmake](../cmake/TowerFormatTests.cmake) | Settings `TOWER_FORMAT_SWEEP`, `TOWER_FORMAT_TESTS`. Targets `format-instrumented`, `format-test-host`, `tower-format-owner-tests`, `tower-format-test-host`, `tower-format-test-services`, `tower-format-tests`. Arguments `--jobs`, `--link` |
| [cmake/TowerFrontendFocused.cmake](../cmake/TowerFrontendFocused.cmake) | Targets `tower-emission-cases`, `tower-emission-oracle`, `tower-frontend-tests`. Arguments `--link` |
| [cmake/TowerFrontendTests.cmake](../cmake/TowerFrontendTests.cmake) | Targets `tower-frontend-world-tests` |
| [cmake/TowerGuestRuntime.cmake](../cmake/TowerGuestRuntime.cmake) | Targets `tower-guest-${name}`, `tower-runtime-resource-${name}`, `tower-selected-test-count`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [cmake/TowerGuestRuntimeTests.cmake](../cmake/TowerGuestRuntimeTests.cmake) | Settings `TOWER_ALLOCATOR_TEST_REACTOR`. Targets `tower-allocator-wasm`, `tower-guest-runtime-fixed-tests`, `tower-guest-runtime-growth-tests`. Builds the guest project and uses its `link`, `select` and `run` commands. |
| [cmake/TowerHost.cmake](../cmake/TowerHost.cmake) | Targets `tower-compiler-host` |
| [cmake/TowerIde.cmake](../cmake/TowerIde.cmake) | Settings `TOWER_IDE_PACKAGE_TESTS`, `TOWER_IDE_TESTS`. Targets `${object}` |
| [cmake/TowerInterpreter.cmake](../cmake/TowerInterpreter.cmake) | Targets `tower-compiler-evaluation`, `tower-compiler-interpreter` |
| [cmake/TowerInterpreterTests.cmake](../cmake/TowerInterpreterTests.cmake) | Targets `tower-execution-wasi-tests`, `tower-interpreter-tests` |
| [cmake/TowerLRAnalysisTests.cmake](../cmake/TowerLRAnalysisTests.cmake) | Targets `tower-lr-analysis-suite`. Arguments `--link` |
| [cmake/TowerLRGrammarTests.cmake](../cmake/TowerLRGrammarTests.cmake) | Targets `tower-lr-grammar-suite`. Arguments `--jobs`, `--link` |
| [cmake/TowerLanguageTestSuite.cmake](../cmake/TowerLanguageTestSuite.cmake) | Targets `compiler-work-owner-provider`, `narrow-foreign-library`, `tower-entity-tests`, `tower-frontend-owner-providers`, `tower-language-tests`, `tower-narrow-foreign-provider`, `tower-narrow-foreign-tests`, `tower-scc-suite` |
| [cmake/TowerLanguageTests.cmake.in](../cmake/TowerLanguageTests.cmake.in) | Arguments `--jobs`, `--link` |
| [cmake/TowerLegacyHost.cmake](../cmake/TowerLegacyHost.cmake) | Targets `runtime-legacy-storage`, `tower-compiler-legacy` |
| [cmake/TowerLexiconTests.cmake](../cmake/TowerLexiconTests.cmake) | Targets `tower-lexicon-suite`. Arguments `--jobs`, `--link` |
| [cmake/TowerMutationResultTests.cmake](../cmake/TowerMutationResultTests.cmake) | Targets `entity-mutation-results`, `tower-entity-mutation-results-tests`. Arguments `--jobs`, `--link` |
| [cmake/TowerParserBenchmark.cmake](../cmake/TowerParserBenchmark.cmake) | Targets `tower-parser-benchmark` |
| [cmake/TowerParserEvaluation.cmake](../cmake/TowerParserEvaluation.cmake) | CMake registration `tower_compiler_evaluation()` |
| [cmake/TowerParserFormatTests.cmake](../cmake/TowerParserFormatTests.cmake) | Targets `format-cases`, `tower-format-tests`, `tower-format-wasi`. Arguments `--jobs`, `--link` |
| [cmake/TowerParserMain.cmake](../cmake/TowerParserMain.cmake) | Targets `parser-main` |
| [cmake/TowerParserServiceTests.cmake](../cmake/TowerParserServiceTests.cmake) | Targets `tower-entity-tests`, `tower-lexer-tests`, `tower-storage-cases`. Arguments `--jobs`, `--link` |
| [cmake/TowerPlatformTests.cmake](../cmake/TowerPlatformTests.cmake) | Arguments `--emit`, `--foundation`, `--jobs`, `--providers` |
| [cmake/TowerReaderTests.cmake](../cmake/TowerReaderTests.cmake) | Settings `TOWER_FULL_PARSER_SELECTIONS`. Targets `tower-reader-cases`, `tower-reader-test-services`. Arguments `--jobs`, `--link` |
| [cmake/TowerRegexTests.cmake](../cmake/TowerRegexTests.cmake) | Targets `tower-regex-language-tests`, `tower-regex-suite`, `tower-regex-test-services`. Arguments `--jobs`, `--link` |
| [cmake/TowerRuntime.cmake](../cmake/TowerRuntime.cmake) | Settings `CMAKE_CXX_LINK_EXECUTABLE`, `CMAKE_C_LINK_EXECUTABLE`, `CMAKE_LINK_DEPENDS_USE_LINKER`. Targets `backend_registry_runtime`, `runtime-allocate`, `runtime-instrumented`, `runtime-trap`, `tower-runtime-bind`, `tower-wasi-link`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--link`, `--target` |
| [cmake/TowerSanitizers.cmake](../cmake/TowerSanitizers.cmake) | Targets `tower-instrument-llvm`. Arguments `--foundation`, `--jobs`, `--library`, `--target` |
| [cmake/TowerScriptWatchTests.cmake](../cmake/TowerScriptWatchTests.cmake) | Arguments `--emit`, `--foundation`, `--jobs` |
| [cmake/TowerShaderEntryTests.cmake](../cmake/TowerShaderEntryTests.cmake) | Settings `TOWER_SPIRV_VAL`. Arguments `--entry`, `--foundation`, `--target` |
| [cmake/TowerSharedRuntime.cmake](../cmake/TowerSharedRuntime.cmake) | Targets `tower-shared-lifecycle`, `tower-shared-runtime-tests` |
| [cmake/TowerStorageTests.cmake](../cmake/TowerStorageTests.cmake) | Settings `TOWER_STORAGE_TESTS`. Targets `storage-instrumented`, `tower-overflow-host`, `tower-overflow-native`, `tower-overflow-native-services`, `tower-overflow-native-tests`, `tower-storage-services`, `tower-storage-tests`, `tower-syntax-resource-cases`. Arguments `--foundation`, `--link` |
| [cmake/TowerSyntaxEmissionTests.cmake](../cmake/TowerSyntaxEmissionTests.cmake) | Targets `tower-emission-cases`, `tower-emission-oracle`. Arguments `--jobs`, `--link` |
| [cmake/TowerSyntaxPayloadTests.cmake](../cmake/TowerSyntaxPayloadTests.cmake) | Targets `tower-syntax-nodes-cases`. Arguments `--jobs`, `--link` |
| [cmake/TowerSyntaxTests.cmake](../cmake/TowerSyntaxTests.cmake) | Targets `tower-compiler-parser-fixtures`, `tower-parser-fixtures`, `tower-syntax-live-cases`. Arguments `--link` |
| [cmake/TowerTestOutput.cmake](../cmake/TowerTestOutput.cmake) | Arguments `--foundation`, `--jobs` |
| [cmake/TowerUtilityTests.cmake](../cmake/TowerUtilityTests.cmake) | Targets `bytes-test-abi`, `tower-bytes-test-abi`, `tower-bytes-tests`, `tower-utf8-tests`, `utf8-test-map`. Arguments `--jobs`, `--link` |
| [cmake/TowerValidationTests.cmake](../cmake/TowerValidationTests.cmake) | Targets `tower-validation-cases`. Arguments `--jobs`, `--link` |
| [cmake/TowerWorkHost.cmake](../cmake/TowerWorkHost.cmake) | Targets `${name}`, `tower-compiler-work-serial`, `tower_work_host` |
| [cmake/TowerWorkPolicyTests.cmake](../cmake/TowerWorkPolicyTests.cmake) | Targets `${name}`, `${name}-checks`, `${name}-main`, `${profile_target}`, `completion-alias-checks`, `entity-create-provider`, `generic-inspection-types-checks`, `layout-frontier-profile`, `lr-work-main`, `module-cache-checks`, `semantic-${suite}-checks`, `semantic-admission-services`, `semantic-dispatch-checks`, `semantic-layout-profile`, `semantic-lifecycle_frontier-checks`, `semantic-pool-budget-checks`, `semantic-query-failure-checks`, `tower-${name}-tests`, `tower-body-smoke`, `tower-completion-alias-tests`, `tower-generic-inspection-types-tests`, `tower-layout-frontier-profile`, `tower-lr-row-services`, `tower-lr-work-tests`, `tower-measure-frontend-units`, `tower-measure-module-cache`, `tower-measure-semantic-layout`, `tower-module-cache-tests`, `tower-semantic-admission-services`, `tower-semantic-dispatch-tests`, `tower-semantic-layout-profile`, `tower-semantic-pool-budget-tests`, `tower-semantic-query-failure-tests`, `tower-semantic-staging-smoke`, `tower-work-instrumented-tests`, `work-instrumented-runtime`. Arguments `--foundation`, `--jobs`, `--link` |
| [cmake/TowerWorkTests.cmake](../cmake/TowerWorkTests.cmake) | Targets `${measurement}`, `${once_name}`, `${target}`, `${work_name}`, `sanitizer-race-probe`, `temporal-handoff-fixture`, `temporal-pool-fixture`, `tower-affinity-test-support`, `tower-check-entity-accounting-cap`, `tower-lr-budget-checks`, `tower-sanitizer-race-control`, `tower-target-once-tests`, `tower-work-native-test-support`, `tower-work-tests`, `work-arena-link-provider`, `work-dispatch-transport`. Arguments `--foundation`, `--jobs`, `--link`, `-DTOWER_COMPILER`, `-DTOWER_EXPECTED`, `-DTOWER_FINAL_LINE`, `-DTOWER_INPUT`, `-DTOWER_RESOURCES`, `-DTOWER_TEST_SUFFIX`, `-DTOWER_WORKERS` |
| [cmake/WasiThreads.cmake](../cmake/WasiThreads.cmake) | Settings `CMAKE_ASM_COMPILER_TARGET`, `CMAKE_CXX_COMPILER_TARGET`, `CMAKE_CXX_FLAGS_INIT`, `CMAKE_C_COMPILER_TARGET`, `CMAKE_C_FLAGS_INIT` |
| [cmake/WorkImports.txt](../cmake/WorkImports.txt) | Worker transport import names supplied by the host. |
| [cmake/tests/sanitizer_manifest/CMakeLists.txt](../cmake/tests/sanitizer_manifest/CMakeLists.txt) | Settings `CMAKE_C_COMPILER`. Targets `${target}`, `tower-instrument-llvm` |
| [cmake/tests/sanitizer_manifest/check.cmake](../cmake/tests/sanitizer_manifest/check.cmake) | Selected sources, tools and products `-original.ll`, `-address.ll` |

## Platform recipes and historical reproductions

| File | Choices and definition sites |
| --- | --- |
| [docs/ci/apple/macos_metal.yml](../docs/ci/apple/macos_metal.yml) | Runner, toolchain setup, stages and published artifacts. Settings `CROSS_LIBDIR`, `RUNNER_TEMP` |
| [docs/ci/apple/macos_minimize.yml](../docs/ci/apple/macos_minimize.yml) | Runner, toolchain setup, stages and published artifacts. Settings `APP`, `EXAMPLE`, `GITHUB_PATH`, `RUNNER_TEMP` |
| [docs/ci/apple/macos_transitions.yml](../docs/ci/apple/macos_transitions.yml) | Runner, toolchain setup, stages and published artifacts. Settings `GITHUB_PATH`, `GITHUB_REPOSITORY`, `RUNNER_TEMP` |
| [docs/ci/apple/macos_vsync.yml](../docs/ci/apple/macos_vsync.yml) | Runner, toolchain setup, stages and published artifacts. Settings `APP`, `EXAMPLE`, `GITHUB_PATH`, `RUNNER_TEMP` |
| [docs/ci/apple/macos_window.yml](../docs/ci/apple/macos_window.yml) | Runner, toolchain setup, stages and published artifacts. Settings `ADAPTER`, `APP_COMMIT`, `ARCH`, `BOUND_VERTEX`, `GITHUB_PATH`, `GITHUB_WORKSPACE`, `MONITORS`, `MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS`, `RUNNER_TEMP`, `TOWERC`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [docs/evidence/browser-input-windows-127873e3/build.sh](../docs/evidence/browser-input-windows-127873e3/build.sh) | Arguments `--emit`, `--jobs`, `--target` |
| [docs/evidence/native_compute_receiver/receive.ps1](../docs/evidence/native_compute_receiver/receive.ps1) | Settings `LASTEXITCODE`. Arguments `--emit`, `--entry`, `--indexed-storage`, `--shader-stage`, `--target` |
| [docs/evidence/native_compute_receiver/receive_compute.ps1](../docs/evidence/native_compute_receiver/receive_compute.ps1) | Settings `LASTEXITCODE`. Arguments `--entry`, `--indexed-storage`, `--jobs`, `--shader-stage`, `--target`, `--workgroup-size` |
| [docs/research/browser_comparison_trace/prepare.sh](../docs/research/browser_comparison_trace/prepare.sh) | Inputs and local selections `trial`, `packet`. Selected sources, tools and products `local.wasm`, `llvm.wasm`, `pages-manifest.json`, `deployment-manifest.json`, `project.json`, `file.tower`, `ops.tower`, `caller.tower`, `local-minimal.mjs`, `comparison.mjs`, `prepare.mjs`, `prepare-checked.mjs`, `compiler-semantics.o`, `compiler-parser-nodes.o`, `backend-wasm.o` |
| [docs/research/browser_comparison_trace/sensitivity.sh](../docs/research/browser_comparison_trace/sensitivity.sh) | Inputs and local selections `old`, `current_op`. Selected sources, tools and products `lowering.tower`, `compiler-parser-nodes.o`, `compiler-semantics.o`, `prepare-checked.mjs`, `prepare-mutant.mjs`, `backend-wasm.o`, `comparison.mjs`, `.candidate.wasm`, `.cold.wasm` |
| [docs/research/browser_local_receipt/measure.sh](../docs/research/browser_local_receipt/measure.sh) | Selected sources, tools and products `local-minimal.mjs` |
| [docs/research/browser_local_receipt/prepare.sh](../docs/research/browser_local_receipt/prepare.sh) | Inputs and local selections `input`, `parameter`. Selected sources, tools and products `prepare.sh`, `llvm.wasm`, `semantic_control.tower`, `project.json`, `local-minimal.mjs`, `caller.tower`, `prepare-checked.mjs`, `compiler-semantics.o`, `compiler-parser-nodes.o`, `backend-wasm.o` |
| [docs/research/browser_local_receipt/retirement.sh](../docs/research/browser_local_receipt/retirement.sh) | Settings `LD_LIBRARY_PATH`, `PLAYWRIGHT_BROWSERS_PATH` |
| [docs/research/browser_local_receipt/run.sh](../docs/research/browser_local_receipt/run.sh) | Settings `LD_LIBRARY_PATH`, `PLAYWRIGHT_BROWSERS_PATH` |
| [docs/research/browser_local_receipt/sensitivity.sh](../docs/research/browser_local_receipt/sensitivity.sh) | Inputs and local selections `selected`. Selected sources, tools and products `source_session.tower`, `compiler-parser-nodes.o`, `compiler-semantics.o`, `prepare-checked.mjs`, `prepare-local-mutant.mjs`, `backend-wasm.o`, `local-minimal.mjs` |
| [docs/research/browser_local_receipt/verify.sh](../docs/research/browser_local_receipt/verify.sh) | Inputs and local selections `name`, `digest`. Selected sources, tools and products `minimal.json`, `tag-retained.json`, `width.json`, `parameter-reads.json`, `interpreter.tower`, `readers.json`, `locations.json`, `timings.json` |
| [docs/research/browser_parameter_receipt/prepare.sh](../docs/research/browser_parameter_receipt/prepare.sh) | Inputs and local selections `rel`, `input`, `prior`. Selected sources, tools and products `overlay.mjs`, `setup.sh`, `f.tower`, `project.json`, `prepare-browser.sh`, `compiler-build-worker.mjs`, `llvm.wasm`, `serve.mjs`, `baseline-server.mjs`, `run.mjs`, `baseline-run.mjs`, `body.wasm`, `prepare.mjs`, `prepare-checked.mjs`, `compiler-semantics.o`, `compiler-parser-nodes.o`, `backend-wasm.o` |
| [docs/research/browser_parameter_receipt/run.sh](../docs/research/browser_parameter_receipt/run.sh) | Settings `LD_LIBRARY_PATH`, `PLAYWRIGHT_BROWSERS_PATH` |
| [docs/research/browser_parameter_receipt/sensitivity.sh](../docs/research/browser_parameter_receipt/sensitivity.sh) | Inputs and local selections `selected`. Selected sources, tools and products `source_session.tower`, `compiler-parser-nodes.o`, `compiler-semantics.o`, `prepare-checked.mjs`, `prepare-mutant.mjs`, `parameter-minimal.mjs`, `mutant-minimal.mjs`, `backend-wasm.o` |
| [docs/research/browser_parameter_receipt/verify.sh](../docs/research/browser_parameter_receipt/verify.sh) | Selected sources, tools and products `tag-products.json`, `ops.tower`, `body-spans4.json`, `revisedmaptrace.json`, `compiler_interpreter.tower`, `parameter-reads.json`, `nominal-miss.json`, `moved.json`, `timings.json` |
| [docs/research/browser_scope_lookup/prepare.sh](../docs/research/browser_scope_lookup/prepare.sh) | Inputs and local selections `manifest`, `trial`, `prior`, `retained`, `packet`. Selected sources, tools and products `prepare.sh`, `file.tower`, `project.json`, `comparison.mjs`, `scope.mjs`, `prepare-checked.mjs`, `arm.mjs`, `compiler-parser-nodes.o`, `compiler-semantics.o`, `backend-wasm.o` |
| [docs/research/browser_scope_lookup/run.sh](../docs/research/browser_scope_lookup/run.sh) | Inputs and local selections `timing`, `tag`, `arm`, `products`. Selected sources, tools and products `scope.mjs`, `.candidate.wasm`, `.cold.wasm` |

## Benchmark and engine projects

| File | Choices and definition sites |
| --- | --- |
| [Intgine native fixtures](../scaffolding/benchmarks/intgine/CMakeLists.txt) | Reads sources and flags from the Tower entry. Retains the existing module inventory, compiler depfiles, completion markers and parallel scheduling. Passes the completed executables to the Tower runner. |
| [scaffolding/benchmarks/intgine/code_export/check.ps1](../scaffolding/benchmarks/intgine/code_export/check.ps1) | Arguments `--target` |
| [scaffolding/benchmarks/intgine/code_export/export-burst.ps1](../scaffolding/benchmarks/intgine/code_export/export-burst.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/benchmarks/intgine/code_export/export-tower.sh](../scaffolding/benchmarks/intgine/code_export/export-tower.sh) | Arguments `--emit`, `--foundation`, `--target` |
| [scaffolding/benchmarks/intgine/entity_iteration/run-workers.ps1](../scaffolding/benchmarks/intgine/entity_iteration/run-workers.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/benchmarks/intgine/entity_iteration/run.ps1](../scaffolding/benchmarks/intgine/entity_iteration/run.ps1) | Settings `LASTEXITCODE`. Arguments `--emit`, `--foundation`, `--jobs`, `--target` |
| [scaffolding/benchmarks/intgine/entity_iteration/unity/Packages/manifest.json](../scaffolding/benchmarks/intgine/entity_iteration/unity/Packages/manifest.json) | Dependencies com.unity.burst, com.unity.entities.  |
| [scaffolding/benchmarks/intgine/entity_iteration/unity/ProjectSettings/ProjectVersion.txt](../scaffolding/benchmarks/intgine/entity_iteration/unity/ProjectSettings/ProjectVersion.txt) | Unity editor revision. |
| [scaffolding/benchmarks/intgine/packet_codec/emit_tower.sh](../scaffolding/benchmarks/intgine/packet_codec/emit_tower.sh) | Arguments `--emit`, `--target` |
| [scaffolding/benchmarks/intgine/packet_codec/run-unity-6000.3.10f1.ps1](../scaffolding/benchmarks/intgine/packet_codec/run-unity-6000.3.10f1.ps1) | Inputs and local selections `receipt`, `project`, `output`, `log`, `packageHashes`, `previousOutput`, `arguments`, `process`, `expected`, `actual` |
| [scaffolding/benchmarks/intgine/packet_codec/unity-6000.3.10f1/manifest.json](../scaffolding/benchmarks/intgine/packet_codec/unity-6000.3.10f1/manifest.json) | Dependencies com.unity.burst, com.unity.collections, com.unity.entities, com.unity.mathematics.  |
| [scaffolding/benchmarks/intgine/physics/build-library.sh](../scaffolding/benchmarks/intgine/physics/build-library.sh) | Settings `LLD_LINK`, `SPRING_SOURCES`, `TOWER_ROOT`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/benchmarks/intgine/physics/build-pair.sh](../scaffolding/benchmarks/intgine/physics/build-pair.sh) | Settings `SPRING_SOURCES`, `TOWER_ROOT`. Arguments `--emit`, `--foundation`, `--jobs`, `--target` |
| [scaffolding/benchmarks/intgine/physics/controls/check-isa.sh](../scaffolding/benchmarks/intgine/physics/controls/check-isa.sh) | Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/benchmarks/intgine/physics/controls/check-linux.sh](../scaffolding/benchmarks/intgine/physics/controls/check-linux.sh) | Settings `INTGINE_SPRING_SERIAL`. Arguments `--emit`, `--foundation`, `--jobs`, `--target` |
| [scaffolding/benchmarks/intgine/physics/controls/export-spring.ps1](../scaffolding/benchmarks/intgine/physics/controls/export-spring.ps1) | Inputs and local selections `base`, `run`, `packages`, `code`, `anchor`, `arguments`, `process`. Selected sources, tools and products `manifest.json`, `packages-lock.json` |
| [scaffolding/benchmarks/intgine/physics/launch.ps1](../scaffolding/benchmarks/intgine/physics/launch.ps1) | Inputs and local selections `project`, `previous`, `log`, `arguments`, `run`. Selected sources, tools and products `spring_pair.dll`, `spring_baseline.dll`, `spring_static.dll`, `manifest.json`, `packages-lock.json` |
| [scaffolding/benchmarks/intgine/prediction/Prediction.csproj](../scaffolding/benchmarks/intgine/prediction/Prediction.csproj) | OutputType=Exe. TargetFramework=net9.0. ImplicitUsings=enable |
| [scaffolding/benchmarks/intgine/prediction/check.sh](../scaffolding/benchmarks/intgine/prediction/check.sh) | Builds the .NET oracle, translates WSL paths, selects `stable` or `all` and records source, hardware and fixture evidence. Passes `CLANG`, `DOTNET` and the oracle path to Tower. |
| [scaffolding/benchmarks/intgine/prediction/latency.sh](../scaffolding/benchmarks/intgine/prediction/latency.sh) | Launches the stable .NET adapter and the Tower latency target, sets CPU affinity, records host metadata and invokes the .NET forward timer with WSL paths when needed. |
| [scaffolding/benchmarks/intgine/prediction/phases.sh](../scaffolding/benchmarks/intgine/prediction/phases.sh) | Builds the Tower entry with `TOWERC` or the bootstrap and `CLANG`, records host metadata and pins the phase run to `CPU`. |
| [scaffolding/benchmarks/intgine/standalone/Standalone.csproj](../scaffolding/benchmarks/intgine/standalone/Standalone.csproj) | OutputType=Exe. TargetFramework=net8.0. ImplicitUsings=enable. Nullable=enable. AllowUnsafeBlocks=true. InvariantGlobalization=true. TreatWarningsAsErrors=true |
| [scaffolding/benchmarks/intgine/standalone/check.sh](../scaffolding/benchmarks/intgine/standalone/check.sh) | Compiles the Tower entry with `TOWERC` and `CLANG`. Forwards the output directory and `--native`, `--linux`, `--platforms`, `--all` or `--package`. Defaults to `--all` for existing callers. |
| [scaffolding/benchmarks/intgine/standalone/evidence/48cd94a1_windows_temporal/reproduce.sh](../scaffolding/benchmarks/intgine/standalone/evidence/48cd94a1_windows_temporal/reproduce.sh) | Inputs and local selections `source_root`, `package`, `runner`, `dotnet`, `source_file`, `host`, `name`, `original`, `offset`, `byte`, `of`, `bs`, `seek`, `conv`, `label`, `expected`, `prefix`, `pairs`, `user_s`, `sys_s`, `peak_rss_KiB`, `writes`. Selected sources, tools and products `main.tower`, `Standalone.dll` |
| [scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/geometry.sh](../scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/geometry.sh) | Inputs and local selections `runner`, `dotnet`, `name`. Selected sources, tools and products `Standalone.dll`, `main.tower` |
| [scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/paired.sh](../scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/paired.sh) | Settings `LD_LIBRARY_PATH` |
| [scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/reproduce.sh](../scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/reproduce.sh) | Settings `DOTNET` |
| [scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/verify-effects-and-repeat-native.sh](../scaffolding/benchmarks/intgine/standalone/evidence/c9dc9a70_wsl_spring/verify-effects-and-repeat-native.sh) | Settings `LD_LIBRARY_PATH` |
| [scaffolding/benchmarks/intgine/standalone/package.sh](../scaffolding/benchmarks/intgine/standalone/package.sh) | Forwards the output directory to the shared launcher with `--package`. |

## Example projects

| File | Choices and definition sites |
| --- | --- |
| [scaffolding/examples/build_vulkan_window_win64.sh](../scaffolding/examples/build_vulkan_window_win64.sh) | Settings `LINK`, `MINGW_GCC_LIB`, `MINGW_SYSROOT`, `SDL3_ROOT`, `VULKAN_IMPORT_LIB`. Arguments `--emit`, `--entry`, `--foundation`, `--jobs`, `--link`, `--shader-stage`, `--sysroot`, `--target` |
| [scaffolding/examples/compiled_object/Makefile](../scaffolding/examples/compiled_object/Makefile) | Invokes the [Tower entry](../scaffolding/examples/compiled_object/project.tower) for incremental targets. The entry selects the application and object targets, exported symbol, runtime, compiler options, link inputs, archive checks and QEMU reference. |
| [scaffolding/examples/linux_window/open](../scaffolding/examples/linux_window/open) | Settings `LD_LIBRARY_PATH`, `SDL_VIDEODRIVER`, `SDL_VIDEO_DRIVER`, `WAYLAND_DISPLAY`, `XDG_SESSION_TYPE` |
| [scaffolding/examples/linux_window/package_display_modes.sh](../scaffolding/examples/linux_window/package_display_modes.sh) | Inputs and local selections `game`, `desktop`. Selected sources, tools and products `libSDL3.so` |
| [scaffolding/examples/linux_window/package_game.sh](../scaffolding/examples/linux_window/package_game.sh) | Inputs and local selections `fix`, `desktop`. Selected sources, tools and products `libSDL3.so`, `tower_vulkan_window.tower`, `ld-linux-x86-64.so`, `libvulkan.so`, `libc.so`, `libm.so`, `libgbm.so`, `libX11.so`, `libXext.so`, `libXcursor.so`, `libXfixes.so`, `libXi.so`, `libXrandr.so`, `libXss.so`, `libwayland-client.so`, `libwayland-cursor.so`, `libwayland-egl.so`, `libxkbcommon.so`, `libdecor-0.so` |
| [scaffolding/examples/macos_window/build_slice.sh](../scaffolding/examples/macos_window/build_slice.sh) | Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/examples/macos_window/check_bound_vertex.sh](../scaffolding/examples/macos_window/check_bound_vertex.sh) | Settings `BASH_COMMAND`, `DYLD_PRINT_LIBRARIES`, `LINENO`, `MVK_CONFIG_TRACE_VULKAN_CALLS`, `SDL_EVENT_LOGGING`, `TOWER_VERIFY_VERTEX_SCENE`, `VK_LOADER_DEBUG`, `VK_LOADER_SEARCH_ONLY_IN_BUNDLE` |
| [scaffolding/examples/macos_window/check_display_modes.sh](../scaffolding/examples/macos_window/check_display_modes.sh) | Settings `BASH_COMMAND`, `LINENO`. Arguments `-DTOWER_DISPLAY_INVENTORY` |
| [scaffolding/examples/macos_window/check_exclusive.sh](../scaffolding/examples/macos_window/check_exclusive.sh) | Settings `BASH_COMMAND`, `LINENO`, `PNG_ICC_SHA256`, `SDL_EVENT_LOGGING`, `VK_LOADER_DEBUG`, `VK_LOADER_SEARCH_ONLY_IN_BUNDLE` |
| [scaffolding/examples/macos_window/check_geometry.sh](../scaffolding/examples/macos_window/check_geometry.sh) | Inputs and local selections `example`, `transport`, `objects`, `released`, `report`, `work`, `app`, `contents`, `fw`, `exe`, `failed`, `binary_app`, `label`. Selected sources, tools and products `sample.o`, `runtime.o`, `observer.o`, `check_transitions.sh` |
| [scaffolding/examples/macos_window/check_loaded_images.sh](../scaffolding/examples/macos_window/check_loaded_images.sh) | Inputs and local selections `frameworks`, `manifest`, `wanted`, `list`. Selected sources, tools and products `MoltenVK_icd.json` |
| [scaffolding/examples/macos_window/check_minimize.sh](../scaffolding/examples/macos_window/check_minimize.sh) | Settings `MVK_CONFIG_TRACE_VULKAN_CALLS`, `PNG_ICC_SHA256`, `SDL_EVENT_LOGGING`, `VK_LOADER_DEBUG`, `VK_LOADER_SEARCH_ONLY_IN_BUNDLE` |
| [scaffolding/examples/macos_window/check_monitor_selection.sh](../scaffolding/examples/macos_window/check_monitor_selection.sh) | Settings `BASH_COMMAND`, `LINENO`, `SDL_EVENT_LOGGING`, `VK_LOADER_DEBUG`, `VK_LOADER_SEARCH_ONLY_IN_BUNDLE` |
| [scaffolding/examples/macos_window/check_native.sh](../scaffolding/examples/macos_window/check_native.sh) | Settings `BASH_COMMAND`, `DYLD_PRINT_LIBRARIES`, `LINENO`, `MVK_CONFIG_USE_METAL_ARGUMENT_BUFFERS`, `TOWER_MAC_DRAW_TIMEOUT`, `VK_LOADER_DEBUG`, `VK_LOADER_SEARCH_ONLY_IN_BUNDLE` |
| [scaffolding/examples/macos_window/check_observer_controls.sh](../scaffolding/examples/macos_window/check_observer_controls.sh) | Inputs and local selections `observer`, `prior`, `profile`, `orange`, `green`, `reason`, `output`, `color`, `frame`, `srgb` |
| [scaffolding/examples/macos_window/check_transitions.sh](../scaffolding/examples/macos_window/check_transitions.sh) | Settings `BASH_COMMAND`, `LINENO`, `SDL_EVENT_LOGGING`, `VK_LOADER_DEBUG`, `VK_LOADER_SEARCH_ONLY_IN_BUNDLE` |
| [scaffolding/examples/macos_window/fetch_inputs.sh](../scaffolding/examples/macos_window/fetch_inputs.sh) | Inputs and local selections `work`, `url`, `asset`, `if`, `of`, `bs`, `iflag`, `skip`, `count`. Selected sources, tools and products `MoltenVK_icd.json`, `fetch_notices.sh` |
| [scaffolding/examples/macos_window/fetch_notices.sh](../scaffolding/examples/macos_window/fetch_notices.sh) | Inputs and local selections `name`, `revision`, `license` |
| [scaffolding/examples/macos_window/package.sh](../scaffolding/examples/macos_window/package.sh) | Settings `TOWERC`. Arguments `--entry`, `--shader-stage`, `--target` |
| [scaffolding/examples/native_gpu_indirect/Makefile](../scaffolding/examples/native_gpu_indirect/Makefile) | Settings `ATOMIC_LIBRARY`, `HOST_SYSROOT`, `SDK`, `SDL3_LIBRARY`, `SHADER_TOWERC`, `TOWERC`, `VULKAN_LOADER`, `api`, `bound`, `bound_archive`, `bound_shaders`, `build_scenes`, `color_sample`, `comma`, `compiled_flags`, `compiled_rules`, `computed_color`, `example`, `frame_readbacks`, `indirect`, `indirect_guest`, `libdir`, `libraries`, `native`, `perspective`, `repo`, `runtime`, `scenes`, `shader_jobs`, `shaders`, `sources`, `uniform_ranges`, `vertex_ranges`, `vertex_rebind`, `wrap`. Targets `$(bound_shaders)`, `$(shaders)`, `all`, `check`, `check-bindings`, `check-compiled-perspective`, `check-resident`, `color.o`, `compiled_fragment.tower`, `compiled_perspective.guest.ll`, `compiled_perspective.tower`, `compiled_vertex.tower`, `compiled_vertex.tower compiled_fragment.tower`, `compute_failure.o`, `controls`, `count.spv`, `descriptor_checks.o`, `draw_color.spv`, `edited.tower`, `embed_graphics`, `failure`, `flat_fragment.spv`, `flat_vertex.spv`, `guest.ll`, `joined-opt.bc`, `joined.bc`, `joined.o`, `pixels`, `pixels.o`, `reference`, `reference.o`, `resident.tower`, `runtime.bc`, `runtime.o`, `swapped.tower`, `triangle.spv`, `uniform.tower`, `unknown_usage.tower`, `vertex_rebind.window`, `window`, `window.ll`, `wrong_format.tower`, `wrong_uniform.tower`, `wrong_usage.tower`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--library`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target` |
| [scaffolding/examples/native_gpu_indirect/check_bindings.sh](../scaffolding/examples/native_gpu_indirect/check_bindings.sh) | Inputs and local selections `label`, `expected`, `scene`, `fence` |
| [scaffolding/examples/native_gpu_indirect/check_compiled.sh](../scaffolding/examples/native_gpu_indirect/check_compiled.sh) | Settings `ARTIFACT`, `ENTRY`, `MANIFEST`, `OUTPUT`, `STAGE` |
| [scaffolding/examples/native_gpu_indirect/check_resident.sh](../scaffolding/examples/native_gpu_indirect/check_resident.sh) | Settings `TOWER_RESIDENT_REFUSE` |
| [scaffolding/examples/native_metal/Makefile](../scaffolding/examples/native_metal/Makefile) | Settings `app_indirect`, `app_perspective`, `app_vertex_color`, `apps`, `example`, `flags`, `frameworks`, `goals`, `kit`, `macflags`, `objects`, `recipe`, `repo`, `runtime`, `scenes`, `sdk_libs`, `sdkroot`, `sources`, `tc`, `triple`. Targets `$(apps)`, `$(apps) sdk_control.window`, `$(apps) sdk_control.window indirect.asan.window check_pixels cocoa.o sdk_control.o abi.o`, `abi.o`, `check_pixels`, `checked`, `cocoa.o`, `cocoa.o sdk_control.o`, `indirect.asan.ll runtime.asan.ll`, `indirect.asan.o runtime.asan.o`, `indirect.asan.window`, `indirect.ll`, `native`, `objects`, `perspective.ll`, `pixels.o`, `runtime.bc`, `sdk_control.o`, `sdk_control.window`, `vertex_color.ll`, `window.ll`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/examples/native_metal/check_window.sh](../scaffolding/examples/native_metal/check_window.sh) | Settings `MTL_DEBUG_LAYER` |
| [scaffolding/examples/native_metal/package_libraries.sh](../scaffolding/examples/native_metal/package_libraries.sh) | Inputs and local selections `revision`, `pkg`, `minimum`, `module`, `version`. Selected sources, tools and products `package_libraries.sh`, `main.tower`, `word_batch.tower` |
| [scaffolding/examples/native_metal/shaders.mk](../scaffolding/examples/native_metal/shaders.mk) | Settings `color`, `entries`, `example`, `indirect`, `kit`, `recipe`, `sources`, `tc`. Targets `$(1).spv`, `$(or $(6),$(1).msl)`, `draw.metal`, `shaders`, `three_quarter`, `three_quarter/fragment.metal three_quarter/vertex.metal`, `three_quarter/vertex.metal`. Arguments `--entry`, `--jobs`, `--shader-stage`, `--target` |
| [scaffolding/examples/native_metal/translate.mk](../scaffolding/examples/native_metal/translate.mk) | Settings `CROSS_LIBDIR`, `SYSROOT`, `cross`, `cross_hash`, `host_runtime`, `sdk_lib`, `startup`, `translator_recipe`. Targets `translate`, `translate.o`, `translate_runtime.o`. Arguments `--foundation`, `--jobs`, `--library`, `--link`, `--sysroot` |
| [scaffolding/examples/playground_indirect/draw.shader.json](../scaffolding/examples/playground_indirect/draw.shader.json) | Selects five stages. `count.tower` exports compute `vertex_count`. `flat_vertex.tower` and `flat_fragment.tower` expose `vertex` and `pixel` as `flat_vertex` and `flat_fragment`. `triangle.tower` and `draw_color.tower` expose `vertex` and `pixel` as `uniform_vertex` and `uniform_fragment`, with fragment binding 1. |
| [scaffolding/examples/playground_vertex_color/draw.shader.json](../scaffolding/examples/playground_vertex_color/draw.shader.json) | Selects `vertex.tower`’s `vertex` as device entry `bound_vertex` and `flat_fragment.tower`’s `pixel` as `flat_fragment`. |
| [scaffolding/examples/pong/Makefile](../scaffolding/examples/pong/Makefile) | Settings `ATOMIC_LIBRARY`, `JOBS`, `PONG_SOURCE`, `SDK`, `SYSROOT`, `TOWERC`, `VULKAN_LOADER`, `common`, `rules`, `sources`, `src`, `webidl_guest`, `webidl_source`. Targets `$(abspath pong)`, `all`, `test`. Arguments `--api`, `--foundation`, `--jobs`, `--link`, `--providers`, `--sysroot`, `--target` |
| [scaffolding/examples/pong/input.mk](../scaffolding/examples/pong/input.mk) | Settings `BUILTINS`, `CLANG`, `PONG_SOURCE`, `TOWERC`, `WASM_LD`, `editor_bindings`, `example`, `exports`, `project_options`, `project_sources`, `providers`, `repo`, `resource_files`, `resources`, `rules`, `target`. Targets `$(editor_bindings)`, `archived-graphics.mjs`, `check`, `check-bindings`, `frame-project.mjs`, `frame-worker.mjs`, `gpu`, `graphics-imports.mjs host-bytes.mjs`, `input.html`, `input_page.mjs`, `multi3.o`, `play.html`, `play.wasm`, `play_page.mjs`, `pong.o`, `pong.wasm`, `project_files.txt`, `resources/%`, `resources/builtin_modules.txt`, `runtime.o`, `shader-assets.mjs`, `source/%`, `web`. Arguments `--emit`, `--foundation`, `--jobs`, `--link`, `--providers`, `--target` |
| [scaffolding/examples/pong/linux.mk](../scaffolding/examples/pong/linux.mk) | Settings `LIBDIR`, `TOWERC`, `entries`, `pong_dir`, `repo`, `rules`, `xlibs`. Targets `$(abspath linux_checks)`, `$(entries)`, `all`, `check`. Arguments `--jobs`, `--link` |
| [scaffolding/examples/requested_frames/Makefile](../scaffolding/examples/requested_frames/Makefile) | Settings `CLANG`, `LIBDIR`, `TOWERC`, `WASM_LD`, `bootstrap`, `clock_exports`, `example`, `native_libs`, `native_runtime`, `repo`, `resources`, `rules`, `wasm_runtime`. Targets `all`, `browser.o`, `check`, `index.html`, `linux`, `linux_checks`, `native`, `page.mjs`, `requested.wasm`, `runtime.o`, `web`. Arguments `--emit`, `--jobs`, `--link`, `--target` |
| [scaffolding/examples/shader_compiler_windows/check.cmd](../scaffolding/examples/shader_compiler_windows/check.cmd) | Arguments `--entry`, `--jobs`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_compiler_windows/compiler.mk](../scaffolding/examples/shader_compiler_windows/compiler.mk) | Settings `check_objects`, `checker`, `clang`, `coff`, `flags`, `llvm`, `mingw`, `mingw_lib`, `mingw_root`, `objects`, `pin`, `recipe`, `runtime`, `src`, `units`. Targets `$(objects) $(checker).obj`, `all`, `check.exe`, `host/legacy_storage.bound.ll`, `host/memory_runtime.bound.ll`, `host/memory_trap.bound.ll`, `runtime_bind`, `runtime_bind.o`, `tower.exe`, `tower.exe check.exe`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compiler_windows/fire_depfile.mk](../scaffolding/examples/shader_compiler_windows/fire_depfile.mk) | Targets `fire\ output.spv`. Arguments `--entry`, `--jobs`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_compiler_windows/package.sh](../scaffolding/examples/shader_compiler_windows/package.sh) | Settings `DEBIAN_DOC_DIR`, `TOWER_BUILD_JOBS` |
| [scaffolding/examples/shader_compute/allocation/Makefile](../scaffolding/examples/shader_compute/allocation/Makefile) | Settings `ATOMIC_LIBRARY`, `CC`, `JOBS`, `SDK`, `TOWERC`, `VULKAN_LOADER`, `common`, `example`, `rules`, `runtime`, `sources`, `webidl_guest`. Targets `all`, `allocation`, `allocation.o`, `runtime.o`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--library`, `--providers`, `--target` |
| [scaffolding/examples/shader_compute/allocation/check.sh](../scaffolding/examples/shader_compute/allocation/check.sh) | Settings `ATOMIC_LIBRARY`, `SDK`, `TOWER_SYSROOT`, `VULKAN_LOADER`. Arguments `--api`, `--entry`, `--foundation`, `--indexed-storage`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/allocation/check_linked.sh](../scaffolding/examples/shader_compute/allocation/check_linked.sh) | Settings `SDK`, `TOWERC`. Arguments `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/examples/shader_compute/allocation/diagnostics.sh](../scaffolding/examples/shader_compute/allocation/diagnostics.sh) | Settings `SDK`. Arguments `--api`, `--entry`, `--indexed-storage`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/allocation/sdk_control/build.sh](../scaffolding/examples/shader_compute/allocation/sdk_control/build.sh) | Settings `LD_LIBRARY_PATH`, `SDK`, `TOWER_LLVM_ROOT`, `TOWER_SYSROOT`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--providers`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/allocation/sdk_control/run.sh](../scaffolding/examples/shader_compute/allocation/sdk_control/run.sh) | Settings `ASAN_OPTIONS`, `ASAN_SYMBOLIZER_PATH`, `LD_LIBRARY_PATH`, `TOWER_LLVM_ROOT`, `VK_ICD_FILENAMES`, `VK_LAYER_PATH`, `VK_LAYER_SETTINGS_PATH` |
| [scaffolding/examples/shader_compute/array_mip/Makefile](../scaffolding/examples/shader_compute/array_mip/Makefile) | Selects the public Make target for Vulkan or WebGPU. The WebIDL project owns guest composition, including relocated supplier builds. |
| [scaffolding/examples/shader_compute/array_mip/build.sh](../scaffolding/examples/shader_compute/array_mip/build.sh) | Settings `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/array_mip/check.sh](../scaffolding/examples/shader_compute/array_mip/check.sh) | Settings `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/array_mip/check_browser.sh](../scaffolding/examples/shader_compute/array_mip/check_browser.sh) | Settings `TARGET`, `TOWERC`. Arguments `--emit`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/array_mip/check_canonical.sh](../scaffolding/examples/shader_compute/array_mip/check_canonical.sh) | Settings `JOBS`, `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/array_mip/check_canonical_browser.sh](../scaffolding/examples/shader_compute/array_mip/check_canonical_browser.sh) | Settings `JOBS`, `MIP_CASE`, `TARGET`, `TOWERC`, `TOWER_LLVM_ROOT`, `TOWER_SHADER_RESOURCES`, `TOWER_SYSROOT`. Arguments `--emit`, `--entry`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--sysroot`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/array_mip/check_resident.sh](../scaffolding/examples/shader_compute/array_mip/check_resident.sh) | Settings `MIP_CASE`, `SDK`, `TOWERC`, `TOWER_LLVM_ROOT`, `TOWER_SYSROOT`, `VK_INSTANCE_LAYERS`, `VK_LAYER_ENABLES`, `VK_LAYER_VALIDATE_SYNC`. Arguments `--jobs`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/array_mip/native.sh](../scaffolding/examples/shader_compute/array_mip/native.sh) | Settings `MIP_CASE`, `VK_INSTANCE_LAYERS`, `VK_LAYER_ENABLES`, `VK_LAYER_VALIDATE_SYNC` |
| [scaffolding/examples/shader_compute/atlas_mip/build.sh](../scaffolding/examples/shader_compute/atlas_mip/build.sh) | Settings `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/atlas_mip/check.sh](../scaffolding/examples/shader_compute/atlas_mip/check.sh) | Inputs and local selections `files`, `name`, `entry`, `reason`. Selected sources, tools and products `build.sh`, `atlas.spv`, `name.tower`, `direct.a`, `reduction.tower` |
| [scaffolding/examples/shader_compute/atlas_mip/device.sh](../scaffolding/examples/shader_compute/atlas_mip/device.sh) | Launches the [receiver project](../scaffolding/examples/shader_compute/atlas_mip/receiver_project.tower), checks fenced Vulkan output, and runs the optional physical WebGPU comparison. The Tower entry owns the native sources, resource root, target, toolchain options, loader link and depfile. |
| [scaffolding/examples/shader_compute/grid/check_cpu.sh](../scaffolding/examples/shader_compute/grid/check_cpu.sh) | Settings `TOWER_SYSROOT`. Arguments `--emit`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/grid/mix_word.shader.json](../scaffolding/examples/shader_compute/grid/mix_word.shader.json) | Selects the compute entry `mix_word` in `transforms.tower` with an 8 × 8 × 1 workgroup in the version 2 stage manifest. |
| [scaffolding/examples/shader_compute/indexed/browser/Makefile](../scaffolding/examples/shader_compute/indexed/browser/Makefile) | Settings `JOBS`, `TOWERC`, `example`, `rules`, `sources`. Targets `all`, `main.wasm alternate.wasm`. Arguments `--foundation`, `--jobs`, `--providers`, `--target` |
| [scaffolding/examples/shader_compute/indexed/native/Makefile](../scaffolding/examples/shader_compute/indexed/native/Makefile) | Settings `SDK`, `TOWERC`, `build_rules`, `example`, `host`, `provider`, `rules`, `site`. Targets `alternate`, `check`, `host.ll host.o runtime.o`, `linked`, `linked alternate`, `main.o alternate.o`. Arguments `--api`, `--emit`, `--providers` |
| [scaffolding/examples/shader_compute/indexed/native/check.sh](../scaffolding/examples/shader_compute/indexed/native/check.sh) | Settings `SDK`. Arguments `--target` |
| [scaffolding/examples/shader_compute/indexed/static/Makefile](../scaffolding/examples/shader_compute/indexed/static/Makefile) | Settings `JOBS`, `SDK`, `SHADER_TOWERC`, `SYSROOT`, `TOWERC`, `app_target`, `common`, `here`, `rules`, `src`, `static`. Targets `all`, `app.wasm`, `browser_artifact.tower`, `check`, `program.tower`. Arguments `--foundation`, `--indexed-storage`, `--jobs`, `--target` |
| [scaffolding/examples/shader_compute/indexed/static/check_receipt.sh](../scaffolding/examples/shader_compute/indexed/static/check_receipt.sh) | Settings `ARTIFACT`, `INDEXED_STORAGE`, `MANIFEST`, `NATIVE_ELF`, `OUTPUT` |
| [scaffolding/examples/shader_compute/indexed/static/stage.mk](../scaffolding/examples/shader_compute/indexed/static/stage.mk) | Settings `BUILD_CC`, `layout`, `stage`, `stage_rules`. Targets `embed`, `vulkan_artifact.tower`. Arguments `--api`, `--emit`, `--indexed-storage`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/indexed/words.shader.json](../scaffolding/examples/shader_compute/indexed/words.shader.json) | Selects WebGPU on `wasm32-unknown-unknown`. The version 3 manifest uses compute `words.tower::scatter_words`, a 1 × 1 × 1 workgroup and indexed storage at group 3, binding 23. |
| [scaffolding/examples/shader_compute/indexed_frame/Makefile](../scaffolding/examples/shader_compute/indexed_frame/Makefile) | Settings `JOBS`, `TOWERC`, `example`, `rules`, `sources`, `webidl_guest` |
| [scaffolding/examples/shader_compute/indexed_frame/check.sh](../scaffolding/examples/shader_compute/indexed_frame/check.sh) | Settings `ATOMIC_LIBRARY`, `INDEXED_FRAME_EXPECT_ASSET_BINDING`, `OBJCOPY`, `SDK`, `TOWERC`, `TOWER_SYSROOT`, `VULKAN_LOADER`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--indexed-storage`, `--jobs`, `--library`, `--providers`, `--shader-asset`, `--shader-stage`, `--sysroot`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/indexed_frame/check_prefix.sh](../scaffolding/examples/shader_compute/indexed_frame/check_prefix.sh) | Settings `INDEXED_FRAME_STORAGE_BYTES` |
| [scaffolding/examples/shader_compute/native_vulkan/Makefile](../scaffolding/examples/shader_compute/native_vulkan/Makefile) | Settings `ATOMIC_LIBRARY`, `CC`, `EXPECTED`, `HOST_SYSROOT`, `SDK`, `TOWERC`, `VULKAN_LOADER`, `app`, `example`, `native`, `provider`, `rules`, `sources`. Targets `all`, `check`, `host.o`, `linked`, `request_check`, `request_foundation.tower`, `short_range`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--link`, `--providers`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/native_vulkan/check.sh](../scaffolding/examples/shader_compute/native_vulkan/check.sh) | Arguments `--target` |
| [scaffolding/examples/shader_compute/native_vulkan/compiler.mk](../scaffolding/examples/shader_compute/native_vulkan/compiler.mk) | Settings `SHADER_TOWERC`. Targets `$(abspath compiler/tower-linux-x64/towerc)` |
| [scaffolding/examples/shader_compute/scene_mip/Makefile](../scaffolding/examples/shader_compute/scene_mip/Makefile) | Settings `DESTDIR`, `JOBS`, `TOWERC`, `example`, `host`, `provider_host`, `rules`, `sources`, `webidl_guest`. Targets `$(webidl_guest)`, `install`, `install-vulkan` |
| [scaffolding/examples/shader_compute/scene_mip/check.sh](../scaffolding/examples/shader_compute/scene_mip/check.sh) | Settings `DESTDIR`, `JOBS`, `TARGET`, `TOWERC`, `TOWER_SHADER_RESOURCES`, `TOWER_SYSROOT`. Arguments `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/scene_mip/check_extent.sh](../scaffolding/examples/shader_compute/scene_mip/check_extent.sh) | Settings `DESTDIR`, `TOWERC`, `TOWER_SYSROOT`. Arguments `--foundation`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/scene_mip/check_recorder.sh](../scaffolding/examples/shader_compute/scene_mip/check_recorder.sh) | Settings `DESTDIR`, `TOWERC` |
| [scaffolding/examples/shader_compute/scene_mip/check_submission.sh](../scaffolding/examples/shader_compute/scene_mip/check_submission.sh) | Settings `VK_INSTANCE_LAYERS`, `VK_LAYER_ENABLES`, `VK_LAYER_PATH`, `VK_LAYER_VALIDATE_SYNC` |
| [scaffolding/examples/shader_compute/scene_mip/check_vulkan.sh](../scaffolding/examples/shader_compute/scene_mip/check_vulkan.sh) | Settings `SCENE_MIP_DISCARD`, `SCENE_MIP_OMIT`, `TARGET`, `TOWERC`, `TOWER_SHADER_RESOURCES`, `TOWER_SYSROOT`. Arguments `--foundation`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/static_metal/Makefile](../scaffolding/examples/shader_compute/static_metal/Makefile) | Settings `APP`, `SPIRV_SDK`, `TARGET`, `TOWERC`, `catalog`, `common`, `here`, `kit`, `recipe`, `runtime`, `sources`, `src`, `tc`. Targets `app.ll`, `app.o`, `host.ll`, `prepare`, `runtime.o`, `section.o`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--library`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target` |
| [scaffolding/examples/shader_compute/static_metal/sdk.mk](../scaffolding/examples/shader_compute/static_metal/sdk.mk) | Settings `TARGET`, `cc`, `frameworks`, `inputs`, `metal`, `metallib`, `recipe`, `sdk`. Targets `app`, `check-prepared`, `words.air`, `words.metallib` |
| [scaffolding/examples/shader_compute/storage_pair/Makefile](../scaffolding/examples/shader_compute/storage_pair/Makefile) | Settings `ATOMIC_LIBRARY`, `CC`, `JOBS`, `SDK`, `TOWERC`, `VULKAN_LOADER`, `common`, `example`, `rules`, `runtime`, `sources`, `webidl_guest`. Targets `all`, `particle`, `particle.o`, `runtime.o`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--library`, `--providers`, `--target` |
| [scaffolding/examples/shader_compute/storage_pair/check.sh](../scaffolding/examples/shader_compute/storage_pair/check.sh) | Settings `ATOMIC_LIBRARY`, `SDK`, `TOWER_SYSROOT`, `VULKAN_LOADER`. Arguments `--emit`, `--entry`, `--foundation`, `--indexed-storage`, `--jobs`, `--library`, `--providers`, `--shader-asset`, `--sysroot`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/storage_pair/check_linked.sh](../scaffolding/examples/shader_compute/storage_pair/check_linked.sh) | Settings `SDK`, `TOWERC`. Arguments `--target` |
| [scaffolding/examples/shader_compute/storage_pair/record.sh](../scaffolding/examples/shader_compute/storage_pair/record.sh) | Inputs and local selections `oracle`, `wasm`. Selected sources, tools and products `record.sh`, `record.mjs` |
| [scaffolding/examples/shader_compute/temporal_halo/build.sh](../scaffolding/examples/shader_compute/temporal_halo/build.sh) | Settings `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/temporal_halo/check.sh](../scaffolding/examples/shader_compute/temporal_halo/check.sh) | Settings `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/temporal_halo/native.sh](../scaffolding/examples/shader_compute/temporal_halo/native.sh) | Settings `HALO_HEIGHT`, `HALO_SHA`, `HALO_SIZE`, `HALO_WIDTH`, `VK_INSTANCE_LAYERS`, `VK_LAYER_VALIDATE_SYNC` |
| [scaffolding/examples/shader_compute/temporal_halo/packets.sh](../scaffolding/examples/shader_compute/temporal_halo/packets.sh) | Settings `HALO_HEIGHT`, `HALO_OFFSET`, `HALO_REFERENCE`, `HALO_WIDTH` |
| [scaffolding/examples/shader_compute/temporal_halo/reconstruction/check_device.sh](../scaffolding/examples/shader_compute/temporal_halo/reconstruction/check_device.sh) | Settings `HALO_COMBINED`, `HALO_FLIP`, `HALO_HEIGHT`, `HALO_MODE`, `HALO_RESULT`, `HALO_SECOND_SLOT`, `HALO_SHA`, `HALO_SIZE`, `HALO_WIDTH`, `LIBM`, `SDK`, `TOWERC`, `TOWER_LLVM_ROOT`, `TOWER_SHADER_RESOURCES`, `TOWER_SYSROOT`, `VULKAN_LOADER`. Arguments `--foundation`, `--jobs`, `--link`, `--sysroot` |
| [scaffolding/examples/shader_compute/temporal_halo/reconstruction/check_scalar.sh](../scaffolding/examples/shader_compute/temporal_halo/reconstruction/check_scalar.sh) | Settings `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--library`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/temporal_halo/reconstruction/check_tile.sh](../scaffolding/examples/shader_compute/temporal_halo/reconstruction/check_tile.sh) | Settings `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/temporal_halo/scene_planes/Makefile](../scaffolding/examples/shader_compute/temporal_halo/scene_planes/Makefile) | Settings `JOBS`, `SDK`, `TOWERC`, `VULKAN_LOADER`, `example`, `rules`, `sources`, `webidl_guest`. Targets `scene.wasm`, `vulkan`. Arguments `--api`, `--foundation`, `--jobs`, `--link`, `--providers`, `--target` |
| [scaffolding/examples/shader_compute/temporal_halo/scene_planes/check.sh](../scaffolding/examples/shader_compute/temporal_halo/scene_planes/check.sh) | Settings `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--library`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/temporal_halo/scene_planes/check_guest.sh](../scaffolding/examples/shader_compute/temporal_halo/scene_planes/check_guest.sh) | Settings `JOBS`, `TOWERC`, `TOWER_SYSROOT`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--link`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/temporal_halo/scene_planes/check_vulkan.sh](../scaffolding/examples/shader_compute/temporal_halo/scene_planes/check_vulkan.sh) | Settings `SCENE_DISCARD`, `SCENE_SWAP`, `TOWERC`, `TOWER_SHADER_RESOURCES`, `TOWER_SYSROOT`, `VK_INSTANCE_LAYERS`, `VK_LAYER_ENABLES`, `VK_LAYER_VALIDATE_SYNC`. Arguments `--foundation`, `--jobs`, `--library`, `--link`, `--sysroot` |
| [scaffolding/examples/shader_compute/temporal_halo/scene_planes/device.sh](../scaffolding/examples/shader_compute/temporal_halo/scene_planes/device.sh) | Settings `HALO_HEIGHT`, `HALO_PORT`, `HALO_SECOND_SLOT`, `HALO_SHA`, `HALO_SIZE`, `HALO_SWAP`, `HALO_WIDTH`, `SDK`, `TOWERC`, `TOWER_LLVM_ROOT`, `TOWER_SYSROOT`. Arguments `--foundation`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/temporal_halo/surface_depth/check.sh](../scaffolding/examples/shader_compute/temporal_halo/surface_depth/check.sh) | Settings `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/temporal_halo/surface_depth/device.sh](../scaffolding/examples/shader_compute/temporal_halo/surface_depth/device.sh) | Settings `LIBM`, `SURFACE_BYTES`, `SURFACE_CASE`, `SURFACE_PORT`, `SURFACE_RESULT`, `SURFACE_SHA`, `SURFACE_SPV`, `TOWERC`, `TOWER_LLVM_ROOT`, `TOWER_SHADER_RESOURCES`, `TOWER_SYSROOT`, `VULKAN_LOADER`. Arguments `--jobs`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/temporal_halo/working/check.sh](../scaffolding/examples/shader_compute/temporal_halo/working/check.sh) | Settings `NAGA`, `SDK`, `TOWERC`, `TOWER_SHADER_RESOURCES`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--workgroup-size` |
| [scaffolding/examples/shader_compute/temporal_halo/working/software.sh](../scaffolding/examples/shader_compute/temporal_halo/working/software.sh) | Settings `CHROMIUM`, `HALO_HEIGHT`, `HALO_PORT`, `HALO_SHA`, `HALO_SIZE`, `HALO_WIDTH`, `SDK`, `TOWERC`, `TOWER_LLVM_ROOT`, `TOWER_SYSROOT`, `VK_DRIVER_FILES`. Arguments `--foundation`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/tile/check_cpu.sh](../scaffolding/examples/shader_compute/tile/check_cpu.sh) | Settings `TOWER_SYSROOT`. Arguments `--foundation`, `--jobs`, `--library`, `--link`, `--sysroot` |
| [scaffolding/examples/shader_compute/tile/cpu.mk](../scaffolding/examples/shader_compute/tile/cpu.mk) | Settings `CC`, `LLVM_CONFIG`, `TOWERC`, `TOWER_SYSROOT`, `caller`, `llvm_bin`, `llvm_lib`, `native`, `recipe`, `runtime`, `source_flags`, `sources`, `tile`. Targets `caller.ll`, `link_cpu_tile`, `link_cpu_tile.o`, `linked.ll`, `promoted.ll`, `runtime.o`, `tile_cpu`, `tile_cpu.o`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_compute/tile/exchange.shader.json](../scaffolding/examples/shader_compute/tile/exchange.shader.json) | Selects the compute entry `exchange` in `tile/exchange.tower` with an 8 × 8 × 1 workgroup in the version 2 stage manifest. |
| [scaffolding/examples/shader_compute/vulkan_guest.mk](../scaffolding/examples/shader_compute/vulkan_guest.mk) | Settings `API`, `SDK`, `TARGET`, `VULKAN_LOADER`. Targets `vulkan`. Arguments `--api`, `--foundation`, `--jobs`, `--link`, `--providers`, `--target` |
| [scaffolding/examples/shader_compute/webgpu/Makefile](../scaffolding/examples/shader_compute/webgpu/Makefile) | Settings `guest`, `host`, `site`, `transform`. Targets `all`, `compute`, `compute cpu`, `cpu`, `mix_word.spv`, `oracle.o`, `transform.o`. Arguments `--entry`, `--jobs`, `--library`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_compute/webgpu/mix_word.shader.json](../scaffolding/examples/shader_compute/webgpu/mix_word.shader.json) | Selects `transforms.tower::mix_word` as the compute stage. |
| [scaffolding/examples/shader_compute/webgpu/native.mk](../scaffolding/examples/shader_compute/webgpu/native.mk) | Settings `ATOMIC_LIBRARY`, `CC`, `TOWERC`, `VULKAN_LOADER`, `native`, `runtime`, `sources`. Targets `%.o`, `guest.ll`, `guest.o`, `host.ll`, `runtime.o`. Arguments `--emit`, `--foundation`, `--jobs`, `--target` |
| [scaffolding/examples/shader_compute/webgpu/package.sh](../scaffolding/examples/shader_compute/webgpu/package.sh) | Inputs and local selections `site`, `sources`. Selected sources, tools and products `package.sh`, `transforms.tower`, `project.json`, `guarded.tower`, `selected.tower`, `word_batch.tower` |
| [scaffolding/examples/shader_compute/webidl_guest.mk](../scaffolding/examples/shader_compute/webidl_guest.mk) | Compiles the sibling WebIDL project entry, forwards host paths and the requested output, and includes compiler-produced dependencies. When a caller changes source directories, the project checks which guest produced the existing output. |
| [scaffolding/examples/shader_fragment/open_fragment](../scaffolding/examples/shader_fragment/open_fragment) | Inputs and local selections `vert`, `frag`, `vert_bytes`, `frag_bytes`, `vert_digest`, `frag_digest`. Selected sources, tools and products `triangle.spv`, `color.spv`, `color_regions_push.spv` |
| [scaffolding/examples/shader_fragment/rebuild_fragment](../scaffolding/examples/shader_fragment/rebuild_fragment) | Selects the fragment action of rebuild_shader. |
| [scaffolding/examples/shader_fragment/rebuild_shader](../scaffolding/examples/shader_fragment/rebuild_shader) | Settings `TOWERC`. Arguments `--entry`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_indirect/clip/check](../scaffolding/examples/shader_indirect/clip/check) | Settings `CAPTURE_WORDS`, `DAWN_DUMP`, `DAWN_REPLAY`, `EDIT`, `FLIP_Y`, `OUT`, `REACTORS`, `SDK`, `SYSROOT`, `TOWERC`, `VKSDK`, `VK_INSTANCE_LAYERS`, `VK_LAYER_VALIDATE_SYNC`, `VULKAN_LOADER`, `WRAP_I16`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--providers`, `--shader-asset`, `--shader-stage`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_indirect/rebuild](../scaffolding/examples/shader_indirect/rebuild) | Settings `JOBS`, `NAGA`, `TOWERC`, `TOWER_SYSROOT`. Arguments `--entry`, `--jobs`, `--library`, `--link`, `--shader-stage`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_package/CMakeLists.txt](../scaffolding/examples/shader_package/CMakeLists.txt) | Settings `APP_SYSROOT`, `APP_TARGET`, `FRAGMENT_SOURCE`, `PROVIDER`, `SCENE`, `SHADER_ASSET`, `SHADER_TOOLS`, `STAGE_ENTRY`, `STAGE_SOURCE`, `TOWERC`, `VERTEX_SOURCE`, `VULKAN_LOADER`, `WORKGROUP_SIZE`. Targets `check_perspective_dxil`, `package_${SCENE}`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--link`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target`, `--workgroup-size` |
| [scaffolding/examples/shader_package/check_stage_emitters.sh](../scaffolding/examples/shader_package/check_stage_emitters.sh) | Settings `JOBS`, `OUT`, `PR11`, `PR44`, `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target` |
| [scaffolding/examples/shader_package/color/Makefile](../scaffolding/examples/shader_package/color/Makefile) | Settings `ATOMIC_LIBRARY`, `SDK`, `SYSROOT`, `TOWERC`, `VULKAN_LOADER`, `common`, `here`, `package`, `rules`, `src`, `vk`, `web`. Targets `all`, `check-native`, `color.wasm`, `embed`, `graphics-imports.mjs host-bytes.mjs`, `native_color`, `reference.wasm`, `vulkan`, `wgsl`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--link`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_package/color/check_imports.sh](../scaffolding/examples/shader_package/color/check_imports.sh) | Inputs and local selections `packet`, `work`, `reference`. Selected sources, tools and products `pr21-reference.wasm`, `columns.tower`, `edited-reference.wasm`, `color.wasm`, `check_native.mjs`, `stages.tower` |
| [scaffolding/examples/shader_package/d3d12/application.cmake](../scaffolding/examples/shader_package/d3d12/application.cmake) | Settings `MINGW_ROOT`. Targets `perspective_application`. Arguments `--emit`, `--entry`, `--foundation`, `--jobs`, `--library`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_package/d3d12/link_inputs.cmake](../scaffolding/examples/shader_package/d3d12/link_inputs.cmake) | Adds the selected runtime source to the PE executable dependency file. |
| [scaffolding/examples/shader_package/grading/Makefile](../scaffolding/examples/shader_package/grading/Makefile) | Settings `LOADER`, `SYSROOT`, `common`, `here`, `rules`, `src`. Targets `all`, `reference.wasm`, `vulkan_check`. Arguments `--foundation`, `--jobs`, `--link`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_package/grading/build.sh](../scaffolding/examples/shader_package/grading/build.sh) | Settings `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target` |
| [scaffolding/examples/shader_package/grading/native.sh](../scaffolding/examples/shader_package/grading/native.sh) | Settings `CHECK_CAPTURE`, `CHECK_FILTER`, `CHECK_FORMAT`, `CHECK_FRAGMENT`, `CHECK_FRAGMENT_SHA`, `CHECK_FRAGMENT_SIZE`, `CHECK_IMAGE_SLOT`, `CHECK_LUT`, `CHECK_SAMPLER_SLOT`, `CHECK_VERTEX`, `CHECK_VERTEX_SHA`, `CHECK_VERTEX_SIZE` |
| [scaffolding/examples/shader_package/history/Makefile](../scaffolding/examples/shader_package/history/Makefile) | Settings `LOADER`, `SDK`, `SHELL`, `SYSROOT`, `TOWERC`, `common`, `control`, `get`, `here`, `package`, `repo`, `rules`, `spv`, `src`, `webtest`, `wgsl`. Targets `all`, `browser`, `check`, `guest/browser_texture.tower`, `guest/control.tower`, `guest/generated_fragment.tower`, `guest/selected.tower`, `history/check transpose/check`, `history/products.tower transpose/products.tower`, `history/vulkan_check.tower transpose/vulkan_check.tower`, `site/$(webtest)/check_storage_read.mjs site/playground/src/graphics-imports.mjs site/playground/src/host-bytes.mjs`, `site/control.wasm`, `site/storage.wasm`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--link`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_package/history_lut/Makefile](../scaffolding/examples/shader_package/history_lut/Makefile) | Settings `LOADER`, `SYSROOT`, `here`, `rules`, `src`. Targets `native_readback`, `vulkan_check`. Arguments `--api`, `--foundation`, `--jobs`, `--link`, `--providers`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_package/history_lut/build.sh](../scaffolding/examples/shader_package/history_lut/build.sh) | Settings `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target` |
| [scaffolding/examples/shader_package/history_lut/camera_native.sh](../scaffolding/examples/shader_package/history_lut/camera_native.sh) | Inputs and local selections `size`, `sha`. Selected sources, tools and products `product.spv` |
| [scaffolding/examples/shader_package/history_lut/camera_probes.sh](../scaffolding/examples/shader_package/history_lut/camera_probes.sh) | Settings `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_package/history_lut/camera_site.sh](../scaffolding/examples/shader_package/history_lut/camera_site.sh) | Settings `LOADER`, `SDK`, `SYSROOT`, `TOWERC`, `TOWER_SYSROOT`. Arguments `--foundation`, `--jobs`, `--target` |
| [scaffolding/examples/shader_package/history_lut/check_products.sh](../scaffolding/examples/shader_package/history_lut/check_products.sh) | Settings `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_package/history_lut/frame_products.sh](../scaffolding/examples/shader_package/history_lut/frame_products.sh) | Settings `CONTROL_TOWERC`, `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_package/history_lut/hud_native.sh](../scaffolding/examples/shader_package/history_lut/hud_native.sh) | Inputs and local selections `digest`. Selected sources, tools and products `product.spv` |
| [scaffolding/examples/shader_package/history_lut/hud_products.sh](../scaffolding/examples/shader_package/history_lut/hud_products.sh) | Settings `JOBS`, `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_package/history_lut/native.sh](../scaffolding/examples/shader_package/history_lut/native.sh) | Inputs and local selections `products`, `size`, `sha`. Selected sources, tools and products `grade.spv`, `edited.spv`, `product.spv` |
| [scaffolding/examples/shader_package/history_lut/native_device.sh](../scaffolding/examples/shader_package/history_lut/native_device.sh) | Settings `LOADER`, `MATH_LIBRARY`, `SDK`, `SYSROOT`, `TOWERC`, `TOWER_SYSROOT`, `VULKAN_LOADER` |
| [scaffolding/examples/shader_package/history_lut/native_extent_device.sh](../scaffolding/examples/shader_package/history_lut/native_extent_device.sh) | Settings `LOADER`, `MATH_LIBRARY`, `NATIVE_LUT_CONTROL`, `SDK`, `SYSROOT`, `TOWERC`, `TOWER_SYSROOT`, `VK_INSTANCE_LAYERS`, `VK_LOADER_DEBUG`, `VULKAN_LOADER` |
| [scaffolding/examples/shader_package/history_lut/native_import_check/check.sh](../scaffolding/examples/shader_package/history_lut/native_import_check/check.sh) | Settings `LD_PRELOAD`, `LOADER`, `MATH_LIBRARY`, `NATIVE_LUT_CONTROL`, `SDK`, `SYSROOT`, `TOWERC`, `TOWER_SYSROOT`, `VK_INSTANCE_LAYERS`, `VK_LOADER_DEBUG`, `VULKAN_LOADER`. Arguments `--api`, `--emit`, `--entry`, `--jobs`, `--library`, `--shader-asset`, `--shader-stage`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_package/history_lut/native_products.sh](../scaffolding/examples/shader_package/history_lut/native_products.sh) | Settings `FILECHECK`, `JOBS`, `SDK`, `SPIRV_CROSS`, `TOWERC`, `VERTEX_SOURCE`. Arguments `--api`, `--emit`, `--entry`, `--jobs`, `--library`, `--providers`, `--shader-asset`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_package/history_lut/output_helper_products.sh](../scaffolding/examples/shader_package/history_lut/output_helper_products.sh) | Settings `JOBS`, `SDK`, `TOWERC`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_package/pin_manifest.cmake](../scaffolding/examples/shader_package/pin_manifest.cmake) | Selects a single-stage or vertex/fragment manifest and generates the pinned client from the entry template. |
| [scaffolding/examples/shader_package/static/Makefile](../scaffolding/examples/shader_package/static/Makefile) | Settings `SYSROOT`, `TOWERC`, `common`, `here`, `rules`, `shader`, `src`, `target`. Targets `all`, `edited_input.tower`, `embed`, `original_input.tower`, `program.tower`, `resident.wasm`, `site`, `site/graphics-imports.mjs site/host-bytes.mjs`, `site/index.html`, `site/resident.wasm`, `vertex_input.tower`, `vertex_input.tower original_input.tower edited_input.tower`. Arguments `--emit`, `--foundation`, `--jobs`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target` |
| [scaffolding/examples/shader_vertex_color/check](../scaffolding/examples/shader_vertex_color/check) | Settings `LLVM_CONFIG`, `TOWERC`, `VULKAN_LOADER`. Arguments `--emit`, `--entry`, `--foundation`, `--jobs`, `--library`, `--shader-stage`, `--target` |
| [scaffolding/examples/shader_vertex_color/check_window](../scaffolding/examples/shader_vertex_color/check_window) | Settings `ADAPTER`, `PACKAGED_OPEN`, `SDL_VIDEO_DRIVER`, `VK_INSTANCE_LAYERS`, `VK_LAYER_SETTINGS_PATH`, `VK_LOADER_DEBUG`. Arguments `--emit`, `--foundation`, `--jobs`, `--library` |
| [scaffolding/examples/shader_vertex_color/linux/open](../scaffolding/examples/shader_vertex_color/linux/open) | Settings `CDPATH`, `SDL_VIDEODRIVER`, `SDL_VIDEO_DRIVER`, `WAYLAND_DISPLAY`, `XDG_SESSION_TYPE` |
| [scaffolding/examples/shader_vertex_color/linux/package.sh](../scaffolding/examples/shader_vertex_color/linux/package.sh) | Inputs and local selections `recipe`, `sample`, `desktop`, `pkg`. Selected sources, tools and products `vertex.spv`, `fragment.spv`, `perspective_vertex.spv`, `smooth_fragment.spv`, `three_quarter_fragment.spv` |
| [scaffolding/examples/shader_vertex_color/webgpu/perspective/fragment.shader.json](../scaffolding/examples/shader_vertex_color/webgpu/perspective/fragment.shader.json) | Selects `smooth_fragment.tower::pixel` as the fragment stage. |
| [scaffolding/examples/shader_vertex_color/webgpu/perspective/vertex.shader.json](../scaffolding/examples/shader_vertex_color/webgpu/perspective/vertex.shader.json) | Selects `smooth_vertex.tower::perspective` as the vertex stage. |
| [scaffolding/examples/shader_win64/Open Shader.cmd](<../scaffolding/examples/shader_win64/Open Shader.cmd>) | Selected sources, tools and products `tower_vulkan_window.exe`, `triangle.spv` |
| [scaffolding/examples/shader_win64/rebuild.sh](../scaffolding/examples/shader_win64/rebuild.sh) | Arguments `--entry`, `--shader-stage`, `--target` |
| [scaffolding/examples/temporal_receipt/compiler_edits/run.sh](../scaffolding/examples/temporal_receipt/compiler_edits/run.sh) | Settings `FRONTEND`, `FRONTEND_PID`, `TOWER_UNIT_TRACE` |
| [scaffolding/examples/temporal_receipt/run_native_code_edits.sh](../scaffolding/examples/temporal_receipt/run_native_code_edits.sh) | Arguments `--emit`, `--jobs` |
| [scaffolding/examples/vulkan_generated_draw/build](../scaffolding/examples/vulkan_generated_draw/build) | Settings `KIT`, `SDL3_LIBRARY`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/examples/vulkan_generated_draw/check](../scaffolding/examples/vulkan_generated_draw/check) | Inputs and local selections `sibling`, `first`, `shapes`, `shape` |
| [scaffolding/examples/vulkan_generated_draw/check_native.ps1](../scaffolding/examples/vulkan_generated_draw/check_native.ps1) | Settings `PID` |
| [scaffolding/examples/vulkan_generated_draw/check_transitions.ps1](../scaffolding/examples/vulkan_generated_draw/check_transitions.ps1) | Settings `PID`, `SHA256` |
| [scaffolding/examples/vulkan_generated_draw/check_usage](../scaffolding/examples/vulkan_generated_draw/check_usage) | Settings `KIT`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/examples/vulkan_generated_draw/run](../scaffolding/examples/vulkan_generated_draw/run) | Settings `LD_LIBRARY_PATH` |
| [scaffolding/examples/vulkan_generated_draw/run.cmd](../scaffolding/examples/vulkan_generated_draw/run.cmd) | Selected sources, tools and products `tower_vulkan_window.exe`, `check_frames.exe` |
| [scaffolding/examples/vulkan_generated_draw/stage_api_dump.ps1](../scaffolding/examples/vulkan_generated_draw/stage_api_dump.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/examples/vulkan_generated_draw/stage_swiftshader.ps1](../scaffolding/examples/vulkan_generated_draw/stage_swiftshader.ps1) | Inputs and local selections `version`, `folder`, `url`, `download`, `receipt`, `hash`, `zip`, `members`. Selected sources, tools and products `vulkan-1.dll`, `vk_swiftshader.dll`, `vk_swiftshader_icd.json` |
| [scaffolding/examples/windows_window/check_placement.ps1](../scaffolding/examples/windows_window/check_placement.ps1) | Settings `SDL_VIDEO_DRIVER`, `VK_LOADER_DEBUG` |

## Library and test fixtures

| File | Choices and definition sites |
| --- | --- |
| [scaffolding/library/graphics/vulkan/build_graphics_dll.sh](../scaffolding/library/graphics/vulkan/build_graphics_dll.sh) | Settings `MINGW_GCC_LIB`, `MINGW_SYSROOT`, `VULKAN_IMPORT_LIB`, `VULKAN_INCLUDE`. Arguments `--foundation`, `--jobs`, `--library`, `--sysroot`, `--target` |
| [scaffolding/library/graphics/vulkan/build_graphics_so.sh](../scaffolding/library/graphics/vulkan/build_graphics_so.sh) | Arguments `--foundation`, `--jobs`, `--library` |
| [scaffolding/library/graphics/vulkan/build_win64_presenter.sh](../scaffolding/library/graphics/vulkan/build_win64_presenter.sh) | Settings `LINK`, `MINGW_GCC_LIB`, `MINGW_SYSROOT`, `VULKAN_IMPORT_LIB`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/check_allocation.sh](../scaffolding/library/graphics/vulkan/osd_checks/check_allocation.sh) | Selected sources, tools and products `recording_check.sh` |
| [scaffolding/library/graphics/vulkan/osd_checks/check_preflight.sh](../scaffolding/library/graphics/vulkan/osd_checks/check_preflight.sh) | Selected sources, tools and products `recording_check.sh` |
| [scaffolding/library/graphics/vulkan/osd_checks/check_validation_probe.sh](../scaffolding/library/graphics/vulkan/osd_checks/check_validation_probe.sh) | Settings `LD_LIBRARY_PATH`, `LINENO`, `TOWER_DEBUG_SUBMIT`, `TOWER_PROBE_EXTERNAL`, `TOWER_SDK_ROOT`, `VK_ICD_FILENAMES`, `VK_LAYER_ENABLES`, `VK_LAYER_PATH`, `VK_LOADER_DEBUG`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_RUNTIME_DIR`. Arguments `--emit`, `--foundation`, `--jobs`, `--link`, `--sysroot`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/image_memory/build.sh](../scaffolding/library/graphics/vulkan/osd_checks/image_memory/build.sh) | Settings `MINGW_SYSROOT`, `PROVIDER_DLL`, `PROVIDER_HEADER`, `PROVIDER_LIB`, `PROVIDER_OBJ`, `VULKAN_INCLUDE`. Arguments `--sysroot`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/image_memory/check.sh](../scaffolding/library/graphics/vulkan/osd_checks/image_memory/check.sh) | Settings `OSD_CAPTURE`, `PRIOR`, `PROVIDER_DLL`, `PROVIDER_OBJ`, `SDK`, `VK_LAYER_ENABLES`, `VK_LOADER_DEBUG`, `VK_LOADER_LAYERS_ENABLE`, `WINEDEBUG`, `WINEDLLOVERRIDES` |
| [scaffolding/library/graphics/vulkan/osd_checks/image_memory/native.sh](../scaffolding/library/graphics/vulkan/osd_checks/image_memory/native.sh) | Settings `ASAN_OPTIONS`, `CHECK_RELEASE_SOURCE`, `LD_LIBRARY_PATH`, `LIB`, `PRIOR`, `PROVIDER_HEADER`, `SDK`. Arguments `--foundation`, `--jobs`, `--library`, `--no-optimize`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/image_memory/native_threads.sh](../scaffolding/library/graphics/vulkan/osd_checks/image_memory/native_threads.sh) | Settings `LD_LIBRARY_PATH`, `LIB`, `SDK`, `TOWER_READER`. Arguments `--jobs`, `--library`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/image_memory/qualify.sh](../scaffolding/library/graphics/vulkan/osd_checks/image_memory/qualify.sh) | Settings `CHECK_RELEASE_SOURCE`, `LD_LIBRARY_PATH`, `ORDINAL13_PACKET`, `PREPARED_SDK`, `PROVIDER_DLL`, `PROVIDER_HEADER`, `PROVIDER_LIB`, `PROVIDER_OBJ`, `TOWER_READER`. Arguments `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/image_memory/replay.sh](../scaffolding/library/graphics/vulkan/osd_checks/image_memory/replay.sh) | Settings `ORDINAL13_PACKET`, `PREPARED_SDK`, `PRIOR`, `TOWER_READER` |
| [scaffolding/library/graphics/vulkan/osd_checks/recording_check.sh](../scaffolding/library/graphics/vulkan/osd_checks/recording_check.sh) | Settings `MINGW_GCC_LIB`, `MINGW_SYSROOT`, `VULKAN_INCLUDE`, `WINE64`, `WINEDEBUG`, `WINEDLLOVERRIDES`. Arguments `--foundation`, `--jobs`, `--library`, `--sysroot`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/retirement/build.sh](../scaffolding/library/graphics/vulkan/osd_checks/retirement/build.sh) | Settings `MINGW_SYSROOT`, `VULKAN_INCLUDE`. Arguments `--foundation`, `--jobs`, `--library`, `--sysroot`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/retirement/controls.sh](../scaffolding/library/graphics/vulkan/osd_checks/retirement/controls.sh) | Settings `MINGW_SYSROOT`, `VULKAN_INCLUDE`. Arguments `--sysroot`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/retirement/native.sh](../scaffolding/library/graphics/vulkan/osd_checks/retirement/native.sh) | Settings `ASAN_OPTIONS`, `LD_LIBRARY_PATH`, `LIB`, `SDK`. Arguments `--foundation`, `--jobs`, `--library`, `--no-optimize`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/retirement/qualify.sh](../scaffolding/library/graphics/vulkan/osd_checks/retirement/qualify.sh) | Settings `ORDINAL15_PACKET`, `PREPARED_SDK`. Arguments `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/library/graphics/vulkan/osd_checks/retirement/run.sh](../scaffolding/library/graphics/vulkan/osd_checks/retirement/run.sh) | Settings `OSD_CAPTURE`, `SDK`, `VK_LAYER_ENABLES`, `VK_LOADER_DEBUG`, `VK_LOADER_LAYERS_ENABLE`, `WINEDEBUG`, `WINEDLLOVERRIDES` |
| [scaffolding/library/graphics/vulkan/osd_checks/tower_client/counted_win64/build.sh](../scaffolding/library/graphics/vulkan/osd_checks/tower_client/counted_win64/build.sh) | Settings `LINK`, `MINGW_GCC_LIB`, `MINGW_SYSROOT`, `VULKAN_IMPORT_LIB`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--link`, `--sysroot`, `--target` |
| [scaffolding/tests/compiler_source_repair/build.sh](../scaffolding/tests/compiler_source_repair/build.sh) | Settings `ARCHIVER`, `CLANG`, `LANES`, `LLVM_CONFIG_DIR`, `LLVM_LIBRARY`, `LLVM_RUNPATH`, `OUTPUT`, `PIN`, `SDK`, `SRC`, `TOWER_BUILD_JOBS`, `TOWER_LLVM_ROOT`, `TOWER_RESOURCE_ROOT`, `TOWER_SYSROOT`. Arguments `--emit`, `--execution-profile`, `--foundation`, `--jobs`, `--library`, `--sysroot`, `--target` |
| [scaffolding/tests/compiler_source_repair/enums.sh](../scaffolding/tests/compiler_source_repair/enums.sh) | Settings `ENUM_SCAN`, `IMPORT_SCAN`, `LITERAL_SCAN`, `NAME_SCAN`, `SOURCE_RESOURCES`, `SOURCE_SCAN`, `TRACE_BODIES`, `TRACE_IR_CALLER`. Arguments `--emit`, `--jobs`, `--library` |
| [scaffolding/tests/compiler_source_repair/object.sh](../scaffolding/tests/compiler_source_repair/object.sh) | Settings `ENUM_SCAN`, `IMPORT_SCAN`, `LITERAL_SCAN`, `NAME_SCAN`, `SOURCE_RESOURCES`, `SOURCE_SCAN`, `TOWER_LLVM_ROOT`, `TRACE_IR_CALLER`. Arguments `--emit`, `--foundation`, `--jobs`, `--target` |
| [scaffolding/tests/compiler_source_repair/run.sh](../scaffolding/tests/compiler_source_repair/run.sh) | Settings `IMPORT_SCAN`, `LITERAL_SCAN`, `LOCATION_SCAN`, `SOURCE_RESOURCES`, `SOURCE_SCAN`, `TOWER_LLVM_ROOT`, `TOWER_SYSROOT`, `TRACE_BODIES`, `TRACE_READS`. Arguments `--emit`, `--jobs`, `--sysroot` |
| [scaffolding/tests/d3d12/check_count.ps1](../scaffolding/tests/d3d12/check_count.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/tests/d3d12/check_direct.ps1](../scaffolding/tests/d3d12/check_direct.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/tests/d3d12/check_indirect.ps1](../scaffolding/tests/d3d12/check_indirect.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/tests/d3d12/check_perspective.ps1](../scaffolding/tests/d3d12/check_perspective.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/tests/d3d12/check_vertex.ps1](../scaffolding/tests/d3d12/check_vertex.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/tests/d3d12/check_words.ps1](../scaffolding/tests/d3d12/check_words.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/tests/d3d12/link_samples.ps1](../scaffolding/tests/d3d12/link_samples.ps1) | Settings `LASTEXITCODE` |
| [scaffolding/tests/d3d12/perspective.mk](../scaffolding/tests/d3d12/perspective.mk) | Settings `color`, `flags`, `recipe`, `sources`, `stages`, `tc`. Targets `$(1).spv`, `%.hlsl`, `memory_provider.obj`, `perspective.obj`, `perspective_desktop.obj`, `perspective_memory.obj`, `perspective_provider.obj`, `perspective_window.obj`, `prepare`, `shaders`, `stock`, `three_quarter`, `three_quarter/fragment.spv`, `vertex.hlsl`, `window_provider.obj`. Arguments `--emit`, `--entry`, `--foundation`, `--jobs`, `--library`, `--shader-stage`, `--target` |
| [scaffolding/tests/d3d12/prepare_direct.sh](../scaffolding/tests/d3d12/prepare_direct.sh) | Settings `TOWER_SHADER_COMPILER`. Arguments `--emit`, `--entry`, `--foundation`, `--library`, `--shader-stage`, `--target` |
| [scaffolding/tests/d3d12/prepare_indirect.sh](../scaffolding/tests/d3d12/prepare_indirect.sh) | Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/tests/d3d12/prepare_words.sh](../scaffolding/tests/d3d12/prepare_words.sh) | Settings `LD_LIBRARY_PATH`, `TOWER_SHADER_COMPILER`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--indexed-storage`, `--library`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--target` |
| [scaffolding/tests/d3d12/vertex.mk](../scaffolding/tests/d3d12/vertex.mk) | Settings `app`, `color`, `flags`, `recipe`, `sources`, `tc`, `windows`. Targets `%.hlsl`, `bound_vertex.hlsl`, `bound_vertex.spv`, `fixture`, `fixture.o`, `flat_fragment.spv`, `original.obj`, `original.obj swapped.obj restored.obj`, `prepare`, `restored.obj`, `restored.tower`, `swapped.obj`, `swapped.tower`. Arguments `--emit`, `--entry`, `--foundation`, `--jobs`, `--library`, `--shader-stage`, `--target` |
| [scaffolding/tests/metal_frame/check_indexed.sh](../scaffolding/tests/metal_frame/check_indexed.sh) | Settings `MTL_DEBUG_LAYER`, `TOWER_INDEXED_STDIN` |
| [scaffolding/tests/metal_frame/check_indexed_policy.sh](../scaffolding/tests/metal_frame/check_indexed_policy.sh) | Settings `ASAN_OPTIONS`, `SYSROOT`. Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/tests/metal_frame/check_native.sh](../scaffolding/tests/metal_frame/check_native.sh) | Settings `MTL_DEBUG_LAYER`. Arguments `-DTOWER_METAL_INDIRECT_APP` |
| [scaffolding/tests/metal_frame/check_words.sh](../scaffolding/tests/metal_frame/check_words.sh) | Settings `MTL_DEBUG_LAYER`, `TOWER_WORD_METALLIB` |
| [scaffolding/tests/metal_frame/depfile.mk](../scaffolding/tests/metal_frame/depfile.mk) | Settings `depfile_recipe`. Targets `package_depfile`, `package_depfile.o`. Arguments `--foundation`, `--jobs`, `--library`, `--link`, `--sysroot` |
| [scaffolding/tests/metal_frame/package.sh](../scaffolding/tests/metal_frame/package.sh) | Arguments `--emit`, `--foundation`, `--jobs`, `--library`, `--target` |
| [scaffolding/tests/metal_frame/prepare_indexed.sh](../scaffolding/tests/metal_frame/prepare_indexed.sh) | Settings `CROSS_LIBDIR`, `LD_LIBRARY_PATH`, `SPIRV_SDK`, `SYSROOT`. Arguments `--api`, `--emit`, `--indexed-storage`, `--jobs`, `--library`, `--link`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target` |
| [scaffolding/tests/metal_frame/prepare_words.sh](../scaffolding/tests/metal_frame/prepare_words.sh) | Settings `CROSS_LIBDIR`, `LD_LIBRARY_PATH`, `SYSROOT`. Arguments `--api`, `--emit`, `--entry`, `--foundation`, `--jobs`, `--library`, `--link`, `--providers`, `--shader-stage`, `--sysroot`, `--target` |
| [scaffolding/tests/metal_frame/static_words/check.sh](../scaffolding/tests/metal_frame/static_words/check.sh) | Settings `SYSROOT`, `TOWERC`. Arguments `--jobs`, `--library`, `--link`, `--sysroot` |
| [scaffolding/tests/metal_frame/static_words/check_apple.sh](../scaffolding/tests/metal_frame/static_words/check_apple.sh) | Settings `MTL_DEBUG_LAYER` |
| [scaffolding/tests/metal_frame/static_words/fixture.mk](../scaffolding/tests/metal_frame/static_words/fixture.mk) | Settings `controls`, `example`, `fixture`, `linker`, `rules`, `stubs`. Targets `app`, `words.metallib` |
| [scaffolding/tests/metal_frame/words.mk](../scaffolding/tests/metal_frame/words.mk) | Settings `CC`, `NM`, `apps`, `checked`, `fixture`, `indexed_header_flag`, `mac`, `objc`, `receipt`, `recipe`, `root`, `runtime_dir`, `runtime_ir`, `san`, `sdk`, `sdk_libs`, `variants`. Targets `$(apps)`, `$(apps) $(checked)`, `$(checked)`, `$(provider).asan.o`, `abi.o abi.asan.o`, `all`, `runtime.asan.o`. Arguments `-DTOWER_METAL_WORD_RECEIPT` |
| [scaffolding/tests/native_opcodes/run.sh](../scaffolding/tests/native_opcodes/run.sh) | Builds the [Tower entry](../scaffolding/tests/native_opcodes/configured/project.tower), selects the target, sysroot, runtime, ordinary and instrumented objects and exports, then links and runs the differential fixtures. |
| [scaffolding/tests/native_opcodes/configured/project.tower](../scaffolding/tests/native_opcodes/configured/project.tower) | Entry module for the native-opcode fixture. It configures one guest twice with independent `RecordOpcodes` properties and emits ordinary and retained objects plus LLVM diagnostics. |
| [scaffolding/tests/temporal_backend/build.sh](../scaffolding/tests/temporal_backend/build.sh) | Arguments `--jobs`, `--library` |
| [scaffolding/tests/temporal_lexer/build.sh](../scaffolding/tests/temporal_lexer/build.sh) | Arguments `--emit`, `--foundation`, `--jobs`, `--library` |
| [scaffolding/tests/temporal_lexer/run.sh](../scaffolding/tests/temporal_lexer/run.sh) | Arguments `--emit`, `--jobs`, `--library` |
| [scaffolding/tests/temporal_live_edits/lower_programs.sh](../scaffolding/tests/temporal_live_edits/lower_programs.sh) | CTest supplies the compiler, linker driver and fixture runner. The [Tower entry](../scaffolding/tests/temporal_live_edits/project.tower) selects the guests, outputs and link options. Two importers configure the [object build](../scaffolding/tests/temporal_live_edits/variant.tower) with independent `UseFrame` values. |
| [scaffolding/tests/native_opcodes/execution.profile](../scaffolding/tests/native_opcodes/execution.profile) | Selects the retained opcode profile in manual compiler examples. The release job uses the configured Tower entry. |
| [scaffolding/tests/watched_lexer/build.sh](../scaffolding/tests/watched_lexer/build.sh) | Settings `TOWER_LLVM_ROOT`, `TOWER_SYSROOT`. Arguments `--emit`, `--foundation`, `--jobs`, `--link`, `--sysroot` |
| [scaffolding/tests/watched_lexer/run.sh](../scaffolding/tests/watched_lexer/run.sh) | Settings `CHECK_LOAN`, `TIME_HITS`, `TOWER_SYSROOT`, `TRACE_TOKENS`. Arguments `--emit`, `--jobs`, `--library`, `--link`, `--sysroot` |
| [scaffolding/tests/webgpu/Makefile](../scaffolding/tests/webgpu/Makefile) | Settings `ATOMIC_LIBRARY`, `JOBS`, `LOCATION`, `SDK`, `SYSROOT`, `VULKAN_LOADER`, `common`, `here`, `package`, `pair_dir`, `pair_local_inputs`, `pair_modules`, `pair_outputs`, `providers`, `rules`, `shader_dir`, `spv_flags`, `spv_tools`, `src`, `vk`, `vk_objects`, `web`, `web_objects`, `wgsl_flags`. Targets `$(foreach input,$(pair_local_inputs),$(eval $(abspath $(input))`, `$(foreach out,$(pair_outputs),$(eval $(out)`, `$(vk_objects)`, `$(web_objects)`, `all`, `caller.wasm`, `caller_indexed.tower`, `check-pair`, `check_pair_image`, `embed`, `indexed_vertex.tower indexed_fragment.tower`, `native_pair`, `pair`, `pair.sources.config`, `pair.vk.config`, `pair.wasm`, `pair.web.config`, `pair.web.config pair.vk.config pair.sources.config`, `vertex.spv vertex.spv.manifest fragment.spv fragment.spv.manifest`, `vertex.wgsl vertex.wgsl.manifest fragment.wgsl fragment.wgsl.manifest`, `vertex_input.tower fragment_input.tower`, `vertex_native.tower fragment_native.tower`. Arguments `--api`, `--emit`, `--foundation`, `--jobs`, `--link`, `--providers`, `--shader-asset`, `--shader-stage`, `--symbol`, `--sysroot`, `--target` |
| [scaffolding/tests/webgpu/linked_entries/Makefile](../scaffolding/tests/webgpu/linked_entries/Makefile) | Settings `JOBS`, `TOWERC`, `example`, `rules`, `sources`, `webidl_guest`. Targets `check` |

## Sourced fragments, package locks and recorded manifests

| Definition | Selections |
| --- | --- |
| Direct WebIDL guests for [Pong](../scaffolding/examples/pong/webidl_project.tower), [allocation](../scaffolding/examples/shader_compute/allocation/webidl_project.tower), [array mip](../scaffolding/examples/shader_compute/array_mip/webidl_project.tower), [indexed frame](../scaffolding/examples/shader_compute/indexed_frame/webidl_project.tower), [scene mip](../scaffolding/examples/shader_compute/scene_mip/webidl_project.tower), [storage pair](../scaffolding/examples/shader_compute/storage_pair/webidl_project.tower) and [scene planes](../scaffolding/examples/shader_compute/temporal_halo/scene_planes/webidl_project.tower) | Each executable Tower entry selects its guest and default output. The shared Tower function selects the target, provider catalog and compiler flags. The provider audit queries the executable. Array mip imports its browser and installed-level recorder together. |
| [Linked WebGPU check](../scaffolding/tests/webgpu/linked_entries/webidl_project.tower) | The executable Tower project selects `check.tower`. The Make check invokes its linked entry points through Node. The [entry selection test](../scaffolding/tests/webgpu/linked_entries/selection_check.tower) switches from a forwarding project to its imported guest and compares the result with the clean Wasm. |
| [macOS window bundle](../scaffolding/examples/macos_window/Info.plist) and [component notice](../scaffolding/examples/macos_window/COMPONENTS.txt) | The bundle selects its executable, identifier, display name, version, minimum OS and application class. Packaging copies the component notice with the native dependencies. |
| [Kernel32 imports](../scaffolding/targets/kernel32_exports.def), [D3D12 stack probe](../scaffolding/examples/shader_package/d3d12/kernelbase.def) and [Windows shader worker](../scaffolding/examples/shader_compiler_windows/worker.def) | The Windows linker consumes these export names when constructing an import library or exporting the worker entry. |
| [macOS target](../scaffolding/targets/libSystem.tbd) and Metal test stubs for [Foundation](../scaffolding/tests/metal_frame/static_words/Foundation.tbd), [Metal](../scaffolding/tests/metal_frame/static_words/Metal.tbd), [System](../scaffolding/tests/metal_frame/static_words/System.tbd) and [Objective-C](../scaffolding/tests/metal_frame/static_words/objc.tbd) | Each stub defines supported target architectures, a dynamic library install name and the symbols the cross-linker may resolve. |
| [Vulkan recorder](../scaffolding/library/graphics/vulkan/osd_checks/tower_client/recording_symbols.txt) | Supplies the symbol renames for linking the recording implementation in the Tower client check. |
| [Staged rejection list](../scaffolding/tests/semantic_invalid/staged_rejections.fixtures) and [LLVM scalar idioms](../scaffolding/tests/llvm-scalar-idioms.json) | The staged rejection harness loads each listed source and expected diagnostic into its module environment. The native, browser and Roku checks consume the scalar cases and their expected results or instructions. |
| [Playground domain](../playground/CNAME), [integrated site files](../distributions/workgroup_tile/integrated/pages-files.txt), [Metal handoff](../distributions/handoffs/metal.sha256) and [bound-vertex handoff](../distributions/handoffs/bound-vertex.sha256) | Select the published domain, the site files to reproduce in the historical distribution, and the pinned native artifacts for the two package handoffs. |
| [Vulkan build environment](../scaffolding/examples/vulkan_generated_draw/build_env) | Kit root, compiler, LLVM installation and Vulkan loader. |
| [Vulkan build inputs](../scaffolding/examples/vulkan_generated_draw/build_inputs) | Draw variant, compute/vertex/fragment exports, workgroup and interface fixtures, CPU fixture units, public runtime symbols and packet modes. |
| [Editor lock](../editors/tower/package-lock.json) and [playground lock](../playground/package-lock.json) | Exact dependency graph and package integrity for each npm project. |
| [Entity-iteration lock](../scaffolding/benchmarks/intgine/entity_iteration/unity/Packages/packages-lock.json) and [packet-codec lock](../scaffolding/benchmarks/intgine/packet_codec/unity-6000.3.10f1/packages-lock.json) | Resolved Unity package versions, dependency sources and transitive edges. |
| [Count](../scaffolding/tests/d3d12/count_package/count.dxil.manifest), [perspective vertex](../scaffolding/tests/d3d12/perspective_dxil/vertex.dxil.manifest) and [perspective fragment](../scaffolding/tests/d3d12/perspective_dxil/fragment.dxil.manifest) | Recorded target/provider, shader profile and stage, entry point, resource interface and specialization for the fixture. |
| [Compute WebGPU](../scaffolding/examples/shader_compute/webgpu/SHA256SUMS), [fragment WebGPU](../scaffolding/examples/shader_fragment/webgpu/SHA256SUMS) and [D3D12 perspective](../scaffolding/tests/d3d12/perspective_dxil/SHA256SUMS) | Pin the source and packaged shader artifacts used to reproduce these fixtures. |

## Proof and row checks

The root CMake project includes the proof and row checks. Some proof checks depend on local Lean tooling.

| File | Choices outside Tower |
| --- | --- |
| [TowerProofTests.cmake](../cmake/TowerProofTests.cmake) | Compiles the proof checker and exporters using the compiler target, selects example, ownership and invalid inputs, links runtime and proof dependencies, registers native tests and gates optional Lean checks. Passes the guarded-transfer array entry through native and Lean paths. |
| [TowerProofReject.cmake](../cmake/TowerProofReject.cmake) | Substitutes the invalid input and checks the tool’s rejection status, location and diagnostic. |
| [TowerRowTests.cmake](../cmake/TowerRowTests.cmake) | Selects the row pool test and checked and raw benchmarks, POSIX guest runtime, Linux work unit, threads and dynamic loading libraries, work entry export, optional sanitizer map and default build membership. |
| [TowerLeanReplay.cmake](../cmake/TowerLeanReplay.cmake) | Selects checker inputs, replay limits and worker count, validates the math library and arena files and chooses the extraction directory. |
| [TowerLeanSuccessor.cmake](../cmake/TowerLeanSuccessor.cmake) | Chooses the successor theorem inputs, generated Lean file, exporter and checker runs, mutations, missing theorem check and oracle. |
| [TowerLeanAudit.cmake](../cmake/TowerLeanAudit.cmake) | Selects theorem-specific input and export paths, proof and mutation checks, heap and ownership cases including the array entry and caller initialization in reused storage, compilation arguments and axiom checks. |

## Temporal slice experiments

The following scripts define local experiment builds and comparison runs. Their presence here does not imply CI coverage.

| File | Choices outside Tower |
| --- | --- |
| [build.sh](../scaffolding/tests/temporal_slice/build.sh) | Private x64 compiler unit list and pin, foundation and bedrock, linked LLVM IR, O1 and scalarization, native lowering, tracing, runtime selection, optional inline hooks, linked compiler objects, archives, LLVM 19, dynamic loading and exports. |
| [compiler-unit.sh](../scaffolding/tests/temporal_slice/compiler-unit.sh) | Private compiler rebuild using UTF-8 variants and replay mutations, object and executable linking and control products. |
| [ordinary.sh](../scaffolding/tests/temporal_slice/ordinary.sh) | Uninstrumented compiler and dynamic guest from the same pre-instrumentation units, runtime symbol selection and host exports. |
| [record_guest.sh](../scaffolding/tests/temporal_slice/record_guest.sh) | Guest and corpus supplied by the caller, ordinary and instrumented builds, transform settings, runtime, fresh native oracle and output paths. |
| [aggregates.sh](../scaffolding/tests/temporal_slice/aggregates.sh) | Aggregate guest, words corpus and comparison cases through the shared builder. |
| [arrays.sh](../scaffolding/tests/temporal_slice/arrays.sh) | Array guest and words corpus through the same builder. |
| [schedules.sh](../scaffolding/tests/temporal_slice/schedules.sh) | Window guest and schedules corpus. |
| [searches.sh](../scaffolding/tests/temporal_slice/searches.sh) | Search guest, words corpus, refusal and search controls. |
| [window.sh](../scaffolding/tests/temporal_slice/window.sh) | Window guest and window corpus, baseline and replay outputs. |
| [words.sh](../scaffolding/tests/temporal_slice/words.sh) | Binary word guest, tracing pass, ordinary control and oracle comparison. |
| [probes.sh](../scaffolding/tests/temporal_slice/probes.sh) | Wraparound probe, uninstrumented control and transformation pipeline. |
| [run.sh](../scaffolding/tests/temporal_slice/run.sh) | Named source families, batching, ordinary compiler jobs, output directory and timing. |
| [composition.sh](../scaffolding/tests/temporal_slice/composition.sh) | Exhaustive combinations, compiler optimization mode and refusal checks. |
| [diagnostics.sh](../scaffolding/tests/temporal_slice/diagnostics.sh) | String edits, accepted and changed inputs, cold controls and optional paired worker. |
| [held-out.sh](../scaffolding/tests/temporal_slice/held-out.sh) | Training and test split, fixed and refusal-driven histories and rejection controls. |
| [imports.sh](../scaffolding/tests/temporal_slice/imports.sh) | Imported dependency edits, project roots, raw products and per-project ordinary controls. |
| [mixed.sh](../scaffolding/tests/temporal_slice/mixed.sh) | Alternating source shapes in one serial session. |
| [native.sh](../scaffolding/tests/temporal_slice/native.sh) | Repaired Foundation output compiled by the ordinary optimized backend. |
| [objects.sh](../scaffolding/tests/temporal_slice/objects.sh) | Instrumented native object production, cold controls, incorrect oracle and output publication check. |
| [online.sh](../scaffolding/tests/temporal_slice/online.sh) | Recording on committed misses and independent oracle selection. |
| [operands.sh](../scaffolding/tests/temporal_slice/operands.sh) | Memory audit, source families, independent compiler invocations and timing. |
| [page-filter.sh](../scaffolding/tests/temporal_slice/page-filter.sh) | Recording filter comparison with fixed guest, sources and repair options. |
| [paired.sh](../scaffolding/tests/temporal_slice/paired.sh) | x64 ordinary source and repaired Foundation comparison under the same compiler. |
| [paths.sh](../scaffolding/tests/temporal_slice/paths.sh) | Held-out initial sources and proposal path selection for decimal inputs. |
| [prefixes.sh](../scaffolding/tests/temporal_slice/prefixes.sh) | Separate and combined byte-loop edits, ordinary controls and optimization choice. |
| [resize.sh](../scaffolding/tests/temporal_slice/resize.sh) | Complete generated stream, independent ordinary results and parallelism. |
| [splices.sh](../scaffolding/tests/temporal_slice/splices.sh) | Full-image and byte-edit modes on one composition corpus. |
| [sweep.sh](../scaffolding/tests/temporal_slice/sweep.sh) | Proposal count and size, refusal handling and separate ordinary compiler runs. |
