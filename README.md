# Tower

Tower is an experimental programming language whose syntax is written in
Tower itself. It compiles to native code through LLVM, runs in your browser,
and can rerun only the parts of a program that a change reaches. Tower is a
pilot, and source files use the **`.tower`** extension.

**[See temporal execution](https://tower-lang.org/)** ·
**[Try the playground](https://tower-lang.org/playground/)** ·
[Take the tour](docs/tour.md) ·
[Language guide](docs/tower.md)

```zig
import tower;

// `repeat` is not part of Tower. This rule adds it, the same way
// tower.tower defines `while` and `for`.
parse Statement |= 'repeat' $count:TowerExpression $body:CoreBlock
    => replace { for (var i = 0..$count) $body };

var total = 0;
repeat 3 {
    total += 14;
}
print(total);   // 42
```

## Why Tower?

- **Only redo what changed.** Tower records each step a program takes. When
  an input changes, it reruns only the steps that used it.
- **Grow the language in the language.** The grammar is Tower source, built
  in layers: Bedrock declares grammar, Foundation adds typed operations, and
  Tower adds the rest. Add your own syntax with a `parse` rule.
- **Raw pointers, native speed.** Foundation gives you C-level control, and
  `towerc` compiles through LLVM for Linux, Windows, macOS and WebAssembly.
- **GPU shaders in plain Tower.** Tower functions compile to SPIR-V for
  Vulkan and WGSL for WebGPU. The graphics library drives Vulkan, WebGPU,
  Direct3D 12 and Metal.
- **Compile time is just Tower.** `comptime` runs ordinary code with the
  same interpreter and arithmetic as run time.
- **Provable memory safety (in progress).** The Stronghold profile admits
  only code it can check, and Cornerstone checks proofs in Tower.
- **Tower compiles Tower.** The compiler is written in Tower and builds its
  own successor.

## Try it

The [playground](https://tower-lang.org/playground/) compiles and runs Tower
in your browser, with no install. Its [documentation](playground/README.md)
covers targets, limitations and how to build the site.

## Install

On Debian 12 x86-64 with LLVM and Clang 19, Bash, curl, CA certificates and
GNU coreutils, run this installer. It is pinned to package
`6c0d137c7e6c049eac7fb976238f0d7f9306daa8` and verifies all 165 files it
installs. Running it again verifies the installation. Use a fresh prefix
to keep an older compiler alongside this one.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/907b37945c2172b3e460ac05bbd49c71147b5956) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 6c0d137c"
```

Save the [sample program](scaffolding/tests/distribution_program.tower) as
`example.tower`. Both commands print `42`.

```sh
towerc="$HOME/.local/Tower Dev 6c0d137c/linux-x64/towerc"
"$towerc" example.tower --interpret
"$towerc" example.tower --cc clang-19 -o example && ./example
```

Earlier compilers and their checksums are listed in [Installing Tower compilers](docs/install.md).

## Build from source

On Debian Linux x64 with LLVM and Clang 19, run these commands from the
repository root. The output directory must be new.

```sh
./playground/scripts/build_linux_x64.sh
./build/linux_x64/towerc --version
```

The verified, checked-in compiler builds a Tower driver, which compiles and
links its successor. This needs Bash, GNU coreutils and the native GNU SDK,
but not CMake or Ninja. The [development bootstrap](bootstrap/README.md#linux-x64-self-build)
covers the toolchain layout, worker settings and the second-generation build.
Portable, pure-Tower releases are still a goal.

## Learn Tower

- [A tour of Tower](docs/tour.md): the language and its design, one runnable example at a time.
- [Language guide](docs/tower.md): the complete reference for `import tower;`.
- [Foundation](docs/foundation.md) and [modules](docs/modules.md): the low-level layer and how imports connect the layers.
- [JavaScript bridge](docs/javascript-bridge.md): JavaScript values, callbacks and promises for Tower compiled to WebAssembly.
- [Examples](scaffolding/examples): programs from collections to a [native Vulkan window](scaffolding/examples/tower_vulkan_window.md).
- [Sources](scaffolding): the [compiler](scaffolding/compiler), [library](scaffolding/library) and [backend](scaffolding/backend/README.md).

## Editor and GitHub support

The [Tower editor package](editors/tower/README.md) supplies a TextMate grammar,
`.tower` file association and basic VS Code editing support. It is usable locally;
it has not been published to the VS Code Marketplace or accepted into GitHub.

GitHub's language chart currently omits unrecognized `.tower` files. Its “Other”
category is not a bucket for unknown languages. The chart therefore does not yet
describe all of this repository's source. We keep the
[Linguist submission materials and remaining requirements](docs/github_language_support.md)
here, including metadata, a grammar and real-source sample candidates.

## Contributing

Contributions follow the workflow in [AGENTS.md](AGENTS.md), including the
full Jenkins check each change must pass before it is committed.

## Licensing

The new editor package has its own [MIT license](editors/tower/LICENSE), limited
to that directory. This repository does not currently declare a project-wide
license for the existing Tower sources. Third-party components retain their own
licenses. Candidate Linguist samples need explicit redistribution permission
before submission; the editor license does not grant that permission.
