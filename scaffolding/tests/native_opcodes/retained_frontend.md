# Run the Tower frontend under Temporal

[The guest](frontend_guest.tower) calls `execution_session_compile_sources_world`
and formats the checked program as Foundation. Its single input contains
the five language files, a producer named `dep.tower` and the entry named
`main.tower`. The guest creates and disposes the compiler world and module
environment. Only the opcode session survives between revisions. There
is no file cache, AST cache or compiler-specific rule for skipping work.

[The host](retained_frontend.tower) computes one byte splice, proposes it to
`tw_native_splice` and materializes the accepted writes. A compiler diagnostic
goes to stream 2 followed by its byte offset as a Linux x64 `usize`.
With `--check`, the host discards and retries the first edit, rejects the
discarded ticket and verifies that the accepted history survived. Every
revision runs an ordinary reference. Every edit also gets an independent
fresh recording. The [shared verifier](compiler_splices.tower) checks
the producer edges, occurrence order, heap requests, digest, retained
storage and broad repair limits. The host includes the aggregate bytes in
its additional digest. The verifier never supplies a result to the next
edit. Omit `--check` to run just the retained compiler.

The host asks the shared serial recorder to index complete calls. On a
single lane after one read, the recorder can reuse consecutive calls
whose arguments, memory producers and observed input bytes still match.
It stops at the last complete return before a changed dependency. Where
the index cannot establish reuse, ordinary opcode repair continues at the
current occurrence. The same index runs on the recursive guest in
[the linked tests](serial_callbacks.tower).

This is a manual Linux x64 experiment through Foundation. Code generation
and linking are still separate stages. The standard `towerc` command does
not yet retain its frontend. The guest accepts packets shorter than 65,536
bytes and only the supplied module names. A disk access traps. The
single-worker alias fixture uses about 13 GB of live history with
[compact producer links](../../../docs/temporal-opcode-research-journal.md#december-24--compressing-producer-links-in-the-retained-compiler).
Allow at least 32 GiB for the checked run and several minutes per edit.
A small guest dispatch count can still mean a full scan of the recording.

## Build

Start in the repository root after the native Release lane and the Linux
x64 [opcode tests](README.md) have built the compiler, runtime and support
objects. Set `n` to the absolute CMake build directory for that lane and
`runtime` to its opcode suite's Linux x64 runtime object. Use Bash with the
LLVM 19 bin directory on PATH. The following commands use a new directory
so the two independent products cannot pick up an old object.

```bash
set -euo pipefail
ulimit -s 262144
root=$PWD
n=${TOWER_NATIVE_BUILD:-$HOME/.cache/tower/native}
runtime=$root/build/native-opcodes/x86_64-pc-linux-gnu/runtime.o
t=$root/scaffolding/tests/native_opcodes
seed=$root/bootstrap/linux-x64/towerc
tc=$n/towerc
a=x86_64-pc-linux-gnu
d=$(mktemp -d)
echo "$d"
flags=(--jobs 1 --foundation "$root/scaffolding/foundation.tower" --bedrock "$root/scaffolding/bedrock.tower" --target "$a")
"$tc" "$t/frontend_guest.tower" "${flags[@]}" --emit llvm -o "$d/guest.ll"
opt -passes='internalize,globaldce,default<O1>,function(scalarizer)' -vectorize-loops=false -vectorize-slp=false -internalize-public-api-list=tower_main "$d/guest.ll" -o "$d/guest.bc"
units=()
for name in parser semantics; do
    "$seed" "scaffolding/compiler/units/$name.tower" --library --jobs 1 --foundation scaffolding/foundation.tower --emit llvm -o "$d/$name.ll"
    units+=("$d/$name.ll")
done
for unit in compiler/units/entities compiler/utf8 library/bytes compiler/units/interpreter compiler/{frontend_units,parser_presentation,parser_integration} compiler/units/template_build library/graph_components host/{entity_lifecycle,syntax_baseline,legacy,memory} compiler/host_text host/invocation_execution host/work_portable; do
    out="$d/${unit##*/}.ll"
    "$tc" "scaffolding/$unit.tower" --library --emit llvm "${flags[@]}" -o "$out"
    units+=("$out")
done
"$tc" "$t/frontend_transport.tower" --library --emit llvm "${flags[@]}" -o "$d/transport.ll"
"$seed" "$t/control_link.tower" --jobs 1 --library --emit llvm --foundation scaffolding/foundation.tower -o "$d/link.ll"
"$tc" "$t/retained_frontend.tower" "${flags[@]}" --emit object -o "$d/cli.o"
cd "$d"
llvm-link "${units[@]}" -o portable.bc
llvm-link guest.bc --only-needed portable.bc -o merged.bc
llvm-link merged.bc --only-needed transport.ll -o sealed.bc
```

The two products below share the same scalar compiler module. Keep the
tested O1 configuration with vectorization and loop load elimination
disabled. [The bitcode driver](control_link.tower) requests the production
isolated profile after the compiler units have been linked. Its verifier
must succeed before object emission. The second object has the ordinary
entry and redirects its I/O to the [test oracle](oracle.tower).

```bash
pipeline=$(opt -passes='default<O1>' -vectorize-loops=false -vectorize-slp=false -print-pipeline-passes -disable-output /dev/null)
test "${pipeline/,loop-load-elim,/,}" != "$pipeline"
pipeline="${pipeline/,loop-load-elim,/,}"
opt -passes="internalize,globaldce,$pipeline,function(scalarizer),verify" -vectorize-loops=false -vectorize-slp=false -internalize-public-api-list=tower_main sealed.bc -o compiler.bc
opt -passes='internalize,globaldce,default<O1>' -internalize-public-api-list=main,backend_register_targets link.ll -o link.bc
llc -O1 -filetype=obj -relocation-model=pic link.bc -o link.o
clang -fuse-ld=lld -Wl,--export-dynamic-symbol=backend_register_targets link.o "$n"/{runtime-allocate.o,runtime-trap.o,backend_registry_runtime.o,tower-compiler-utf8.o,tower-compiler-bytes.o,libtower-compiler-memory.a} -lLLVM-19 -o link
./link "$a" compiler.bc recorded.bc
llc -O0 -filetype=obj -relocation-model=pic recorded.bc -o guest.o
llc -O1 -filetype=obj -relocation-model=pic compiler.bc -o ordinary.o
llvm-objcopy --redefine-sym=tower_main=fresh_root --redefine-sym=platform_read=fresh_read --redefine-sym=platform_write=fresh_write ordinary.o oracle.o
clang -pie -fuse-ld=lld cli.o guest.o oracle.o "$runtime" -o retained_frontend
ln -s "$root/scaffolding" language
```

## Edit an imported producer

Each group of four paths gives a producer, an entry source and two output
paths for Foundation and diagnostics. Use different output paths for each
revision. In the [entry](frontend_inputs/main.tower), `local` calls
`upstream.operand()` and `independent` takes a separate argument. The first
edit changes the imported return value from 2 to 8.

```bash
i=$t/frontend_inputs
./retained_frontend --check \
    "$i/original.tower" "$i/main.tower" one.tower one.err \
    "$i/changed.tower" "$i/main.tower" two.tower two.err
```

Require one recording, equal fresh and accepted digests and row counts,
and zero reported failures. The revision timer excludes both oracles,
input file I/O and output materialization. `executed` counts guest
dispatches and `inspected` counts visits examined individually during
validation. Checking the index, restoring live producers from their writes
and managing shared storage take time outside those counts.
To exercise insertion, syntax error, recovery
and undo in the same session, append groups with the producers
`longer.tower`, `broken.tower`, `longer.tower` and `original.tower`.
Compare the final two streams with the originals. A missing semicolon
must produce a diagnostic and an empty Foundation stream.
