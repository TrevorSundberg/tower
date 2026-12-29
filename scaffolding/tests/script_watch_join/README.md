# Two watched scripts in one Linux application

The application imports two executable-relative scripts. Both import
`adjust.tower`, which imports `shared.tower`. Only the left script also
imports `bonus.tower`. The host reads both results, stores their sum, and
reads the sum to compute the score. Its framed arithmetic and retained
history come from the [explicit-submission control](../script_host_join/README.md).

The Linux pair service takes distinct resolver namespaces and a nonnegative
quiet interval in milliseconds. This example uses 10 ms. An equal observation
leaves the deadline unchanged. Each armed pair owns one inotify instance. Paths in the same directory
share a kernel watch and are matched by basename. On a
completed collection, the coordinator copies the accepted and pending bytes
in dependency order. A newly discovered import is read through the ordinary
resolver. The second owner receives discoveries made by the first. Dependency
paths include missing local candidates and transitive modules.

Service returns the same event kinds as the single-script API. A published
pair is valid until the next service call or close. Entries count actual
native guest calls in this submission. Compilations are cumulative per
owner. A refused submission retains the last published values and generations.
An image that recorded successfully before its sibling refused consumes a
generation number. A sole data edit repairs the live history. When a batch
affects both owners, the coordinator stages each input replacement on its
incumbent history. If a changed producer has a recorded reader, it cancels
the edit and records a private history against the live image. Otherwise
it holds the edit open. Once both owners accept, ordinary repair commits
the staged bytes. A refusal cancels the open edits and drops private histories.
Only the caller thread publishes. The application runs its host history
and writes stdout after service returns.

## Try the packaged example

On Linux x86-64 with glibc, libLLVM.so.19.1 and `ld.lld` on PATH, extract the application, enter `tower-paired-watch` and run `./app` with stdin open. Save a change to the left or right input in `scripts/` and watch the per-guest entry counts. Each input file contains two bytes. Saving the same bytes leaves the watcher idle. To see a source edit converge, append a comment to `scripts/shared.tower`. Both compilation counters advance. When the lowered LLVM modules match the accepted ones byte for byte, the Linux provider reuses their optimized objects. It still links and loads each script. Both guest entry counts are zero, the host keeps its score, and the publication prints one line. Change the number returned by the shared function to see both guests run. Enter `q` to close. The matching SDK rebuilds the application from the included Tower sources. [Application](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-paired-watch-a4969039.tar.gz) · [SDK](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-linux-x64-a4969039.tar.gz)

## Build and replay

Use Linux x86-64, glibc development files, LLVM 19.1, and the Linux SDK built from this source. Run the following from the repository root with
`SDK` set to the extracted SDK directory. The application owns its joined history. The installed native archive supplies
the watch service. Only the separate cold oracle links the test provider. The normal
driver discovers both script descriptors and installs the complete
editable input tree.

```bash
set -eu
export PATH=/usr/lib/llvm-19/bin:$PATH
s=$PWD/scaffolding
t=$s/tests/script_watch_join
out=$(mktemp -d)
mkdir "$out/install"
c=$SDK/towerc
"$c" "$s/tests/script_host_join/calculation.tower" --library --jobs 1 -o "$out/plain.o"
"$c" "$s/tests/script_host_join/calculation.tower" --library --jobs 1 \
  --execution-profile "$s/tests/temporal_frame/execution.profile" -o "$out/frame.o"
"$c" "$t/provider.tower" --foundation "$s/foundation.tower" --library --jobs 1 -o "$out/provider.o"
"$c" "$t/cold.tower" --jobs 1 --link "$out/provider.o" --link "$out/plain.o" -o "$out/install/cold"
"$c" "$t/joined.tower" --jobs 1 --library -o "$out/joined.o"
"$c" "$t/program.tower" --jobs 1 \
  --link "$out/joined.o" --link "$out/plain.o" --link "$out/frame.o" \
  --depfile "$out/app.d" -o "$out/install/app"
"$c" "$t/replay.tower" --jobs 1 -o "$out/replay"
"$c" "$t/input_replay.tower" --jobs 1 -o "$out/input_replay"
"$c" "$t/grammar_replay.tower" --jobs 1 -o "$out/grammar_replay"
"$c" "$t/retired_import_replay.tower" --jobs 1 -o "$out/retired_import_replay"
"$c" "$t/symlink_replay.tower" --jobs 1 -o "$out/symlink_replay"
TOWER_PAIR_SETUP=1 "$out/install/app"
cp -a "$out/install" "$out/edits"
(cd "$out/edits" && timeout 90 "$out/replay")
cp -a "$out/install" "$out/inputs"
(cd "$out/inputs" && timeout 90 "$out/input_replay")
cp -a "$out/install" "$out/grammar"
(cd "$out/grammar" && timeout 90 "$out/grammar_replay")
cp -a "$out/install" "$out/imports"
(cd "$out/imports" && timeout 90 "$out/retired_import_replay")
```

Run `./app` with stdin open to watch manual saves. Enter `q` to close.
`./cold` starts two fresh ordinary native entries and
prints both values, their sum, score and independent result. The replay
checks each complete stdout line, the cold process exit, silence after
the duplicate rename, and EOF after quit. It writes into the disposable
copy. Setup mode checks the initial fixture, including the first
post-publication service turn which arms the discovered paths.

To check a native watch service containing the directory symlink repair,
copy the installation once more and run the retarget replay. It replaces
`scripts/common` by rename while keeping both targets, checks each
snapshot with `./cold`, and keeps two apps live across the equal-byte
replacement.

```bash
cp -a "$out/install" "$out/links"
(cd "$out/links" && timeout 90 "$out/symlink_replay")
```

With an installed SDK containing the repaired native watch service, run the
refused-read regression in a fresh fixture installation:

```bash
mkdir "$out/refused"
"$c" "$t/refused_reads.tower" --jobs 1 -o "$out/refused/check"
(cd "$out/refused" && ./check)
```

The fixture saves files between synchronous service calls. It checks both
owners after a refused batch, including a successful candidate's private
dependency, a missing file created before rearm, and restoration of the
accepted sources. The single-owner case also changes a missing file to
an empty file and repeats the empty save.

## Ordered scalar calls across two imports

The [caller](ordered/caller.tower) declares `rise` before `fall`. It calls
`fall` first, prints a value computed from its return, then calls `rise`.
The [cold host](ordered/cold.tower) runs that caller directly. The
[watched host](ordered/watch.tower) submits the same source as a native
frame-v1 entry and consumes its scalar only after publication.

With the 47303d72 Linux SDK and LLVM 19 on PATH, run from the repository
root. Add `--sysroot` to the executable builds when using a separate
Linux target SDK. Use fresh install directories for each compiler width.

```sh
t=scaffolding/tests/script_watch_join/ordered
out=$(mktemp -d)
mkdir "$out/cold" "$out/watch"
"$SDK/towerc" "$t/cold.tower" --jobs 1 -o "$out/cold/run"
"$out/cold/run" < "$t/caller.tower.input"
"$SDK/towerc" "$t/watch.tower" --jobs 1 -o "$out/watch/run"
"$out/watch/run"
```

The cold host prints four lines, `-4`, `103`, `34` and `9`. The watch
exits 1 on the initial submission. It reports
`Temporal frame supports one imported scalar export per caller image` at
`caller.tower:7:17`, then zero generation, entries, retained calls and
output bytes. The driver also reproduces the diagnostic without opening
a watcher.

```sh
"$SDK/towerc" "$t/caller.tower" --library --jobs 1 \
  --execution-profile scaffolding/tests/temporal_frame/execution.profile \
  -o "$out/caller.o"
```

With a multi-binding Linux SDK, the same cold and watched executables
both print `-4\n103\n34\n9\n`. Build the transaction regression beside
a fresh copy of the installed scripts and run it from that directory.

```sh
mkdir "$out/replay"
"$SDK/towerc" "$t/replay.tower" --jobs 1 -o "$out/replay/run"
(cd "$out/replay" && ./run)
```

Repeat at four jobs with a fresh directory. The replay checks the six
committed byte spans against literal expectations and saves each span in
a named `.stdout` file. The two edited exports execute in one provisional
recording. The second exhausts the output budget. The watch preserves the
private-print edit and scalar through refusal, restores the incumbent,
repairs its input, then publishes empty output when all three prints are
removed. The client writes changed output and consumes changed scalars.

Build `ordered/partition_replay.tower` the same way in a separate directory.
It edits both exporters, redirects one import to a sibling with identical
code, edits that sibling, and runs the new image on a changed input.
