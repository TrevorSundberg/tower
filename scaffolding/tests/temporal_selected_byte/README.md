# One selected historical byte

A paused controller can enable `temporal_allow_selected_byte(history, call_index)`
after recording a deterministic entry. Admission checks three ordered accesses,
each one byte wide. The first load and the last store retain their addresses.
The second load can select any byte inside the same registered allocation.
The choice is per recorded invocation. The controller supplies the fixed guest
code and keeps its arguments, allocation and code alive through replay.

Both loads precede the store, so the entry gap identifies the relevant point
on the new address's producer chain. The callback uses that producer's staged
value. On successful repair, its existing reader row moves from the old
producer's list to the new one, including for equal values. The store keeps
its version and schedules its readers only when its own byte changes.

Build the ordinary Linux x64 driver from the checked bootstrap. From the
repository root with LLVM 19 on PATH, run the two guest builds and the
controller in a scratch directory.

```sh
set -eu
env -u TOWER_BOOTSTRAP_COMPILER bash playground/scripts/build-native.sh
c=build/native/towerc
g=scaffolding/tests/temporal_selected_byte
b=$(mktemp -d)
"$c" "$g/guest.tower" --jobs 1 --library -o "$b/ordinary.o"
"$c" "$g/guest.tower" --jobs 1 --library \
  --execution-profile scaffolding/tests/temporal_frame/execution.profile -o "$b/framed.o"
"$c" "$g/checks.tower" --jobs 1 --foundation scaffolding/foundation.tower \
  --link "$b/ordinary.o" --link "$b/framed.o" -o "$b/check"
"$b/check"
```

The file controller seeds a selector and two producer inputs. Ordinary guests
copy them into workspace cells, choose from those cells, consume the result,
then hide both cells under constant writes. Each revision checks the full
image and callback results against fresh ordinary guest execution. The fixture
also enumerates the expected version IDs, heads, successors and reader lists.
Trace 3 moves an equal-valued read and skips the consumer. The repeated
revision 5 records a rejected change of the consumer's store address.
Additional cases exercise provisional insertions, removal to initial storage,
multiple readers moving together, and rejection of a foreign pointer or a
changed access width, kind, store address or count.

The contract identifies the selected access by its position in the recorded
callback. It supplies no static instruction identity for arbitrary changing
control flow. Supporting a selected load after an earlier same-callback store
would require the store's occurrence order as well as the entry gap. Shared
mutable allocations and asynchronous callbacks remain outside this experiment.

[Host measurements and validation](../../../docs/temporal-opcode-research-journal.md#host-12-selected-historical-byte-experiment)
