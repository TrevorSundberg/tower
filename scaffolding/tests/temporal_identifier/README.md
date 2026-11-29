# Selective repair at the semantic identifier decoder

This Linux x64 fixture calls the native driver's ordinary entry seven times
on one editable source path. The three links under observation are the
semantic provider's identifier decoder and the driver's request-world open
and close. The compiler still parses, checks and emits each revision.
`checks.tower` owns the serial test controller and releases it on exit.

A slot identifies the ordinal of a reached, short quoted spelling. Every
request supplies its complete raw spelling and length to the temporal
history. Changes in call order can cost extra decodes. Each callback invokes
the production decoder in private scratch and publishes the decoded bytes.
The semantic caller receives those bytes and their length in its own buffer.
No parser entity escapes a request. The hook measures actual invocations,
equal results after replay, stable call addresses, history capacity and
request-world lifetimes. An untouched request still pays the cost of
submitting its input and copying the result.

## Reproduce

From the checkout root, on the supported Linux LLVM 19 host, build with
`TOWER_NATIVE_BUILD="$PWD/build/identifier" bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1`.
The following Bash commands derive the ordinary native link inputs from that
Ninja build. Keep the executables beside its resource tree.

```sh
set -euo pipefail
export PATH="$(llvm-config-19 --bindir):$PATH"
b=build/identifier
t=scaffolding/tests/temporal_identifier
o=$(mktemp -d)
bootstrap/linux-x64/towerc "$t/checks.tower" --foundation scaffolding/foundation.tower \
  --jobs 1 --emit object -o "$o/checks.o"
llvm-objcopy --keep-global-symbol=main --keep-global-symbol=identifier_semantic_decode \
  --keep-global-symbol=identifier_world_open --keep-global-symbol=identifier_world_close \
  "$o/checks.o" "$o/entry.o"
llvm-objcopy --redefine-sym main=identifier_driver \
  --redefine-sym compiler_world_create_workers=identifier_world_open \
  --redefine-sym compiler_world_dispose=identifier_world_close "$b/tower-driver.o" "$o/driver.o"
llvm-objcopy --redefine-sym syntax_identifier_decode_in_place=identifier_semantic_decode \
  "$b/tower-compiler-semantics.o" "$o/semantics.o"
read -ra inputs <<< "$(sed -n 's/^build towerc: [^ ]* \(.*\) | .*/\1/p' "$b/build.ninja")"
objects=("$o/entry.o")
for file in "${inputs[@]}"; do
  case "$file" in
    tower-driver.o) objects+=("$o/driver.o");;
    tower-compiler-semantics.o) objects+=("$o/semantics.o");;
    *) objects+=("$b/$file");;
  esac
done
clang++ "${objects[@]}" "$b/libtower-compiler-memory.a" "$(llvm-config-19 --libdir)/libLLVM.so.1" \
  -ldl -Wl,--export-dynamic-symbol=work_thread_entry,--export-dynamic-symbol=backend_register_targets,--export-dynamic-symbol=backend_thread_entry \
  -o "$b/identifier-check"
inputs=(base rename semantic equivalent negative equivalent equivalent)
for emit in object foundation; do
  for mode in direct retained; do
    args=()
    for i in "${!inputs[@]}"; do args+=("$t/${inputs[i]}.tower" "$o/$mode-$i.$emit"); done
    "$b/identifier-check" "$mode" "$emit" "$o/current.tower" "${args[@]}" 2>"$o/$mode.$emit.err"
  done
  cmp "$o/direct.$emit.err" "$o/retained.$emit.err"
  for i in 0 1 2 3 5 6; do cmp "$o/direct-$i.$emit" "$o/retained-$i.$emit"; done
  test ! -e "$o/retained-4.$emit"
done
```

The expected guest outputs are 42, 42, 45, 45, a diagnostic for the
unbound local at line 5 column 12, 45 and 45. The quoted function name
has an unquoted call site. The rename changes both occurrences of the
local. The literal tab in `equivalent.tower` and `negative.tower` is
intentional. It decodes to the same byte as the escaped tab in
`semantic.tower`. The raw assignment evidence also runs each revision
in a fresh unhooked driver, interprets the emitted Foundation and links
and executes the emitted objects.
