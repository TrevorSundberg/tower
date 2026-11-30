# Win64 strict scalar qualification

Host 11, assignment e792b5c8-59f7-407f-9e7b-8108e7ba633c.
Tower source commit `f236a517508e1110b9a6b6ec09ffcfef656e74c3`
has the requested parent `fc7c4956bc261d5a321fb6ea69c970d0d50fb1c0`.
The parent publishes the scalar fixtures from `3253cbf407fe4367dcc818e8a48b7b1c5f81c203`.
Draw reported the shadow and color viewport caller at `cb8c04f7`, integration
`0e653426`. This fixture exercises the corresponding expressions in Tower.
Scope is CPU scalar execution in Wine. Physical Windows, a Microsoft CRT
installation, Draw or shader execution, renderer performance, and hardware
lowering remain unqualified.

## Replay

Use a Linux x86-64 host with Git read access to the frozen Tower commit,
the prepared SDK, coreutils, diffutils, awk, sed, grep, rg and Bash. From the
extracted packet run the following. The replay creates its own checkout,
build directory and Wine prefix. Use an unused path for REPLAY.

```sh
sha256sum -c SHA256SUMS
export SDK=/tmp/finish-cce07bd9/sdk
export REPLAY="$(mktemp -d)/scalar-replay"
bash replay.sh >replay-local.log 2>&1
```

replay.sh checks SDK hashes, fetches the exact prerequisite by SHA,
verifies and imports source.bundle, fast-forwards the isolated local main,
compares the parent and child hashes, and requires a clean worktree.
build.sh verifies every bootstrap package member and the four retained fixture
hashes, emits the ten Tower objects and optimized IR files, prunes and compiles
the pinned Win64 runtime once, and links two timestamp-zero PEs. run.sh
creates isolated Windows children and checks the signed status and both byte
streams for every case. inspect.sh checks the linked callees and both triples'
optimized Tower IR. The replay then checks each PE, Tower object/IR, runtime
object, oracle bytes, raw case result and guest DLL hash against the first run.
Exact expanded commands are in build.log, run.log, inspect.log and replay.log.
The signed statuses and per-process diagnostics are under results/. The
initial Wine prefix setup log includes a missing syswow64/rundll32.exe on this
64-bit-only installation. The tested processes are all 64-bit.

## Source, compiler and platform

sources/ contains the exercised Tower units, their explicit library and the
actual Windows runtime LLVM input. native_checks.tower is the retained native
entry for reference. win64_checks.tower dispatches the same four positive
groups and nine trap exports to allow separate child status capture. Both
conversion implementations are external calls from this harness, with no LTO.
The full compiler and language resources are available at the required Git
base. bootstrap/development.json from that tree and the package SHA-256 list
are under provenance/. Bootstrap build source base is
`841e48e5e4ec1ff6ebf47d52a07efc0cf9a34415`; the resource identities are
listed in the metadata. Package commit is
`fb0f85deaeac4123c2f3d191312d30837c33766a`. Executable SHA-256 is
`7430bdb39f73b285687fedb2945d370eaf51d2cc2fa289e5e0041cc15ad1b896`.

Debian LLVM/Clang/LLD 19.1.7 ran on Linux x86-64 with the frozen development
bootstrap. The fixture compiler ran one job at a time. The host reported
Xeon E5-2699 v4, 88 logical CPUs, and a cgroup quota of 10.56 CPUs.
These are functional tests. No performance comparison was made.

Each executable links the same Tower runtime object with SHA-256
`0fc900666e740a1e730af47b06f04283e24274e84629a84a459ab8f5d46d97ee`.
The input runtime-windows-x64.ll retains its published MSVC triple and
SHA-256 `4ac2eab59e18338852e967b744f2257c85173731140d568d85ac594d91049326`.
The linker is the GNU-flavor COFF LLD driver, with MinGW-w64 10.0.0-3
crt2.o and CRT archives, GCC 12 POSIX, and kernel32/msvcrt imports in both
PEs. Wine 8.0 (Debian 8.0~repack-4) supplied the loaded builtin DLLs.
pe.txt, scalar.map and load.err in each result directory identify imports,
member selection and loaded modules. The bootstrap and SDK receipts hash
the actual inputs. prepared-sdk-packages.txt preserves the prepared SDK's
distribution versions, URLs and Debian archive checksums.

| Tower object triple | PE SHA-256 | Difference observed |
| --- | --- | --- |
| x86_64-pc-windows-msvc | 8d432d8bb946c1cc167838abdb39d67eb6a934e382754e502b44ba0215676ac5 | Floating objects name _fltused. Adding SDK libntdllcrt.a resolves the marker through ntdll.dll. |
| x86_64-w64-windows-gnu | a78c3724b6638b08efae941341115c07825e94f3c6c86e347abdad369e90a957 | Floating objects need no marker. GNU main calls __main in its prologue. |

Both executables are AMD64 PE32+ console images. On both, update receives
the two floats in XMM0/XMM1 and the third u32 in R8D. The viewport exports
receive u32 in ECX and return f32 in XMM0. The optimized Tower IR for all
five units matches across targets after removing the triple line. Both links
use MinGW startup and Wine's msvcrt.dll. A Microsoft toolchain/CRT link is
outside the tested combinations.

## Numeric results

On **each** target, each group (check_updates, check_ops32, check_ops64,
check_widths) exited 0 with empty stdout and stderr. The assertion counts were
14, 19, 19 and 5. The three MSVC acceptance/operation/update objects and
their optimized IR matched the old slot-11 COFF receipt byte for byte.

Each of nan_to_i32, infinity_to_i64, negative_to_u32, negative_to_u64,
above_i32, below_i32, above_u32, above_i64 and above_u64 exited **+1** in a
fresh Win64 child per case, with empty stdout. Stderr was exactly
`Numeric conversion out of range; use bits for bit reinterpretation` plus LF.
The .cmd file read %errorlevel% before leaving Windows. A -513 subprocess
control verified full signed reporting independently of the shell's low byte.

The viewport child exited 0 with empty stderr. Each bit column below was
identical for the ordinary export, explicit export and independent LLVM MC
binary32 assembly-data encoding of the decimal integer. Raw decimal
input/ordinary/explicit columns are in each viewport.tsv. LLVM MC's bytes are in
reference.bin. At exponent 24, adjacent binary32 values differ by 2. The
lower of 16777216/16777218 has the even significand, and the upper of
16777218/16777220 has the even significand. UINT32_MAX is one below 2^32.

| Input | Observed binary32 bits |
| ---: | --- |
| 0 | 0x00000000 |
| 1 | 0x3f800000 |
| 640 | 0x44200000 |
| 1280 | 0x44a00000 |
| 2048 | 0x45000000 |
| 16777215 | 0x4b7fffff |
| 16777216 | 0x4b800000 |
| 16777217 | 0x4b800000 |
| 16777218 | 0x4b800001 |
| 16777219 | 0x4b800002 |
| 4294967295 | 0x4f800000 |

On both targets the linked u32_to_f32 body zero-extends ECX, passes
(raw, 32, 0, 32) to tower_strict_float_from_integer, then transfers EAX into
XMM0 with movd. The runtime normalizes with integers and calls its integer
float_pack routine. viewport_from_integer inlines the explicit float_bits
logic, including integer shifts, sticky bits, rounding and packing followed
by movd. Its only call sites are three guarded range checks to tower_trap.
The two viewport bodies have no cvt-family numeric conversion. The update
exports call strict binary, from_integer, binary for add, conversion and
divide. In operations.sites, sub/mul and the six comparisons at both widths
relocate to strict_float_binary (full symbol prefix tower_). Integer conversions
use strict_float_from_integer or strict_float_to_integer. Widen, narrow and
same-width numeric conversions use strict_float_convert. Copy returns directly,
and negation XORs a sign mask. The per-export .sites files, relocation
listings and actual linked PE disassembly identify the selected paths.

## Experiments and limits

- The rendering ref advanced from the assigned SHA to ea6fd2ff while the
  first isolation fetch was in flight. Only the journal changed. The original
  object build used those identical compiler/fixture/runtime trees. The
  deliverable bundle and clean replay use the exact assigned parent. The
  provisional local commit is outside the bundle. Local full-history fetch
  from the partial shared checkout initially failed on a missing promisor
  object. A shallow reader fetch of the pinned SHA supplies the complete
  required snapshot.
- The explicit wrapper compiled first. The harness initially used a reserved
  identifier and unsupported chained else-if syntax. The final source compiles
  with the published bootstrap. experiments/ includes the initial missing
  _fltused diagnostic, a shell target-directory failure and a Windows cmd
  redirection failure. Redirection before echo preserves a positive single-digit
  exit value. All final checks reran on fresh outputs.
- Win64 ASan libraries were absent and Clang rejected TSan for this target.
  A link with -fsanitize=undefined accepted ordinary objects but provides
  no Tower-source UBSan instrumentation. These probes are outside the numeric
  pass counts. No shared mutable worker state is involved.

The completed fresh replay matched 28 signed child outcomes, both PEs,
all ten Tower objects, the optimized IR of all ten compilations, the shared
runtime object, the oracle and the five guest program/DLL files checked in
the new Wine prefix. results/ holds the exact-parent replay products.
replay.log includes the checksum receipts.
