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
tablet or computer. Choose **New project** and give it a name. Its
`main.tower` prints `42` under **Instructions & results**. If **Auto execute**
is off, choose **Execute**.

To compile locally, run one command or [download an archive](https://github.com/TrevorSundberg/tower/releases/latest).
The portable release bundles Node, the WebAssembly compiler and its linker.
You can build native programs without installing any other tools.

**macOS** (Apple silicon or Intel) **or Linux** (Arm64 or x64 with glibc)

```sh
curl -fsSL https://github.com/TrevorSundberg/tower/releases/latest/download/install.sh | sh
```

**Windows x64** (PowerShell)

```powershell
irm https://github.com/TrevorSundberg/tower/releases/latest/download/install.ps1 | iex
```

On macOS or Linux, open a new terminal. In PowerShell, you can use the
same window. Run `tower --version` to check the installation.

### Your first program

Save these two lines as `hello.tower` in an empty folder.

```zig
import tower;
print(42);
```

In that folder, compile and run it in one step. It prints `42`.

```sh
tower --run hello.tower
```

To keep the executable, compile it with just the file name.

```sh
tower hello.tower
```

Run `./hello` on macOS or Linux, or `.\hello.exe` in Windows PowerShell.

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

Contributions follow the workflow in [AGENTS.md](AGENTS.md). Each change has to pass the
[complete check](docs/ci/check.md) before it gets into `main`. That runs on your own computer.
Let Git start it, once in each clone, in its top folder:

```sh
git config --unset core.hooksPath; git init --template=.githooks/template
```

`sh .githooks/check --land` then brings your commits into `main`.
[Platform checks](docs/ci/platform-checks.md#how-a-commit-gets-into-main) explains both.

## Licensing

Tower is under the [MIT License](LICENSE), Copyright (c) 2026 Trevor Sundberg:
the compiler, the standard library, the editor package, the tools and the
tests. Third-party components retain their own licenses and notices.
