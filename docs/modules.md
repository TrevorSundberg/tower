# Tower modules and named values

*New to Tower? Start with [the tour](tour.md). This page is a reference.*

`bedrock.tower` defines declaration syntax, `foundation.tower` imports Bedrock
and defines executable foundation syntax, and `tower.tower` imports Foundation
and adds language conveniences. Compiler, runtime, backend and user code can all
import Tower. The foreign C/C++ declaration grammar remains in
`backend/foreign_grammar.tower`; it is not part of Foundation.
Tower also supplies [match/while and generic collection libraries](tower.md).
The [language plan](tower-language-plan.md) records the staged work beyond these
features, including dependency queries and returned errors.

## Why the compiler imports Tower

`import tower;` is an ordinary file import, equivalent to `import "tower.tower";` when no host override is selected.
The name is not reserved and does not refer to `tower.wasm`, a compiler service,
or the entire compiler project. It resolves `tower.tower` using the same search
rules as every other module. That file defines surface syntax such as enums,
`match` and `while`. Its dependency chain is:

```text
compiler source -> tower.tower -> foundation.tower -> bedrock.tower
```

The Tower Compiler playground project includes all three as ordinary editable
files and sets its library directory to the project root. Nested compiler files
therefore find that project's `tower.tower`. Other playground projects normally
find the bundled copy in `.tower/`; the **library** badge describes where the
source came from, not special import semantics. A nearer file shadows it, a
missing file is an import error, and renaming the files and updating their
imports works. Imported grammar edits invalidate dependent parses normally.

There is no circular build: the **already running compiler** reads these source
files and emits the **next compiler**. After that successor passes validation,
it can compile the following generation. Importing a language's syntax while
implementing its compiler is an ordinary dependency on source definitions.

Some bootstrap machinery still is special. Every file starts with the immutable
Bedrock declaration seed, including Bedrock itself. With no imports, a file can
define a new language with token, skip and parse declarations; executable Tower
syntax and standard types are not installed implicitly. Native `--bedrock` and
`--foundation` explicitly override module paths. LLVM and platform libraries
remain external dependencies. The compiler, runtime and byte link services are
Tower implementations. None of these make `tower`
a special import or make the compiler fully standalone today.

Keep bootstrap executables as the previous compiler generation, not as magic
modules. Further external-dependency migration must retain source dependency
tracking, round trips and successive-generation checks. Ordinary `import tower;`
resolution and the project-owned implementation migration are already implemented.

## Import rules

```tower
import tower;
import library.vector;
import lib.answer;

var Expected: i32 = 42;
print(Expected);
```

Project-owned Tower files and directories use identifier names with underscores,
not hyphens, and use unquoted imports. The last dotted segment is the filename;
earlier segments are directories. Only unquoted imports infer the `.tower` suffix.
Each leading dot moves up one directory:

```tower
import foo.bar.baz;              // foo/bar/baz.tower
import .shared.helpers;         // ../shared/helpers.tower
import ..shared.helpers;        // ../../shared/helpers.tower
import "foo/bar/baz.tower";      // the same file as foo.bar.baz
import "./helpers.tower";        // force the current directory only
import "tools/file-name.tower";  // arbitrary user filenames remain supported
```

Leading-dot imports are anchored to the importing file, without library fallback.
Dots select files; use an explicit alias to bind a namespace. Backtick-escaped
identifier segments can represent names such as ``foo.`schema.v2` ``. Quoted paths
remain useful for absolute paths, assets, names containing separators or spaces,
and filenames with literal dots. Importing a file still parses Tower source;
this change does not introduce an image or other binary-asset loader.

Quoted imports specify the complete filename with its extension, if any. They
never append `.tower` or select a host builtin-name override. Directory and file
names must match case exactly, even on Windows and case-insensitive POSIX volumes.
The native loader checks directory entries; browser files use exact source keys.
Native POSIX checks require permission to enumerate the containing directories.
Windows drive letters are normalized to uppercase; UNC server/share roots retain
the platform's lookup semantics. This is not a claim to normalize Unicode names
or make platform-invalid filenames portable.

Use `/` as the portable quoted spelling. Escaped backslashes are also accepted
and formatted as slashes. Quoted `./` and `../` paths have no library fallback.
Absolute paths remain machine-specific: a Windows drive is not a Linux mount.
Paths and `..` are normalized lexically **before** file reads. Symlinks are
followed by the filesystem, but their targets are not module identities: two
symlink/hard-link aliases may load the same file twice and repeat initialization.
A symlink cycle can reach the depth limit. Lexical `link/../file` need not mean
the same file as walking that path through the filesystem. These are existing
resolver policies, not guarantees provided by the dotted spelling.

Put imports before the file's own declarations and statements. Resolution
tries the importing file's directory, then the explicitly configured library
directory. Native compilation uses the selected Foundation directory first and
the packaged resource directory as a fallback, except for explicit relative paths.
Canonical lexical paths identify modules, so dotted, quoted and separator variants
of one file share its identity and execute its effects once. Missing modules, invalid cycles,
invalid UTF-8/NUL bytes, sources above 8 MiB and nesting above 128 modules produce
diagnostics. The size limit is per source, not an aggregate graph limit.

Each imported file starts from the immutable declaration seed and imports the
grammar it needs. Dependencies run once in dependency-first order; sibling
dependencies follow import order. A diamond imports its shared dependency once.
Declarations bind across their own file and its direct imports; effects retain
that order. Two files may define the same name. Imports do not imply separate
object compilation. Declaration-only cycles, including proved fixed compile-time
`var` bindings, are supported; a cycle containing grammar updates or runtime initialization effects is rejected because those operations
require an unambiguous dependency-first order. Self imports remain errors.

Grammar updates are local to the file being parsed. Importing a module applies
its dependencies and local declaration changes, preserving `=` versus `|=`.
Overriding a rule in one sibling does not change the grammar used to parse another
sibling. Files without imports retain only the seed declaration grammar. Import
Tower for ordinary programs, Foundation for basic executable forms, or Bedrock
for its editable declaration grammar. A custom language module can supply its own
syntax instead; there is no mandatory import or filename exception for Bedrock.

Use `var Name: Type = value;` and read `Name` for named values. The former `const`
function shorthand is removed. Independent mutation/escape analysis and ordinary
interpreter staging can prove a fixed compile-time scalar value; libraries and
eligible import cycles need no runtime initializer for those bindings. Runtime
effects and mutable storage retain their ordinary semantics. Foundation kind,
operation and scalar tags and foreign ABI profiles use these named bindings.
See [struct values and bindings](struct-values-and-bindings.md).

## Project root

Use `--project-root` when the entry and its dependencies live in sibling
directories. From the project directory, build an entry and a separate
compilation unit together with

```sh
tower tools/main.tower --project-root . --unit units/library.tower -o app
```

For example, `units/library.tower` can use
`import "../modules/answer.tower" as shared;`. The path starts at
`units/`. The project root sets the outer limit on parent traversal.
It adds no search directory. Paths on the command line still start at
the working directory.

With this flag the compiler resolves the entry and each unit to a file
inside the chosen directory before reading them. Project imports must
stay inside it too. An absolute import, a `..` step above the root
even if a later step returns, or a link to an outside source fails.
An imported file reached through an in-project link still resolves
its own imports beside the link. The native compiler retains its usual
lexical path behavior when the flag is absent.

Compiler libraries have their own lookup paths. With `--project-root`,
the catalog passed to `--providers` must be in the project. It can
[import a catalog from the installed SDK](platform-modules.md#keep-the-native-sdk-outside-the-project).
The flag applies to source discovery during compilation. Explicit inputs such as
`--embed-text` and subsequent live reloads have separate file handling.

## Compiler API and dependencies

`compiler/frontend_modules.tower` owns resolution, source validation, dependency
order, import grammar composition, source locations and Make-style dependency
output. Its module components retain source snapshots and actual shared syntax
entities. The semantic compiler still attaches Foundation components to those
same entities; it does not receive a separate semantic IR.

Native and browser transports create a `ModuleEnvironment`, configure an entry
path/library root, and supply explicit source inputs. Native file reads use that
environment's paths. Browser inputs come from the project snapshot. Explicit native builtin selections take precedence for their module name. Builtin
overrides retain the selected source's real path. Compilation consumes one entry
and its import closure. Canonical Foundation output flattens the resolved program
into ordinary compilable Foundation, preserving bindings and execution order.
Per-compilation source maps retain imported-file diagnostics.

Appending new grammar to a module can otherwise change the value of
`source_offset()` in every following module. Put `[source_appendix]` on the
first `parse` declaration of a trailing grammar section to keep the preceding
bytes in their ordinary place. The first `[` of that declaration starts the
appendix; whitespace before it still belongs to the prefix. The compiler lays
out all prefixes in import order, followed by the appendices in the same order.
Appending such a section to a previously complete file therefore preserves the
addresses of the existing program. Editing the prefix can still move them.

An appendix can contain grammar declarations and their `run` or `check`
bodies. It cannot contain an ordinary top-level statement or a second boundary.
Grammar activation, file scope and declaration checking order do not change.
The source map records the physical file and starting byte for each interval,
so a diagnostic from a rule body still points into the file that defines it.

Use `[source_appendix(group)]` when the module itself needs the grammar before
its last statement. The group starts at the same `[` and includes consecutive
grammar declarations. When ordinary code follows, its original interval resumes
immediately after the last grammar semicolon, including any whitespace and
comments there. For example, inserting the group just before an existing
newline keeps the following code and its importers at their original addresses.
The new rules are available to that code. See the
[provider fixture](../scaffolding/tests/control_rewrites/appendix_group.tower).

When a static replacement redefines an existing rule in an appendix and
forwards all its inputs, the compiler can still reserve the original
literal spellings for generated names. New rules and alternatives added
with `|=` use the names in the expansion. In the provider fixture the
redefined loop preserves `while`, while `show 31;` reserves the same
names as `print(31);`.

Compilation parser sessions are now exclusive leases owned by their module graph.
Asking the same module for its session again preserves its cursor and grammar;
another active module gets a different session. Each environment retains at most
one idle session for parser-table reuse. A grammar reset retires the cache
generation while active requests keep their sessions; retired leases are disposed
when their graphs drain. `frontend_modules_try_destroy` rejects disposal while
request graphs remain live. Existing `frontend_modules_destroy` requires that
same drained state.

Lease bookkeeping, input changes and source/diagnostic publication remain
coordinator-owned. An environment is bound to one explicit compiler world;
independent unit worlds can run concurrently through the shared unit executor.
One writer owns each environment. Legacy default-world entry points retain their
single-coordinator contract; browser backends use isolated reactors.

Module caches are bounded to 16 snapshots of grammar-bearing modules and import
wrappers. Reuse checks root source bytes and every dependency edge's current path
and source bytes, including newly added nearer files. The snapshot's unique module
index prevents repeated traversal through shared diamond dependencies. Grammar
declarations are immutable; ordinary roots and import syntax are copied before
acquiring program-specific semantic components. The environment also reuses its
bounded parser-table cache. These caches belong to that environment/world and are
not cross-unit semantic caches. A compilation that a test starts for a fixture
uses the snapshots and the parser tables of the request that it belongs to, and
checks them with its own paths and sources. Source inputs and dependency paths
are available independently of CLI or browser transport.

`tower entry.tower --depfile output.o.d --library -o output.o` writes the
transitive source dependencies. Build fragments generate small import manifests
and consume these depfiles rather than concatenating source or scraping native
enum declarations. `--bedrock` and `--foundation` still select builtin overrides.

An import looks beside its own file first. For example, when
`choices.tower` imports `host.tool_targets` from the SDK, creating
`host/tool_targets.tower` beside the catalog changes what the next build
reads. So does correcting the spelling of `host/Tool_Targets.tower` on
a filesystem that opens either spelling.

With `--depfile-missing`, each unit's first rule names the selected
sources and other build inputs. A second rule for the same output names
any earlier import candidates that failed to match exactly. Its trailing
Make comment, `# tower missing`, distinguishes it from a subsequent
unit's own inputs. The rule includes failed lookups in a provider catalog
when one is supplied. The editable compiler packages sources from the
first rule. A build tool should track both rules by exact path, including
changes from absent to present. Omit this option with Make and Ninja.
They can stop on a missing prerequisite or rebuild on every invocation.

The [native compiler](platform-modules.md#sharing-a-catalog-across-units)
can combine `--providers` with `--unit` for a native executable. It selects
one provider for the target and optional `--api` before dispatching the
units. At least one unit must compile the selected source. Usually the
unit imports it directly or through another module. Passing the selected
source itself as a unit also works. Embedding it as text does not count.

The entry rule records the catalog and its imports. Its missing rule
records failed catalog lookups. Each unit that compiles the implementation
lists that source in its own rule. When the driver can create a temporary
file beside the dependency file, it replaces the old file only after the
link succeeds. Pipes and existing files in directories that forbid new
files may be written directly, even if the link later fails.

## The image of the language

Every program starts from the same five files: `bedrock.tower`, `foundation.tower`, `foundation_syntax.tower`,
`types.tower` and `tower.tower`. Reading them is most of the time of a small program. So `share/tower` also has
`language.image`, which is the memory of a compiler that has read them. The compiler loads it when it starts and
goes on from there, also with your own grammar on top of `import tower`. What it makes has the same bytes as without
that file.

It uses the image only if all of this is true:

- The same compiler made it. The image has a number of its program, the XXH64 of the file.
- The five files lie in one folder and have the texts that are in the image.
- The sum in the image is right. So a damaged file is found before the compiler uses anything of it. The sum doesn't
  protect from somebody who writes a wrong image on purpose, but he could as well replace the compiler beside it.

If not, it reads the files as it did before there was an image, with the same result. `--timings` says in its first
line whether the language came from the image, and if not, why. Later it says how many modules the compiler has read
after that. A depfile names the image if it was used.
`--language-image FILE` takes another one. Requests with `--unit` read the files.

`tower --save-language-image FILE` makes an image of the language in `share/tower`, for example after you have
changed one of the five files. With `--foundation FILE` it takes the language beside that file. All systems get the
same image, and only the number of the compiler differs. `--for-compiler PROGRAM` writes the number of another
compiler of the same sources.

Nobody has to describe the compiler's memory for this. The compiler reads the language into two heaps and compares
them, as [`host/language_image_heap.tower`](../scaffolding/host/language_image_heap.tower) explains. A word that isn't
the same both times and isn't a pointer, such as a number that comes from an address, ends this with a message that
names the size of its block and the place in it.

The image writer reads the language on one thread. Both heaps use one group of small blocks, so changing the
stack address between calls cannot change the layout of the saved image. When a compiler loads the image,
its workers can allocate from separate groups as usual.

## Values from the command line

`tower --define NAME=value` replaces the initializer of a module variable
for one compilation, so a debug and a release build can share their source:

```tower
import tower;
var CheckHeap: bool = false;
var CacheRows: i32 = 16;
struct Cache { rows: u64[CacheRows]; }
fn release_block(p: void*): void {
    comptime if (CheckHeap) { print("released"); }
    free(p);
}
```

```text
tower app.tower --define CheckHeap=true --define CacheRows=0x40 -o app
```

The variable can be in any module of the program. When several modules
declare the name, write the end of the module's path before it, with dots:
`--define src.config.CacheRows=64`. An unknown or ambiguous name is an
error, as are two values for one variable.

The variable must be a `bool`, an integer or an `f32`/`f64` that the program
never writes and whose address it never takes. The value must fit the type;
a variable without a written type keeps the type of its initializer. Integers
may be hexadecimal or binary. Every reader sees an ordinary compile-time
constant, including array lengths and `comptime if` inside a function. A
`comptime if` around module declarations is selected before variables are
bound and cannot read one.

The option applies to compiling, `--interpret` and `--test` of one source. It
is refused with `--unit`, `--test-affected`, source formatting and packages.
The depfile does not record the values, so a build tool has to rebuild when
its options change.

## Embedding a text file

Use `--embed-text NAME=path` to import the contents of a UTF-8 file
when building, interpreting or testing Tower source. The path is relative
to the compiler's working directory unless it is absolute.

```tower
import tower;
import embedded.notice as notice;

print(notice.data());
```

```sh
tower app.tower --embed-text notice=assets/notice.txt --interpret
```

`data()` returns a `u8*` to the same read-only, NUL-terminated storage
as a string literal. `length()` returns its byte count as a `usize`,
excluding the terminator. Quotes, backslashes, line endings and all
other bytes are preserved. Empty files work. Invalid UTF-8 and NUL
bytes are errors. The compiler's 8 MiB source limit applies to both
the input file and the in-memory module after escaping its text.

For an executable, supply the file once. The entry and every [additional
unit](compiler-services.md#concurrent-compilation-units) can import it.
For example, `main.tower` can print the text and ask another unit for its
byte count.

```tower
import tower;
import embedded.notice as notice;
extern fn notice_size(): i32;

print(notice.data());
print(notice_size());
```

In `size.tower`, import the same name and export the function.

```tower
import tower;
import embedded.notice as notice;

export fn notice_size(): i32 { return convert(i32, notice.length()); }
```

```sh
tower main.tower --unit size.tower --embed-text notice=assets/notice.txt --depfile app.d -o app
```

Repeat the option with a different simple identifier for each file.
The embedded module has its own identity, so you can also import the
same file as Tower source. A quoted import bypasses the embedded alias.
Start its path with `./` or `../` to skip library fallback.
For example, with `--embed-text notice=assets/notice.txt`, these imports
can be used together in either order.

```tower
import embedded.notice as text;
import "./.tower/embedded/notice.tower" as code;
```

The second import requires the physical module even if the text is
available. See [the executable example](../distribution/checks/data.tower)
and [its helper](../distribution/checks/.tower/embedded/note.tower).
Each unit's depfile rule lists the original path of each file it imports.
Changing the option itself requires rebuilding, as with `--define`.
The option is unavailable with
`--test-affected`, source formatting, test inventory, link-only requests
or an already compiled package.

A dynamically reloaded module reads its dependencies from disk. If it
needs embedded text, import the resource in the static caller and pass
the bytes and length to the reloaded function.

## Module scopes and aliases

Both path forms accept aliases:

```tower
import tower;
import left.tools as left;
import "right/tools" as right;

print(left.helper());
print(right.helper());
var item: left.Item;
left.count = 3;
```

Each module resolves names from its own declarations and explicit imports.
An unaliased import makes that file's declarations directly visible. An aliased
import makes them available as `alias.name`, including functions, nominal types,
globals, generic functions and type constructors. For example, `types.Box(i32)`
is a qualified type application and `types.Mode.Ready` names an enum member.
Aliases do not change the imported grammar: grammar composition remains local
and incremental through the existing declaration machinery.

Own declarations take precedence over open imports. `tower` warns when a
declaration hides a function, type or variable of a direct open import this
way, because code that meant the imported one then silently uses another:

```text
cases.tower:3:5: warning: 'failures' hides the declaration of the same name in checks.tower; import that module with an alias, or list the names to import
```

Write a deliberate replacement as `import checks as checks_module;` or
`import {check} from checks;`. There is no warning for names of the language
modules, whose functions a module may replace, or for a foreign symbol that
both files declare. A warning changes neither the exit code nor the output.
Inputs given with `--unit` are not checked for this yet.

If two open imports supply
different declarations of the same name, using that name reports ambiguity;
qualify it through an alias. Importing the same file twice does not introduce
ambiguity or repeat initialization. Duplicate aliases, aliases conflicting with
own declarations, and aliases using Foundation builtin names are errors. A local
variable may shadow an alias within its lexical scope.

Imports are not implicit re-exports. Import a declaration's defining file directly;
importing an aggregator does not expose its dependencies' ordinary functions or
types. A module cannot see a sibling merely because the entry imported both.
Use `import {vs} from my_vertex_shader;` to bring one declaration from the
producer into unqualified lookup, or `import {vs, fs} from shaders;` for
several. The same path rules accept dotted paths,
leading dots and exact quoted filenames. A function value and a direct call
both reference the producer's declaration. Its body resolves names in the
producer's scope. Selecting an absent name fails at that identifier,
even when unused. Repeating a selection of the same declaration is valid.
Conflicts between visible imports are diagnosed at use. The selection filters
ordinary names on that edge. Grammar declarations still compose at the import
boundary. Explicit re-exports remain future work. `export` continues
to specify a foreign link symbol, independently of source visibility. Compatible
`extern` declarations of the same link symbol coalesce and may resolve to a
matching Tower `export`; incompatible signatures and duplicate exports fail.
Build-selected implementations use explicit interface modules for this purpose.

Module ownership and import relationships live on retained syntax entities.
Per-compilation tables are derived lookup indexes. Cached grammar import trees
are copied before acquiring compilation-specific metadata. Function bodies and
generic instantiations retain their definition module; call sites cannot silently
supply a missing dependency. Declarations remain forward-visible within a file,
while initialization retains source order.

Canonical Foundation flattens the resolved program with deterministic escaped
names for colliding bindings, `NAME@MODULE`. Object files use the same names. The
path of the module begins below the library or below the project's folder, so the
output is the same wherever the project lies. It remains compilable text and preserves identity,
order and effects. Source formatting retains aliases; completion and hover use
module visibility and original source names. Separate objects,
re-exports and declaration-level incremental dependency queries are later work.
Grammar replacements retain their existing substitution rules; this binding
milestone does not add hygienic macro bindings.

## Building a WebIDL example

Each WebIDL project has a sibling `webidl_project.tower` that selects its guest and output. Compile that entry with a Linux host compiler and run it from the repository root. Set `TOWERC` to the guest compiler and `TOWER_WEBIDL_OUTPUT` to override the default output path. The linked WebGPU fixture has a complete build-and-run example in the [project build inventory](project-build-inventory.md).

A program that imports the generic window, input, sound, file and GPU modules needs no project of its own. See [Tower programs in a browser](browser-programs.md).

## Playground

The first Tower file is the project entry. Other files are available to imports;
they are not silently appended. Moving a file to the top changes the entry.
The library tree displays the project's actual dependency closure in import
completion order: each dependency precedes the files that import it. It refreshes
after edits. Imported bundled modules, including Tower and library modules, can
be selected, viewed, edited, restored and saved with the project. Unused bundled
modules are available to import but absent from the tree. A file without imports
has no implicit library entries. Cached imports retain the same order.

## Native import checks

Native filesystem import checks run in the existing Tower driver test runner.
Configure the native build with `-DTOWER_DRIVER_TESTS=ON`, build
`tower-driver-tests`, then run `ctest --test-dir <native-build> -R
'^tower-driver-module-paths$' --output-on-failure`. The equivalent direct command
is `tower-driver-tests --module-paths /absolute/path/to/tower
/absolute/path/to/scaffolding`. It uses the explicitly supplied grammar files
and fresh temporary directories, covering relative imports, exact case and
extensions, quoted filenames, library fallback, and lexical symlink identity.
Symlink checks report a skip if the host cannot create them. No Python is needed.

## Bootstrap requirement

The standard build automatically verifies and uses the checked-in development
bootstrap, including expression support and its complete grammar/library resources:

```sh
./build.sh --old bash playground/scripts/build-native.sh
./build.sh --old bash playground/scripts/build-wasm.sh
```

See [bootstrap/README.md](../bootstrap/README.md) for Windows PowerShell commands,
the Linux x64/LLVM 19 development profile and the hash-pinned manifest. An explicit
`TOWER_BOOTSTRAP_COMPILER` override is still available for compatible predecessor
comparisons. The old native seed is not regenerated. This development artifact
does not satisfy the future standalone portable compiler release gates.

## Dynamic imports

`import dynamic m;` compiles `m` into the program and reloads it while the
program runs. Calls use the module binding.

```tower
import tower;
import dynamic scripts.score;

fn show_score(rounds: i32): void { print(score.score(rounds)); }
show_score(3);
```

The default binding is the last path component. For a quoted file, the final
`.tower` suffix is removed. An explicit `as` chooses another binding. For
example, `import dynamic "../scripts/score.tower" as rules;` binds `rules`.
`import dynamic ..shared.helpers;` moves up two directories. Use the quoted
`../` spelling for one parent. `dynamic` is a keyword only directly after
`import`. Elsewhere it remains an ordinary name. To import an ordinary module
from a directory named `dynamic`, quote its file name as in
`import "dynamic/tools.tower";`. Dynamic imports keep the ordinary import
order, visibility, type checking, alias conflicts and case-sensitive search.

Use the [Playground](https://tower-lang.org/playground/) or the native
development compiler built on Linux x64. The portable `tower` download
cannot package a reload runtime. It reports a diagnostic for a dynamic
import. Use an ordinary import if the program can keep its initial code.
For live reload, compile with the native build using `tower app.tower` or
`tower app.tower -o output/app`. Run that executable directly. The reload
runtime needs its installed files after the compiler exits, so `--run`
requires a program without dynamic imports.

In debug and release builds, the native compiler installs the module and
its dependencies beside the executable, with language and library sources
under `share/tower`. The runtime keeps a compiler session on a background
thread. When you save an installed file, it recompiles the module. The next
call can run the new code in the Fast interpreter until native code is ready.
Unoptimized native code runs first, followed by optimized code. Tower links
each version in the running process and uses the platform loader. LLVM ships
beside the executable. Module variables keep their values across reloads.
Two modules can both define `score()` and `calls`. Each keeps its own
counter, even when an edit to a shared dependency reloads both modules.
A compile error keeps the running code and reports the file, line and
column. Removing, renaming or changing the signature of a function the host
calls requires a restart. So does adding a module variable that needs
run-time storage or changing its type. Tower reports "Restart needed"
and keeps running the previous code.

New code works on the memory that the code before it has filled. So Tower also
compares every struct and enum that such a signature or a module variable
names, in fields and behind pointers too. Each field has to keep its name, its
type and its place, and each member of an enum its number. An enum may get new
members, and a struct another name. Functions that only the module itself calls
and types that only the inside of a function uses may change freely. The report
says what is in the way:

```text
[tower] rules.tower: Restart needed: 'hit' uses 'Enemy', which changed at 'health'; the running version stays in use
```

Tower can't compare what lies behind a `void*` or behind an address that is
kept in an integer. Restart the program yourself after such a change.

A program whose installed files changed while it was stopped compiles them
before its first call.

You can build a program again while it runs. Installed files that would get the
same contents are left alone. Windows cannot delete a program or a library
while it is in use, so the earlier one stays beside its successor as
`program.exe~` or `LLVM-C.dll~`. A later build deletes it when nobody uses it
any more.

Standard error reports each reload. `TOWER_DYNAMIC=0` turns watching off and
`TOWER_DYNAMIC=quiet` reports only failures. `TOWER_DYNAMIC_TIER=fast` keeps
each edit in the Fast interpreter, and `TOWER_DYNAMIC_TIER=native` skips
it. Fast evaluates floating-point operations deterministically. Both native
tiers honor `--numeric-semantics`. Select the native tier to use native
arithmetic throughout. With `--array-bounds checked`, reloads use native code to preserve
the bounds checks. Requesting Fast in that mode gives a warning.
`TOWER_DYNAMIC_WATCH=poll` compares file contents on an interval instead of
waiting for change notifications, for file systems that do not deliver them.
A program can read its reload counters with `dynamic_status` from
`library.dynamic`.

For a native Linux Arm64 build, `--target linux-arm` and the explicit
GNU triples `aarch64-linux-gnu`, `aarch64-unknown-linux-gnu` and
`aarch64-pc-linux-gnu` all use `dynamic-linux-arm64.a`. The Arm64
sysroot must also provide the target C runtime and LLVM 19.

Dynamic imports build for Linux x64 and arm64, Windows x64
(`x86_64-pc-windows-msvc`) and macOS arm64 (`arm64-apple-macos11`)
executables, and run in the Playground on the WebAssembly target. Each
platform supplies file watching (inotify, ReadDirectoryChangesW, kqueue, or the
page's edits in the browser) and native loading (an ELF shared object, a DLL, a
dylib, or a WebAssembly module). The rest of the runtime is shared.

A program for this computer gets the LLVM that the compiler itself has loaded,
and the other files that the system has loaded from the same folder for it. A
program for another system needs LLVM there: below `--sysroot` for Linux,
`share/tower/windows-x64/LLVM-C.dll` for Windows and
`share/tower/macos-arm64/libLLVM.dylib` for macOS. The CMake build puts these
two there with `-DTOWER_WINDOWS_LLVM=` and `-DTOWER_MACOS_LLVM=`.

`sh .githooks/check dynamic/` builds such programs with
the compiler of the computer it runs on, edits their modules while they run and
makes a build fail halfway to see that the installed files stay. It also links
the module that a program on macOS would load, on every system.

The Playground links the same runtime as WebAssembly. The compiler
front end and the Fast interpreter run inside the program, and an
edit to a file of a dynamic import goes to the running program instead of
restarting it. The program waits for edits and native code while it sleeps.
For native code the page compiles the module with its LLVM worker into a
WebAssembly module that shares the program's memory and function table. The
page address sets the program's environment, for example
`?env=TOWER_DYNAMIC%3D0`. A module that calls function values keeps running
in the Fast interpreter there, because a native module has its own function
table. See the [reload example](../scaffolding/examples/dynamic_reload/README.md),
the [editable host](../scaffolding/examples/script_import/README.md) and
[both versions of the meter](../scaffolding/examples/script_meter/README.md).
