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
  `tower` compiles through LLVM for Linux, Windows, macOS and WebAssembly.
- **GPU shaders in plain Tower.** Tower functions compile to SPIR-V for
  Vulkan and WGSL for WebGPU. The graphics library drives Vulkan, WebGPU,
  Direct3D 12 and Metal.
- **Compile time is just Tower.** `comptime` runs ordinary code with the
  same interpreter and arithmetic as run time.
- **Provable memory safety (in progress).** The Stronghold profile admits
  only code it can check, and Cornerstone checks proofs in Tower.
- **Tower compiles Tower.** The compiler is written in Tower and builds its
  own successor.

## Install

**[Run Tower in your browser](https://tower-lang.org/playground/)** on a phone,
tablet or computer. No installation required.

For a local compiler, run one command or [download an archive](https://github.com/TrevorSundberg/tower/releases/latest).
The compiler includes its runtime and linker.

**macOS or Linux** (Apple silicon, Arm64 or x64)

```sh
curl -fsSL https://github.com/TrevorSundberg/tower/releases/latest/download/install.sh | sh
```

**Windows x64** (PowerShell)

```powershell
irm https://github.com/TrevorSundberg/tower/releases/latest/download/install.ps1 | iex
```

Open a new terminal. Save the program above as `hello.tower`, then compile it.

```sh
tower hello.tower
```

Run `./hello` on macOS or Linux, or `.\hello.exe` on Windows. It prints `42`.
To compile and run in one step, use `tower --run hello.tower`.

[Install a specific version or commit](docs/install.md) ·
[Build from source](docs/install.md#build-from-source) ·
[Playground guide](playground/README.md)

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
