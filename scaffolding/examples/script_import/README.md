# An editable Tower module in a native Linux executable

The host declares an executable-relative script in ordinary Tower source.

```tower
import library.script_import;

script import "scripts/score.tower" as score;
```

The opt-in grammar expands to a typed `ScriptModule` declaration. The
descriptor holds a path. Declaring it does no I/O. The published Linux
bootstrap already supports this grammar replacement. Source formatting keeps
the declaration, and Foundation formatting emits the descriptor and its
initialization. Load the module by passing the descriptor to `script_open`,
then call `script_begin` and `script_finish` on demand. See [the host](host.tower).

The module defines `export fn script_entry(bytes: u8*): usize`. The resolver
checks the declaration's source file, export, body, parameter and return type
before invoking it. Its ordinary transitive imports participate in the same
compile. Top-level executable statements are rejected. The entry sees a
registered byte region. Checked Fast executes reached guest operations with
65,536 steps of fuel. Reached foreign calls, printing, allocation and
out-of-region accesses can refuse a recording. A changed access shape can
refuse an input repair. The host reports failure and keeps the last
published call. Ordinary host code, including `host_score`, executes as
native instructions outside the guest history.

## Build and edit

Use the [documented Linux x64 development environment](../../../bootstrap/README.md).
From the checkout root, run

```sh
export TOWER_NATIVE_BUILD="$PWD/build/script-native"
bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1
cmake --build "$TOWER_NATIVE_BUILD" --target check-script-import
cp -R "$TOWER_NATIVE_BUILD/script_import" "/tmp/Tower script example"
cd /
"/tmp/Tower script example/tower-script-host"
```

Use a fresh destination for the copy. It contains the executable, two editable
Tower sources, a two-byte input file and the five language sources. The host
uses its own executable path to find them and needs system LLVM 19.1 on Linux.
The check target also builds a static-import control that runs the same source
and input as native code. That executable links the ordinary runtime.

Type `b` and Enter to load the guest. The first reply reports score 42 and one
compilation. A second `b` keeps both values. In the copied package, change
`+ 5` in `scripts/offset.tower` to `+ 8`, then type `b`. The score becomes
48. Introduce an unknown name and type `b` twice to see the compiler
diagnostic, its path, and an unchanged compile count on the second failure.
Fix the name and type `b` to resume.

Use `f` to reread `scripts/score.tower.input`. It must contain exactly two
bytes. The sample reads the low five bits of the first byte. Relative to the
shipped `P0`, saving `P1` schedules zero callbacks. Saving `Q1` schedules
one. For example, write the latter with `printf Q1 > scripts/score.tower.input`
from the copied package. End stdin to close the host. Its exit status reports
an outstanding refusal. This example asks for file snapshots on command.

## Ownership and cache identity

One coordinator serializes operations on a stable resolver. Give each resolver
lifetime a unique nonzero catalog namespace. Freeze files from begin through
finish. The Linux worker reads the previous immutable path/status/byte probes
and builds a candidate in its own one-lane world. The coordinator may still
visit the old publication while the worker runs. Finish joins before publishing,
and refuses inside an active visit. Retry finish after the visit returns.
Close joins and discards pending work. A revision ticket can outlive the
old world. Passing it to repair or visit checks its namespace and generation.

Each resolver fixes the executable-relative entry, resource path, compiler,
native pointer width, Checked Fast profile, fuel and entry contract. Every
load rechecks direct inputs and observed resolver probes, including absent
siblings that could shadow an import. A byte-equal save reuses the publication.
On changed bytes the source diff reports replacement ranges for the first
mismatch. The resolver checks the entire candidate module graph and records
the new entry with the previous committed input. Input-only edits use the
existing guest read set. Deterministic semantic rejections retain their
observed inputs and formatted diagnostic. Recording failures may depend on
the input and can be retried. There is one accepted and at most one failed
source snapshot per resolver. The cache is process-local.

The package enumerates this example's runtime files in the native build
target. An application that adds a new transitive source must ship that
source at its resolver path. This target uses the Linux thread transport and
the native compiler libraries. The guest uses interpreted Fast instructions.

## Follow edits on Linux x86-64

Run the same executable with `--watch` and leave stdin open. It loads the
example immediately. A parent-directory inotify event for a subscribed
basename wakes the host. Save or rename over the entry, a transitive module,
or the two-byte input to see the next result. An equal save is silent. Enter
retries a refused batch. Type `q` or close stdin to join and exit.

Each reply gives the cumulative number of source compilations and the number
of checked guest callbacks entered for that submission. A source replacement
records one fresh call. Input alone repairs the accepted history and can
enter zero calls when the guest did not read the changed byte. A reached
`print` can enter a callback and refuse the recording. The previous result
and revision stay available.

The controller copies the batch images and continuing observations into the
worker request. An offered deletion shadows the filesystem just like offered
bytes. Newly discovered imports use the ordinary disk reader. The coordinator
reconciles the resulting paths, including unsuccessful lookup candidates,
after submission. A refused batch retains queued changes and keeps their
subscriptions through retry. A successful source and input batch records
once with the submitted input before replacing the old owner. Collection
observes each path independently. Atomic replacement gives one opened file
image per observation.

The focused CTest selection is `ctest -R tower-script-import-watch
--output-on-failure` in a native driver-test build. The Tower fixture checks
a rename between observation and resolution, refusal of a snapshot allocation,
dependency repair, callback counts, a fresh Graph interpreter result and
close with the worker blocked inside an import read.
