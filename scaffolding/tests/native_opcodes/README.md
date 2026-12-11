# Retained optimized LLVM execution

The compiler profile `tower.temporal.opcodes.v1` requests the checked top-level
entry. It works with top-level statements and ordinary stdin. The driver
runs its usual optimization pipeline, inlines remaining direct calls and
emits `tower_native_record_v1(session)`. An optimized scalar site supplies a
native repair function with the same integer widths, arithmetic flags,
comparison predicate or address calculation. A load reads its selected byte
versions through aligned scratch. A store publishes its own version even
when the stored bits equal an earlier value. Branches and platform calls have
explicit control and effect operations.

From the repository root, build the documented native compiler and run the
two ordinary fixtures. Put LLVM 19 tools on PATH. An unpacked SDK can set
`TOWER_LLVM_ROOT` and `TOWER_SYSROOT`.

```sh
bash playground/scripts/build_linux_x64.sh build/opcode-compiler
bash scaffolding/tests/native_opcodes/run.sh build/opcode-compiler/towerc build/opcode-check
```

Each fixture produces plain and instrumented LLVM, both guest objects, a
Linux executable and an occurrence trace. To inspect a single module use

The native check itself builds `configured/project.tower`. Its `plain.tower`
and `retained.tower` imports configure the same `guest.tower` dependency with
different `RecordOpcodes` module properties. The entry reads
`TOWER_FIXTURE` and emits both objects, raw LLVM and optimized LLVM. Reversing
the two imports produces the same object bytes. The retained profile is
therefore selected by Tower source while the standalone compiler invocation
below remains useful for inspecting the profile-file ABI.

```sh
build/opcode-compiler/towerc scaffolding/tests/whole_program_bulk_expression_fixture.tower \
  --target x86_64-pc-linux-gnu --emit object \
  --execution-profile scaffolding/tests/native_opcodes/execution.profile \
  --optimized-ir build/opcode-check/expression.ll -o build/opcode-check/expression.o
build/opcode-check/bulk_expression parser 41 83 1
```

The two numbers in the check command identify the add and subtract sites in
the frozen instrumented module. Swapping them must fail. Runtime scheduling
uses the shared occurrence history's reverse edges and byte lanes. Each trace
joins a dispatched row to a module site through its `detail` field. Recorder
rows have kind-specific details such as an input offset. Each emitted step's
second argument is its site. Its typed thunk or adjacent original instruction
defines the operation. Surviving checked ranges appear on the step as
`!tower.temporal.source`. LLVM may combine several source expressions into a
single instruction and drop the source range. The parity and formatter
expressions produce one mask in these modules.

The host owns the native session and serializes cold entries into a module
with mutable globals. Keep the module live until every candidate and the
session close. A candidate owns provisional values, dispatch receipts,
write bytes and stream-relative change ranges. Accept verifies the latest
ticket before publication. Close superseded candidates to release their
scratch. The accepted graph retains its rows for the session lifetime.

The current profile admits optimized integer SSA, registered global byte
ranges with observed producers, stdin, stdout/stderr, scalar print and fixed
paths through trap guards. It refuses opaque calls, heap allocation, alloca,
phi, select and arbitrary branches. Read extents, addresses and guard
decisions that require a different trace reject the candidate. Fresh execution
provides an independent output check for every accepted edit. The two
fixtures cover stdout. More general effects, source reconstruction across
optimization and branch retirement need separate qualification.

## Wasm32 cross-target check

The same checked CLI request can emit a wasm32 object. With LLVM 19, Node
and a WASI SDK libc archive the following command links each instrumented
guest, its ordinary oracle and the Tower session into one executable module.

```sh
WASI_LIBC=/path/to/wasi-sysroot/lib/wasm32-wasip1/libc.a \
  bash scaffolding/tests/native_opcodes/run.sh build/opcode-compiler/towerc build/opcode-wasm wasm32-unknown-unknown
```

The Node host supplies argv, clocks and diagnostics. The compiled Wasm code
records and repairs its own occurrences. The production Playground worker
calls `tw_llvm_compile_options` through `llvm-host.mjs` and runs the linked
guest using its ordinary host imports. Connecting that worker's checked
request, linker and displayed-revision owner to the retained ABI is open.
