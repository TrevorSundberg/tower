# Platform target matrix

Runs on Debian 12 x86-64 at source revision `23a8667675aa86378095b67ce3bb299f0c475b65` unless a different revision is listed. Each result covers the named check only. Cross-linking or emulated execution does not qualify a compiler installation on another OS or CPU. See also the [native installation requirements](bootstrap-distribution.md#native-build-and-package-checks) and [CI platform inventory](ci/platform-checks.md).

| Target | Check | Runner | Result |
| --- | --- | --- | --- |
| Linux x64 | Relocated development compiler: interpret, object emission, library link, execution, successor rebuild | x86-64, LLVM 19.1.7 installed | Pass |
| Linux x64 | Build `runtime_bind.tower` on `87fc2c4ae` with the earlier public package `3578f533` | Debian 12, LLVM 19.1.7 | Fail. The compiler rejected `expected_before` at `scaffolding/tower.tower:21`. |
| Linux x64 | [Install package `6c0d137c` and build successors](#linux-x64-installer-and-successor) on `87fc2c4ae` | Debian 12, LLVM 19.1.7 | Pass. All 165 members verified, 21 development checks passed and three clean builds matched across all 164 output files. |
| Linux x64 | Relocate the offline package built using `6c0d137c` on `87fc2c4ae` | Debian 12 host, restricted verifier tool path | Pass. All 223 checksums and 24 offline checks passed. The successor build used host development tools. |
| Linux x64 | Development archive on the package-only tool path | Strict `verify_compiler` on x86-64 | Fail at `link`: `Cannot find tool: clang`. On the minimal offline Debian guest this archive exits 127 at startup because it requires system LLVM. |
| Linux x64 | `package_bootstrap --offline-debian12`, including direct object linking | Offline Debian 12 x64 QEMU system guest, UID 1001 | Pass. All 205 payload checksums and 24 compiler checks passed after relocation. Removing `crti.o` made the direct link fail. [Reproduction](#offline-linux-x64-compiler-candidate) |
| Linux x64 | Relocated candidate with packaged LLVM, Clang and host SDK, 21 strict verifier checks | Offline x86-64 QEMU system guest, Debian 12 glibc, unprivileged user | Pass on the candidate described below. Separate development archive tested above. |
| Linux x64 | Invoke the relocated candidate by absolute path with an empty tool search directory | Offline Debian 12 x64 QEMU guest, UID 1001 | Pass on base `bb1066c48` with bundled Clang discovery. The memory example printed `5, 84, 42`. An explicit `--cc clang` searched the caller's PATH and failed as expected. |
| Linux ARM64 | Raw and optimized hosted ELF (Tower and LLD); `examples/memory.tower` compiled by the installed x64 compiler | QEMU user 7.2.22, Debian AArch64 sysroot | Pass under emulation; native run not performed |
| Wasm / WASI | Parser, semantic and graph/fast trials in `check_core wasi` | WASI SDK 34, Node with `scaffolding/tests/host-wasi.mjs` | Pass |
| Wasm / browser and WASI | [Linux self-build and CMake](../bootstrap/README.md#check-the-wasm-runtimes) on base `a04502f00`, nine matrix examples and `number_literals` with deterministic numeric semantics | Chromium 159 via `executeWasm`, Node 22.23.5 via `host-wasi.mjs` | Pass. All ten modules per target matched byte for byte across builders and produced the expected output. An allocator edit in a private checkout reached both targets. |
| Wasm / WASI | Run the CLI's `--target wasm32-wasi` output for `examples/memory.tower` and `examples/templates.tower` as WASI commands | Tower WASI host and Node 22.23.5 Preview 1 | Pass with the command runtime on base `5ec2b7b28`. The earlier development archive failed to instantiate. |
| Wasm / browser | Full desktop and mobile release suite | Locked Playwright Chromium, RTX 5060 Ti | Pass on tree `2a232032f5a59621501036a27a0bf77a33b343a8` (base `6b18ce88a`): 215 passed, two skipped; all 233 deployed assets verified |
| Windows x64 | Relocated compiler interprets nine examples, builds their PEs with Windows Clang and executes them | Windows Server 2022 x64 kernel, QEMU TCG | Pass. The standard user ran with only the installed kit on PATH. All 18 outputs matched exactly. [Guest setup](#windows-server-x64-guest) |
| Windows x64 | Example test companions, test discovery and the packaged driver suite | Same Windows Server guest | Pass. All 34 tests in the 16 companions passed. The discovery entry found both expected tests, and the driver suite exited zero. |
| Windows x64 | Installed compiler on physical Windows hardware or the documented `windows-2025` runner | Native x64 hardware / Windows Server 2025 | Not run here |
| Windows x64 | Relocated Windows compiler interprets nine examples, compiles them with Windows Clang and runs each PE | Debian 12, Wine 8.0 x64 | Pass on the [Windows compiler build below](#windows-x64-compiler-under-wine). All 18 outputs matched the example oracles byte for byte. |
| Windows x64 | Installed compiler runs the example test companions | Debian 12, Wine 8.0 x64 | Pass for 34 tests in the 16 files listed below. An independent Linux x64 compiler returned the same counts. |
| Windows x64 → Linux ARM64 | Installed Windows compiler builds all nine example ELFs with Windows Clang | Wine 8.0 x64 for compilation, QEMU user 7.2.22 for execution | Pass. All nine ARM64 programs exited zero and matched the example oracles. |
| Windows x64 | Seven emitted PE executables, including raw and optimized CLI links | Debian 12, Wine 8.0 x64 | Pass on tree `0a68d61df8a113ee3409e98a5896a780d448ac85` (`b1e14199d`). Covers memory, foreign-library linking, browser exports, callbacks and the 64 KiB stack probe. |
| macOS x64 / arm64 | Installed compiler, Mach-O execution and Cocoa examples | Native Intel / Apple silicon | Not run here |

## Standalone Intgine

The [platforms target](../scaffolding/benchmarks/intgine/standalone/README.md#run-from-the-tower-entry)
ran locally on base `20358daeb`. Each tested target matched 4,921 arithmetic
lines. Serial and partitioned programs ran the same 13 spring scenes and
seven additional 128-tick inputs. All 20 inputs, 240 streams of frames
or per-tick hashes and six arithmetic outputs matched the .NET 8 fixture.

| Target | Runner | ABI contract | Serial scenes | Worker widths 1, 2 and 4 |
| --- | --- | --- | --- | --- |
| Linux x64 | Debian x86-64 | Pass | 20 passed | 20 passed |
| Linux ARM64 | QEMU user 7.2.22 | Pass | 20 passed | 20 passed |
| Windows x64 | Wine 8.0 | Pass | 20 passed | 20 passed |
| Wasm browser | Chromium 159.0.8154.6 | Pass | 20 passed | 20 portable and 1 threaded passed |
| Wasm WASI | TowerWASI on Node 22.23.5 | Pass | 20 passed | 20 portable and 1 threaded passed |
| Wasm WASI | Wasmtime 52.0.1 on base `f00e94ccd` | Pass | 20 passed | 20 portable passed, threads not run |
| macOS x64 | Darling v0.1.20260608 in a four-vCPU Linux x64 guest | Pass | 20 passed | 20 passed |
| macOS ARM64 | Linked all four programs. Installed Darling loader has no ARM64 slice | Not run | Not run | Not run |
| Native macOS x64 and ARM64 | Apple hardware | Not run | Not run | Not run |

Jenkins requires all four Windows PE links and reports an execution skip
on hosts without Wine. Jenkins runs both Wasm targets with the Playground
hosts. Wasmtime was a separate local check. The portable pool dispatches
all ranges on the caller. Chromium and Node also ran the same shared-memory
WASI reactor on 65,535 bodies. Both matched all 128 tick hashes and passed
the [four-thread state check](../scaffolding/benchmarks/intgine/standalone/worker_handoff.tower).
Jenkins also requires all eight Mach-O links. The separate Darling run
checked four distinct workers on the 16,385 and 65,535 body inputs and
compared 61 files with the host, including the 20 shared inputs.
The separate Windows
.NET P/Invoke check used `e7c23a182`. Native Windows and physical ARM64 remain
untested here. These fixtures cover the standalone spring scene only.

## Intgine prediction scene and boundary

The Release driver from `19f9ed385` and LLVM 19 compiled both guests.
Each pass compares the complete binary stdout of every case with the
existing [prediction harness](../scaffolding/benchmarks/intgine/prediction/README.md#run-the-three-guests-from-tower).
The seven scene references came from .NET 9.0.321. The four boundary
references check the cap and a missing second byte.

| Target | Runner | Scene | Boundary |
| --- | --- | --- | --- |
| Linux x64 | Native ELF | 7 passed | 4 passed |
| Linux ARM64 | QEMU user, Debian ARM64 sysroot | 7 passed | 4 passed |
| Windows x64 | Wine 8.0, private 64-bit prefix | 7 passed | 4 passed |
| Wasm browser | Chromium 159.0.8154.6, Playground `executeWasm` | 7 passed | 4 passed |
| Wasm WASI | Wasmtime 52.0.1 | 7 passed | 4 passed |
| macOS x64 and ARM64 | No run for these guests | Not run | Not run |

The Jenkins language check runs the Tower entry on both Linux targets.
The other runs used the [example compiler targets](#example-execution-by-target).
Chromium supplied a synchronous byte reader to preserve negative impulses
and embedded zeros. Its platform imports captured stdout and stderr
separately. The largest comparison covered all 8,704 bytes of the 64-tick
scene. These runs exercise fresh guest output. Retained edits are a
separate check on the Linux x64 host.

## Intgine prediction effects

On Linux x64 with the Release driver built from `3941acf4f` and LLVM 19,
I compiled [effects.tower](../scaffolding/benchmarks/intgine/prediction/effects.tower)
with SHA-256 `be883fb8bfe7d1561e3fcb8a5c8035822c6f9bf116752c8cf9a4121ba40535b8`.
Each pass covers all three [inputs and expected outputs](../scaffolding/benchmarks/intgine/prediction/README.md#check-effect-order-and-destinations),
once merged and once with stdout and stderr captured separately.

| Target | Runner | Result |
| --- | --- | --- |
| Linux x64 | Native ELF | Pass |
| Linux ARM64 | QEMU user 7.2.22 with `/usr/aarch64-linux-gnu` | Pass |
| Windows x64 | Wine 8.0, private 64-bit prefix | Pass |
| Wasm browser | Chromium 159.0.8154.6 through Playground `executeWasm` | Pass |
| Wasm WASI | Wasmtime 52.0.1 | Pass |
| macOS x64 and ARM64 | No run for this fixture | Not run |

The Jenkins language stage uses the Tower project for both Linux targets.
For the other runs I used the [example compiler targets](#example-execution-by-target)
below. Wine and Wasmtime inherited the redirected file descriptors.
In Chromium I supplied each byte through `stdin`, checked the default output
and ran a separate instance with `platformImports` recording each stream.

## Floating-point conversion modes

On base `e0af72383`, compiled the [width checks](../scaffolding/tests/float_width_conversion_test.tower)
with a fresh Release Linux x64 compiler and LLVM 19.1.7. Each cell ran
the linked executable and checked that it printed `42` and exited normally.
On all five targets the default and explicit native executables also
matched byte for byte.

| Target | Runner | Default | Native | Deterministic |
| --- | --- | --- | --- | --- |
| `x86_64-pc-linux-gnu` | Debian 12 | Pass | Pass | Pass |
| `aarch64-unknown-linux-gnu` | QEMU user 7.2.22 | Pass | Pass | Pass |
| `x86_64-pc-windows-msvc` | Wine 8.0 | Pass | Pass | Pass |
| `wasm32-unknown-unknown` | Chromium 159, Playground `executeWasm` | Pass | Pass | Pass |
| `wasm32-wasi` | Node 22.23.5, `scaffolding/tests/host-wasi.mjs` | Pass | Pass | Pass |
| macOS x64 and ARM64 | Native hardware | Not run | Not run | Not run |

To reproduce, copy `float_width_conversion.tower` and
`float_width_conversion_test.tower` from `scaffolding/tests` to a new
directory. Save this entry beside them.

```tower
import tower;
import float_width_conversion_test;

check_float_widening();
check_float_narrowing();
check_nan_conversions(false);
print(42);
```

Build with `tower entry.tower --target TARGET -o OUTPUT`, then add
`--numeric-semantics native`. For `--numeric-semantics deterministic`,
change the argument to `true` to require canonical NaNs. Use
`--sysroot /usr/aarch64-linux-gnu` for ARM64. The [execution commands](#example-execution-by-target)
below also apply here. Both modes require staged conversions to
canonicalize and negation to toggle only the sign bit.

## Example execution by target

The relocated Linux x64 package from `76657819d549a0897b4129ca5f793ebaa14c8d28` compiled each of these sources from `scaffolding/examples/` with an empty directory as its tool search path. Each Pass records a successful run of the emitted program and an exact stdout match, including the final newline. The values in the second column each occupy one line.

| Example | Expected stdout | Linux x64 | Linux ARM64 (QEMU) | Windows x64 (Wine) | Windows x64 (Server 2022 guest) | Wasm (Chromium) | Wasm (WASI) | macOS x64 (Darling) | macOS ARM64 (Darling) | Native macOS x64 | Native macOS ARM64 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| collections | 30, 20, 10, 10, 20, 30 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |
| execution | 15, 16 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |
| functions | 720, 721 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |
| increment | 5, 6, 7, 7, 9 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |
| inference | 42, true, 43, 42 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |
| match | 10, 20, 20, 30 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |
| memory | 5, 84, 42 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |
| structs | 42, 22, 7 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |
| templates | 20, 10 | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Pass | Not run | Not run |

The package SHA-256 was `fca38f8bcc962d8afc539fb63bdf689a49cd3f36923b60a49d619565cf8303f6`. On Debian 12, invoke its installed `towerc` by absolute path with `env -i PATH=/path/to/empty`, the source, the flags below and `-o OUTPUT`. Sources were copied outside the checkout so the compiler resolved its libraries from the relocated package.

| Column | Compiler flags | How the emitted program ran |
| --- | --- | --- |
| Linux x64 | Host defaults | Execute the ELF directly. |
| Linux ARM64 | `--target aarch64-unknown-linux-gnu --sysroot /usr/aarch64-linux-gnu` | `qemu-aarch64 -L /usr/aarch64-linux-gnu OUTPUT` (7.2.22). |
| Windows x64 (Wine) | `--target x86_64-pc-windows-msvc` | `wine64 OUTPUT.exe` in a private 64-bit Wine 8.0 prefix. |
| Windows x64 (Server 2022 guest) | Same Linux-built PEs as the Wine column | A standard local user executed all nine files directly on Windows Server 2022. |
| Wasm (Chromium) | `--target wasm32-unknown-unknown` | Playwright Chromium 159.0.8154.6 loaded each module through `executeWasm` in `playground/src/llvm-host.mjs`. The host returned `done` and the expected output. |
| Wasm (WASI) | `--target wasm32-wasi` | `node scaffolding/tests/host-wasi.mjs OUTPUT.wasm` with Node 22.23.5. |
| macOS x64 (Darling) | `--target x86_64-apple-macos11` | UID 1001 ran each Mach-O with `darling shell /Volumes/SystemRoot/fixtures/NAME` in a network-isolated x64 Linux VM with Ubuntu 24.04.5 user space. [Darling v0.1.20260608](https://github.com/darlinghq/darling/releases/tag/v0.1.20260608) |
| macOS ARM64 (Darling) | `--target arm64-apple-macos11` | The same command ran as UID 1001 in an offline AArch64 VM using QEMU 7.2.22, Linux 6.1.0-58-cloud-arm64 and Ubuntu Base 24.04.5. The ARM64 launcher, server and loader were built from the source matching the universal Darling libraries. [Darling build 47161598289](https://github.com/darlinghq/darling/actions/runs/47161598289) |

For an independent Linux ARM64 control, the same nine ELF files also ran in a fresh full-system QEMU guest with that kernel and Ubuntu user space. Each process exited zero and its stdout matched the expected file.

Jenkins also exercises the `collections` example in its existing `--target-packs` stage. The stage links it against the packaged ARM64 ELF and Windows x64 PE runtimes with LLD, executes it on each available runner and checks all six output lines. An unavailable runner produces an explicit skip.

## Mach-O linker execution

The Linux handoff built from tree `c382986c91ee541823ae994bce934d5745556d04` also ran under the corresponding x64 and ARM64 Darling guests. The runner verified the archive and its member manifest, then executed each image as an ordinary user. Every cell below includes separate raw and optimized executables.

| Mach-O target | LLD reference | Tower linker | Compiler CLI |
| --- | --- | --- | --- |
| x86-64 | Both passed | Both passed | Both passed |
| ARM64 | Both passed | Both passed | Both passed |

The fixture exercises archive linking, a callback, a 64 KiB stack allocation and stack unwinding. All 12 programs exited zero and printed three lines, `3`, `Tower Mach-O execution passed` and `42`. The native macOS installation rows above still require Apple hosts.

## Windows x64 compiler under Wine

The Linux bootstrap on base `1d7bdacd0` emitted the Windows compiler objects for `x86_64-pc-windows-msvc`. The LLVM backend used the target lists from the Windows LLVM 19.1.7 SDK. They match the AArch64, ARM and X86 initializers exported by its `LLVM-C.dll`. Using Debian's target lists with that DLL left 89 unresolved initializers. The installed Windows package produced runnable Windows x64 and Linux ARM64 examples. [LLVM 19.1.7 SDKs](https://github.com/llvm/llvm-project/releases/tag/llvmorg-19.1.7)

Generate the native build with `playground/scripts/build-native.sh --configure-only -DTOWER_UTILITIES_TARGET=x86_64-pc-windows-msvc`. Build the object inputs listed by `ninja -t query towerc`, the compiler memory archive and the Windows x64 runtime resource in that build directory. Run the build's `tower-foreign --llvm-targets /path/to/windows-sdk/include/llvm/Config tower_backend_native_targets.tower` there and rebuild `tower-backend-native.o`. Link the objects and archive with LLD 19, the Windows `LLVM-C.lib`, `kernel32.lib`, `msvcrt.lib`, `ucrt.lib`, `vcruntime.lib` and `oldnames.lib`. Use `/subsystem:console /entry:mainCRTStartup /export:work_windows_entry /export:backend_windows_entry`. The two exports allow the compiler to start its worker threads with the default job count.

Install `towerc.exe` with its generated `share/tower` directory, `clang.exe`, `LLVM-C.dll` and the LLVM distribution's Visual C++ runtime DLLs. Put that directory on the Windows tool path. From a separate project directory, run the following for each of the nine examples and compare both files with the expected bytes from the example table.

```bat
towerc.exe memory.tower --interpret > interpreted.out
towerc.exe memory.tower -o memory.exe
memory.exe > compiled.out
```

The test installation and project both used paths containing spaces. The independent `scaffolding/tests/distribution_program.tower` fixture produced exactly `34 32 0A` through both paths. The tested compiler's SHA-256 was `70fa6ff8b8d52bce7105482d7f5d2db79967e3a5173cc37513e0d94295104d8c`.

For the ARM64 run, restore that Windows installation into a fresh prefix and put its directory on the Windows tool path. Copy Debian's AArch64 `Scrt1.o`, `crti.o`, `crtn.o` and `libc.so.6` from `/usr/aarch64-linux-gnu/lib` into `C:\SDK\lib`. From the example project run `towerc.exe memory.tower --target aarch64-unknown-linux-gnu --sysroot C:\SDK -o memory-aarch64`. On the Linux runner give the ELF execute permission and run `qemu-aarch64 -L /usr/aarch64-linux-gnu ./memory-aarch64`. Repeat for each example in the table above. All nine ELF headers identified AArch64.

For the example tests, restore the `scaffolding` directory from `1d7bdacd0`. From that directory run `towerc.exe --test examples/PATH_test.tower --test-details` for each path below. Files in the final row also need `--foundation foundation.tower` to resolve the source tree's graphics library.

| Companion paths relative to `examples/`, omitting `_test.tower` | Passing tests |
| --- | ---: |
| `increment`, `memory`, `tests/score` | 3 |
| `mandelbrot/fractal`, `mandelbrot/layout` | 3 |
| `pong/game`, `pong/platform_session`, `pong/scene` | 14 |
| `shader_compute/atlas_mip/reduction`, `shader_compute/seed_propagation/propagate`, `shader_compute/temporal_halo/history/acceptance`, `shader_package/color/columns` | 9 |
| `shader_compute/grid/cpu_dispatch`, `vulkan_generated_draw/minimize_report`, `vulkan_generated_draw/transition_report`, `vulkan_generated_draw/vsync_report` | 5 |

The three report companions exercise presentation state logic. The seven fast-graph examples use the Playground test host. The array-mip edit program consumes two Vulkan captures. Those eight fixtures have separate runner requirements.

## Windows Server x64 guest

The offline guest used Windows Server 2022 Standard Evaluation (Server Core), build `10.0.20348.587`. QEMU 7.2.22 emulated one Westmere x64 CPU on Debian 12 with 4 GiB of RAM and no network adapter. The installation ISO had SHA-256 `3e4fa6d8507b554856fc9ca6079cc402df11a8b79344871669f0251535255325`. [Microsoft evaluation media](https://www.microsoft.com/en-us/evalcenter/download-windows-server-2022)

All 151 installed files matched the input kit. Windows resolved both `towerc.exe` and `clang.exe` from the user installation. Each of the nine PEs built there was byte-identical to its counterpart built with the same kit under Wine. The distribution fixture produced `42\n` through both execution paths. Two independent object emissions for that fixture also matched, with SHA-256 `3512540c5886edf2277aacf8c3c42458212ee3678fcaa2a574048e2c083cd2d2`. An explicit missing `--cc` returned exit code 1 and named the missing tool.

To repeat the compiler checks, sign in with a standard local account. Copy the Windows compiler kit described above into `%LOCALAPPDATA%\Tower Platform Check\Tower Kit`. Populate the sibling `Tower Project` directory with the contents of `scaffolding/` at `1d7bdacd0`. The memory companion imports `tests/raw_memory_cases/results.tower` from that tree. Start a fresh command prompt and run the following for each example in the table.

```bat
cd /d "%LOCALAPPDATA%\Tower Platform Check\Tower Project"
set "PATH=%LOCALAPPDATA%\Tower Platform Check\Tower Kit"
towerc.exe examples\memory.tower --interpret > memory.interpreted
towerc.exe examples\memory.tower -o memory.exe
memory.exe > memory.compiled
```

Check each exit code and compare the two output files byte for byte with the example's expected lines, including the final LF. Run the 16 companion files with the flags listed in the Wine section. To reproduce the Windows Server column, copy the nine PEs emitted by the Linux package into the guest and check their outputs against the same files.

## Windows x64 native compiler

`bootstrap/windows-x64` holds a Windows x64 compiler with its resources and a Tower-generated
`lib/kernel32.lib`. It runs on Windows 10 1803 or later and needs no Docker, WSL or Linux host.
It loads `LLVM-C.dll` from LLVM 19.1.1, which `playground/scripts/install_windows_llvm.ps1` installs
from the conda-forge packages pinned in `bootstrap/windows-x64/llvm.json`. The script checks the
SHA-256 of every archive and of every extracted file, and needs no installer or administrator rights.
The official LLVM 19 Windows release is built for AArch64, ARM and X86 only, so its `LLVM-C.dll` and
`clang.exe` cannot produce wasm32. conda-forge's build has every target, and 19.1.1 is the LLVM of the
Ubuntu 24.04 image, so Windows and Linux emit the same bytes.

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File playground\scripts\install_windows_llvm.ps1 "%LOCALAPPDATA%\Tower\llvm-19.1.1"
set "PATH=%LOCALAPPDATA%\Tower\llvm-19.1.1\bin;%PATH%"
bootstrap\windows-x64\tower.exe scaffolding\tests\distribution_program.tower --interpret
bootstrap\windows-x64\tower.exe scaffolding\tests\distribution_program.tower -o example.exe
example.exe
```

Both print `34 32 0A`, as do the program built with `--target wasm32-wasi` under wasmtime and the
`--target wasm32-unknown-unknown` module in Node. Tower programs that call kernel32 functions beyond
the runtime's ten imports link with `--link bootstrap\windows-x64\lib\kernel32.lib`. The library lists
the 1,697 export names of Windows 11's `kernel32.dll` from `scaffolding/targets/kernel32_exports.def`,
so no Windows SDK is needed. The SDK's own import libraries also work with `--link`.

To rebuild the compiler natively, start its part of [the check](ci/check.md) in Git Bash:

```sh
sh .githooks/check compiler/
```

It needs nothing but Git. LLVM is installed if it is missing. Tower's own linker takes the functions
that a program calls from the DLLs of Windows, so neither Visual C++ nor a Windows SDK is involved.
The new compiler with its `share` and `lib` folders is then in `build/compiler` of the check's folder.
The rows are in [area_compiler.tower](../scaffolding/check/area_compiler.tower). The first Windows
compiler, before any Windows predecessor existed, came from the CMake cross build described under
[Windows x64 compiler under Wine](#windows-x64-compiler-under-wine), with the registry generated from
conda-forge's `include/llvm/Config`.

On Windows 11 Pro 10.0.26200 the following held for the tree that the pin records:

| Check | Result |
| --- | --- |
| Interpreter, PE, WASI and wasm32 outputs of `distribution_program.tower` | `34 32 0A` each |
| Three object emissions | identical |
| Self-build from the predecessor, then from each result | generations two and three identical |
| Linked from the CMake objects cross-built on Linux with Ubuntu's LLVM 19.1.1 | identical executable |
| `share/tower` against `build_linux_x64.sh` of the same tree | identical, without the two Linux script archives |
| 39 wasm32, WASI and COFF outputs of eight examples and three libraries against the Linux compiler | identical |
| The 16 example companions listed for Wine | 34 tests passed |
| `tests/js_bridge` checks built with the pin, run in Node 26 (ES module, CommonJS, fibers) | passed |

## Reproduce the Linux checks

### Linux x64 installer and successor

Follow the [install instructions](install.md#development-compiler-for-grammar-diagnostics).
From the repository root, compile the first native build input against the
checkout's grammar, then build the compiler twice in fresh directories.
The older installer can run the sample program but its compiler fails at the
first command that reads the checkout's grammar.

```sh
compiler="$HOME/.local/Tower Dev 6c0d137c/linux-x64/tower"
out=$(mktemp -d)
export PATH="/usr/lib/llvm-19/bin:$PATH"
export TOWER_BUILD_JOBS=8 TOWER_LLVM_ROOT=/usr/lib/llvm-19 TOWER_SYSROOT=/
"$compiler" scaffolding/host/runtime_bind.tower \
  --bedrock scaffolding/bedrock.tower --foundation scaffolding/foundation.tower \
  --library --target x86_64-pc-linux-gnu -o "$out/runtime-bind.o"
TOWER_BOOTSTRAP_COMPILER="$compiler" bash playground/scripts/build_linux_x64.sh "$out/first"
TOWER_BOOTSTRAP_COMPILER="$out/first/tower" bash playground/scripts/build_linux_x64.sh "$out/second"
diff -qr "$out/first" "$out/second"
```

At `87fc2c4ae` the successor executable had SHA-256
`10e3c8800fd4d6b762fc8a798b14dbb36821b720a169e8bc26f87385b8fbc008`.
The same files resulted when the first build used the relocated
`--offline-debian12` package of the native compiler built with the installed
bootstrap. The offline verifier ran on this host. The separate guest checks
below cover deployment without a development toolchain.

### Earlier development archive and ARM64

The development archive `build/agent-bootstrap-linux-x64.tar.gz` has SHA-256 `61c961fa66b8fe3c786b8001c4b11c5212109f18e805cf7584c0b5a7a34b138c`. All 143 entries in `linux-x64/SHA256SUMS` verified after installation in `/tmp/Tower Installed x64`. The installed `towerc` and its clean successor both hash to `14439874be8faf81531bee40d35e558cb5e34c04ffe4bd455ef4d505b19d0c46`. This executable needs system `libLLVM.so.19.1`.

From the checkout, with `verify_compiler` built as described in the installation guide and new output directories:

```sh
root='/tmp/Tower Installed x64'
compiler="$root/linux-x64/towerc"
export PATH="/usr/lib/llvm-19/bin:$PATH"
build/tools/bin/verify_compiler "$compiler" "$PWD/scaffolding/tests" "$root/development" development
TOWER_BOOTSTRAP_COMPILER="$compiler" TOWER_BUILD_JOBS=4 bash playground/scripts/build_linux_x64.sh "$root/successor"
cmp "$compiler" "$root/successor/towerc"
# Separate strict verdict: no development tools on the child PATH.
build/tools/bin/verify_compiler "$compiler" "$PWD/scaffolding/tests" "$root/restricted"
```

For ARM64, verify the hosted-ELF archive's adjacent checksum before extracting it. In its `arm64/` directory check `REVISION`, `ARCH` and `sha256sum -c SHA256SUMS`. For each of `tower-raw`, `tower-optimized`, `reference-raw` and `reference-optimized`, set the user execute bit as the native consumer does, then run `TOWER_HOSTED_CHECK=environment qemu-aarch64 -L /usr/aarch64-linux-gnu ./IMAGE hosted`. All four exited zero and printed the two expected lines from `playground/scripts/check-hosted-elf.sh`: the hosted libc/unwind/dynamic-export check and the finalizer-order check.

```sh
"$compiler" scaffolding/examples/memory.tower --target aarch64-unknown-linux-gnu --sysroot /usr/aarch64-linux-gnu -o "$root/memory-arm64"
qemu-aarch64 -L /usr/aarch64-linux-gnu "$root/memory-arm64" > "$root/memory.stdout"
diff -u scaffolding/examples/memory.expected "$root/memory.stdout"
```

## Offline Linux x64 compiler candidate

On Debian 12 amd64, install Clang 19, the LLVM 19 development packages, libc6-dev and patchelf. From the repository root, build an offline package into a new directory and run its acceptance checks:

```sh
bash playground/scripts/build-native.sh
tools=$(bash playground/scripts/build-bootstrap.sh --tools package_bootstrap)
package="$PWD/build/offline-debian12"
"$tools/package_bootstrap" --offline-debian12 "$PWD/build/native/tower" \
  "$PWD/bootstrap/linux-x64/tower" "$PWD" "$package" 'bash playground/scripts/build-native.sh'
(cd "$package/linux-x64" && sha256sum --check --quiet SHA256SUMS)
tools=$(bash playground/scripts/build-bootstrap.sh --tools verify_compiler)
"$tools/verify_compiler" "$package/linux-x64/tower" "$PWD/scaffolding/tests" \
  "$PWD/build/offline-debian12-check" offline_debian12
```

The packager follows the ELF dependencies of Tower and Clang, copies the Debian package notices and records the installed versions. The host SDK includes the startup objects for both source compilation and `--link-executable`. The guest provides the x86-64 glibc loader, libc, libdl and libm. The Jenkins native lane exercises this profile on compatible Debian executors and reports it as unrun on other build hosts.

On December 11, two builds using the native compiler from `9b30164a7` produced the same archive with SHA-256 `33fb571b79b97e5a4e4b0674c645450a8bca81162dabcbdada0f8973ecc8db41`. UID 1001 verified the archive and its members, moved the compiler to a path with spaces and compiled the memory example with an empty tool path. The native executable matched the expected output. The direct object link printed `42`. Removing the packaged `crti.o` produced the missing-SDK-input diagnostic and no executable.

The driver loads a packaged host SDK from `share/tower/host-sysroot` when the requested triple equals the compiler's GNU/Linux host triple. An explicit `--sysroot` takes precedence. The development package omits this directory and uses the system SDK.

For an ordinary host build such as `tower hello.tower` or `tower --run hello.tower`, the Debian 12 x64 kit links `share/tower/host-sysroot/tower-runtime.o` directly. The packager compiles it from the hosted LLVM IR once. Executable depfiles track the object. Using `--cc`, an explicit `--sysroot`, a different target triple or an external linker keeps runtime compilation from IR. Older kits without the object also use IR. A damaged object fails the link.

For `import dynamic`, the native Debian 12 compiler looks for `libLLVM.so.19.1` in the SDK first. Only the automatically selected host SDK can also use the compiler's own `lib/` directory. An explicit `--sysroot` must supply LLVM itself, even when it names the packaged SDK. The driver records the selected library in the executable's depfile and copies it beside the program.

On a minimal host, LLVM may need additional shared libraries from the kit. With `app` and `kit` set to the absolute paths of the trusted program directory and the unpacked `linux-x64` directory, run `LD_LIBRARY_PATH="$app:$kit/lib" "$app/live"`. The offline verifier checks the explicit SDK diagnostic, links with automatic selection, verifies the LLVM dependency and adjacent copy, then runs the program with that library search path.

For the Debian 12 test package, build the native compiler with `bash playground/scripts/build-native.sh` and copy `build/native/tower` and its adjacent `share` directory to a fresh prefix. Install Debian Clang 19.1.7 in `tools/clang`. Place `Scrt1.o` and `libc.so.6` from the matching Debian amd64 SDK under `share/tower/host-sysroot/usr/lib/x86_64-linux-gnu/`. These two files cover ordinary source-to-executable linking. Direct object linking also uses `crti.o` and `crtn.o`.

Collect the resolved non-glibc dependencies from `ldd` on the compiler and Clang into the package's `lib` directory, naming each file by its SONAME. With the package as the working directory, set its loader paths using `patchelf --force-rpath --set-rpath '$ORIGIN/lib' tower` and `patchelf --force-rpath --set-rpath '$ORIGIN/../lib' tools/clang`. For the original candidate, include its `tools` directory in PATH. The updated native Linux driver discovers `tools/clang` relative to the running compiler. An explicit `--cc` selects the named tool. The tested runtime baseline provided the amd64 glibc 2.36 loader, libc, libdl and libm.

Move the package to a path containing spaces in a fresh guest. The guest needs procfs for executable discovery, a writable temporary directory, and GNU env and timeout for the verifier. Run the Linux verifier with the tracked distribution fixtures as an ordinary user:

```sh
verify_compiler '/opt/Tower Candidate/tower' /fixtures /work/strict
```

The December 10 run booted Debian kernel `6.1.0-58-cloud-amd64` with QEMU 7.2.22, TCG, and `-nic none`. The verifier passed all 21 checks, including separate and foreign library execution. Three object emissions matched SHA-256 `85b8b24fce30f9b54adb0fe5ccdc92a9299b82d298cc499bf65bee00d8ebba3d`. The project journal records the controls and package identity. This candidate covers ordinary Linux x64 programs. The public installer still supplies the development package.
