# Package an imported AArch64 function from a Linux x86-64 build

The selector in `select.tower` resolves a forward call and a module alias to
the exported declaration `producer.transformed`. Both producer exports call
`helper.scale`. Requesting the first export writes one relocatable object.
The Linux x86-64 consumer borrows that object's bytes from its loaded
executable. The borrowed `CompiledObjectBytes` contains a pointer and a byte
count. The caller can read the range until process exit. The packager passes
it directly to the indexed GNU archive writer and writes the result to
`ARCHIVE`. Only the output path is required at runtime.

Build the development driver from the repository root. Run the fixture in a
fresh output directory with LLVM 19, LLD and QEMU user-mode installed.

```sh
repo=$PWD
bash playground/scripts/build_linux_x64.sh "$repo/build/object-sdk"
mkdir "$repo/build/object-check"
cd "$repo/build/object-check"
make -f "$repo/scaffolding/examples/compiled_object/Makefile" check \
  TOWERC="$repo/build/object-sdk/towerc" CC=clang-19
```

To build the archive directly, start from the repository root with LLVM 19 on
`PATH`. The compiler reads the entry and its imports. Run the resulting host
program in a private output directory.

```sh
export TOWERC="$PWD/bootstrap/linux-x64/towerc"
export TOWER_PROJECT_DIR="$PWD/scaffolding/examples/compiled_object"
out=$(mktemp -d)
"$TOWERC" "$TOWER_PROJECT_DIR/project.tower" -o "$out/project-build"
(cd "$out" && ./project-build)
```

The [entry module](project.tower) selects the producer, selector, targets,
worker count and link inputs. It runs the four archive steps in dependency
order and publishes `libtransformed.a` after packaging succeeds. Each direct
invocation rebuilds the archive. The optional Make driver calls the same
steps individually and uses the compiler's depfiles for its existing targets.
Its `check` target also runs the AArch64 reference program.

To build the reference executable directly, select the entry's `reference`
target and supply the AArch64 runtime from the same compiler distribution.
The entry builds the archive, compiles the reference and runtime objects,
and invokes LLD. QEMU prints 5, 26 and -7 on separate lines.

```sh
(cd "$out" && TOWER_PROJECT_TARGET=reference \
  TOWER_GUEST_RUNTIME="$(dirname "$TOWERC")/share/tower/runtime-linux-arm64.ll" ./project-build \
  && qemu-aarch64 ./reference)
```

The selector request below uses separate application and object triples.
The driver creates the LLVM target machine for the object before checking
the library source. The selector and backend borrow the checked declaration
from the same live compilation.

```sh
towerc select.tower --target x86_64-pc-linux-gnu --emit object \
  --object-target aarch64-unknown-linux-gnu --symbol selected \
  --depfile transformed.o.d -o transformed.o
```

The Linux x86-64 assembler includes the raw bytes in the allocated,
read-only `.tower.aarch64` section of `embedded_linux_x64.o`. Its accessor
returns the payload address relative to the instruction pointer and writes
the difference between the payload's end and start labels to a `usize`.
The driver takes this host object via `--link` and records it in `package.d`.
An edit to the selected function or a transitive helper rebuilds the Arm
object, its host wrapper, the executable and the archive.

`check` dumps the section from the finished x86-64 executable to `extracted.o`
and the archive member to `member.o`. It compares both with `transformed.o`
and records all three SHA-256 digests in `object.sha256`. A copy of the
executable with its section headers stripped must write the same archive.
The check links an ordinary AArch64 Tower caller against the consumer-produced
archive and the Linux Arm64 guest runtime. QEMU must print 5, 26 and -7 on separate lines. Override
`LLVM_BIN`, `QEMU`, `SYSROOT` or `JOBS` for the local toolchain.

```sh
llvm-readelf-19 -h -s -r transformed.o
llvm-objdump-19 -dr transformed.o
llvm-readelf-19 -lSW package
llvm-nm-19 --defined-only package
```

In the section-to-segment mapping, `.tower.aarch64` must lie wholly inside
a read-only `LOAD`. The accessor is host code. The payload is a data object,
and the x86-64 symbol table contains no callable producer or helper.

The optimized object exports only `transformed` for this fixture. With
`--no-optimize` the object also contains a local `tower.fn.scale` and a
direct call to it. The packager sees only object bytes. Passing this object
to an x86-64 ELF link fails.

The current static driver accepts an x86-64 Linux GNU application triple and
an explicit AArch64 or x86-64 Linux GNU object triple. The archive example
above packages AArch64. On x86-64, selecting a scalar product with
`--numeric-semantics native` uses the ordinary target instructions.
With `--numeric-semantics deterministic` it calls the integer reference
runtime. The selector itself is evaluated deterministically in both cases. Use a single Tower library source
with a parameterless exported selector returning a defined exported function.
The module depfile covers imports. Each request checks a fresh program and
lowers the selected function and its reachable bindings using ordinary LLVM
linkage. A reachable foreign declaration can require a later link input.
