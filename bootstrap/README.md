# Development bootstrap

`build-bootstrap.sh` downloads the [first compiler](#the-first-compiler) for the old recipe into
`~/.cache/tower/first-…`, verifies its SHA-256 and returns its path.

The checked-in `linux-x64/tower` and its adjacent `share/tower` resources run directly from the checkout. They are the
way back: they build commit 87d9a4340, from which the first compiler comes, and the commits before it. Newer sources
need more than they can do.

Both bootstraps keep the original pinned executable bytes. The names in
their older built-in help describe the build that produced them. Use the
[compiler built from source](../docs/install.md#build-from-source) or an
installed release for the current `tower --run` command.

`TOWER_BOOTSTRAP_COMPILER` remains an explicit development override.

## The first compiler

Every [check](../docs/ci/check.md) begins with the compiler that [first.txt](first.txt) names: for each system the
address of an archive, its SHA-256, and the commit that it was built from. `.githooks/check` and the check download it.
The archive has `tower` with its language, and a check program, which is called `check.exe` on every system. LLVM is not
in it, because the check downloads that itself. The [old recipe](../docs/ci/platform-checks.md#the-old-recipe) begins with
it, too. A few of its scripts still call the compilers below, which go with it.

It compiles the check and the compiler of a commit, so their sources can only use what it understands. When they need
more:

1. Take a commit of `main`, so that it has passed the complete check. `sh .githooks/check --copy release/first=FOLDER`
   makes the archives of all five systems on one computer, and runs the compilers that can run there.
2. Publish them as a pre-release, `first-` with the start of the commit.
3. Put their addresses, their SHA-256 and the commit into `first.txt`. Check that with an empty `TOWER_TOOLS`, as on a
   computer that has nothing yet, and let the [workflow](../docs/native-download.md#tests-on-githubs-computers) check the
   other systems.

The archives before them stay published. With their lines in `first.txt`, the check goes back to them. Before there was
a `first.txt`, the check began with the compilers below, and reverting the commit that added it goes back to those.

## Windows x64

`windows-x64/tower.exe` and its adjacent `share/tower` resources run directly
from the checkout on Windows x64. `windows-x64/lib/kernel32.lib` lets Tower
programs link any kernel32 function without the Windows SDK. The compiler loads
`LLVM-C.dll` 19.1.1: `playground/scripts/install_windows_llvm.ps1` installs it,
with clang, lld and their DLLs, from the conda-forge packages pinned in
`windows-x64/llvm.json` and checks every archive and extracted file.
The [check](../docs/ci/check.md) uses the pin as the predecessor of a native build. See
[the Windows x64 native compiler](../docs/platform-target-matrix.md#windows-x64-native-compiler).

The pin was built natively on Windows 11 by the former `build_windows_x64.ps1` from the
`scaffolding` tree `dea5b56d4a5654dcaeb26137171aa60542669c96` of the commit that carries it (parent: main
`5972f6c64`), LLVM 19.1.1 from conda-forge, MSVC 14.44 and Windows SDK
10.0.26100. Two further native generations, a build from a fresh clone and the
executable linked from Linux-built CMake objects of the same tree were
identical. The compiler SHA-256 is
`90fa442e8b29350309f6e880479b39a8422c36547934dcb1578b6f9f6d5fcd51`. The
package checks 294 members; the SHA-256 of its `SHA256SUMS` is `52296afc22de5384dff563943f92f04bd617a94ec867bb49eddfea51d305c43d`.

## Linux x64

The Linux x64 development pin built from `e0dabd846` and
[the accompanying source changes](source-changes.patch) reads
`expected_before` on grammar declarations. Its own resources still use
the preceding grammar so the predecessor can build it. The active Tower
grammar uses the attribute to explain a missing wildcard arm.

Three successive LLVM 19.1.7 builds and a clean build from the relocated
package produced identical distributions. The compiler SHA-256 is
`b27b08dcecd637dd886cc0d6079514f59b190c95d9712bd836057f3662e1fc6c`.
The package checks 165 members. The SHA-256 of its `SHA256SUMS` is
`e78575b18ab1327214f14ebd17029cd35271cfd3fdaca978ccc03d5bc4d0a0db`.

The preceding Linux x64 development pin built from source base `45b2e4c50` lowers fixed
integer shifts before temporal recording and carries the independent Foundation
replay fixtures plus the current row-access sources. Its SHA-256 is
`db5674a9c9a0a2fb26e7992f31cf87f5e1615073b592f2aa2292409ee798805d`.
Three LLVM 19.1.7 builds, each using the preceding complete distribution,
produced byte-identical compiler and resource files. The package contains 157
members and its `SHA256SUMS` SHA-256 is
`c92884db3d496f38bbbd252d701d8debd36e5037eb01af8250e8d111f85dcbf8`.

The previous Linux x64 development pin from `0e3faca6c` preserves lexical ordering
across suspended rewrites and source addresses across grouped syntax rules.
Its SHA-256 is `3ec1608817041205519d2a2034b074e6ce1578427c2e32d338cd6274505857b1`.
Three LLVM 19.1.7 builds and a fresh receiver at the same lexical source path
produced byte-identical distributions. The [build evidence](../docs/research/stronghold-proofs-proposal.md#15-progress-log)
also covers interpreter transcripts and the Mach-O handoff.

The previous Linux x64 development pin from `c7985e760` checks typed operands on demand
in grammar `run` blocks, constructs syntax with holes and preserves hygienic
bindings through splices. Its SHA-256 is
`a2ce156aeb8d36b03989df290d30770df1e698b0b7887ce0d1236cff614c4ea9`.
Three LLVM 19 builds and a fresh receiver at the same lexical source path
produced byte-identical distributions. See the [build and relocation evidence](../docs/research/stronghold-proofs-proposal.md#15-progress-log).

The earlier pin, installed at `f6f6bbb41`, includes the native disjoint packed
store optimization; its SHA-256 is `5a413df9d4c5b0a9e84b55ecf9549fba43411ccf91f6e801f4da96fab106ee7e`.

The preceding Linux x64 development pin compares structs with <=> through their compare function. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `05de8a62f2e2523b8b8502f7fb3ca457e7c68eac3c4080595cc72892000f72a8`.

The preceding Linux x64 development pin calls vector functions on pointer receivers as methods in compiler files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `496208acb99bdbf9de932a0622a2772faacab659c14591d7acd532e2e1757119`.

The preceding Linux x64 development pin removes conversions the compiler now inserts in the last compiler files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `a12fcb34a93991d490e45532d00087640e1e824edfa474d1b716f0a8134f0988`.

The preceding Linux x64 development pin adopts methods, range for and match in the last compiler files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `ba6d1af844a582b8e07e6655fd5b68535f26d3d619cc22fc304dea4568e2480a`.

The preceding Linux x64 development pin removes conversions the compiler now inserts in interpreter files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `505d7b069d9788a187036a2676a8b4fefa76288d95a16e2a816f3b842f10171f`.

The preceding Linux x64 development pin adopts methods and range for in older interpreter files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `9d1c64b11fa27c61464ffff5b241df9f6bac70f041683b4fda43d653fe16e53c`.

The preceding Linux x64 development pin removes conversions the compiler now inserts in compiler files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `3146abe12dab8baf4e335c54d5d060855bfad891503c471db081af342549f3b3`.

The preceding Linux x64 development pin adopts methods, range for and other published forms in compiler files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `5ffbcb5ad658409384370e0b5d00c1dfaa3e0cc5dc87317126a69ca25f3a50e5`.

The preceding Linux x64 development pin adopts match and implicit conversions in checker files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `94e664877e79c5bbcd7739b8eb3061ae084e8cc484dc9c2ebc43df31fc57ec7d`.

The preceding Linux x64 development pin orders structs with a compare function. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `df1460a47d699f4183e43c8fbc15a46f623b29ffd07e165bf747ca8c838c5f49`.

The preceding Linux x64 development pin adopts string == in checker files and lowers it to the call. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `c0bc5dd53fb61fbb5a1926a22dd4ce53986a80f028234583664ef2ef5cfd28c7`.

The preceding Linux x64 development pin defines struct operators, vector lanes and swizzles. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `ba76cdb66b52aebd875266339b81bf2843074791267f7312234624b73f46f537`.

The preceding Linux x64 development pin adopts methods, else if and byte literals in the language service. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `8b393f2e20908445740ecab909177c0068d164b7fe908ed06c5a5fb8e04c1fb9`.

The preceding Linux x64 development pin selects several names in one import. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `b07042d7d493f5950aa5320dc84432eef89fed291bab75f7886cdb0a18757f9b`.

The preceding Linux x64 development pin adopts methods, range for, else if and countof in parser files. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is `86a91d3cc9172ec58242ff820875e3b794374478e1a0e1ef77acc5580ce5034f`.

The preceding Linux x64 development pin adopts methods, range for and else if in the
remaining checker files. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched them.
The compiler SHA-256 is `acb194decf8da7dce6645ae8fb30e4cb1feac889754bad8487aa39054b411f15`.

The preceding Linux x64 development pin copies whole fixed arrays in initializers and
assignments. Two successive LLVM 19 builds produced identical distributions,
and a clean successor built by the packaged pin matched them. The compiler
SHA-256 is `de1eaebf285504ad45beebc8b3684d57e103fa032ba7eb514642b1db7384a9d2`.

The preceding Linux x64 development pin converts object pointers to void* and adopts
methods, range for and else if in checker files. Two successive LLVM 19
builds produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is `ce053ebc26c7c870665742bb20728a15ac721cce4dc2e91c7583307cc77bd7f4`.

The preceding Linux x64 development pin takes companion-module methods and has no
cleanup clauses or word operators. Two successive LLVM 19 builds produced
identical distributions, and a clean successor built by the packaged pin
matched them. The compiler SHA-256 is `5c37f2c3bce5f3e58ed4cbd0c6261e7598ef3255871847a2b4bc650c190270d0`.

The preceding Linux x64 development pin prepares cleanup clauses on body workers. Two
successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`ce2308cb2289440a865acb7009da97217e841a1d88b06a7a4d483802139136d3`.

The preceding Linux x64 development pin points unknown range names at
library/range.tower. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched them.
The compiler SHA-256 is `6ff673ba253324dd04c133e0a8552f1cf2d0ae497f90c9f96f749d3a6990d36e`.

The preceding Linux x64 development pin points unknown C library names at
library/libc.tower. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched them.
The compiler SHA-256 is `5f81ab6b3719677514c8e53e8058de709714d43f82efe731e98fe7dc6bc7bad3`.

The preceding Linux x64 development pin names the import that declares an unknown
name. Two successive LLVM 19 builds produced identical distributions, and a
clean successor built by the packaged pin matched them. The compiler SHA-256
is `a3bf10713ccb266874c85b4a3326049a6159b1ff351817c3ea4a4128a55193da`.

The preceding Linux x64 development pin accepts hexadecimal, binary and grouped
integer literals. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched them.
The compiler SHA-256 is `b5a9a9f3db7495298d373c2257edc055b7e8c07a4612f7bd02099575d72aac0a`.

The preceding Linux x64 development pin has no postfix exit guards or `unless`. Two
successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`a758c35c52daa4bda8bc4dfca6f72c92b7cff488455271d2cb9ed5ec0fc5891a`.

The preceding Linux x64 development pin relocates large staged storage from fill and
patch tables. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched them.
The compiler SHA-256 is `eaa968bfe0e31e0dba8253c12be36aa4aa25362489fb80cca795131db3c7644e`.

The preceding Linux x64 development pin is built from compiler sources that use
method calls, cleanup clauses and implicit conversions in
semantic_syntax_values. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched them.
The compiler SHA-256 is `5b8326b0199d669eba11fe1bde6531b0ed5817dc10afbac48fd6e898c30980e9`.

The preceding Linux x64 development pin prepares method calls on body workers. Two
successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`2ae685ac0c4b7c54ac48befabeca6558104cd603825a5c23e7ca0b2475540ed5`.

The preceding Linux x64 development pin calls a type's functions as methods. Two
successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`db3522c262bfda01634fbba1e1d1a56a35032da27e7e266843755d6abbaae619`.

The preceding Linux x64 development pin accepts a cleanup clause on a local
declaration. Two successive LLVM 19 builds produced identical distributions,
and a clean successor built by the packaged pin matched them. The compiler
SHA-256 is `297550ca465a86bb6aa3ff2660dc18b26c5e8be07ab66822108891c12f8bbd87`.

The preceding Linux x64 development pin converts enums to integers and narrows
integers at value boundaries with a range check. Two successive LLVM 19
builds produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`f69822c4be19d07da649166d008da3aff55d65302c8a14b64e35a40229aeac5b`.

The preceding Linux x64 development pin compares a `u8*` with a string literal by
content and emits the Tower language module's functions only when called.
The second LLVM 19 build's runtime IR differed from the first's only in
local names, which follow function indices, because the first build's
compiler still emitted every language function. A clean successor built by
the packaged second build matched it exactly. The compiler SHA-256 is
`f60557c1ee8be0b5d8396303f856d911a967837f00eb62bbf07e0a21f60533c5`.

The preceding Linux x64 development pin adds guarded exits, `try` and `?? return`.
Two successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`a4f54b778933502bd50df0ccd2ffdd76a5cc7e8061ed40c2e14a721f74018556`.

The preceding Linux x64 development pin converts a value implicitly where its type
prelude declares a conversion that keeps every value, such as `u8` to
`usize`, and leaves unused conversions out of a program. The second LLVM 19
build's runtime IR differed from the first's only in local names, which
follow function indices, because the first build's compiler still lowered
every conversion. A clean successor built by the packaged second build
matched it exactly. The compiler SHA-256 is
`2423dbfc7cf73c143df52a4cb6bad4a800802c69fca5d3bf94eed15bc868d447`.

The preceding Linux x64 development pin also suggests the qualified spelling of a
name an aliased import binds. Two successive LLVM 19 builds produced
identical distributions, and a clean successor built by the packaged pin
matched them. The compiler SHA-256 is
`bbcde47f14f6cbb91de9423f72c8940e2171184371add0d86a2f3308a66b603a`.

The preceding Linux x64 development pin suggests the closest visible spelling for an
unknown function, local, type or field. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`3d70454f978d656754f4f6f34ed8cc22bb59e3748542035ec4c16e0080bae807`.

The preceding Linux x64 development pin is built from checker, parser and formatter
sources whose counted loops use the range form; their Foundation matches
the previous sources'. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched
them. The compiler SHA-256 is
`5d87cd712a7bcb2387507eb380ac5b1943e6643dd8fe05238972b249d3aa37cd`.

The preceding Linux x64 development pin reports a stage result integer that is an
address the stage converted from a pointer. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`de88f208827be71720d08410c2cd8162482662b975d26180fbed3b6d806bb96a`.

The preceding Linux x64 development pin is built from checker, parser and formatter
sources that spell characters as byte literals; their behavior matches the
previous pin's on the compared programs and formatted files. Two successive
LLVM 19 builds produced identical distributions, and a clean successor
built by the packaged pin matched them. The compiler SHA-256 is
`e5f32aebea64f6ae2d2adc53864c778321b414e7d6826bdaf1fa7b9d668651c1`.

The preceding Linux x64 development pin reads byte literals such as `b'a'` and
`b'\n'`, integer constants typed by their context or `u8`. Two successive
LLVM 19 builds produced identical distributions, and a clean successor
built by the packaged pin matched them. The compiler SHA-256 is
`3df40cf8efdd4e4b629c017461224abcda92221025abfcf33b6c4c59411624f0`.

The preceding Linux x64 development pin is built from parser table and grammar
emission sources that say `countof(x)` for a fixed array's count, which
leaves their generated code unchanged. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`e591dd5036ca29fdd19f67022097a25e83c63fbc0537a24731eba8f41458253e`.

The preceding Linux x64 development pin keeps a contextual statement capture's
terminator on its line, as in `var s: syntax(Statement) = x = 1;;`, and
includes the native opcode changes of 28103d4cd. Two successive LLVM 19
builds produced identical distributions, and a clean successor built by
the packaged pin matched them. The compiler SHA-256 is
`e814f99a2bd2cf47871b2632b755535f98bb70dc34188750bdc1078f2a55bb96`.

The preceding Linux x64 development pin formats the statements of a block opened
inside parentheses on their own lines, and includes the Fast temporal
source mapping of 9146eea33. Two successive LLVM 19 builds produced
identical distributions, and a clean successor built by the packaged pin
matched them. The compiler SHA-256 is
`c5ebe465856332d438aeebafc878aa85e46bb177bd4e06c17d4d0267ce57351d`.

The preceding Linux x64 development pin leaves syntax(Rule, operand) captures
unexpanded, so declarations and loop conditions capture as written. It
also carries `library.syntax_snapshot`. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`fb071e2f9a5a49c9d0576ec4ad8f21b1627ebbfb7be25131a99182eaab3fe5e2`.

The preceding Linux x64 development pin answers `syntax_info(h).name` and `.rule`, the
capture name on a parser entity's parent edge and the rule or named token
that produced it. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched
them. The compiler SHA-256 is
`4cd6d792ec63dd1f8ef79303668186716b4f92eb8b206161b145822c5e754945`.

The preceding Linux x64 development pin generates run-time syntax lookups only for
queries that run-time code can reach; a query only stages reach keeps a trap
with no rows. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched
them. The compiler SHA-256 is
`0164187fff8c20295fbd03a5c19e2fc72fb71752b22522d320dc8819e1ca23f1`.

The preceding Linux x64 development pin resolves a name by reading only the imports
whose module binds it, which halves the instructions spent compiling the
semantics unit. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched
them. The compiler SHA-256 is
`6e2e7b1b80680b4d34c9b9187b68cfd7b1f556dbf5f22e25c8428b2dee92f676`.

The preceding Linux x64 development pin includes the Fast temporal output tracking
of 88850a2f3, and its checker, parser and formatter sources say `maxof(T)`
for the largest integer, which leaves their generated code unchanged. Two
successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`d70c1dfdce4243c8b7dcfe6a7a58c81a31674ae98dcc60fbafefa46c40961d96`.

The preceding Linux x64 development pin answers `type_layout(T).max` and `.min` for
integer types, which `maxof` and `minof` read. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`0c3e0b925db959d6d0af7fa7f36ed95c8e297004da6e5d3761339fecad1998f4`.

The preceding Linux x64 development pin narrows syntax handles to lexer tokens and
reads `syntax(Token, operand)`. Two successive LLVM 19 builds produced
identical distributions, and a clean successor built by the packaged pin
matched them. The compiler SHA-256 is
`ee537d9795c22e9a1566fdfbca5308313397ab349a2bd817c7c6110327a44b66`.

The preceding Linux x64 development pin fills relocated objects of 256 bytes or more
from hexadecimal byte runs and imports undefined aggregate globals as one
fill. Two successive LLVM 19 builds produced identical distributions, and a
clean successor built by the packaged pin matched them. The compiler
SHA-256 is
`8dbbe369450a556597a80bcc8332b1c0145c7a4e5778d2bd589ea85df19d8b77`.

The preceding Linux x64 development pin checks declarations that construct types
inside `else if` branches instead of aborting. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`cf429792459408d2635140fffe3246e598e30c81fe756aca1b06843e6b71b2d2`.

The preceding Linux x64 development pin is built from compiler sources that use
`else if` in the statement checker. Two successive LLVM 19 builds produced
identical distributions, and a clean successor built by the packaged pin
matched them. The compiler SHA-256 is
`bc7ebd8929ae155fdb368c50c62a1179559693e9b5dc73acd8267fc572006f64`.

The preceding Linux x64 development pin accepts `else if` chains, including in
`comptime if` declarations. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched them.
The compiler SHA-256 is
`069bfe443beca96cab9bc7093d32f7efd78f3856e19a19af5f330884abd9ede9`.

The preceding Linux x64 development pin lets a later `comptime` read storage an earlier
stage relocated, through a read-only copy that keeps the original storage's
identity. Two successive LLVM 19 builds produced identical distributions,
and a clean successor built by the packaged pin matched them. The compiler
SHA-256 is
`82ccaffb840b66f2e84fa34798cfc9ae972ea6a64ed04143f86b7e4e5c62706a`.

The preceding Linux x64 development pin keeps a comment that follows a statement or a
closing brace on the same line there, as in `var x: i32 = 1; // inline` and
`} // why`. Two successive LLVM 19 builds produced identical distributions,
and a clean successor built by the packaged pin matched them. The compiler
SHA-256 is
`4faec2429d6a0428adc8ecaf6a4631d33d43e415d3087dd6ca4f02e7b0818979`.

The preceding Linux x64 development pin formats `for (`, `foreach (` and other control
keywords with a space before their parenthesis. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is
`b9357c4fd9408a43fd4644a060ed9deb7ff389e4356356fa6b932a1ab5ea1c7a`.

The preceding Linux x64 development pin answers run-time syntax queries with 256 or more
rows from sorted tables in string literals instead of one branch per row.
Two successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`3a9d3a0d09f56de1d9d8873141f1e0a93a03090521575c2501e6f75a441df447`.

The preceding Linux x64 development pin allows 192 MiB of semantic component payloads,
so it can compile a semantics unit that outgrew the former 160 MiB default.
Two successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`8196f932e4b3b0405467c706640254bfa968c00f087dc247c15fbc7c0b5c5e79`.

The preceding Linux x64 development pin spaces an opening parenthesis after operators,
spaces a ternary's colon on both sides and writes `&item` borrow markers.
Two successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`9e1ff4d40ccb0b7eacf3e95ad5e1d9c06f01ec58fc4a748551e35f09de9643b2`.

The preceding Linux x64 development pin types `syntax()` handles to any parser entity
and indexes the ordered children of any handle. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is
`47fc9878f7e0f9be08f2b51e91bf7723ff62742c155246812776766b7acf7fc2`.

The preceding Linux x64 development pin formats binary operators with spaces on both
sides and keeps prefix operators against their operands. Two successive LLVM
19 builds produced identical distributions, and a clean successor built by
the packaged pin matched them. The compiler SHA-256 is
`ee38c6753c8bddc447f1f70e8e7b77040b4ea75eb55813fe169cf541f98004a8`.

The preceding Linux x64 development pin reads `var name: syntax(Rule) = operand;` with
the declared rule, falling back to an ordinary initializer for other text.
Two successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`42d6cebda6a308027ef80d793783488004d0ddab25fd848f539aa14dda0af3ca`.

The preceding Linux x64 development pin reads `syntax(Rule, operand)`: the session parses
the operand with a table rooted at any visible rule and supplies the call as
one token. Two successive LLVM 19 builds produced identical distributions,
and a clean successor built by the packaged pin matched them. The compiler
SHA-256 is `23e015da8a1fbb53f8ee57c52877b0cbe1dd9f3e7be5888a4fa3c4cf2994f7f4`.

The preceding Linux x64 development pin narrows syntax handles through unit productions:
`h is syntax(Rule)` tests the parsed alternative and an expected
`syntax(Rule)` selects that production's entity. Two successive LLVM 19
builds produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`57f8de25eb9e2921ffb8fa1085778747451f02a9fd780b507185de81f21516e1`.

The preceding Linux x64 development pin indexes the syntax entities a compile-time
evaluation reads, so walking a captured list is linear, and reports run-time
lookups too large for the node budget at their capture. Two successive LLVM 19
builds produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`034d0252b15ece34f386e028866287577ea953e16f48fe834a868b30d4a71288`.

The preceding Linux x64 development pin types a repeated capture such as `$keys:Key*`
as a list handle `syntax(Key*)`, indexed in source order. Two successive LLVM 19
builds produced identical distributions, and a clean successor built by the
packaged pin matched them. The compiler SHA-256 is
`4e649598f0fb687110b3d1238425df8ed626087b004c3718d6f6b619ec31bfe8`.

An earlier Linux x64 development pin numbers syntax handles from their declaration
tree, so emitted programs do not depend on the worker count. Handles occupy
eight bytes. Two successive LLVM 19 builds produced identical distributions,
and a clean successor built by the packaged pin matched them. The compiler
SHA-256 is `923a74543fb6520b5edb56cbba62e5519e36e6636be51b0df03e3910df10348e`.

An earlier Linux x64 development pin accepts lexer tokens in syntax types, as in
`syntax(String)`, and types token captures such as `$key:String` by their
token. Two successive LLVM 19 builds produced identical distributions, and a
clean successor built by the packaged pin matched them. The compiler SHA-256 is
`cf8f3506c8500123b03ca251288c02bd220990a6fd57674e721a75dd5f418aa1`.

An earlier Linux x64 development pin reads named members and source text on captured
syntax, as in `entry.key` and `syntax_info(entry.key).text`, during compile-time
evaluation and through generated run-time lookups. Two successive LLVM 19 builds
produced identical distributions, and a clean successor built by the packaged
pin matched them. The compiler SHA-256 is
`8cf9316f46b048684c66d3a67acc5943181e799d399b1dbd19c072d8ad4c26e4`.

An earlier Linux x64 development pin lays out a struct named only as an argument,
such as `alloc(N, 1)`, before a helper body checked during declaration typing
reads its fields. Two successive LLVM 19 builds produced identical
distributions, and a clean successor built by the packaged pin matched them.
The compiler SHA-256 is
`0a502678f0004f1a6c5708ba72c1ded0d9bc2e5f713ceef0ad9c6d93248cefde`.

An earlier Linux x64 development pin relocates heap allocations and string literals
reached from an explicit compile-time result into generated program storage.
Two successive LLVM 19 builds produced identical distributions, and a clean
successor built by the packaged pin matched them. The compiler SHA-256 is
`ffbdb214a53833a16b247a9c9556bd338e556279e3a791a5708d9afd3982db57`.

An earlier Linux x64 development pin supports temporary heap allocations inside
explicit compile-time evaluation. Two successive LLVM 19 builds produced
identical distributions. The compiler SHA-256 is
`058893f4a2c9f28cde16cbe37113e12d2b533961b5fa34616fe3fe5e237380b6`.

An earlier Linux x64 development pin reads string literals during compile-time
evaluation and preserves messages supplied to `trap`. A type-producing
function can call a helper whose parameter types are still being resolved.
Two successive LLVM 19 builds produced identical distributions. The compiler
SHA-256 is `cde821702e991ab4861091090373037ea64bb98836437dc1e29d3acbcf73a756`.

The previous Linux x64 pin supports `syntax_info(node).child_count` in
staged and runtime code. It retains typed null pointer results, constructor-based
numeric arithmetic flags and directional diagnostics for syntax handle casts.
Two successive LLVM 19 builds produced identical distributions. The compiler
SHA-256 is `485441cbc94ff29be2024313558b372ea40b9f767601e6813797c552946c3e2c`.

The earlier Linux x64 pin ran source-defined layout, staging and initialization
rules and ships the importable `library.reflection` module. Two successive
Linux x64 builds from `7f700ccde` and the accompanying patch produced identical
distributions on Debian 12 with LLVM 19.1.7. The 2,763,392-byte compiler has
SHA-256 `e11be0e5a77a093785b8b7792a2090ff56c9b5f590399af778fc8ac8556fd9a8`.
The package verifies 145 members. Its predecessor supplied the original
grammar while the new checker and parse rules were bootstrapped.

The previous Linux x64 pin accepts unary `sizeof`, including fields, dereferences and
indexed operands. It was built on Debian 12 with LLVM 19.1.7 from
`4503153de` and the adjacent source patch. Two native generations
produced identical distribution trees. The 2,749,104-byte compiler has SHA-256
`c01b881b44df743b7eb7e2de112f5d4a2fd48699198dc49e88b094455ceb3094`. The manifest records all 144 distribution members.

An earlier Linux x64 development compiler was built from
`236d0917dc574e861ae657d18f483d9662b8a92d` on Debian 12 with LLVM 19.1.7.
It checks source-defined floating arithmetic through declaration aliases and
reparses the canonical Foundation representation of restricted floating types.
The 2,616,464-byte executable has SHA-256
`1dd3f099ba90fa6347e688d2da9b3eef8f983af27befd62001a458ed0c12072f`.
The package checks 126 members including editable grammar, standard types,
target runtimes and Linux script service archives. The ELF runpath points to
`/usr/lib/llvm-19/lib`. The complete inventory and build provenance are
in [development.json](development.json). See [type values](../docs/type-values.md)
for the policy contract and [module imports](../docs/modules.md) for binding rules.

The preceding executable, built from `99d122f4952bdaeda0bf8459a5da892ca5825237`,
has SHA-256 `022e5350fc8a6682faca7d51b5e40923b387544cdbfd5ccae7f85572d0fd7688`.
Its 100-member distribution includes the later Foundation syntax from
`06e6ef65` for loads from string literals.

The predecessor includes the Tower hosted ELF linker and `--link-executable`,
world-owned compiler work, dependency scheduling and the published ECS storage
improvements, SCC provider, parser optimizations, quota diagnostics and semantic
scratch-memory repair, guarded import reuse, component-page buckets and checked
syntax reset/expansion ownership, literal-query filtering, lowering frontier,
capture-scan reuse, LR range ordering, raw-owner page savings and LR shift indexing.
The predecessor at `c49c8b37` added reachable-production grammar emission, shared
LR predictions and budgeted worker scratch that transfers to the graph after joins.
That Linux x64 compiler was built from
`c44c62d01dbe17081a477517020d8cfd17a5fe1e` on Ubuntu 24.04 with LLVM 19.1.1.
The 2,333,336-byte executable has SHA-256
`45cf8ad49f7f419825f096068183ea3b49ed9b865b6a8373621264d739926f3e`.
It emits a direct zero extension for lossless unsigned widening. Its 68 package
members include the temporal libraries listed in the source's builtin inventory.
The native test command runs inline and companion tests and supports fixture
files and affected-test selection.
The [Jenkins 129 investigation](../docs/temporal-opcode-research-journal.md#jenkins-129-and-the-default-linux-bootstrap-comparison)
records the predecessor comparison and candidate provenance. The versioned
`841e48e5` download and installer use the earlier package at `fb0f85de`.
See the [Linux install instructions](../docs/install.md#development-compiler-for-grammar-diagnostics).
See the [9ab581c8 pin and host verification](../docs/temporal-opcode-research-journal.md#canonical-linux-production-generations-at-9ab581c8)
and [previous generation record](../docs/compiler_generation_c49c8b37.md). Executable and
adjacent resources are hashed together in `development.json`, including the
shared graph-components library and corrected optional foreign grammar. Later
browser-project packaging and test changes retain their separate source identity.
An empty-cache successor build through the default path, without a private
bootstrap override, builds and links the compiler and its Linux helper tools
using Tower. The separate host linker argument has been removed from `build_tools`.
It also includes computed integer type arguments and array extents, staged helper
calls and immutable captures, and ordinary opaque type values with identity-preserving
Foundation output. See [computed type arguments](../docs/computed-type-arguments.md)
and [type values](../docs/type-values.md) for their scope and remaining limits.

This is a **Tower-built Linux x64 development bootstrap** with
system LLVM 19 and its runtime dependencies. All project-owned compiler/runtime
implementation is Tower; LLVM and platform libraries remain external. It is not
a standalone native Windows/macOS/Linux release. `docker/Dockerfile` supplies the
dependencies; use the explicit Linux container on other hosts:

```sh
./build.sh --old bash playground/scripts/build-native.sh
```

From Windows PowerShell with Docker Desktop, at the repository root:

```powershell
docker build --platform linux/amd64 -t tower_build docker
docker run --rm --platform linux/amd64 -v "${PWD}:/work" -w /work tower_build bash playground/scripts/build-native.sh
```

The documented Ubuntu/LLVM environment in WSL can run the same build directly:

```powershell
wsl -d Ubuntu -- bash playground/scripts/build-native.sh
```

These commands build `build/native/tower` plus its complete resources without
compiling a project-owned C/C++ seed. The browser compiler at
[tower-lang.org](https://tower-lang.org/) is another host-independent route for
editing, rebuilding and downloading compiler output.

`development.json` schema 2 records the executable hash, every member's hash and
size, build provenance, source input hashes and optional source patch. Its
`directory`, `executable` and `checksums` fields describe the checked-in layout;
`sha256` now identifies the executable. `linux-x64/SHA256SUMS` is the directly
consumable verification list. The initial schema-2 migration retained the previous
compiler/resources and recorded their `archive_origin`; subsequent pins record
their own directly built executable. The checkout uses these files directly;
the one-command installer downloads the same verified package for users without
a checkout. Preserve frozen resource bytes and the compiler's executable
mode when publishing or checking out a pin.

The current pin supports signed `i8`/`i16` and unsigned `u16` in addition to `u8`,
including exact layouts, checked conversions and ordinary staged arithmetic.
See [byte and short integers](../docs/narrow-integers.md). It supports scalar
`f32`/`f64`, strict shared staged/runtime arithmetic,
and ordinary unary negation including integer `-0` and exact signed minima.
See [the floating contract](../docs/floating-point.md) for numeric and backend limits.
Typed `function(Result, Parameters...)` values and indirect calls work in the
portable interpreter and LLVM native/Wasm output, including compile-time calls,
callback inference and internal struct arguments/results. See
[function values](../docs/function-values.md) for ABI and backend limits.
It supports shared bracket grammar attributes, typed declaration attributes
constructed by ordinary staged Tower functions, and struct-valued `comptime`
results. See [attributes and staged values](../docs/attributes.md). Bedrock's
standard declarations use `[comment]`, `[contextual]` and style markers; numeric
Tower precedence uses `[precedence(level, direction)]`.
It also supports struct copies/by-value calls, named-field/default initialization,
expression operators, `for`/`defer`, borrowed `foreach`, generic call inference,
identifier module paths and exact quoted imports. Build new syntax with the
preceding pin, publish a compatible successor with complete resources, and only
then adopt the syntax in compiler/build-tool sources. Validate the final rebased
source through the default clean build before publishing.

## Development pin for single-name imports

Rendering and other consumers using `import {vs} from my_vertex_shader;`
can use the [Linux x64 package](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-selected-import-822adaaf-linux-x64.tar.gz)
built from published source `822adaaf25ab5a1510e52c8a108ed9854cf27c53`.
The package uses Debian LLVM 19.1.7 and includes the executable, its adjacent
resources and the source and member hashes in `development.json`. From the
repository root on Linux x64 with that runtime available:

```sh
archive=distributions/tower-selected-import-822adaaf-linux-x64.tar.gz
printf '%s  %s\n' b7a186bc4bd583ff46495a2ae522fb103fd297a9e3a866b9938901350fa27e57 "$archive" | sha256sum -c -
mkdir -p build/selected_import_pin
tar -xzf "$archive" -C build/selected_import_pin
(cd build/selected_import_pin/linux-x64 && sha256sum -c SHA256SUMS)
build/selected_import_pin/linux-x64/towerc \
  scaffolding/compiler/semantic_module_cases/selected/consumer.tower --interpret
```

The two calls print 42 each, followed by 7 from the selected variable and 5
from the shadowing parameter. The executable SHA-256 is
`3350b5b42caf4762c10c1a38ad6956da0748ff2412fef21d6804ea65a451d589`.
The repository's default seed can build the same feature from the named source
revision with the ordinary Linux x64 self-build below.

## Linux x64 self-build

From the repository root, build a fresh distribution with the checked-in seed.
The optional argument names a new destination directory. The default is
`build/linux_x64`.

```sh
./playground/scripts/build_linux_x64.sh
build/linux_x64/tower --version
TOWER_BOOTSTRAP_COMPILER="$PWD/build/linux_x64/tower" \
  ./playground/scripts/build_linux_x64.sh build/generation_two
```

Use a native Linux x64 GNU host with Bash, GNU coreutils, a working
`x86_64-pc-linux-gnu` SDK (glibc development files, GNU CRT and libraries)
and a Debian-layout LLVM 19 installation. The defaults are `TOWER_SYSROOT=/`
and `TOWER_LLVM_ROOT=/usr/lib/llvm-19`. The latter must be an absolute path
with `bin/clang`, `bin/llvm-ar`, `lib/libLLVM.so.19.1` and the target, assembly
printer and disassembler definitions under `include/llvm/Config`. The destination filesystem must support
Linux `renameat2(RENAME_NOREPLACE)`. The seed and
its host tools must be able to load LLVM and its dependencies. An extracted
SDK may require its library directories on `LD_LIBRARY_PATH`. Keep source,
predecessor, toolchain and SDK fixed for the duration of a build.

The launcher checks the complete public pin for every generation. The predecessor
compiles the builder as an ordinary hosted Tower program. The builder compiles
the LLVM binder and registry generator first, emits the reserved symbols and
initialized storage, then compiles 22 library units. The registry importer is
copied beside the generated module. The Linux driver supplies the libc main.
Clang lowers the builder's guest runtime and the bound compiler IR, llvm-ar
packs the four host objects, and Tower's
hosted ELF linker links the compiler against LLVM and the explicit SDK.
`TOWER_BUILD_JOBS` defaults to 4 and limits simultaneous library-unit compiler
processes. Each compiler runs with one worker. Use `TOWER_BUILD_JOBS=1` for a
serial build.

The package contains the compiler, the [built-in modules](../scaffolding/tools/builtin_module_sources.tower)
and ten guest runtimes built from the checkout. The self-build reads the
selection directly from Tower. [Regenerate the browser export](../docs/project-build-inventory.md#built-in-compiler-resources)
after changing that selection. The
[Tower builder](../scaffolding/tools/linux_guest_resources.tower) compiles
the browser and WASI runtimes from the same memory and byte operations.
The browser supplies print and trap and calls `tower_main`. The WASI
command supplies its own output and `_start` entry.
Compiler ELF comparisons require the same source path, predecessor,
target registry, LLVM runpath and SDK. Each invocation builds in a private
directory next to the destination. The builder waits for admitted work, checks
the packaged executable and publishes the complete directory in one rename.
A failed invocation can be retried with the same destination. For a new build
alongside a successful one, choose a new directory.

### Check the Wasm runtimes

After the self-build above, compare both linked Wasm modules with the
independent CMake build from the same checkout. From the repository root
with CMake and Ninja installed, run

```sh
export TOWER_NATIVE_BUILD="$PWD/build/wasm-reference"
bash playground/scripts/build-native.sh --configure-only
cmake --build "$TOWER_NATIVE_BUILD" --target tower --parallel 4
tc="$PWD/build/linux_x64/tower"
"$tc" scaffolding/tests/linux_wasm_resources.tower --library --target x86_64-pc-linux-gnu -o build/check-resources.o
"$tc" --link-executable build/check-resources.o "$TOWER_NATIVE_BUILD/guest-host-library.o" -o build/check-resources
build/check-resources "$TOWER_NATIVE_BUILD/tower" "$tc"
```

The [check](../scaffolding/tests/linux_wasm_resources.tower) builds
`number_literals.tower` with deterministic numeric semantics to exercise
the floating-point formatter. It compares the linked bytes independently
for `wasm32-unknown-unknown` and `wasm32-wasi` and exits nonzero on
either mismatch. The two builders use different paths in their LLVM IR
comments, which do not appear in the linked modules.

## Tower build tools

The same environment builds the LLVM script preparer, Roku and bootstrap
packagers, and compiler/bootstrap verifiers through the public compiler and
existing runtime:

```sh
tools="$(bash playground/scripts/build-bootstrap.sh --tools)"
"$tools/package_roku" program.brs program-roku.zip
```

Pass a tool name after `--tools` to build only `prepare_llvm`, `package_roku`,
`package_bootstrap`, `package_compiler_project`, `package_targets`,
`package_playground_assets`, `verify_compiler`, `verify_bootstrap_symbols` or
`check_core`. Omitting the name builds these nine ordinary tools.

The opt-in `build-bootstrap.sh --tools instrument_llvm` entry builds A2's
Linux x64 LLVM sanitizer tool using the same public compiler, guest-library
runtime and discovered LLVM shared library. It does not rebuild the ordinary
tool set. See [actual Tower instrumentation](../docs/compiler_sanitizer_checks.md)
for supported modes, sensitivity controls and coverage limits.

Build children use CMake's `TOWER_COMPILER_JOBS` worker budget (default `1`),
independently of outer `TOWER_BUILD_JOBS`/Ninja parallelism. For a two-worker
single-object build, use `TOWER_BUILD_JOBS=1 ./build.sh --old bash
playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=2`. Keep the product of
outer processes and per-compiler workers within the host CPU/memory budget.
The tools bridge passes its configured value to `build_tools` as the required
`JOBS` argument after `GUEST_HOST_OBJECT`. Configure the tools cache with
`-DTOWER_COMPILER_JOBS=2` when intentionally overriding it. Nonpositive or
nondecimal CMake values fail configuration; the compiler's existing `--jobs`
parser rejects values outside its supported capacity. Direct user `tower`
invocations retain their existing default worker policy.
The small foreign fixture compiled after the Wasm build explicitly uses one
worker; that separate shell command does not inherit CMake cache options.

`package_targets RUNTIME_RESOURCE_DIRECTORY TARGET_DESCRIPTION_DIRECTORY CLANG OUTPUT_DIRECTORY TOWER`
uses the native package's bound runtime IR and the repository's `scaffolding/targets`
directory. Clang produces the five ordinary runtime objects and the two hosted
Linux runtimes. The supplied Tower compiler builds the process providers for
all five native targets from the neighboring `scaffolding/host` sources.
The Playground, installed CLI and native compiler use the same Windows
exports from `scaffolding/targets/kernel32_exports.def`.
Tower packages `kernel32.lib`, a lazy `bytes.lib` for the Windows provider
and the macOS import description `libSystem.tbd`. Packaging does not require
`llvm-dlltool` or a native CMake build directory.
The Windows object disables incremental-link timestamps for repeatable bytes.
The import definition subset is `LIBRARY bare.dll`, `EXPORTS`, then one bare
function name per line (up to 2,048). Aliases, ordinals and data/visibility flags
are rejected. Packaging stages the complete set before replacing files, with
atomic replacement per file. Failed stages remain available for inspection;
concurrent consumers still need an external generation/publication lock.

`verify_bootstrap_symbols --compare` consumes an explicit predecessor, successor,
source/build directories and `llvm-nm`; it compares seven compiler components
across four targets without rebuilding the native compiler. It also verifies
custom/missing grammar inputs. See the [comparison command](../docs/bootstrap-distribution.md#whole-compiler-release-requirements).
The original single-unit symbol-file mode remains available.

`build-llvm.sh` invokes `prepare_llvm` automatically for temporary CRLF
normalization of upstream `config.guess`/`config.sub`. Files
already using LF are untouched. Its EXIT trap restores exact original bytes;
if a source has since changed or restoration fails, the tool reports and retains
the private backup directory for recovery. Each script has a 1 MiB input limit.
The Roku ZIP/CRC/DEFLATE implementation is Tower with no zlib link; see the [Roku guide](../docs/roku-backend.md)
for codec scope and device-testing limits. `package_playground_assets DIST_DIRECTORY`
uses the same codec to compress compiler reactors and writes the deployment's
SHA-256 manifest in Tower. The browser build passes a second argument naming the
example source directory to emit the ordered project seeds and standalone source files.
It consumes a prepared generated directory; esbuild
and browser asset collection still use Node. `TOWER_TOOLS_BUILD` selects the tools
build directory (default `$HOME/.cache/tower/tools`). During standalone builds, if this cache
belongs to another checkout, the wrapper uses `build/tools` under this checkout.
An explicit `TOWER_TOOLS_BUILD` remains caller-owned. `LLVM_CONFIG` selects
the host LLVM installation (default `llvm-config-19`). Wrapper stdout is only the
resulting directory; build output goes to stderr. A small existing CMake bridge
builds the Tower builder/runtime; Tower owns the tool compilation/link arguments.
The [distribution checks](../docs/bootstrap-distribution.md#validation-and-measurement)
use `verify_compiler` directly; the verifier and its assertions are Tower.
Its `--development-package COMPILER FIXTURE_DIRECTORY OUTPUT_DIRECTORY` mode runs
both development and expected-missing-Clang checks against the package already
copied by the native build, creating fresh reports without staging another copy.
Wider test and upstream build tooling still needs migration.

Compiler import lists, including backend, host and parser profiles, live
in `scaffolding/compiler/units/`. CMake selects the native, browser or test root
and consumes the compiler's depfile for its transitive imports. Host and parser
selection produces a one-import entry in the build directory so the bootstrap
comparator and browser packager consume the actual configured profile. Other
fixed roots are read directly. No source-member lists are generated for these
units; the browser packager preserves their existing unit/object names.

Backend selectors also import the configured LLVM target registry and, for WASI,
the generated runtime module. The existing Tower foreign build tool reads LLVM's
`Targets.def`, `AsmPrinters.def` and `Disassemblers.def` with `--llvm-targets
LLVM_CONFIG_DIRECTORY output.tower`. It preserves configured target order and
reads each file with a 1 MiB bound before opening the output. The build tracks all
three inputs explicitly. Fixed backend membership needs no CMake generator;
native builds also omit the redundant foreign expansion of import-only roots.

`scaffolding/library/gzip.tower` adds a deterministic single-member gzip envelope
to the same raw DEFLATE encoder and CRC32 implementation. It has no filename,
timestamp or host metadata, and publishes output only after the complete member
is available. It does not decode gzip. The existing fixed-Huffman encoder can
produce larger files than a dynamic-Huffman compressor. The browser compiler
packager now uses this encoder and the Tower GNU ar writer. It follows actual
Ninja/Clang recipes and compiler depfiles, preserving original support object
bytes and explicit import/export lists. `build-llvm.sh` builds and runs it only
when `TOWER_BROWSER_CROSS=ON`; it can also be invoked directly:

```sh
tools="$(bash playground/scripts/build-bootstrap.sh --tools package_compiler_project)"
"$tools/package_compiler_project" "$PWD" build/browser-wasi /path/to/llvm-build \
  build/compiler-project
```

No project-owned Python files or inline Python programs remain. Upstream LLVM's
CMake configuration still requires Python; the Docker development image retains
that upstream dependency. Tool compilation and compiler-project packaging do
not execute Python, `llvm-nm` or `llvm-ar`.

## Publishing a replacement pin

Normal builds do not need a packaging tool. For the less frequent task of
publishing a compiler built and validated in the documented Ubuntu 24.04/LLVM
19.1.1 environment, the Tower candidate packager preserves provenance and hashes:

Run the shared-release step in a Bash subshell. Set `build_command` to the
command that produced the staged compiler and use its actual predecessor.
This example assumes the ordinary default build. The output paths must be new.

```bash
(
  set -eu
  umask 022
  predecessor="$(bash playground/scripts/build-bootstrap.sh)"
  tools="$(bash playground/scripts/build-bootstrap.sh --tools package_bootstrap)"
  package=build/bootstrap_candidate
  build_command='bash playground/scripts/build-native.sh'
  "$tools/package_bootstrap" build/native/tower "$predecessor" "$PWD" \
    "$package" "$build_command"
  (cd "$package/linux-x64" && sha256sum --check SHA256SUMS)

  members=(development.json linux-x64)
  if [[ -f $package/source-changes.patch ]]; then members+=(source-changes.patch); fi
  set -C
  tar --sort=name --mtime="@$(git log -1 --format=%ct)" \
    --owner=0 --group=0 --numeric-owner -czf - -C "$package" "${members[@]}" \
    > "$package.tar.gz"
)
```

Distribute the archive from a location readers can traverse. Its top-level
members are `development.json`, `linux-x64/` and the source patch when present.
The packager's enclosing staging directory is private (0700) and stays outside
the archive. The packager sets `tower` to 0755 and ordinary payloads to 0644.
The release umask gives the resource directories 0755 and the checksum list,
manifest and archive file 0644, even when the source checkout or its ordinary
build install has owner-only files. An existing package destination is refused.
The user installer keeps its private installation root.

It writes a directly runnable `linux-x64/tower`, complete resources, checksum
list, manifest and optional source patch into a new candidate directory. The
directory must not exist; publication uses atomic no-replace rename. No archive
codec or installer is required. SHA-256 is the small shared Tower implementation;
Git and ldd are explicit provenance tools, defaulting to `/usr/bin/git` and
`/usr/bin/ldd` (optional final `GIT LDD` arguments override them).

Run the packager on the native build host with the same `LLVM_CONFIG` as the
build (default `llvm-config-19`). It reads the distribution ID and major
release from `os-release` and records the selected tool's full LLVM version.

Stage new source files so Git includes them in provenance, keep the source and
compiler/resource inputs unchanged during packaging, and package the compiler
from that exact source snapshot. Native CMake COPYONLY paths must match in both
directions. For example, each direct `share/tower/library/*.tower` member
needs a tracked, byte-identical `scaffolding/library` source. A diagnostic
naming a retired copy calls for a fresh build/install directory. Other resources,
including runtime IR and custom modules outside the COPYONLY paths, are
inventoried and hashed as supplied. The build-command argument records an already
performed build; the packager does not execute or attest it. Dependency records
omit ASLR addresses but retain observed names/paths; they are not a portable
dependency closure. Resource file symlinks are copied under lexical names;
directory symlinks are skipped. Names must be portable relative UTF-8 paths
without control characters. Input data is buffered with a 1 GiB total bound,
resource traversal depth 128, and captured provenance output bound 64 MiB.

Run the candidate compiler from an unrelated directory, check execution and a
clean successor, then publish its complete `linux-x64` directory, manifest and
optional source patch together. Remove an old source patch when the new manifest
has none. Revalidate the default build without a private compiler override.
Keep only files listed by the candidate; do not merge stale resources from an
older pin. The Git history retains previous pins for comparisons and rollback.
