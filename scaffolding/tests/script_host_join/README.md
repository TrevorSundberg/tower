# Host calculations after two native script imports

The check runs two native resolvers in one Linux x86-64 process. Each
submission supplies the editable root, its imports and both input bytes.
The SDK supplies the immutable grammar. A refused source revision leaves
the previous image and input available for repair. The staggered revision
submits the shared source to the left owner first.

The coordinator waits for each submitted resolver worker, then copies the
two results and an independent input into one write in a 32-byte host
history. The last word holds the join's sum. Compile `calculation.tower`
twice. Its ordinary loads and store become history accesses in the frame
object. The plain object runs the fresh control. The callback adapters
count dispatches and record the generation pair submitted to the join.
The observer prints after repair. A debugger can independently stop in
all three framed functions and inspect the values returned by their loads.

## Run on Linux x86-64

Use the repository's Linux x64 development SDK with both script archives,
LLVM 19.1, Clang 19, LLD and glibc development files. From the repository
root, set `SDK` to the extracted SDK directory and run the following.
On a host with a separate target sysroot, add `--sysroot "$SYSROOT"` to
the object link. Use a fresh output directory.

```bash
set -eu
export PATH="$(llvm-config-19 --bindir):$PATH"
c="$SDK/towerc"
resources="$SDK/share/tower"
llvm=${LLVM_LIBRARY:-$(llvm-config-19 --link-shared --libfiles)}
src="$PWD/scaffolding"
trial="$src/tests/script_host_join"
out=$(mktemp -d)
mkdir -p "$out/share/tower"
cp "$resources"/{bedrock,foundation,foundation_syntax,tower,types}.tower "$out/share/tower/"
args=(--jobs 1 --bedrock "$src/bedrock.tower" --foundation "$src/foundation.tower")
"$c" "$trial/calculation.tower" "${args[@]}" --library -o "$out/plain.o"
"$c" "$trial/calculation.tower" "${args[@]}" --library \
  --execution-profile "$src/tests/temporal_frame/execution.profile" -o "$out/frame.o"
"$c" "$trial/checks.tower" "${args[@]}" --emit object -o "$out/checks.o"
clang -O2 -c "$resources/runtime-host-linux-x64.ll" -o "$out/runtime.o"
"$c" --link-executable "$out/checks.o" --jobs 1 --link "$out/frame.o" \
  --link "$out/plain.o" --link "$out/runtime.o" --link "$resources/script-native-linux-x64.a" \
  --link "$resources/script-linux-x64.a" --link "$llvm" --link -ldl --link -lpthread --link -lm -o "$out/check"
"$out/check"
TOWER_JOIN_CONTROL=oracle "$out/check"
TOWER_JOIN_CONTROL=fresh-host "$out/check"
```

The oracle starts two new Checked Fast resolvers from the accepted revisions
at every row and feeds their results to the plain functions. The fresh-host
timing control keeps the same two native producers and eagerly runs all
three plain functions. Both invalid submissions diagnose the missing local
on stderr. Every other row succeeds. At the balanced row 23/27 becomes
27/23, the join enters once, and the score enters zero times. The right-only
edit gives 27/25 and score 104. At the first staggered submission the join
reads 24/25 from generations 3/1.

The trial uses explicit submissions, synchronous fixed-shape scalar access
and one coordinator. Each resolver owns its compiler worker, image and history.
The host history retains its own bytes and borrows the stable audit context
through its final callback. The original pair selection in
`tower-script-checks --pair-native` supplies the guarded-score control.
