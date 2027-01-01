# Tower platform checks

## Landing with one command

`sh .githooks/check --land` brings the commits of a clone into `main`. It puts them on top of the newest `main`, runs the
[complete check](check.md) on each of them, pushes, and starts again if somebody was faster. A result counts until
something that its test reads changes, so after a change on `main` only the tests that it affects run again. The
program is compiled with the checked-in compiler when it is missing or older than its sources. It runs on Windows x64
and Linux x64.

It merges in memory. Files, index and branch stay as they are until the commits are on `main`, so until then it may be
stopped at any time, and you can go on with the next commit. When you change one that it is checking, it stops. When
`main` has changed the same lines, it names them and stops.

At the end it brings the checkout to `main`, too. What is not committed stays. When something is staged, a merge is not
finished, or an edited or ignored file is in the way, the whole checkout stays as it is, and the next landing brings it
along. On Windows, Git can't replace a file that a program has open. The landing names it then, because its old text
counts as your change until `git restore FILE` gets the new one.

PowerShell has no `sh`, but Git does:

```sh
git config alias.land '!sh .githooks/check --land'
git land
```

It never waits for a person. If Git would have to ask for a password, the push fails. A login for one command gets
through, for example that of GitHub's own tool:

```sh
git -c credential.helper= -c credential.helper='!gh auth git-credential' land
```

[Some rules](../../scaffolding/check/landing_rules.tower) keep clones small. A new or changed file may have 1 MiB, a
Markdown file that was larger already 24 MiB, and all files together 180 MiB. Archives, packages and compiled files
belong into a release. Every system has to be able to check `main` out. So links are refused, because Git makes text
files of them on Windows, and so are names that Windows can't have and names that differ only in upper and lower case.
A hook has to be executable. `todo.txt` only changes in the owner's clone, which has `git config tower.owner true`.

In a fork, give the project's remote the name `kinmen`. Its `main` counts then, and what it has already is not checked
again when you push to your fork.

The last line names the system that it was checked on. The check program does not have every test of the recipe
below yet, and Jenkins runs that recipe after the push. The tracked hooks stay as they are until it has them all. Where
they are on, `--land` also has to pass them.

## What each computer runs

| Computer | Complete recipe (`internal.sh`) | Its own checks (`bash check.sh`) |
| --- | --- | --- |
| Linux x64, with or without a graphics card | directly or in Docker | The complete recipe is its own check |
| Windows x64 | in Docker | Build the native compiler from `bootstrap/windows-x64`, run the platform programs and Vulkan tests, check the JavaScript bridge and program pages, and run the full browser set |
| macOS x64 and arm64 | on a Linux x64 Docker executor | Editor grammar, the full browser set and the Mach-O images linked on Linux |
| Linux arm64 | on a Linux x64 Docker executor | Editor grammar, the full browser set and the arm64 ELF images linked on x64 |

Switch the hooks on once per clone, in its top folder. The first part removes the setting that older clones have, and
does nothing in others:

```sh
git config --unset core.hooksPath; git init --template=.githooks/template
```

This puts small files into the clone's Git folder that start the hooks in `.githooks`. Git finds them there from every
folder and with every commit checked out. With the old setting it finds none inside of `.git`, with `--git-dir` from
another folder, and while a commit from before the hooks is checked out, and then pushes without a word. A hook of your
own stays, so start `.githooks/NAME` from it.

The tracked pre-commit and pre-push hooks require the complete recipe on
the exact tree and base. A valid signed Jenkins presubmit for that tree
can supply this evidence. Without Docker, a host that cannot run the
complete recipe needs Python 3 and that receipt. On arm64 use a Docker
context connected to an x64 executor for the sanitizer lanes. A reduced
run is useful for development and never qualifies a commit.

The hook runs the independent host checks alongside the recipe. It then
uses the site and test assets from the matching recipe for the remaining
host checks. The local Linux recipe, including Docker on Windows, has a
progress monitor. Five minutes of silence stops the process group. During
the core build a passing CTest must appear within 595 seconds and at
least that often until all the core lanes finish. The entire run must
show a passing CTest or Playwright case, a successful core join or a
completed release phase at least every 15 minutes. Printing unrelated lines cannot extend these
progress windows. A busy loop also faces absolute limits of 40 minutes
for the core and 60 minutes for the whole local recipe. The original
test timeouts, the 20-minute Jenkins deadline and the separate 15 minutes
for direct host checks still apply. The local monitor never supplies a
passing result for a failed command or an incomplete core run.

With
`git config --local tower.reuseLocalQualification true` the push can
reuse checks from the same tree, main, computer and hook. Run
`bash .githooks/pre-commit` to check the staged tree without committing.
A local `bash check.sh` without a site reports which integration checks
had no matching artifacts. Only the complete recipe supplies the Linux
sanitizer, ELF, bootstrap, reactor, opcode and release packaging evidence.
Real macOS and arm64 hosts still need verification.

One part of the recipe needs more than Docker allows by default: the lane
`playground/scripts/check-core-lane.sh thread`. Where the kernel uses 32
random bits for addresses (`/proc/sys/vm/mmap_rnd_bits`, as in Docker
Desktop), LLVM's checker for threads starts its process again without them.
Docker's own seccomp profile refuses that call, and the lane ends with
`CHECK failed: tsan_platform_linux.cpp ... personality`. For this one
container, take Docker's
[default profile](https://github.com/moby/profiles/blob/main/seccomp/default.json),
add the rule below to its `syscalls`, and start with
`docker run --security-opt seccomp=FILE`:

```json
{"names": ["personality"], "action": "SCMP_ACT_ALLOW", "args": [{"index": 0, "value": 262144, "op": "SCMP_CMP_EQ"}]}
```

The new check doesn't need this.

When Docker is unavailable on Windows, the hook uses the Python launcher
or Python on PATH to check the Jenkins receipt before the host checks.

## What a system leaves out

The [complete check](check.md) tests what Tower has on the system that it runs on. What the system lacks, the step
`check/what this system leaves out` says aloud, and the end of every check repeats its lines. They begin with `missing:`.

| System | What has no test there | Why |
| --- | --- | --- |
| Linux, macOS | The system's own window, sound and message box | The library has none for them yet. The tests get some that need no display. |
| macOS | Drawing on the graphics card | The library draws with Vulkan, and macOS has none. The tests draw with SwiftShader. |
| macOS, Linux on Arm | Shaders for Direct3D 12 | Microsoft has its compiler only for Windows and for Linux on x64. |
| Linux | How a program for the other processor ends everything that it has started | QEMU translates a single program there and refuses what this needs (`PR_SET_CHILD_SUBREAPER`). Programs for the computer's own processor are tested. |

Programs for Direct3D 12 run only on Windows, and those for macOS only on a Mac. Every other system compiles and links
them.

## Windows and software graphics

Run from Git Bash with Node 22 or later. By default the native build uses
Visual Studio 2022 Build Tools and a Windows SDK. The first run installs
the pinned LLVM and Playwright Chromium shell. `TOWER_LLVM_ROOT` selects
a local LLVM installation.

Without Visual Studio or the SDK, download the
[LLVM-MinGW x64 UCRT archive](https://github.com/mstorsjo/llvm-mingw/releases/download/20261215/llvm-mingw-20261215-ucrt-x86_64.zip)
to the Downloads folder. Run these commands from the repository root
in PowerShell with a new destination directory.

```powershell
$env:TOWER_LLVM_ROOT = "$HOME\.cache\tower\llvm-19.1.1-ucrt"
.\playground\scripts\install_windows_llvm.ps1 $env:TOWER_LLVM_ROOT -UcrtArchive "$HOME\Downloads\llvm-mingw-20261215-ucrt-x86_64.zip"
git hook run pre-commit
```

Keep the same `TOWER_LLVM_ROOT` for the commit and push. The installer
checks the archive SHA-256 before extracting only the x64 startup,
builtins and import libraries into `lib/llvm-mingw`. The Windows build
still uses LLVM 19.1.1, the pinned predecessor, the
`x86_64-pc-windows-msvc` target and Tower's kernel32 imports. Both
configurations run the same native, Vulkan and browser checks.

`TOWER_DOCKER_VOLUME` selects the cache volume (default `tower-precommit`).
The checks prefer installed Chrome when available.

The Windows Vulkan launcher verifies the pinned loader and SwiftShader
files. It reports the adapter used for each program and exercises software
rendering even on machines with hardware. Drawing and sprite tests use the
same six validated SPIR-V files that the Linux recipe runs on SwiftShader.
Running `check.sh` directly without those outputs needs SPIRV-Tools on PATH
to build them. The browser tests probe WebGPU and select SwiftShader when
needed. Losing the selected device or failing a comparison is an error.

For a standalone software run set `TOWER_VULKAN=software` and
`TOWER_BROWSER_ADAPTER=software`. For hardware-only diagnostics set
`TOWER_REQUIRE_GPU=1`. The commit hook clears caller overrides and tests
its own selection. The [browser sets](../../playground/tests/browser/sets.json)
remain available for focused local work.

## Producers and native execution

Jenkins builds Tower on Linux from the selected main commit. The native,
ASan and TSan verdict is available before release packaging. The public Pages
workflow continues to consume the successful Jenkins site archive.

| Check | Producer or runner | Native execution |
| --- | --- | --- |
| Decimal parser and formatter, TextMate grammar | `internal.sh` invokes `check-language-ci.sh`, including all eight CTest registrations and the Node 22 editor tests | Linux x64 |
| Atlas receiver | [receiver.tower](../../scaffolding/examples/shader_compute/atlas_mip/receiver.tower) computes the expected images on the processor and compares four fenced readbacks with them. | `devices/atlas` of the [new check](check.md#graphics-sound-and-windows) runs it on SwiftShader and on every graphics card. Jenkins runs it on Linux x64 with SwiftShader. |
| Platform modules: program start, files, child processes, file requests, window, input and sound | CTest `tower-platform-*` in the native lane, with the backends that need no display and no sound device. See the [platform modules](../platform-modules.md#checks). | Linux x64. `check.sh` runs the same ones on Windows x64, and with `tests/platform/desktop_programs.tower` those of its own window, sound and clipboard. `check.sh` runs GPU device, screen, drawing and sprite conformance on Windows. The Linux recipe also runs drawing and sprites offscreen with SwiftShader. The steps `devices/` of the [new check](check.md#graphics-sound-and-windows) run all of this on every system. |
| Programs as web pages | `internal.sh` builds the conformance programs with [build_pages.tower](../../scaffolding/tests/pages/build_pages.tower). The browser suite runs them in `program-pages.spec.mjs`. The steps `pages/` of the [new check](check.md#graphics-sound-and-windows) build and run them on every system | Linux x64, Chromium with a hardware or software WebGPU adapter (the run prints which) and no sound device. `check.sh` runs them on Windows |
| Hosted ELF | `check-hosted-elf.sh` links the Tower and LLD images for both CPUs | Four x64 runs in Jenkins. The four AArch64 runs require a native arm64 Linux executor with the matching archive. |
| Mach-O and CLI PE, raw and optimized | `check-linux-linkers.sh` uses the already built compiler | Windows CLI exception. Native signing and execution on both Mac architectures are pending. |
| Published cross linker, standalone and library | The same Jenkins stage runs `check-published-linker.sh` using the pinned `f7545d65` resources | Windows execution exception. Native signing and execution on both Mac architectures are pending. |
| MSVC tooling, C output and D3D12/WARP | `package-windows-tooling.sh` uses the native lane's driver and compiler, the existing shader recipes, and the digest-pinned DXC | Existing Windows tooling checks consume its archive. |
| Metal, ordinary Cocoa window, bound vertex, display and monitor selection | `package-macos.sh` builds four distinct handoffs on Linux | The Apple hardware requirements below apply. |

The platform packaging stage runs through `internal.sh` after the local site
checks. It uses the Linux compiler from the native lane, Clang/LLVM 19, GCC and
G++, Make, SPIRV-Tools, spirv-cross and the pinned SDK inputs. The first run with an empty cache produces all five packages.
Jenkins can clear `build/` before each release. On the same executor the
script restores ordinary files under `build/platform-handoffs/<producer-revision>/`
and writes the producer revision to `build/platform-handoffs/<variant>.last`.
It verifies the outer checksums, source revision and unpacked member checksums
before publishing a restored directory.

The ordinary window and display producers use a compiler from a separate
detached tools checkout. On stock Debian builds the coordinator keeps one
additional `window-compiler.tar` under the same lock. Its key includes the
tool revision, package database and Linux build tools. The kit includes
`towerc` and its installed resources. Both the key and the complete kit
are checksummed and verified before installation. A changed key rebuilds
the compiler. Damage stops the build. Retain the damaged file for diagnosis
and evict it before retrying. A subsequent build replaces any interrupted
`window-compiler.tmp`. The standalone Apple launcher still builds from source.

The cache lives under `${XDG_CACHE_HOME:-$HOME/.cache}/tower/platform-handoffs/`.
A directory lock serializes invocations sharing that cache. Each variant keeps
up to three uncompressed archives (`<variant>.tar`, `<variant>.2.tar` and
`<variant>.3.tar`). Each contains the original handoff, its producer revision
and the SHA-256 digest of its tracked package inputs. The selector checks for
a matching digest before using an empty slot or replacing the oldest write.
This preserves verified packages when retries alternate between revisions.
An atomic rename replaces one archive after verification. An interrupted write can
leave one shared `incoming.tar`, which the next writer overwrites. A checksum
failure stops the release. To recover, preserve the failing evidence, then
evict the affected variant's tar and any damaged workspace copy before retry.

Automatic reuse across revisions requires a matching input digest. It covers
the names, modes and Git object IDs of the variant's tracked inputs, including
submodule pins. This works in shallow checkouts and across staged-tree runs.
The Windows packager, its workflow, `c-backend-compiler.sh` and
`scaffolding/tests/d3d12/clear.tower` invalidate Windows tooling.
An edit to `package-macos.sh` invalidates all four Apple handoffs.
Metal and bound vertex each track their one-line compiler
checksum file in `distributions/handoffs/` and the archive it names. Windows, window
and display use no distributions from the triggering checkout. The window
toolchain and display application come from immutable commits selected by
the Apple recipe and dispatcher. Changes to the other shared paths, including
compiler sources, bootstrap resources and shared tool staging, invalidate all
five. The native language checks run separately. Their launcher
`check-language-ci.sh`, release scheduling in `internal.sh` and the standalone
benchmarks under `scaffolding/benchmarks/` are excluded. The packages also
exclude the two native registration files `cmake/TowerLanguageTestSuite.cmake`
and `cmake/TowerLanguageTests.cmake.in`, the test runner
`scaffolding/tests/selected_test_count.tower` and the four Flexbox entry
files `component_suite.tower`, `layout_suite.tower`, `sizing_suite.tower` and
`style_suite.tower` under `scaffolding/tests/flexbox/`. The Flexbox library
and the other test sources in that directory still affect the digest.
The separate proof driver and Lean audit also have private inputs.
Changes confined to `cmake/TowerLeanAudit.cmake`, `cmake/TowerProofTests.cmake`,
`scaffolding/examples/proofs/README.md`, `scaffolding/tests/proof_check.tower`
and its siblings `proof_loan_rules.tower` and `proof_lean_*.tower` preserve
the five package digests. Only native parser tests load the proof registration.
The loan rules belong to the proof exporter. The package regression checks
the shared Git pathspecs against those changes and then verifies that edits
to `cmake/TowerDriver.cmake`, the Windows driver and the Flexbox library each
invalidate the packages. The compiler and examples remain covered.
If a recipe starts reading an excluded input, update the path
selection in `check-platform-handoffs.sh` with that recipe.
An older archive without a digest qualifies only for its original revision.
To produce a handoff for the current commit even
after an unrelated edit, run the corresponding variant explicitly in the
prepared release checkout, for example
`bash playground/scripts/check-platform-handoffs.sh windows-tooling`.
The other variants are `metal`, `window`, `bound-vertex` and `display`.

## Files to retain from a successful Linux producer

Retain the three Windows archives listed below with their adjacent `.sha256`
files. The two linker archives also supply the Intel and arm64 macOS linker
checks. For rendering on Apple, retain these four directories under
`build/platform-handoffs/<producer-revision>/` before Jenkins clears the checkout.

| Directory | Archive | Native consumer restores the contents into |
| --- | --- | --- |
| `metal/` | `metal-objects.tar.gz` | `build/metal-package/` for the Metal library, compute and frame checks |
| `window/` | `universal-macos-window.tar.gz` | `transport/` for the ordinary window and geometry checks |
| `bound-vertex/` | `bound-vertex-macos-window.tar.gz` | `transport/` for the bound-vertex observer |
| `display/` | `universal-macos-window.tar.gz` | Its own `transport/` for the pinned display release and monitor inventory |

Each Apple directory contains `SHA256SUMS`, `revisions.txt` and `files.sha256`
alongside its archive. Preserve the directory names because window and display
use the same archive name. Verify `SHA256SUMS` before extraction and
`files.sha256` against the extracted tree. When the producer reports reuse,
retain the directory at the revision printed by the producer.

The established Windows transport uses release assets in the Tower GitHub
repository. The historical Apple recipes used workflow artifacts named
`metal-objects`, `universal-macos-window` and `bound-vertex-macos-window`.
The Jenkins-to-Apple transfer and native node are still unverified. The
President confirmed Jenkins currently archives the site tarball and checksum
only. The native packages therefore need separate retention in the successful
build's artifacts before workspace cleanup.

## Windows handoff

The standalone window, transitions and display-mode workflows keep their
existing Windows triggers and inputs. The three Windows jobs that previously
depended on a Linux Actions job can be dispatched after the Linux build
succeeds. Transfer the following files from that build's workspace or Jenkins
artifacts. Keep the source revision in the filename.

| Windows workflow | Jenkins output relative to the checkout |
| --- | --- |
| `macho_linker.yml` | `build/linux-linker/<rev>/macho-linker-<rev>.tar.gz` |
| `published_linker_execution.yml` | `build/linux-linker/<rev>/published-target-executables-<rev>.tar.gz` |
| `windows_tooling.yml` | `build/platform-handoffs/<rev>/windows-tooling/windows-tooling-inputs-<rev>.tar.gz` |

Verify the adjacent `.sha256` from the successful producer. To transfer a
selected archive to a hosted Windows runner, attach those exact bytes to a
release in the Tower repository, retain the numeric release asset ID, and
dispatch the existing workflow on main with `revision`, `asset_id` and the
producer's `sha256`. The runner's read-only repository token fetches that
specific asset. The receiver checks ancestry, archive name, digest, embedded
source revision and member manifest before using the matching checkout's
test scripts. These handoffs are separate from the Pages archive.

## WASI Preview 1 file commands

The driver tests link `scaffolding/tests/platform/wasi_files.tower` with
the bundled linker. To exercise the filesystem, use a WASI host with
`fd_readdir`, `fd_pwrite`, `fd_sync` and clock subscriptions. From a fresh
working directory, set `ROOT` to this checkout and use the current compiler.

```sh
tower "$ROOT/scaffolding/tests/platform/wasi_files.tower" --target wasm32-wasip1 -o files.wasm
wasmtime run files.wasm
mkdir outer inner
wasmtime run --dir outer::/data --dir inner::/data/nested files.wasm "two words"
```

Both invocations print `PASS WASI files`. The first expects no mounted
directory. The second checks overlapping guest paths, argument handling,
sequential and positioned transfers, an atomic replacement, a sorted tree
and a directory listing that spans more than one buffer.
It removes its files before exiting. The preview 1 host decides which
directory names and symlinks it will resolve. Windows Node WASI can report
`ENOSYS` for `fd_readdir`, which the library maps to `FileError.Unavailable`.

For an uninstalled build add `--foundation "$ROOT/scaffolding/foundation.tower"`.
For command source see [library.wasi](../../scaffolding/library/wasi.tower).
It works without a provider catalog, a C runtime, or an import rewriting step.

## Apple and arm64 Linux executors

* **Headless Intel and arm64 macOS** are needed for native Mach-O signing and
  execution. Verify the outer digest, unpack either linker archive, and run
  `bash playground/scripts/check-apple-linkers.sh SOURCE_REVISION UNPACKED_DIR`
  on each architecture. This executes the raw, optimized and CLI controls or
  both published images, depending on the archive.
* **Headless arm64 macOS with Metal** needs Xcode's `metal` and `metallib`,
  Metal.framework and a functioning device and command queue for release and
  ASan. Restore the full Metal handoff including the indexed manifest. Use
  the matching checkout's `check_native.sh`, `check_words.sh` and
  `check_indexed.sh` under `scaffolding/tests/metal_frame`. The static word
  case has its own `static_words/check_apple.sh CASES RESULTS` entry point.
* **Visible Cocoa, MoltenVK and Metal presentation** need a logged-in,
  accelerated WindowServer session where the SDK control actually presents.
  Keep Intel and Apple silicon results separate. Collect partial results and
  failures as well as successful frames. Offscreen readbacks do not qualify a
  drawable. The [original native recipes](apple/) retain the commands, app and
  observer pins, native controls, and inventory of results to preserve. The
  display fixture uses `b63a32f896a3dd8b9c00e6bf05b3751554fb891a` with
  monitor selection enabled.
* **Native arm64 Linux** consumes the hosted ELF handoff using
  `check-hosted-elf.sh execute` at the source revision. See the
  [restoration and execution commands](../../playground/README.md#checks).

The Linux archive and its manifests establish the producer result. An Apple
Jenkins executor and a native arm64 Linux execution receipt remain outstanding.
