# Two watched scripts in one Linux application

The application imports two executable-relative scripts. Both import
`adjust.tower`, which imports `shared.tower`. Only the left script also
imports `bonus.tower`. The host reads both results, stores their sum, and
reads the sum to compute the score. Its framed arithmetic and retained
history come from the [explicit-submission control](../script_host_join/README.md).

The Linux pair service takes distinct resolver namespaces and a nonnegative
quiet interval in milliseconds. This example uses 10 ms. An equal observation
leaves the deadline unchanged. Each path has one kernel subscription. On a
completed collection, the coordinator copies the accepted and pending bytes
in dependency order. A newly discovered import is read through the ordinary
resolver. The second owner receives discoveries made by the first. Dependency
paths include missing local candidates and transitive modules.

Service returns the same event kinds as the single-script API. A published
pair is valid until the next service call or close. Entries count actual
native guest calls in this submission. Compilations are cumulative per
owner. A refused submission retains the last published values and generations.
An image that recorded successfully before its sibling refused consumes a
generation number. A sole data edit repairs the live history. For a data
edit in a batch affecting both owners, the coordinator records a private
history against the live image so it can discard that work on refusal.
Only the caller thread publishes. The application runs its host history
and writes stdout after service returns.

## Build and replay

Use Linux x86-64, glibc development files, LLVM 19.1, and the published
c04b594e development SDK. Run the following from the repository root with
`SDK` set to the extracted SDK directory. The provider object compiles the
new service boundary and the test application's host history in one unit
so the ELF has one provider of the frame-v1 runtime symbols. The normal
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
"$c" "$t/program.tower" --foundation "$s/foundation.tower" --jobs 1 \
  --link "$out/provider.o" --link "$out/plain.o" --link "$out/frame.o" \
  --depfile "$out/app.d" -o "$out/install/app"
"$c" "$t/replay.tower" --jobs 1 -o "$out/replay"
TOWER_PAIR_SETUP=1 "$out/install/app"
cp -a "$out/install" "$out/edits"
(cd "$out/edits" && timeout 90 "$out/replay")
```

Run `./app` with stdin open to watch manual saves. Enter `q` to close.
`TOWER_PAIR_COLD=1 ./app` starts two fresh ordinary native entries and
prints both values, their sum, score and independent result. The replay
checks each complete stdout line, the cold process exit, silence after
the duplicate rename, and EOF after quit. It writes into the disposable
copy. Setup mode checks the initial fixture, including the first
post-publication service turn which arms the discovered paths.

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
