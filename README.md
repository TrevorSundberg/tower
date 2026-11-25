# Tower

Tower is an experimental programming language with extensible syntax written in
Tower itself. Source files use the **`.tower`** extension. Bedrock supplies grammar
declarations, Foundation supplies typed operations, and Tower builds richer syntax
on those same nodes. Canonical Foundation source remains the semantic interchange
format.

**[Try the playground](https://tower-lang.org/)** ·
[Language guide](docs/tower.md) ·
[Foundation](docs/foundation.md) ·
[Modules](docs/modules.md)

```tower
import tower;

fn sum_to(count: i32): i32 {
    var total: i32 = 0;
    for (var i: i32 = 1; i <= count; i++) {
        total += i;
    }
    return total;
}

print(sum_to(10));
```

The playground runs compilation and execution in cancellable workers. It includes
graph and fast interpreters, WebAssembly execution, and optional native/backend
outputs. See the [playground documentation](playground/README.md) for supported
targets, limitations, build commands and deployment checks.

## Install the Linux x64 development compiler

On Ubuntu 24.04 x86-64, the prerequisites are Bash, curl, CA certificates, GNU
coreutils and the packages `llvm-19-dev`, `clang-19`, `libc6-dev` and `binutils`.

After the manager publishes package commit `20c3031d4d5688ba31d0c7ac96fa3268484cede2`, this command
installs the compiler built from `4a3aa2d6` into its own prefix.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/1d6ce635a6dc3facbce8057d2024379e34e8ed0a) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev 4a3aa2d6"
```

Host 4 verified a fresh install and a repeat from an HTTPS loopback mirror
of these Git bytes on Ubuntu 24.04.5. To run the [example program](scaffolding/tests/distribution_program.tower)
from a fresh directory, save it as `example.tower` and run the following commands.
Each prints `42`.

```sh
"$HOME/.local/Tower Dev 4a3aa2d6/linux-x64/towerc" example.tower --interpret
"$HOME/.local/Tower Dev 4a3aa2d6/linux-x64/towerc" example.tower --cc clang-19 -o example && ./example
```

### cd77 compiler

After publication of the cd77 candidate, use this command to install the compiler
built at `cd77a1f7` and the verified package from `a77dbf9f`. The versioned
prefix lets you keep an earlier installation alongside it.

```sh
installer=$(curl -qfsS -H 'Accept: application/vnd.github.raw+json' \
  https://api.github.com/repos/TrevorSundberg/tower/git/blobs/c31317261358b6fdb26586d389b23b040337b36b) &&
  bash -c "$installer" -- "$HOME/.local/Tower Dev cd77a1f7"
```

The installer prints the executable path. Repeating the command verifies the
installed copy. If the prefix already contains another version, choose a fresh
directory and use that path below. To try it, save the [sample Tower program](scaffolding/tests/distribution_program.tower)
as `example.tower` in a new directory. Run these commands from that directory.
Each prints `42`.

```sh
"$HOME/.local/Tower Dev cd77a1f7/linux-x64/towerc" example.tower --interpret
"$HOME/.local/Tower Dev cd77a1f7/linux-x64/towerc" example.tower --cc clang-19 -o example && ./example
```

The cd77 command and both example runs passed on Ubuntu 24.04.5 x86-64
against a local HTTPS mirror of the exact Git blobs. Execution against
GitHub remains a post-publication check.

### Previously published compiler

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

## Build and explore

Start with the [documented development bootstrap](bootstrap/README.md). It is a
hybrid Linux x64 development package; portable, pure-Tower compiler releases are
still a goal. The [backend build guide](scaffolding/backend/README.md) describes
the native compiler. Real sources live in [scaffolding](scaffolding), including
the [library](scaffolding/library), [compiler](scaffolding/compiler) and
[examples](scaffolding/examples).

## Editor and GitHub support

The [Tower editor package](editors/tower/README.md) supplies a TextMate grammar,
`.tower` file association and basic VS Code editing support. It is usable locally;
it has not been published to the VS Code Marketplace or accepted into GitHub.

GitHub's language chart currently omits unrecognized `.tower` files. Its “Other”
category is not a bucket for unknown languages. The chart therefore does not yet
describe all of this repository's source. We keep the
[Linguist submission materials and remaining requirements](docs/github_language_support.md)
here, including metadata, a grammar and real-source sample candidates.

## Licensing

The new editor package has its own [MIT license](editors/tower/LICENSE), limited
to that directory. This repository does not currently declare a project-wide
license for the existing Tower sources. Third-party components retain their own
licenses. Candidate Linguist samples need explicit redistribution permission
before submission; the editor license does not grant that permission.
