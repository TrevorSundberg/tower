# Package an imported AArch64 function from a Linux x86-64 build

The selector in `select.tower` resolves a forward call and a module alias to
the exported declaration `producer.transformed`. Both producer exports call
`helper.scale`. Requesting the first export writes one relocatable object.
The Linux x86-64 consumer borrows that object's bytes from its loaded
executable. The borrowed `CompiledObjectBytes` contains a pointer and a byte
count. The caller can read the range until process exit. The packager passes
it directly to the indexed GNU archive writer and writes the result to
`ARCHIVE`. Only the output path is required at runtime.

## Run it on any computer

```sh
sh .githooks/check examples/transformed examples/package examples/libtransformed.a "examples/a program for Arm"
```

This compiles the function for Arm, writes the object as text with
[object_text.tower](object_text.tower), and puts that into
[package_anywhere.tower](package_anywhere.tower) with `--embed-text`. The
program needs no assembler and no section names, so it builds for every
system. It writes the library, and LLVM's tools take the object out of it
again, which must have the same bytes. A program for Linux on Arm links the
library, runs in a small machine on every computer, and prints what
[reference.expected](reference.expected) says.

## Run the older way on Linux x86-64

The executable Tower entry selects the inputs, host and object targets, compiler
options, archive member and static link. It finds the ARM64 runtime in the
selected compiler's distribution. With LLVM 19, LLD and QEMU user-mode
installed, run the following from the repository root.

```sh
export TOWERC="$PWD/bootstrap/linux-x64/tower"
export TOWER_PROJECT_DIR="$PWD/scaffolding/examples/compiled_object"
out=$(mktemp -d)
(cd "$out" && "$TOWERC" "$TOWER_PROJECT_DIR/project.tower" --cc clang-19 --depfile project-build.d -o project-build)
(cd "$out" && CC=clang-19 TOWER_PROJECT_TARGET=check ./project-build && cat reference.stdout)
```

The reference prints 5, 26 and -7 on separate lines. The default target
builds `libtransformed.a`. Select `reference` to also build the static ARM64
executable, or `check` to verify the archive and run the reference under QEMU.
Each direct invocation runs all the steps for its target in a private output
directory. Set `TOWER_GUEST_RUNTIME` to exercise a specific runtime IR file.

The optional GNU Make adapter uses the compiler and linker depfiles for
incremental builds. Its `check` target runs the same Tower verification step
on the resulting files. From the same shell, run

```sh
make -C "$out" -f "$TOWER_PROJECT_DIR/Makefile" check TOWERC="$TOWERC" CC=clang-19
```

The adapter tracks the launcher's Tower sources separately from host link
inputs. If its depfile contains escaped spaces, Make uses the entire launcher
as a prerequisite so paths stay intact. A host relink can then rebuild guest
objects too. Leave `TOWER_BUILD_STEP` unset outside the adapter.

The build issues this request. The application triple and the object triple
are separate inputs. The driver creates the LLVM target machine for the
object before checking the library source. The selector and the backend
borrow the checked declaration from the same live compilation.

```sh
tower select.tower --target x86_64-pc-linux-gnu --emit object \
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
archive and the Linux Arm64 guest runtime. QEMU's `reference.stdout` must
match `reference.expected` byte for byte before the checksum file is written.
Override `LLVM_BIN`, `QEMU`, `SYSROOT` or `JOBS` for the local toolchain.
`QEMU` names one executable and can contain spaces.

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
