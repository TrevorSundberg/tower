# Retaining one foreign UTF-8 size call

The ordinary symbol is LLVM's `unsigned getUTF8SequenceSize(const UTF8*, const UTF8*)`.
The caller owns the input window and the Tower callback stores the return in
its output byte. The transform accepts the exact extracted Clang 19.1.7 module
from LLVM commit `1e57ee22ca274b663eeb279fd86e7010a8441c99`. It checks its
SHA-256 inside the Tower tool. A historical load receives the digest, its
static site number and the caller's borrowed frame through the v1 hook.
The callback captures the expected module, hook version, lead site and window
length. The frozen table and code live for the entire executable lifetime.

The ordinary and framed functions come from separate compilations of the same
bitcode. Only the framed copy uses the history. Its private constant table is
the only raw load left. There are no calls in the admitted function before the
transform. The caller chooses the window from a historical selector. Both
windows lie inside one stable allocation, including after edits. Later writes
hide both lead bytes. Replaying a moved load must therefore find its earlier
producer. An equal return suppresses the downstream callback.

## Reproduce on Linux x64

Run in Bash from the repository root with the pinned submodule file present.
The evidence packet also contains the upstream file, matching header, exact
header dependencies and executable replay commands. The installed LLVM 19
ConvertUTF.h on the measured Debian host was byte-identical to the pinned header.
The measured Debian Clang package was 1:19.1.7-3~deb12u1. A different build
can change the compiler metadata and digest. The evidence archive for
9f1f0940 includes the exact unit.bc for replay in that case.

```sh
set -euo pipefail
src=$PWD
d=$src/scaffolding/tests/temporal_foreign
tc=$src/bootstrap/linux-x64/towerc
p=$(mktemp -d)
export PATH=/usr/lib/llvm-19/bin:$PATH
cp third_party/llvm-project/llvm/lib/Support/ConvertUTF.cpp "$p"
cd "$p"
clang++-19 -I /usr/lib/llvm-19/include -std=c++17 -O2 -mllvm -inline-threshold=3000 -emit-llvm -c ConvertUTF.cpp -o inlined.bc
llvm-extract-19 --func=_ZN4llvm19getUTF8SequenceSizeEPKhS1_ --glob=_ZN4llvmL20trailingBytesForUTF8E inlined.bc -o unit.bc
common=(--jobs 1 --foundation "$src/scaffolding/foundation.tower")
"$tc" "$d/transform.tower" "${common[@]}" --library --emit object -o transform.o
clang-19 transform.o -lLLVM-19 -o transform
./transform unit.bc framed.bc
for n in inlined framed; do
  opt-19 -passes=verify "$n.bc" -disable-output
  llc-19 -filetype=obj -relocation-model=pic "$n.bc" -o "$n.o"
done
for n in checks profile; do
  "$tc" "$d/$n.tower" "${common[@]}" --link inlined.o --link framed.o -o "$n"
done
./checks
FOREIGN_PROFILE=fresh ./profile
FOREIGN_PROFILE=retained ./profile
```

The one-byte window checks all 256 possible lead bytes at each of two
addresses. A separate two-byte recording fixes the lead at C3 (hex), tries
all 256 continuation-byte values, and checks the result and downstream
rerun count after every edit. `boundary.tower`
isolates the two-byte case with one callback, one recorded load and no
stores. Editing ASCII to C3 80 adds a continuation load. The callback
runtime traps before publishing and retains the old image. A fresh recording
can execute both reads. This limits strict replay of routines with varying access
counts. Runtime, link and performance evidence is in the [project journal](../../../docs/temporal-opcode-research-journal.md#one-clang-built-convertutf-routine-in-a-retained-tower-history).

## Opt-in repair of a variable byte-read trace

After a successful recording, the paused owner can call
`temporal_allow_variable_reads(history, call_index)`. It admits owned one-byte loads and fixed
scalar stores in execution order. Each replay must issue the same stores in the same order,
at the same address and width. The callback must remain deterministic with
frozen captures and code. The ordinary, selected-byte and fixed-range
observation contracts still apply to their respective callers. A range
observer and a variable trace cannot share a history.

Repair first checks the fixed stores already executed by the callback, most
recent first. A read supplied by one of those stores needs no scheduling
subscription. Otherwise the producer comes from the callback's historical
entry gap, including staged inserts and removals. The active slot IDs and
their global reader rows give the current ordered read trace. The call's
access span names its fixed stores in their original order. A repair reserves additional reader rows as needed and
retains spare, unlinked rows for reuse. On a checked or allocation failure
the owner can retry with the previously published bytes and subscriptions.
Scratch capacity can grow during a failed attempt.

The ordinary `checks` command above includes both strict and opted-in bare
callbacks, a two-byte native oracle over all 65,536 pairs, changing historical
producers, write-footprint refusals, rollback and retry. The coarse control
runs the full native calculation in a private owned image and publishes it
by value after its final checked consumer succeeds. The allocation fixture
uses the native linker's `--wrap=tower_reallocate` and denies each actual
growth request in a separate history. The evidence packet for 7e1fc70f
includes its link command and matched before/after, sanitizer and replay
commands. Build `variable_profile.tower` with the same objects and flags as
`profile.tower`. Select `FOREIGN_PROFILE=fresh` or `retained` and set
`LONG_CALLBACK=1` to repeat the native call 32 times in each invocation.
