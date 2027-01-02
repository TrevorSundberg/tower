# Installing Tower

[Try Tower in your browser](https://tower-lang.org/playground/) on desktop or
mobile. To compile locally, use the [one-line installer](../README.md#install)
or a [GitHub release](https://github.com/TrevorSundberg/tower/releases).
The portable release runs the WebAssembly compiler with a bundled copy of
Node. It includes LLVM, linkers and target files for building native programs.
You don't need administrator access or a separate Node installation.
The [native compiler package](native-download.md) is a separate build.

## Choose a release

For the newest version, use the [one-line installer](../README.md#install).
To pin a version, keep `latest` in the installer URL and pass the release tag
as the last argument. Both commands below install [v0.2.113](https://github.com/TrevorSundberg/tower/releases/tag/v0.2.113).

**macOS or Linux**

```sh
curl -fsSL https://github.com/TrevorSundberg/tower/releases/latest/download/install.sh | sh -s -- v0.2.113
```

With wget, replace `curl -fsSL` with `wget -qO-`.

**Windows PowerShell**

```powershell
& ([scriptblock]::Create((irm https://github.com/TrevorSundberg/tower/releases/latest/download/install.ps1))) 'v0.2.113'
```

You can replace `v0.2.113` with `latest` or a full lowercase commit ID from the
[release list](https://github.com/TrevorSundberg/tower/releases/latest/download/releases.txt).
For example, `b715675a295eca5146325eea331ed1326de1bc61` selects the same release.
A commit ID selects its first release. Use a tag for a particular rebuild.
The installer checks the tag and commit against `release.txt`. An unpublished
ID leaves your current installation in place.

On macOS or Linux, open a new terminal or [update your PATH](#path-and-removal).
In PowerShell you can continue in the same window. Run `tower --version` to
see the version and commit, and `tower --help` for that version's options.

## Manual download

Choose the archive that matches the **computer running the compiler**.

| Host | Download from the latest release |
| --- | --- |
| macOS on Apple silicon | [tower-macos-arm64.tar.gz](https://github.com/TrevorSundberg/tower/releases/latest/download/tower-macos-arm64.tar.gz) |
| macOS on Intel | [tower-macos-x64.tar.gz](https://github.com/TrevorSundberg/tower/releases/latest/download/tower-macos-x64.tar.gz) |
| Linux x64 with glibc | [tower-linux-x64.tar.gz](https://github.com/TrevorSundberg/tower/releases/latest/download/tower-linux-x64.tar.gz) |
| Linux Arm64 with glibc | [tower-linux-arm64.tar.gz](https://github.com/TrevorSundberg/tower/releases/latest/download/tower-linux-arm64.tar.gz) |
| Windows x64 | [tower-windows-x64.zip](https://github.com/TrevorSundberg/tower/releases/latest/download/tower-windows-x64.zip) |

The installers check the archive against the release's `SHA256SUMS` and
check the compiler version before switching. For a manual install, compare
`shasum -a 256 FILE`, `sha256sum FILE` or `Get-FileHash FILE` with the same
release's sums. Extract the whole archive. Add the extracted `tower` directory
to your PATH, or run `./tower/tower` or `.\tower\tower.cmd` directly. Keep the
`lib` directory next to the launcher. You can review the installers for
[Unix](../distribution/install.sh) and [Windows](../distribution/install.ps1).

For a shared Linux or macOS installation, extract the verified archive in a
location all users can traverse. With a restrictive umask, use `tar -xpf FILE`
to preserve permissions. Directories, `tower/tower` and `tower/lib/node` use
`0755`. The other files use `0644`. Only the owner needs write access.
Older archives such as `v0.2.13` contain owner-only permissions. For those
archives, set these modes on the extracted copy before sharing it.

## Use the compiler

Save the [first program](../README.md#your-first-program) as `hello.tower`.
Run `tower --run hello.tower` to print `42`. Tower removes the temporary
program afterward and leaves any earlier build in place. Only run code you
trust. The resulting executable has your normal permissions.

To keep the program, run `tower hello.tower`, then `./hello` on macOS or Linux
or `.\hello.exe` in PowerShell. The executable goes in the current directory
even when the source is in a subdirectory, as in `tower example/hello.tower`.
Use `-o NAME` to choose another output path.

Start with one source file. Imports can read other Tower files in its
directory and subdirectories. See the [two-file example](../distribution/example).
If an imported file has an error, Tower reports its path, line and column.
Lines and columns start at 1. Each Unicode code point counts as one column.

Use `--target linux`, `linux-arm`, `windows`, `mac`, `mac-arm` or `wasm` to
cross-compile, for example `tower hello.tower --target wasm`. The WebAssembly
target uses the [playground host](../playground/README.md).
For [a standalone browser program](browser-programs.md), use
`tower hello.tower --target browser`. The resulting `hello.html` embeds
the linked Wasm and its JavaScript runtime. Use `--emit js` for a classic
script or `--emit esm` for a module. The compiler can also take a custom
page shell and startup code. These builds work offline.

## Libraries, shaders and build tools

Use the installed `tower` for these builds. Each release contains its own
compiler, standard library and target resources. A source checkout is
only needed to work on the compiler itself.

```sh
tower tools/build.tower --project-root . --process -o build
tower math.tower --library --emit object -o math.o
tower main.tower --link math.o -o app
tower main.tower --unit math.tower --optimize size --slp-vectorization off -o app
tower kernels.tower --library --target wasm --target-features +simd128 --emit llvm-optimized -o kernels.ll
tower tools/command.tower --target wasip1 --emit object -o command.o
tower shaders.tower --emit wgsl-module --one-module -o gpu.tower
tower shaders.tower --emit glsl-module -o gl.tower
tower shaders.tower --emit glsl-module --entry triangle -o triangle.tower
```

- `--project-root DIR` sets the [project boundary](modules.md#project-root)
  for the entry, additional units and their source imports. Choose a
  common parent when importing from a sibling directory. Imports still
  resolve from the importing file. Explicit file arguments resolve
  from the current working directory.
- `--process` links the [child process provider](platform-modules.md).
- A program that declares C functions with `extern fn` is linked with the C
  library of its system. The compiler has the names of these functions, and
  also those of Windows' `kernel32.dll`. So every computer can build such a
  program for every system, for example the
  [event example](../distribution/checks/windows.tower) with
  `tower windows.tower --target windows`. Name other libraries with `--link`.
- `--link` also takes a few words that build tools give to a linker. For
  Linux, `-Wl,-rpath,DIR` names a folder in which the program looks for its
  libraries. With `-Wl,--export-dynamic` or `-Wl,--export-dynamic-symbol=NAME`
  these libraries can call functions of the program, and for Windows
  `/export:NAME` does that. `-lm`, `-ldl` and `-lpthread` change nothing,
  because the C library has these functions. Every other word is the name of
  a file. If you choose a linker with `--linker`, it gets its options as you
  write them.
- A program for Linux that needs no function of the C library stands alone.
  It runs on every Linux, with any C library or none. One that needs the
  library runs with glibc 2.28 from 2018 or newer. A function that came
  later needs the glibc that brought it, like `stat` in 2.33 and
  `arc4random` in 2.36.
- An executable runs its top-level statements. The compiler refuses an
  exported function with the name `main`, because nothing would call it.
- Use `--library` to compile exported functions and static data without a
  program entry point. The default output for a library is an object.
  For example, `tower src/math.tower --library` writes `math.obj` for a
  Windows target and `math.o` for other targets in the current directory.
  The same names apply to `--emit object`. Use `-o` to choose another path.
- When building a program, repeat `--unit` for additional Tower files or
  `--link` for existing object files. Units compile separately with the same
  target. For an ordinary executable, `--optimize size` favors smaller code
  and `--slp-vectorization off` disables LLVM's SLP vectorizer. Like
  `--array-bounds checked`, both switches apply to the entry and every
  source unit. Pass `--link` when building the executable,
  as in `tower main.tower --link math.o -o app`. Object and LLVM output
  stop before linking, so they reject `--link`.
- `--emit llvm` writes IR before optimization and `--emit llvm-optimized`
  writes optimized IR. Use a compatible LLVM when processing that output.
  Both modes write `math.ll` for `src/math.tower`. Give them different
  paths with `-o` to keep both versions.
  `wasip1` supports object and LLVM output for an external WASI link.
  The full target names `wasm32-unknown-unknown` and `wasm32-wasip1` work too.
  Use `--wasm-linker-exports` on a single Wasm source with LLVM or object
  output to leave export selection to the final linker. The definitions
  keep their external symbols. Pass `--export=NAME` to wasm-ld for each
  function that must remain callable.
- For Wasm and browser programs, `--wasm-memory-bytes 4294967296` allows
  linear memory to grow to 4 GiB. Choose a multiple of 65,536 bytes.
  The default maximum is 256 MiB. A library takes its limit from the final link.
- `--target-features +simd128` selects Wasm SIMD at compile time. Compile
  again without that feature for scalar code. Use `--optimize size` for
  compact output or `--optimize speed` for throughput.
- `--define NAME=value` sets a declared module constant for this build.
  `--embed-text note=notice.txt` makes the file available through
  `import embedded.note;` with `data()` and `length()`. Supply UTF-8
  without NUL bytes. The length counts bytes.
- Use `--sanitize address`, `memory` or `thread` with native LLVM output
  to mark functions for instrumentation. Run the corresponding Clang
  sanitizer pass and link its runtime. For fixed arrays,
  `--array-bounds checked` emits index checks.
- A shader module can generate Tower source for a later compilation.
  Use `--entry NAME` with GLSL or WGSL to select one shader function.
  Omit `--entry` to include all of them. WGSL also supports combining
  passes with `--one-module` or grouping them with `--entries-per-module N`.
  Use at most one of these three options. Grouping requires a positive
  count and a lowercase `.tower` output path. Keep generated files
  separate from handwritten sources.

Run `tower --help` for the remaining code generation controls. For a
custom link or host, the matching runtime IR and JavaScript resources
are in the folder that `sdk` names in `toolchain.json`, as described below.

## Calling Tower from a build tool

Look for `toolchain.json` in the extracted release directory. For schema 1,
resolve `executable`, `driver` and `sdk` relative to that directory.
The `platform` field names the bundled runtime, one of `win-x64`,
`darwin-x64`, `darwin-arm64`, `linux-x64` or `linux-arm64`.
Start `executable` with the resolved driver as the first argument when
present, followed by the regular Tower arguments. Use separate arguments
so project names with spaces work without a shell. The SDK contains the
Wasm runtime IR files and `library/js`. Reject unknown schemas.

Some portable archives, including v0.2.80, have no manifest. If the file
is absent and the bundled files exist, start `lib/node` (`lib/node.exe`
on Windows) with the path to `lib/host.mjs` as its first argument. The
SDK in these archives is `lib/targets/sdk`. The regular `tower` command
works without this discovery step.

[Packaging JavaScript libraries](javascript-packaging.md) describes the
library writers for bundlers, scripts, ES modules and CommonJS.

## PATH and removal

On macOS and Linux, the installer keeps releases in `~/.tower/versions` and
points `~/.tower/bin` at the chosen version. Open a new terminal or run
`export PATH="$HOME/.tower/bin:$PATH"` in your current shell. The installer
adds that line once to your Bash, Zsh or login profile if needed.
To uninstall, remove that line, the `bin` link and the version directories you installed.

On Windows, the installer selects a version under `%LOCALAPPDATA%\Tower` in
your current and user PATH. Everything else in your PATH stays as it is,
also names such as `%USERPROFILE%`. To uninstall, remove the version's user PATH
entry and its installation directory.

## Build from source

The source build and the GitHub releases both provide `tower`. To see which
copy your terminal selected, use `command -v tower` on macOS or Linux, or
`Get-Command tower` in PowerShell. A release reports its version and
commit with `tower --version`. The native compiler reads
`lib/version.txt` beside the executable, even through a symbolic link.
It reserves that name for the installer. If the file is missing, the
compiler reports `Tower development`. If the file is unreadable or
contains more than one line, the error names the file.

The source build uses LLVM installed on your machine. It adds the
interpreter, compiler tests and live [dynamic imports](modules.md#dynamic-imports).
To use that build when both are installed, invoke it by path.

On Debian Linux x64 with LLVM and Clang 19, run these commands from the
repository root with the `hello.tower` example above. Use a fresh output directory.

```sh
./playground/scripts/build_linux_x64.sh
./build/linux_x64/tower --version
./build/linux_x64/tower hello.tower
./build/linux_x64/tower --run hello.tower
./build/linux_x64/tower hello.tower --target windows --emit object -o hello.obj
```

The native compiler accepts the same short target names as the download.
`linux`, `windows` and `mac` select x64. Use `linux-arm` or `mac-arm` for
Arm64, `wasm` for the playground host and `wasip1` for WASI Preview 1.
The last command writes a Windows object without linking it. The compiler has
the names of the functions of Windows, macOS and glibc. Functions of other
libraries need these libraries with `--link`.

The native compiler also accepts explicit LLVM triples and passes them
through unchanged. On a matching GNU/Linux host, a short name keeps the
host triple.
Omit `--target` when using `--run`.

The names of the systems' functions lie in `share/tower/targets`.
Keep this folder with the compiler when you move it. Your own inputs and
libraries come first, so they can also define a function with such a name.
If you select an external linker, name its import libraries yourself.

If a program for Linux misses a function when it stands alone, the native
compiler links it with the C library. It has the names of all functions up
to glibc 2.36. For a newer one, or for another library, use `--sysroot DIR`. Then the
compiler takes `libc.so.6` and its companions from that folder, and with
`--sysroot /` from this computer. It looks in `usr/lib/<triplet>`,
`lib/<triplet>` and `usr/<triplet>/lib` there, before the generic library
directories. The triplet is `aarch64-linux-gnu` or `x86_64-linux-gnu`. For
example, `--sysroot /usr/aarch64-linux-gnu` finds `libc.so.6` in `lib` under
that folder.

For a local build tool that runs other programs, both commands accept
`tower --run tools/build.tower --project-root . --process`. Add
`--unit path.tower` or `--link path.o` for extra inputs. The native build
keeps the [process provider](platform-modules.md#child-processes) and its
link libraries in `share/tower/targets`. Move the whole kit together.
Use a desktop executable target for `--process`. Add the flag when you build
the program from its entry file, for example
`tower main.tower --link worker.o --process`. The native compiler excludes
`--link-executable`, `--providers` and `--profile stronghold` in this mode.

The checked-in compiler builds a Tower driver that compiles and links its
successor. This needs Bash, GNU coreutils and the native GNU SDK.
The [development bootstrap](../bootstrap/README.md#linux-x64-self-build)
covers toolchain layout, worker settings and the second-generation build.
See [packaging Tower](../distribution/README.md) for the release procedure.

## Development compiler for grammar diagnostics

To reproduce the [Linux successor check](platform-target-matrix.md#linux-x64-installer-and-successor),
use the [pinned development compiler](../bootstrap/README.md#linux-x64).
It understands the `expected_before` grammar attribute. On Debian 12 x86-64,
install LLVM and Clang 19, Bash, curl, CA certificates and GNU coreutils.
From the repository root, choose a fresh prefix and run the
[development installer](../bootstrap/install.sh).

```sh
bash bootstrap/install.sh "$HOME/.local/Tower Dev 6c0d137c"
"$HOME/.local/Tower Dev 6c0d137c/linux-x64/tower" scaffolding/tests/distribution_program.tower --interpret
```

The example prints `42`. The installer verifies the checksum list from
[package 6c0d137c](https://github.com/TrevorSundberg/tower/tree/6c0d137c7e6c049eac7fb976238f0d7f9306daa8/bootstrap/linux-x64),
installs the compiler as `tower` and verifies all 165 files against the
updated checksum list. Rerun the installer to verify the installation.
An existing installation with a different checksum list stays intact.

## Older development installers

The [archived installation guide](https://github.com/TrevorSundberg/tower/blob/310f73860de1ef0bf28b6c8e372050697cfbcd93/docs/install.md#older-development-installers)
preserves the original filenames and checksums for reproducing earlier builds.
Use a separate prefix for each historical package.

### Development compiler with source-defined floating arithmetic

See the [archived instructions for package 3578f533](https://github.com/TrevorSundberg/tower/blob/310f73860de1ef0bf28b6c8e372050697cfbcd93/docs/install.md#development-compiler-with-source-defined-floating-arithmetic)
and the [numeric arithmetic flags](type-values.md#binary-arithmetic-on-numeric-types).

### Development compiler with Foundation string loads

See the [archived instructions for package 53139653](https://github.com/TrevorSundberg/tower/blob/310f73860de1ef0bf28b6c8e372050697cfbcd93/docs/install.md#development-compiler-with-foundation-string-loads).
