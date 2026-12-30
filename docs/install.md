# Installing Tower

[Try Tower in your browser](https://tower-lang.org/playground/) on desktop or
mobile. To compile locally, use the [one-line installer](../README.md#install)
or a [GitHub release](https://github.com/TrevorSundberg/tower/releases).
Each archive includes a private runtime, LLVM compiler, linkers and target files.
You don't need administrator access, a separate compiler or a system Node install.

## Choose a release

The installer defaults to the latest release. Each new revision that passes
the Tower release job gets its own version. Pass a tag to pin a version.
To pin a commit, replace `v0.2.0` in either command with the full 40-character
lowercase commit ID from the [release list](https://github.com/TrevorSundberg/tower/releases/latest/download/releases.txt).
If Jenkins has built the same commit more than once, the ID selects its
first release. Use a tag to select a particular rebuild.
The installer checks the chosen tag and commit against that release's
`release.txt`. An unpublished ID leaves your current installation in place.

**macOS or Linux**

```sh
curl -fsSL https://github.com/TrevorSundberg/tower/releases/latest/download/install.sh | sh -s -- v0.2.0
```

With wget, use `wget -qO- https://github.com/TrevorSundberg/tower/releases/latest/download/install.sh | sh`.
Use `sh -s -- v0.2.0` after the pipe to pin that version.

**Windows PowerShell**

```powershell
& ([scriptblock]::Create((irm https://github.com/TrevorSundberg/tower/releases/latest/download/install.ps1))) v0.2.0
```

Run `tower --version` to see the installed version and commit. Rerun the
installer to upgrade, verify an installation or switch between releases.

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

## Use the compiler

Save `import tower; print(42);` as `hello.tower`. Run `tower hello.tower` to
write `hello` or `hello.exe` in the current directory. Use `-o NAME` to name the
output, or `tower --run hello.tower` to run it and remove the temporary program.
Only run code you trust. The resulting executable has your normal permissions.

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
tower main.tower --unit math.tower -o app
tower kernels.tower --library --target wasm --target-features +simd128 --emit llvm-optimized -o kernels.ll
tower tools/command.tower --target wasip1 --emit object -o command.o
tower shaders.tower --emit wgsl-module --one-module -o gpu.tower
tower shaders.tower --emit glsl-module -o gl.tower
```

- `--project-root DIR` makes the named directory the import root. The
  entry and additional units must be inside it. Use this when a source
  imports code from a sibling directory. Explicit file arguments still
  resolve from the current working directory.
- `--process` links the [child process provider](platform-modules.md).
  Linux programs using it need the target glibc and its startup object
  (`libc6-dev` on Debian or Ubuntu). Other Linux commands still use the
  freestanding runtime. The Windows and macOS import files are bundled.
- Use `--library` to compile exported functions and static data without a
  program entry point. The default output for a library is an object.
  Repeat `--unit` for source units or `--link` for object files. Units
  compile separately with the same target and compiler switches.
- `--emit llvm` writes IR before optimization and `--emit llvm-optimized`
  writes optimized IR. Use a compatible LLVM when processing that output.
  `wasip1` supports object and LLVM output for an external WASI link.
  The full target names `wasm32-unknown-unknown` and `wasm32-wasip1` work too.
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
  `--one-module` combines the WGSL passes. Use a dedicated generated
  output path, separate from handwritten files.

Run `tower --help` for the remaining code generation controls. For a
custom link or host, the matching runtime IR and JavaScript resources
are in `lib/targets/sdk` under the extracted release directory.

## PATH and removal

On macOS and Linux, the installer keeps releases in `~/.tower/versions` and
points `~/.tower/bin` at the chosen version. Open a new terminal or run
`export PATH="$HOME/.tower/bin:$PATH"` in your current shell. The installer
adds that line once to your Bash, Zsh or login profile if needed.
To uninstall, remove that line, the `bin` link and the version directories you installed.

On Windows, the installer selects a version under `%LOCALAPPDATA%\Tower` in
your current and user PATH. To uninstall, remove the version's user PATH
entry and its installation directory.

## Build from source

On Debian Linux x64 with LLVM and Clang 19, run these commands from the
repository root. The output directory must be new.

```sh
./playground/scripts/build_linux_x64.sh
./build/linux_x64/towerc --version
```

The checked-in compiler builds a Tower driver that compiles and links its
successor. This needs Bash, GNU coreutils and the native GNU SDK.
The [development bootstrap](../bootstrap/README.md#linux-x64-self-build)
covers toolchain layout, worker settings and the second-generation build.
See [packaging Tower](../distribution/README.md) for the release procedure.

## Older development installers

These Linux x64 packages use the internal `towerc` command. Each installer
pins an immutable package commit and verifies every file it installs.

## Development compiler for grammar diagnostics

On Debian 12 x86-64 with LLVM and Clang 19, Bash, curl, CA certificates and
GNU coreutils, install package `6c0d137c7e6c049eac7fb976238f0d7f9306daa8`.
This compiler understands the `expected_before` attribute in the checkout's
grammar. The [bootstrap notes](../bootstrap/README.md) record its source
base, patch and checksums. The installer verifies all 165 files against
`SHA256SUMS`, whose SHA-256 is
`7824921290256933c4e55450507e80b575b6e0da4d8fb8335d95ea004ff17aa7`.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/907b37945c2172b3e460ac05bbd49c71147b5956) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 6c0d137c"
```

Keep older versions in their own prefixes. Reusing a prefix with a different
checksum list stops the installer before it changes any files. To build the
current checkout with this compiler, follow the
[Linux successor check](platform-target-matrix.md#linux-x64-installer-and-successor).

## Development compiler with source-defined floating arithmetic

On Debian 12 x86-64 with LLVM and Clang 19, Bash, curl, CA certificates and
GNU coreutils, run the immutable installer below. It verifies the 126 members
of package `3578f53351c5dd2e63f894f7f47e49bf735b1176` built from
`236d0917dc574e861ae657d18f483d9662b8a92d`. A second run verifies the
existing installation. See the [numeric arithmetic flags](type-values.md#binary-arithmetic-on-numeric-types)
for an alias consumer and the supported operations.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/daf1498324f2548ef954d5ce950e081c8c66a86d) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 3578f533"
```

## Development compiler with Foundation string loads

On Debian 12 x86-64 with LLVM and Clang 19, Bash, curl, CA certificates and
GNU coreutils, install the compiler and its adjacent resources into a fresh
prefix. This installer verifies all 100 payloads from package commit
`53139653e6e2a0b6696fec8ff491a021816bf0ec`. The executable was built from
the source recorded in the [bootstrap manifest](../bootstrap/development.json).
Its updated grammar accepts the string loads emitted by the Foundation formatter.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/f74820060622e4f0976dac15f9601ae4b5b1bd7d) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 53139653"
```

## Development compiler built from `841e48e5`

On Ubuntu 24.04 x86-64, the prerequisites are Bash, curl, CA certificates, GNU
coreutils, GNU tar and the packages `llvm-19-dev`, `clang-19`, `libc6-dev` and `binutils`.

This Ubuntu x64 build adds native tests that can check a child compiler's diagnostic against a sibling source and expected message. Download the versioned archive and run these commands from its directory. They verify the archive and all 61 compiler payloads. [Linux x64 archive](https://raw.githubusercontent.com/TrevorSundberg/tower/7ae62da06d34354181591fa71bb0a6ba07f89b53/downloads/841e48e5-linux-x64.tar.gz)

```sh
(
  set -eu
  printf '%s  %s\n' 383ff14925771d85624979935c8ac3d2a1543194174580f2eca7f41f2f86f556 \
    841e48e5-linux-x64.tar.gz | sha256sum --strict --check
  prefix="$HOME/.local/Tower Dev 841e48e5"
  mkdir -p "$HOME/.local"
  mkdir -m 700 "$prefix"
  tar -xzpf 841e48e5-linux-x64.tar.gz -C "$prefix"
  cd "$prefix/linux-x64"
  sha256sum --strict --check SHA256SUMS
  ./towerc --version
)
```

To install the same compiler from Git, run the installer at its immutable blob address. It fetches the payloads from package commit `fb0f85deaeac4123c2f3d191312d30837c33766a`. Repeating the command verifies the existing installation.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/1e4d4da4d3ea8e0c18b3319c18a720bbb1788abc) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 841e48e5"
```

Save the distribution sample as `example.tower`. The interpreter and the compiled executable each print `42`. [Sample program](../scaffolding/tests/distribution_program.tower)

```sh
compiler="$HOME/.local/Tower Dev 841e48e5/linux-x64/towerc"
"$compiler" example.tower --interpret
"$compiler" example.tower --cc clang-19 -o example && ./example
```

| Component | SHA-256 |
| --- | --- |
| Compiler (2,288,512 bytes) | `7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896` |
| Checksum list | `eeafe1a2b4305839fdc305f6d59f22ad6bf415925bc8afc28d622913b8aa03f8` |
| Installer | `18c41af8838eeafe2abaf8310fd3f98d296b063124a0cdc5fc2bdae9edd4fd88` |

## Development compiler built from `41de9006`

Download the Ubuntu x64 archive and run these commands from the directory
containing it. The first check authenticates the entire archive, including
`development.json`. Extraction uses a new directory so an existing install
stays usable. [Linux x64 archive](https://raw.githubusercontent.com/TrevorSundberg/tower/7ae62da06d34354181591fa71bb0a6ba07f89b53/downloads/41de9006-linux-x64.tar.gz)

```sh
(
  set -eu
  printf '%s  %s\n' 6dd19c7f17e029d758e41c4732235a36fdf424726eaf895a09e80db45853ab27 \
    41de9006-linux-x64.tar.gz | sha256sum --strict --check
  prefix="$HOME/.local/Tower Dev 41de9006"
  mkdir -p "$HOME/.local"
  mkdir -m 700 "$prefix"
  tar -xzpf 41de9006-linux-x64.tar.gz -C "$prefix"
  cd "$prefix/linux-x64"
  sha256sum --strict --check SHA256SUMS
  ./towerc --version
)
```

Alternatively, this installer fetches the checksum list and all 60 payloads
from the pinned package commit. It prints the installed compiler path.
Running it again verifies the files in that prefix.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/84e5332cbfee62843ec79439e7335914e506bd5f) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 41de9006"
```

Save the sample as `example.tower` and run the commands below. The interpreter
and the compiled executable each print `42`. To relocate the installation,
move the whole prefix and update the compiler path. [Sample program](../scaffolding/tests/distribution_program.tower)

```sh
compiler="$HOME/.local/Tower Dev 41de9006/linux-x64/towerc"
"$compiler" example.tower --interpret
"$compiler" example.tower --cc clang-19 -o example && ./example
```

| Package component | Identity |
| --- | --- |
| Compiler build source | `41de9006adff910a23d810010576ef66934fa1c8` |
| Package commit used for every installer request | `7e34072d999e1cc8f7d0f619099f32077b67f697` |
| SHA-256 of `towerc` (2,279,272 bytes) | `e2d03c1e8530fbc5b4dccd147ec388ea0f2663037a26f0f7418ce43eb9dd3e07` |
| SHA-256 of `linux-x64/SHA256SUMS` | `3a3f5f2e915caf95adeb3cf19a1a90021068ee3cd2262b14bb86e99d106aae64` |
| SHA-256 of the installer | `0d2c775efcc92bf790af6a62ecb019343d9d7601022621e4f51b7042eb4ec024` |

## Test compiler built from `8bc867b6`

This Linux x64 compiler was built on Ubuntu 24.04.5 with LLVM 19.1.1.
It supports inline tests, adjacent companions, fixture files and affected-test
selection. To install from the versioned archive, download it and run these
commands in the same directory. They verify the archive, extract it into a
fresh prefix and check all 60 payloads. [Linux x64 archive](https://raw.githubusercontent.com/TrevorSundberg/tower/7ae62da06d34354181591fa71bb0a6ba07f89b53/downloads/8bc867b6-linux-x64.tar.gz)

```sh
(
  set -eu
  printf '%s  %s\n' b6517d0c72adca86ce2255b08efdcf80d2acaa2abfcc5f8622c7ae63d056bbdb \
    8bc867b6-linux-x64.tar.gz | sha256sum --check
  prefix="$HOME/.local/Tower Dev 8bc867b6"
  mkdir -p "$HOME/.local"
  mkdir -m 700 "$prefix"
  tar -xzpf 8bc867b6-linux-x64.tar.gz -C "$prefix"
  cd "$prefix/linux-x64"
  sha256sum --check SHA256SUMS
  ./towerc --version
)
```

The installer below uses an immutable package revision. It installs the
compiler in a fresh prefix or verifies the files in a matching prefix.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/eff1c8a75b268d02f5c9168fa72e999a5a1cc2bb) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 8bc867b6"
```

Keep `linux-x64/towerc` and its adjacent resources together when moving the
installation. To try it, save the distribution sample as `example.tower` and
run the following commands in that directory. Both runs print `42`. [Sample program](../scaffolding/tests/distribution_program.tower)

```sh
compiler="$HOME/.local/Tower Dev 8bc867b6/linux-x64/towerc"
"$compiler" example.tower --interpret
"$compiler" example.tower --cc clang-19 -o example && ./example
```

| Package component | Identity |
| --- | --- |
| Compiler build source | `8bc867b69cc6084b9da09a51475c7c740efd9419` |
| Package commit used for every installer request | `15cacf5ae9a46bbf7d1e5f348a5c9c737331a8b6` |
| SHA-256 of `towerc` (2,319,768 bytes) | `7315b86e2b2751a9434281125884fc9ed7d223b64603e96b930bc59d274d4138` |
| SHA-256 of `linux-x64/SHA256SUMS` | `15ae00aa12ae28f926fee13882a4ce81341643725462da4da62fb84def6c05df` |
| SHA-256 of the installer | `0d4b4bfa643818241887d7cac92e0a789f132a0d724d158eb2fde00f88d99fc6` |

## Published compiler built from `3ae475c2`

Use this command to install the compiler
built at `3ae475c2` from package commit `e3872c21`. The versioned
prefix lets you keep an earlier installation alongside it.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/30113ef9fec199da4e8a060bc393bd94a5332906) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 3ae475c2"
```

The installer prints the executable path. Repeating the command verifies the
installed copy. If the prefix already contains another version, choose a fresh
directory and use that path below. To try it, save the [sample Tower program](../scaffolding/tests/distribution_program.tower)
as `example.tower` in a new directory. Run these commands from that directory.
Each prints `42`.

```sh
"$HOME/.local/Tower Dev 3ae475c2/linux-x64/towerc" example.tower --interpret
"$HOME/.local/Tower Dev 3ae475c2/linux-x64/towerc" example.tower --cc clang-19 -o example && ./example
```

The installer checks all 59 files in the checksum list before running the
compiler. On Ubuntu 24.04.5, the matching installation passed verification.
An installation of the previous version in the requested prefix produced an
error and preserved its files.

To use the previous `0823b028` compiler, run its original installer.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/b7e14bf007857d108c90834230bedae240edb3ba) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 0823b028"
```

The earlier `be41c755` compiler also has its original installer and prefix.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/7efb6d68a294e8e46b8143a6aac93ab129bbadd8) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev be41c755"
```

## Previously published compiler

To install or verify the published `902a358f` compiler and its resources from
`93210484`, use its original command and prefix.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/5772d8b61771ad95021b2455432e48ae316c8c80) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev"
```

That installer and the example above passed on Ubuntu 24.04.5 x86-64 with
LLVM/Clang 19.1.1 and Debian 12 x86-64 with LLVM/Clang 19.1.7 using
`$HOME/.local/Tower Dev/linux-x64/towerc`.
