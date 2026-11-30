# Retaining the integer value passed to LLVM

The Linux x64 client uses the published two-unit edit controller and its
ordinary product cache. After both frontend joins, the native backend passes
integer literals, layout constants, ABI operands and trap positions through
`LLVMConstInt`. The experiment instruments the single-word LLVM 19
`IntegerType::getBitWidth` and `APInt` construction on that path.
Build it with Debian Clang/LLVM 19.1.7 and a Ninja native build containing
`towerc` and `tower-retained-units`.

```sh
bash scaffolding/tests/temporal_backend/build.sh "$TOWER_NATIVE_BUILD" "$PWD/build/framed-integers"
```

Follow the [conversion edit regression](../temporal_units/README.md#conversion-trap-locations-across-edits).
Use the ordinary driver for `direct`, then set `TOWER_EDIT_DRIVER` to the
absolute path to the new `client` for `products`. Set `TOWER_CONSTANT_TRACE=1`
to include invocation counts, registered region addresses, load/store
offsets and retained capacities in each reply. Leave it unset for timing.

The width routine borrows the live type and one output word. Its Clang IR
determines the offset and width of each access. The controller copies
the resulting width and the backend's actual value argument into the input
record for this dynamic ordinal. The constructor runs through the standard
temporal frame hooks in a stable history-owned allocation. Its published
stores update the inline members of a live APInt. The full input is
resubmitted each time, so a reordered call sequence can cost extra work
without introducing a source-identity dependency. Unused ordinals stay
allocated until the session closes. The session binds its controller on
the calling thread and removes it after both joined owners close.

The C++ file supplies the LLVM header and object-lifetime boundary.
The two exact extracted bitcode digests pin the admitted ABI and leaf
bodies. The transformer drops the original function attributes and uses
Tower's existing temporal instruction pass for every instruction. The
APInt stays in the single-word representation during its retained life.
Larger widths go through the ordinary LLVM C API. The module's current
context interns the result on every invocation. LLVM contexts, type
references, constant references and raw source nodes have no retained
lease in this client.
