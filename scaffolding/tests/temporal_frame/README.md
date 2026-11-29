# Native guest with a borrowed history frame

The x86-64 GNU/Linux driver accepts `tower.temporal.frame.v1` followed by LF in
an execution profile file. Each retained guest definition has one extra
trailing pointer argument. The entry symbol is `tower_history_v1_` followed by
its lowered public symbol name. Source argument positions, narrow integer
extension attributes and the result ABI are preserved. Direct private calls
forward the current function's trailing argument. The same scalar eligibility
checks as `tower.temporal.scalar.v1` run before general optimization. The frame
profile also rejects guest function values whose source signatures would omit
the frame.

The caller builds with ordinary lowering. The history owns its captured
argument bytes and registered region. During append and replay the runtime
calls the typed adapter in `lane_call.tower` with a live `TemporalFrame*`. The
adapter unpacks the captured arguments and supplies the frame to the compiled
guest. Every guest load calls `temporal_record_load(frame, address, width)`
and every guest store calls `temporal_record_store(frame, address, word, width)`
except accesses to verified private stack slots. The runtime checks addresses
and access shape. Loader and adapter code must keep the history and guest code
live through the last replay, and keep host effects out of the callback.

From the checkout root, use the rebuilt driver and the history runtime in
`scaffolding/library/temporal_history.tower` to build and run the fixture.

```sh
g=scaffolding/tests/temporal_frame
towerc "$g/guest.tower" --library --execution-profile "$g/execution.profile" \
  --raw-ir guest.ll --depfile guest.d -o guest.o
towerc "$g/caller.tower" --link guest.o --depfile caller.d -o caller
./caller
```

On a host with a separate target SDK, pass its path to the caller build using
`--sysroot`. The executable prints 42 after checking two independent histories,
the byte producers of each load, replacement under a later write, selective
replay, rollback and removal of a visible write. Editing the revealed producer
checks that the replayed loads subscribed to its bytes. Build the guest with
`--no-optimize` to exercise the direct private call in the native executable.
Optimized LLVM can inline the private callee. Both builds carry the frame
profile module flag and site metadata in LLVM IR and the ELF marker in the
object.

The archived scalar profile retains its original entry names and
`builtin_temporal_load/store` imports. The frame profile supports the history
runtime's fixed-shape, synchronous scalar contract. It provides no protocol
for capturing host effects, guest allocation, indirect calls or changing the
recorded sequence during repair.
