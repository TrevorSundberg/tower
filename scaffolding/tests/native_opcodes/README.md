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

The [project entry](project.tower) owns the target, fixture sources, ordinary
and retained compiler requests, runtime, link inputs and differential checks.
The shell launcher compiles this entry on Linux. To run the entry directly from
the repository root, use the same compiler that supplies the guest runtime.

```sh
bootstrap/linux-x64/towerc scaffolding/tests/native_opcodes/project.tower -o build/opcode-project
TOWERC=build/opcode-compiler/towerc TOWER_OPCODE_OUTPUT=build/opcode-check build/opcode-project
```

Each fixture produces plain
and instrumented LLVM, both guest objects, an executable and an occurrence
trace. To inspect the selected optimized module and replay its check, run

```sh
opt-19 -passes=verify -disable-output build/opcode-check/bulk_expression.cells.ll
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

## Importer-selected Linux objects

The [project entry](configured/project.tower) builds the expression fixture
twice. The plain and retained importers configure the same guest module with
`import guest(RecordOpcodes) as compiler;`. Each importer supplies its own
Boolean. The dependency reads the typed property at compile time. The plain
object exports `tower_main` and the retained object exports
`tower_native_record_v1`. Its profile reaches the compiler through an anonymous
Linux file descriptor. The checkout needs no profile file for this build.

From the repository root with the native `towerc` on PATH, run

```sh
root=$PWD
out=$(mktemp -d)
towerc scaffolding/tests/native_opcodes/configured/project.tower --cc clang-19 -o "$out/project"
(cd "$out" && TOWER_FIXTURE="$root/scaffolding/tests/whole_program_bulk_expression_fixture.tower" ./project)
llvm-nm-19 --defined-only "$out/plain.o" "$out/retained.o"
```

Setting only the retained importer's `RecordOpcodes` to `false` produces
two identical ordinary objects. Changing the order of the two imports in
the project entry preserves both outputs.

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
