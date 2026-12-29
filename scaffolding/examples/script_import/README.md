# An editable Tower module in a native Linux executable

The stdin example imports a script as a module and calls its function
with the first byte from standard input.

```tower
import library.platform;
import script scripts.score;

var first: u8 = 0;
if platform_read(0, &first, 1) == 1 {
    print(score.script_entry(&first));
}
```

With the example input `P0`, the program prints `21`. The module also imports
its sibling `offset.tower`. [Stdin host](browser_host.tower) · [Score module](scripts/score.tower)

## Loading a saved descriptor through the session API

The native session example declares its executable-relative script descriptor
using the spelling supported by saved projects.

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

For an application using the installed Linux SDK, build the session example
with the ordinary executable driver. The driver installs the script and its
imports. The host reads the two-byte input file separately.

```sh
mkdir -p build/session-app
build/script-sdk/towerc scaffolding/examples/script_import/session_host.tower -o build/session-app/host
cp scaffolding/examples/script_import/scripts/score.tower.input build/session-app/scripts/
printf bbf | build/session-app/host
```

The three replies each report score 42 and one compilation.
[Build the SDK](../script_meter/README.md)

## Importing the guest image library

The [Linux resource supplement](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/50863cd6-temporal-resources.tar.gz)
contains the public Tower sources used to count entries on a particular
`TemporalGuestImage`. Extract it into a fresh copy of the development
compiler installation, alongside its `towerc` and `share` directory.
Recompile clients that use the image structure. A running owner holds a
lease on its image through repair and visitation.

The [external client](../../tests/temporal_guest_import.tower) switches the
observed input byte, refuses a third image and checks which callback runs
on each repair. With `SDK` set to the extracted compiler directory, run
the following from the checkout root in the Linux development environment.

```sh
tar xzf distributions/50863cd6-temporal-resources.tar.gz -C "$SDK"
cp scaffolding/tests/temporal_guest_import.tower "$SDK/consumer.tower"
"$SDK/towerc" "$SDK/consumer.tower" -o "$SDK/consumer"
"$SDK/consumer"
```

The client prints `69` after releasing all three images.

## Build and edit

The [Linux x86-64 download](https://raw.githubusercontent.com/TrevorSundberg/tower/aa6a58b0b8842bcc74596c9889e5a2c34d1a796d/downloads/f6229d1e-script-import-linux-x64.tar.gz)
includes the executable, editable sources, initial input and language resources
from revision `f6229d1e`. Its archive SHA-256 is
`a805980f999ba6c1675d8324845ebe4d68539b94b19bc49526ed26bc63c03b30`.
Unpack it, enter `tower-script-import-linux-x86_64` and run
`sha256sum -c SHA256SUMS`. Start `./tower-script-host` for Checked Fast or
`./tower-script-host --native` for recorded native execution. Both need system
LLVM 19.1. Native execution also needs LLVM 19's `ld.lld` on PATH and
executable mappings under `/tmp`. In this release, enter `b` after saving
the source or `f` after changing the input to see the execution receipt.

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

To see an execution whose result stays equal, start with the shipped `P0`,
load with `b`, save `p0` and enter `f`. Both first bytes have the same low
five bits. The repair reports `score=42 compiles=1 reruns=1`. Enter `b`
again to see `reused score=42 compiles=1 generation=1`. A source request
reports whether it recorded or reused a generation. An input request reads
the repair count from its history. After rejection, `retained_callbacks`
counts callbacks in the surviving generation. Each reply is written by the
native host after the request finishes.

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
native pointer width, execution provider, profile, fuel and entry contract. Every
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
the native compiler libraries. The default guest provider is Checked Fast.

## Opt-in GNU/Linux x86-64 machine code

Put LLVM 19's `ld.lld` on
the host's trusted `PATH` and provide a writable `/tmp` that allows
executable mappings. Run the focused regression from the build directory
with `cmake --build . --target check-script-native`.

| Invocation | First use | Later edits and effects |
| --- | --- | --- |
| `tower-script-host --native` | `b` compiles and records a frame-v1 entry from the two input bytes. | `b` checks the observed source files. A changed module must compile, link, load and record successfully before replacement. `f` repairs the published input. |
| `tower-script-host --native --watch` | Immediately records the frame-v1 entry. | Linux notifications trigger the same native provider with the observed source and input bytes. Either flag order works. |
| `tower-script-host --native-once` | Immediately compiles and calls the ordinary entry with the input buffer, then exits. | One ordinary call can write the buffer or call resolvable foreign functions, including writing to stderr. There is no recording, rollback or replay. |

For recorded mode, try replacing `convert(usize, value) + 5` in the leaf
with `convert(usize, value ^ 1) + 4`, then request `b` with the shipped
`P0` input. The new entry still returns 21. The host prints score 42,
two compilations and one consumer call. Replacing the expression with
`convert(usize, value) + 8` gives score 48 and two consumer calls.
The host caches its pure `host_score` result by guest return value.
This example has one scalar consumer. To start a source check separately,
enter `a`, then `b` to join it. EOF joins and discards pending work.

The file worker owns the type-checked Foundation root and function list.
After join, the provider borrows those exact entities to emit optimized,
strict, position-independent x86-64 code. It writes the object into a
new private directory and invokes `ld.lld --threads=1 -shared` with that
single input. The Tower hosted ELF linker builds the host executable.
The DSO uses the platform object linker in the same role as the earlier
loaded-module example. The loader opens its own absolute output path
with immediate symbol resolution and transfers its handle and selected
export to the temporal image. After lowering, the recorded native
generation can release its compiler world and keep its input snapshots.
The active history holds the image through repair and visit callbacks.
Closing or replacing the last owner permits unload. [Provider](../../host/script_native_linux.tower)

The recorded ABI passes the registered bytes and a borrowed temporal
frame. The native revision selects item zero, `NativeFrameV1`, the host
pointer width and zero fuel. Frame lowering checks the module before the
call. It accepts supported scalar loads, stores, registered range moves
and private direct calls. It rejects unsupported operations, including
foreign calls, even in a defined function the entry never reaches.
Runtime hooks track reached byte accesses and can refuse an invalid range
or changed access shape. Native instructions have no step limit. Both
modes run trusted code with native arithmetic and process-level failure
behavior. Ordinary first use can call available process symbols and
immediate binding reports missing runtime symbols during load.

The provider and the linker/toolchain environment are fixed for a resolver
lifetime. Starting a new process constructs a fresh publication. Only the
Linux host imports the native provider. The browser requires no native
loader, executable mapping or linker. Watch delivery is a separate input
boundary.


## Follow edits on Linux x86-64

The [native watch download](https://raw.githubusercontent.com/TrevorSundberg/tower/758f049e73cc8c05c833614377883a67c2b2042b/downloads/50863cd6-script-watch-linux-x64.tar.gz)
includes the executable and editable sources from `50863cd6`. Unpack it and
start `./tower-script-host --native --watch` with LLVM 19's `ld.lld` on PATH.
Follow the included README to move a load from byte zero to byte one while
the score stays at 42. Then edit each byte in turn. The first edit shows
`callbacks=0`. The second shows `callbacks=1` and changes the score to 44.
The host picks up all three saves automatically.

Run the same executable with `--watch` and leave stdin open. It loads the
example immediately. A parent-directory inotify event for a subscribed
basename wakes the host. Save or rename over the entry, a transitive module,
or the two-byte input to see the next result. An equal save is silent. Enter
retries a refused batch. Type `q` or close stdin to join and exit.

Each reply gives the cumulative number of source compilations and the number
of guest callbacks entered for that submission. In watched native mode,
`consumer_calls` counts calls to the host's score function. It increases
when the published guest result changes or the first result arrives. A source replacement
records one fresh call. Input alone repairs the accepted history and can
enter zero calls when the guest did not read the changed byte. A reached
`print` can enter a callback and refuse the recording. The previous result
and revision stay available.

To try the tested Checked Fast watcher on Linux x86-64, unpack the
[example archive](https://raw.githubusercontent.com/TrevorSundberg/tower/5c9525e2bf7c36077f5611b4d3a29caa1f81ac67/downloads/17f6ef1a-linux-x64-script-watch.tar.gz)
in a writable directory and follow its README. Its two-byte data file,
`scripts/score.tower.input`, is separate from the Tower source. With
input `P0`, append `// label A` on its own line to `scripts/offset.tower`.
Then change the A to B. On this build both saves keep the score at 42,
each adds one compilation, and each enters one guest callback. Changing
`+ 5` to `+ 8` then gives 48. The callback count lets you see the work
even when the result stays equal.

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

## Watch one script from an ordinary Linux application

Download the [runnable Linux x86-64 application](https://raw.githubusercontent.com/TrevorSundberg/tower/289815c94d02764491eac0702a83fdd1818dc49e/downloads/native-watch-app-c04b594e.tar.gz).
Extract it, enter `native-watch-app`, run `sha256sum -c SHA256SUMS`, then
run `PATH=/usr/lib/llvm-19/bin:$PATH ./app`. The archive includes the
editable scripts and their two-byte input.

To rebuild it, extract the [matching Linux x86-64 development SDK](https://raw.githubusercontent.com/TrevorSundberg/tower/289815c94d02764491eac0702a83fdd1818dc49e/downloads/tower-linux-x64-c04b594e.tar.gz).
Run `sha256sum -c SHA256SUMS` in `tower-linux-x64` and add that directory
and `/usr/lib/llvm-19/bin` to `PATH`. From `native-watch-app`, run
`mkdir -p installed && towerc program.tower -o installed/app`. To build
the repository's [native watch application](native_watch.tower), use the
command below from the repository root. The SDK's resource tree supplies
`library.script_native_watch`, `script-native-linux-x64.a` and
`script-linux-x64.a`. The build host needs Clang and the Linux GNU target SDK
with glibc startup objects and the Debian LLVM 19.1 shared library. The target
process needs glibc, a loader-visible `libLLVM.so.19.1`, LLVM 19's `ld.lld`
on PATH, inotify, and a writable `/tmp` that permits executable mappings.

```sh
mkdir -p installed
towerc scaffolding/examples/script_import/native_watch.tower -o installed/app
./installed/app
```

Move the whole install directory together. The compiler installs the script,
its transitive source and grammar dependencies, and the two-byte
`scripts/score.tower.input`. Starting the app in a terminal prints score 42.
Save `Q0` to that input to see score 44 and one repair. Saving `Q1` then
keeps 44 with zero entries. Enter `q` to close. The ordinary Checked Fast
application imports `library.script_import` alone and links glibc.
A static import compiles the source into the executable.

Import both `library.script_import` and `library.script_native_watch` to
declare a script and open its watch. One coordinator owns the handle until
`script_native_watch_close`. Call `script_native_watch_service` with a wake
file descriptor (or −1) and a poll timeout in milliseconds (−1 for an
indefinite wait). A ready wake descriptor takes priority and remains available
for the client to read. During compilation, service joins the worker before
returning. A wake requested during that join is available on the next call.
Allow for compilation time in addition to the poll timeout.

`Published` makes the current value and generation available, including
restoration of the last accepted bytes. `Rejected` exposes the previous
publication and the failed request's entry count. A later changed snapshot
can recover. `Idle` includes equal saves and timeouts. `Failed` reports a
transport or resource failure. `entries` counts actual guest code entries
during the call, including refused recordings. `repairs` counts callbacks
rerun by input repair. `retained` counts calls in the published history.
The example's `consumer_calls` counts executions of its own score function.
A fresh source recording can keep the same score, and a refused image can
consume a generation number before a later image publishes.

## Calling a scalar export from a native watch

The [caller](scalar/caller.tower) imports `script scripts.score` and calls
`score.score(rounds)`. The [export](scalar/scripts/score.tower) takes and
returns an `i32` and calls its own points helper. The watch takes the low
four bits of the first input byte as the round count. The shipped input
`30` selects three rounds. The export prints 20 and then the round count, 3.
The helper returns 1, 2 and 1, and the host doubles their sum. The first three terminal lines are

```text
20
3
score=8 compiles=1 generation=1 entries=1 repairs=0 retained=1 consumer_calls=1
```

Build the Linux x64 SDK from these sources and install the example with its
compiler. In the documented LLVM 19 environment, run from the checkout root

```sh
bash playground/scripts/build_linux_x64.sh build/scalar-sdk
mkdir -p build/scalar-app
build/scalar-sdk/towerc scaffolding/examples/script_import/scalar/watch.tower -o build/scalar-app/watch
build/scalar-app/watch
```

A separate target SDK needs the usual `--cc` and `--sysroot` arguments.
The build uses the matching `script-native-linux-x64.a` and
`script-linux-x64.a`. Move the complete installation together. It contains
the caller, its two-byte input, the score and points sources, and the
language resources. At runtime provide glibc, loader-visible LLVM 19.1,
LLVM 19's `ld.lld` on PATH and a writable `/tmp` allowing executable
mappings. In the installed `scripts/score.tower`, change `print(20)` to
`print(21)`. The terminal appends the replacement guest output, `21` and
`3`, then reports score 8 with one caller entry and one cumulative consumer
call. Edit the installed `scripts/points.tower` and change the bonus
from 2 to 4. The next publication reports score 12. An equivalent rewrite
enters the caller again and keeps the downstream `consumer_calls` count.

The frame-v1 compiler admits one resolved scalar import per caller image.
The caller object references the callee's framed export with one trailing
history argument. A library build can use an imported declaration as its
interface. The watch needs the exported Tower definition and its dependencies
in the installed source graph. It lowers the two objects independently and
binds them in a private ELF image. An edited source triggers a new candidate
image. Its recording must succeed before the incumbent retires. A refused
candidate leaves the old return and code available for input repair.

The single Linux watch records ordinary `print(i32)` calls in the separate
export and its private helpers, up to 65,536 bytes per invocation. The
watch exposes the committed guest bytes in `output[0..output_size)`, in
call order, until the next service call or close. `output_changed` reports
a change to those bytes, including replacement with empty output. On
`Rejected`, the previous bytes, value and generation remain available.
The terminal appends changed guest bytes before the host status line.

The [regression](scalar/checks.tower) checks output-only edits, suppressed
downstream calls, an unread input edit, clearing the output, and restoration.
Both a refused source candidate and a failed input repair reach a print
before failure. Run it in a private installation with
`ctest -R tower-script-scalar --output-on-failure` in a native driver-test build.
