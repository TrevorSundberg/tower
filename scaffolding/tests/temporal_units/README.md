# Retaining two native compilation units

On Linux x64, build the opt-in client with the published bootstrap and the
native LLVM 19 toolchain. Run these commands from the checkout root.

```sh
export TOWER_NATIVE_BUILD="$PWD/build/retained"
bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1
cmake --build "$TOWER_NATIVE_BUILD" --target tower-retained-units
```

Pass the installed resource directory, the two absolute source paths in
entry/library order, and an existing directory dedicated to these outputs.
This sends two unchanged requests to one process.

```sh
mkdir -p "$PWD/out"
printf bb | "$TOWER_NATIVE_BUILD/tower-retained-units" retained \
    "$TOWER_NATIVE_BUILD/share/tower" "$PWD/entry.tower" "$PWD/neighbor.tower" "$PWD/out"
```

For an editing client, keep stdin and stdout open. Freeze the input files,
send the single byte `b`, and read lines up to `reply=...`. Inspect the
`ok` field before using the files. Then edit the project and send another
request. EOF closes the session. Use `direct` for the fresh-owner control.
`TOWER_UNIT_TRACE=1` reports resolved paths including failed candidates,
file identities, cumulative batch creations and per-request kernel counts.

Success writes `entry.foundation`, `entry.o`, `neighbor.foundation` and
`neighbor.o`. A source failure reports the compiler diagnostic on stderr
and withdraws all four paths before replying. The resource directory,
initial Bedrock/Foundation texts, target (optimized Linux x64), options,
entry paths and one-worker budget belong to the session. Each unit owns its
world and joined program until invalidation or EOF. Each successful request
formats both programs and emits both objects.

The client observes native resolver probes, including an absent sibling
that could later shadow a library module. It rechecks those probes using
the same filesystem reader. Each reachable source image has a path and a
unit-local TemporalFile identity. Growing beyond a history's storage opens
a new identity. Recompilation drops paths that the compiler stopped reading.
The host must serialize edits with requests and wait for the reply before
reading output. The earlier fixed-input admission remains in `checks.tower`.

The `bytes` mode uses the same resolver and compares immutable byte copies
on each request. The `body` mode uses the temporal file histories. It can
repair a one-digit edit in a library of single-line exported i32 functions.
The selected function returns its parameter, or a sibling call on that
parameter, combined with a decimal literal by addition, subtraction or
multiplication. Unchanged functions must pass the closed-body admission
check. The experiment checks the five installed grammar/type inputs against
the b7524317 profile. Other input shapes go through whole-unit compilation.

On admission, one temporary frontend receives the changed definition and
the sibling signatures in declaration order. After the join, the coordinator
compares the selected function's canonical Foundation with the retained
function carrying the newly checked integer. It restores the old bits if
the comparison fails. Only the formatter and native backend can consume
the retained program. Its source document and retired semantic context
are unsuitable for further editor or semantic queries. All diagnostics for
a full retry use a fresh batch and the actual source.

The trace gives distinct definitions from the entry path in each successful
program, including reuse on whole-unit hits. Kernel counts include imported
definitions, the type prelude and work attempted on failed builds. The
`body_controls` fixtures exercise a staged call, an untaken division by
zero, a local rename and stale use, and two successive edits in the middle
of a library.

## Consecutive grammar and program edits

Build the optional native client above. The Tower regression starts one
client per mode and keeps its command stream open across every edit. Run
both modes in the same fresh working directory so error paths compare
exactly. These commands assume Linux x86-64, the LLVM 19 tools and Bash.

```bash
set -eu
export PATH="$(llvm-config-19 --bindir):$PATH"
b=$(realpath "$TOWER_NATIVE_BUILD")
w=$(mktemp -d)
export TOWER_EDIT_DRIVER="$b/tower-retained-units"
export TOWER_EDIT_RESOURCES="$b/share/tower"
export TOWER_EDIT_RUNTIME="$w/runtime.o"
"$b/towerc" scaffolding/tests/temporal_units/live_edits.tower --jobs 1 --emit object -o "$w/test.o"
clang -c "$TOWER_EDIT_RESOURCES/runtime-host-linux-x64.ll" -o "$w/host.o"
clang "$w/test.o" "$w/host.o" -o "$w/test"
clang -O2 -c "$TOWER_EDIT_RESOURCES/runtime-linux-x64.ll" -o "$TOWER_EDIT_RUNTIME"
cd "$w"
TOWER_EDIT_MODE=direct ./test
TOWER_EDIT_MODE=retained ./test
```

Each labeled directory holds the three source snapshots, driver reply,
Linux process identity and diagnostic bytes for that request. Success adds
both units' canonical Foundation and objects, a linked guest and its output.
The test checks the literal output, owner creations, semantic reuse and
withdrawal on failure. It compares retained products and diagnostics with
the direct run and restored revisions with their earlier snapshots. The
grammar import case changes only the provider while the same process serves
the consumer. The sibling unit exercises the same spelling outside that scope.

Set `TOWER_FUNCTION_EDITS=1` for the 15-request function corpus. In one
fresh working directory run `direct`, `retained`, then `body` using the
same executable and source paths. Use the absolute canonical resource
directory for the digit-repair profile. The longer expression preserves
both surrounding definitions. For a red test of selective checking run
the body sequence with `TOWER_REQUIRE_FUNCTION_REPLAY=1`. It fails at
the first longer expression if the library checks either sibling again.
The staged subset has two reached evaluations of one leaf through different
call chains and a third evaluation with an untaken call. The host 4
evidence packet includes the additional interpreter and live-query observer
used to identify the missing dependency before the joined result returns.
