# Native guest with a borrowed history frame

The compiler accepts `tower.temporal.frame.v1` followed by LF in an execution
profile file, for x86-64 Linux and Windows. Each retained guest definition has one extra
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
tower "$g/guest.tower" --library --execution-profile "$g/execution.profile" \
  --raw-ir guest.ll --depfile guest.d -o guest.o
tower "$g/caller.tower" --link guest.o --depfile caller.d -o caller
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
runtime's fixed-shape, synchronous recording contract. General host effects,
guest allocation and indirect calls remain outside this contract.

The Linux single-script watcher can grant a separate scalar export a
borrowed output buffer for ordinary signed 32-bit integer prints. Its
coordinator publishes that buffer after the history accepts the call.
See the [installed example and edit checks](../../examples/script_import/README.md#calling-a-scalar-export-from-a-native-watch).

## Checked byte moves

In a frame guest, Foundation `copy(destination, source, count)` invokes
`temporal_record_move(frame, destination, source, count)`. For a registered-to-registered move both spans must
belong to the callback's registered region. An empty span can start anywhere
through the logical end, which has its own reserved address. A move records
a source and destination event even when their widths are zero. A self-move
captures the old producers and creates new versions at the same addresses.
Repair requires the same addresses, widths and event kinds. The callback
borrows the frame for the duration of the call.

Build `range_guest.tower` with the frame profile and link its object into the
ordinary `range_test.tower` using the driver commands above. The test checks
the complete byte state, version heads, source producers, subscriptions and
callback invocations against forward replay. The stack-only and mixed-range
fixtures exercise the compilation diagnostic.

A frame guest can also copy a registered source into a complete nonescaping
stack object when the count is its constant nonzero size. Each source load
uses the existing history hook. Its widest exact stride is 1, 2, 4 or 8
bytes. The private destination lasts for that invocation. See
[the body worker snapshot regression](../temporal_body_snapshot/checks.tower)
and its four `tower-temporal-body-snapshot` CTests. The regression redirects
the context's program pointer to another allocation and checks rollback.

After a snapshot, a pointer field can hold the base address of another
fixed-size local in the same invocation. The checker tracks the field's byte
range through constant byte offsets. Reading the complete pointer recovers
its private referent. A complete pointer overwrite or a new snapshot ends
that association. The original snapshot still records every source byte.

A direct internal helper with one call site, one basic block and no stack
allocation can borrow these addresses synchronously. Its loads and stores
must respect the same ranges. The checker rejects private address escapes,
partial field reads, a live link across a branch and a further private
borrow by the helper. The body snapshot fixture overwrites the pointer before
branching and checks both the subsequent registered read and replay rollback.

## Source correspondence in LLVM IR

A checked access with a source range carries `!tower.temporal.source` on the
replacement hook. Its two i64 operands give the inclusive start and exclusive
end in the checked program's source coordinate space. For stores the range
identifies the checked destination. Private or synthesized accesses can lack
source coordinates. The frame's existing `!tower.temporal.site` identifies
the hook within the module. The `tower-temporal-frame-source-sites` check
reads raw and optimized IR with LLVM and resolves all three hook ranges in
`guest.tower`, including the load moved by inlining. These static ranges
describe the hook. The frame runtime still schedules whole callbacks.
