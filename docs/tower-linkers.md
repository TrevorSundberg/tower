# Tower byte link services

Production link services for Wasm, Linux ELF, Windows PE and macOS Mach-O are
implemented in `scaffolding/backend/*.tower`. They consume object/archive/import
metadata bytes and return executable bytes and diagnostics. No service reads a
filesystem, runs a subprocess, or falls back to an external linker. LLVM remains
the external object emitter; its shared Foundation input is unchanged.

The `BackendLink` adapter retains explicit named input buffers, argument strings,
generated inputs, output and error buffers. Inputs may be owned copies or explicit
immutable borrows; borrowed storage remains caller-owned. A failed request exposes no output.
Request objects must not be used concurrently or restarted after dispatch;
construct a fresh request to retry. Inputs remain alive through completion and
close. CLI/browser transports supply files or downloads outside these services.

## Mach-O profile

`macho_link_open`, `macho_link_input`, `macho_link_run` and `macho_link_close`
provide the lower-level request API. Start with a default-initialized `MachoLink`,
select `MachoCpu.X64` or `MachoCpu.Arm64`, add named immutable inputs, optionally
set the worker budget/cancellation callback, then run once and close. Close must
wait for active pinned views; it reports failure rather than releasing live inputs.
The output buffer belongs to the request until moved or closed.

`backend_link_tower_macho` adapts the ordinary backend byte plan for
`x86_64-apple-macos11` and `arm64-apple-macos11`. Its accepted argument subset is
explicit: object/archive/TBD input names, `-arch`, `-e`, `-o`, `-threads`,
`-platform_version macos 11.0 11.0`, `-pie` and `-no_uuid`. Unknown options fail.
With `-undefined dynamic_lookup`, names that no input has are looked up in all loaded
libraries when the program starts, so neither an SDK nor a list of names is needed.
The output name is transport metadata, not permission to write a file.

The current profile includes:

- Little-endian 64-bit objects, indexed GNU/BSD archives with lazy extraction,
  and target-qualified TBD v4 imports with install-name/version metadata.
- PIE executables with executable/read-only/writable segments, stubs, GOT,
  eager dyld binds/rebases, export trie and symbol/indirect symbol tables.
- x64 and ARM64 relocations required by the emitted Tower objects, including
  paired subtraction and ARM page/GOT/address operations.
- Compact unwind and DWARF FDE references, data-in-code ranges, and deterministic
  SHA-256 ad-hoc code signatures written entirely in Tower.

In an object file, `LC_DATA_IN_CODE.dataoff` locates the directory in the file.
Each entry identifies bytes by their object address. The linker resolves the
entry against one file-backed input section and adds the offset within that
section to its final file position. A jump table can end exactly at the
section boundary. [The linker checks](../scaffolding/tests/macho_link_checks.tower)
exercise two objects whose code sections merge, including out-of-order records.

This is the supported Tower executable profile, not an implementation of every
ld64 option. Unsupported semantic commands, relocations, TLS/TLV, authenticated
ARM pointers, exception personalities/LSDA and unsupported Objective-C metadata
produce diagnostics. Optional bounded linker optimization hints may be omitted
because the original instruction sequence remains valid. No unsupported semantic
metadata is silently discarded. The linker writes programs and, with `-dylib`,
libraries, each for one processor. It reads libraries of others too. From a
universal file, which has the same thing for several processors, it takes the
part for the target. That works for objects, archives and libraries.

## Hosted Linux ELF profile

`elf_dynamic_link_open`, `elf_link_input`, `elf_dynamic_link_run` and
`elf_link_close` provide the hosted ELF64 little-endian x64/ARM64 service.
Its `ElfLink` world shares the static linker's object/archive entities and jobs;
DSO exports occupy additional request-owned components. Interpreter path, input
DSOs/startup objects, export names and optional runpath are explicit inputs.
`backend_link_tower_hosted_elf` provides the corresponding byte-plan adapter.

A text can stand for shared libraries that are not there. It has their names and those of their
functions with the versions, as [elf_names.tower](../scaffolding/backend/elf_names.tower) describes.
The program is the same as with the libraries themselves. After `--as-needed` the program asks only
for the libraries that it takes something from, as with other linkers. Of two libraries with the same
SONAME the first one counts.

The service emits PIE executables with eager GOT/PLT binding, dynamic relocations,
SONAME dependencies, default GNU symbol versions, dynamic exports, SysV symbol
hashes, non-executable stacks and page-separated RELRO. It preserves preinit,
priority-ordered init/fini arrays, CRT prologues/epilogues and supported DWARF CFI,
including a sorted `.eh_frame_hdr`. GNU property notes are validated and merged;
branch-protection flags from a CRT cannot enable checks on unprotected input code.

Each segment begins on a page of its own in memory, and right behind the one before it in the file: its place
there and its address are the same within a page. So a small program for arm64, where pages can have 64 KB,
doesn't carry two of them around. RELRO is the whole third segment, up to the end of its last page.

This is the Tower hosted executable profile. It rejects unsupported relocations,
copy relocations/text relocations, local TLS/IFUNC definitions, C++ exception
personalities/LSDA, legacy constructor lists, unknown property semantics, linker
scripts and LTO inputs. TLS/IFUNC implementations inside imported shared libraries
remain the system loader's responsibility. Shared-library inputs require bounded
section headers and default export/version metadata. It does not emit DSOs.

Tower fixtures execute libc startup, arguments/environment, allocation, imported
function addresses, `dlsym` exports, stack unwinding and constructor/destructor
ordering. The same raw/optimized objects run on x64 and ARM64, with deterministic
images at 1/2/4/8 workers and checks for real overlap, cancellation and malformed
inputs. The unchanged freestanding ELF profile remains available separately.

## Ownership and parallel work

Each link has its own entity store. Objects, archives, import libraries and work
items occupy components; lookup/layout tables are derived indexes. The coordinator
resolves symbols and freezes layout before dispatch. Relocation jobs use the shared
`WorkGraph`/`WorkPool`, immutable symbol/input views, per-object scratch and explicit
disjoint output ranges. Workers do not mutate shared symbol tables or entity
structure. Cancellation drains submitted jobs before closing views. Diagnostics
and final metadata publication follow deterministic object order.

Functional Tower checks compare exact output at 1/2/4/8 workers and exercise two
simultaneous kernels, cancellation, input lifetime, malformed inputs, archive
selection, backend retry and signature hashes. The `macho_linker.yml` workflow
executes raw/optimized Tower and LLD reference outputs on Intel and Apple Silicon
Macs, verifies strict code signatures, and exercises default CLI linking on both
Mac architectures and Windows. LLD is a differential test tool only.

## CLI and build boundaries

Windows x64 defaults to `tower-pe-link`; macOS without an explicit SDK/sysroot or
linker defaults to `tower-macho-link`. Both use the byte services with explicit OS
import metadata. Extra object/archive/TBD inputs are read by the driver and supplied
as bytes. The runtime of each target lies ready as an object in `share/tower/targets`.
An explicitly selected external linker remains an opt-in route.

The Linux GNU CLI defaults to `tower-elf-link`. A program that misses nothing with the compiler's own
runtime stands alone. Any other is linked with the C library, whose names the compiler has in
`share/tower/targets`: those of glibc 2.36, the same on every computer. A function that glibc 2.28 has too
is there with the library and the version of 2.28, because a newer system knows these as well. So a program
starts on both, unless it calls a function that came later.
[shared_names.tower](../scaffolding/tools/shared_names.tower) has written them, and the check compares them
with Debian's libraries. With `--sysroot` the library is the one below that folder.
No development package is needed: unless an input defines
`_start`, the linker itself [writes the code](../scaffolding/backend/elf_start.tower) that
gives `main` to the C library and runs the constructors of linked objects, which glibc before 2.34
leaves to the program. The driver maps file inputs read-only
and holds the mappings through worker completion; input files must not be changed
or truncated during the request. Windows/macOS use their native mapping APIs too.
No large shared library is copied merely to inspect its exports.

`tower --link-executable first.o --link other.o --link /path/library.so -o output`
links existing Linux GNU objects directly, without compiling a source or adding a
Tower runtime. Supply the needed runtime object explicitly. It accepts `--target`,
`--sysroot`, `--jobs` and additional positional object/library paths. It supplies
the target's C library, exports defined globals and accepts the
bounded native build flags `-Wl,--export-dynamic[-symbol=NAME]` and `-Wl,-rpath,PATH`.
`-ldl`, `-lm` and `-lpthread` add nothing, as these functions are there anyway. Unknown flags fail.
This command can link the complete Tower compiler against the LLVM DSO.

For `x86_64-pc-windows-msvc` the same command links COFF objects and libraries.
The objects have to define `mainCRTStartup`. DLLs are inputs like shared objects on Linux:
the linker reads the names that a DLL exports and imports the ones that the program uses. It looks
into libraries first, wherever they stand, and then into DLLs. On Windows for Arm it also takes
Windows' own DLLs, which have their functions for Arm and for x64 in one file.
The functions of Windows are always added last, so no import library or SDK is needed. The compiler has
their names beside its runtimes in `share/tower/targets`, for this command and for the programs that it
compiles: all of `kernel32.dll` and of the C library `ucrtbase.dll`, and three of `kernelbase.dll` for
waiting on a value. So Windows programs can be linked on every computer. Like link.exe, the linker
looks into a library that is named with `/defaultlib:` only after all other inputs.
`/export:NAME` names a function that the program looks up in itself.
The C library of Windows calls the functions of POSIX `_open`, `_unlink` and so on. A program finds
them under their usual names too, as with Visual C++. Their lines in
[ucrtbase_exports.def](../scaffolding/targets/ucrtbase_exports.def) say `open == _open`.

A linked program carries a manifest in which it asks Windows for UTF-8, so that names of files and
arguments may have letters of every script. Windows before version 1903 ignores that. An object with
resources of its own (`.rsrc`) replaces the manifest. `/manifest:no` leaves it out, because a file
`NAME.exe.manifest` beside a program counts only for one without a manifest inside.

For `x86_64-apple-macos11` and `arm64-apple-macos11` it links Mach-O objects that define `_main`.
The program loads libSystem and the libraries among the inputs. Of each of them the linker needs the
`.dylib` itself, or only its `.tbd` file, a text with its name and its functions. No SDK is read.
A library whose name begins with `@rpath/` is found with `DYLD_LIBRARY_PATH`, because there is no
`-rpath` for macOS yet.
The compiler has all public names of libSystem, C's library included, in `share/tower/targets/libSystem.tbd`.
A name that none of these files has is looked up in all loaded libraries when the program starts. So
the `.tbd` file of another library needs only an `install-name`.
[macos_names.tower](../scaffolding/tools/macos_names.tower) makes this list. On Intel Macs `stat`, `opendir`
and others of that kind have a second form for large file numbers, and the list has only that one. A program
writes its name in backquotes: ``extern fn `stat$INODE64`(path: u8*, data: void*): i32;``.

The [check](../scaffolding/check/build.tower) links all of its Windows programs like that, the compiler
included. `scaffolding/tools/link_windows.tower` is the linker as a program of its own, and
`scaffolding/host/start_windows.tower` has a `mainCRTStartup` that calls `main`.

The checked-in Linux bootstrap includes this interface. Linux native compiler,
test and build-tool executables link through Tower, including runtime binding
and foreign-name tools used by cross builds. WASI reactor, command and allocator
fixture links use the Tower `link_wasi` tool. It expands the explicit SDK library
and builtins paths, startup profile and response arguments into the same byte
service used in the browser. Compiler-project packaging consumes that shared
recipe directly, without invoking Clang to discover an LLD command. LLVM/object
generation, third-party library builds and OS/SDK runtime libraries remain
external responsibilities. LLD is retained only in independent reference checks;
the canonical Linux/Docker build and browser compiler do not require it.

`link_wasi SDK_LIBRARY_DIRECTORY BUILTINS_ARCHIVE ...` selects the command
startup by default, or the reactor startup with `-mexec-model=reactor`.
`-nostartfiles` omits startup, and `link_wasi --freestanding ...` adds no SDK
inputs. The Linux tool maps immutable input bytes through completion and accepts
the documented Wasm linker options; unsupported flags fail. Forced `--undefined=`
roots retain archive members or permitted imports without creating exports.
`--allow-undefined-symbol=NAME` permits one exact, nonempty symbol name.
Repeat it for additional imports. The [guest test project](../scaffolding/tests/guest_wasm/project.tower)
uses this form for `tower_trap` and adds `tower_print` only for the command
fixture. `--allow-undefined-file=PATH` still reads a list of names from a file.
An object marks the functions that its source declares with `export`, and the linker exports and keeps
all of them. With `--only-named-exports` it does so only for those that `--export=`, `--export-if-defined=`
or `--export-if-defined-list=FILE` names. `link_wasi` then writes all marked functions into `NAME.functions`. The
compilers in the page are linked like that, with [this list](../playground/exports.txt).
Response parsing is bounded and never executes shell text. Parallel relocation
uses the same `WorkPool`, pinned world components and deterministic publication
as browser byte-service requests.
