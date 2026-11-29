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
