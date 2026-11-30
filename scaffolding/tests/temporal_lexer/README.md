# Retaining a native lexer candidate

[Download the Linux x86-64 example](https://raw.githubusercontent.com/TrevorSundberg/tower/cd65d8298492af9a69012de1b4901df42696692d/downloads/01b6555f-lexer-replay-linux-x64.tar.gz)
and follow its README to run five source revisions through one compiler
process. The package includes the checked executables and editable inputs.
It requires the LLVM 19.1 shared library. The receipt counts entries into
the lexer matcher and winner selection. The final example links the two
objects and runs them for an independent score check.

This Linux x86-64 experiment compiles the real script-import example through
the native driver's ordinary entry. The editable file can be either the entry
module or its import. A private link records calls to the lexer's
`lexicon_candidate` on a complete frozen source snapshot. The ordinary
compiler executes the contextual-token and literal paths and consumes each
returned choice. The driver creates a fresh compiler request for every save.

## Reproduce

Use the checked bootstrap, LLVM 19 and fresh directories. From the repository
root, run the following commands.

```sh
set -eu
work=$(mktemp -d)
mkdir "$work/objects" "$work/results"
env -u TOWER_BOOTSTRAP_COMPILER TOWER_NATIVE_BUILD="$work/native" TOWER_BUILD_JOBS=2 \
  bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1
t=scaffolding/tests/temporal_lexer
bash "$t/build.sh" "$work/native" "$work/objects"
bash "$t/run.sh" "$work/native" "$work/results"
```

The results directory contains the exact source revisions, native objects,
Foundation, stderr, callback counts and linked guest outputs. Each cold
product comes from a new uninstrumented process on the same file path.
Each checked retained run compares the full candidate choice with a native
call, including the style pointer and existing LR query count. The controls
cover comments, string contents, an activated return statement, a custom
skip rule and its edit, malformed source and recovery. A valid position
observer uses the grammar supplied by `library.testing`. The semantic
dependency control changes the byte selected by the guest and runs both
versions on `P0`, `Q0` and `P1`.

## What runs

The matcher and candidate bodies come from the ordinary compiler's emitted
LLVM. The build links the real UTF-8 decoder, inlines the DFA step, and
extracts both functions. The instrumentation tool gives each a borrowed
frame and redirects scalar loads to the registered history. It retains
the candidate's private output scratch. Inside the candidate, the call to
the matcher becomes a load of that invocation's published match length.
The matcher and the candidate run as two synchronous callbacks. Both opt in
to variable byte reads. The explicit adapter publishes their results using
ordinary temporal stores. The runtime updates subscriptions even when a new
read path produces the previous match length.

Each reached call ordinal owns an image. The controller packs the counted
source bytes, start, length, previous winning length, table data and entry
metadata into it with all pointers rebased to owned storage. The matcher
reads the actual frozen grammar through the hooks. A new image is required
when the packed extent changes. A selected style maps back to the live
caller's entry. An unselected candidate leaves the caller's choice intact.
The experiment admits a source by length and full byte equality at the
native call. Duplicate file contents can therefore enter the same measured
set. Each reached call still supplies its own complete compiler arguments.

The `dfa` and `select` counters count entered history callbacks, including
initial recording. `repair_callbacks` is the runtime count for repairs.
In check mode the separate cold oracle also executes. Direct mode uses
the same caller and the ordinary candidate throughout. The `frontend`
and `syntax_next` counters cover calls crossing the respective linker
wrappers. A compile can also call parser functions within their defining
object. Capacity counts the retained history payload and allocated vector
capacities. Peak RSS includes the entire process.

On the published example, a same-size comment edit reached the DFA's load
of byte 90. It reran one match and zero candidate selections. The frontend
compiled again. This prototype has a single synchronous owner, incurs
per-call image preparation, and retains storage up to the maximum ordinal
reached. It does not retain parser entities, semantic worlds, generated code
or guest invocations across saves. The native watch/provider path remains
a separate qualification. Measurements are in the
[research journal](../../../docs/temporal-opcode-research-journal.md#retaining-ordinary-lexical-dfa-candidates-on-imported-source-edits).
