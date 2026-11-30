# Watching an imported source through parser token construction

This Linux x86-64 fixture edits the script-import example on disk. The
Linux script watcher arms an inotify watch and submits a frozen file through
`script_flush`. The ordinary resolver's `script_read` supplies the
import to the native driver's module environment. The private executable
links the same driver and compiler entry objects as the import-driven
Linux build. Its command line selects a subscribed file in the project.

## Reproduce

Use Debian LLVM 19, Clang with LLD, the checked-in Linux x64 bootstrap and
a fresh work directory. The edit build with EOF keeps its ordinary object
files for the private link. The separate distribution supplies the cold
compiler. For an extracted SDK set `TOWER_LLVM_ROOT` and `TOWER_SYSROOT`
as for the ordinary Linux build.

```sh
set -eu
work=$(mktemp -d)
mkdir "$work/objects"
env -u TOWER_BOOTSTRAP_COMPILER bash playground/scripts/build_linux_x64.sh \
    --edit ordinary compiler/units/parser.tower "$work/units" </dev/null
env -u TOWER_BOOTSTRAP_COMPILER bash playground/scripts/build_linux_x64.sh "$work/cold"
testdir=scaffolding/tests/watched_lexer
bash "$testdir/build.sh" "$work/units" "$work/objects"
bash "$testdir/run.sh" "$work/units/package/watched-lexer" "$work/cold/towerc" "$work/results"
```

The result directory holds cold and watched objects, Foundation text, exact
stderr, the recorded token and contextual LR requests, and linked guest
calls on P0, Q0 and P1. The duplicate save reuses the previous artifact.
For each changed save, the matrix first denies the watch diff budget and
then changes the on-disk file before allowing submission. The compiler
must consume the already observed bytes. Setting `FAIL_HANDOFF=1` for a
run with fresh output paths also refuses the first world-local label
allocation, checks disposal, and retries the pending submission. That
control intentionally adds the failed compiler request's diagnostic to
stderr, so run it separately from the default stderr comparison.

## Ownership and scope

The provider lends a single immutable input row until the synchronous
driver returns. A successful provider read identifies the buffer from
which the module creates its `SyntaxSource`. The scanner sees a second
source owned by the syntax session. The fixture tracks both allocations
through their last release. All saves run at one compiler worker.

One history owns the file bytes, the published label bytes and a word
holding successive match lengths. Each match reads its actual UTF-8
and DFA inputs. The selector reads the preceding historical write to
the shared word. Frozen table copies carry no pointers into the previous
world. A live table mapping is retired at lexicon destruction and the end
of the request. Admission compares the alphabet, transitions, accepting
states and candidate metadata. Contextual LR queries, literals and
declaration checks continue to execute in the caller.

The plain-token callback subscribes separately to the spelling range. It
executes the ordinary `syntax_match_token` on preallocated scratch,
publishes the label bytes and returns the computed absolute start. The
live scanner supplies ID, base, offset and extent each time. Signature
changes record a new call. A file-size change starts a new history, and
a replaced signature discards obsolete calls before the next repair.
The scanner creates normal world-owned match entities. The fixture moves
a private label allocation into each node and takes it back only at the
payload finalizer. It checks the actual length, terminator and bytes
before reusing them. LR shifts, reductions, comment attachment,
diagnostics, checking, code generation and linking keep their ordinary
ownership and execution.

`match`, `winner` and `token_builds` count entry into their respective
operations in shared mode. `visits` and `token_requests` include hits.
`frontend` counts entries through the ordinary compilation link. The
direct comparison has no historical matcher or winner callbacks.
`label_moves` counts world deliveries that avoided a spelling copy.
`owned` covers the history, its indexes, scratch and retained label
capacities after drain. Watch buffers, the compiler worlds, allocator
overhead and process peak RSS have separate accounting.
