#!/usr/bin/env bash
# Build in a private tree from the documented native Ninja build. Link-only
# experiment, Linux x86-64, LLVM 19. Keep the driver beside its resources.
set -euo pipefail
src=$(cd "$(dirname "$0")/../../.." && pwd)
b=$(realpath "${1:?native build directory}")
p=$(realpath "${2:?private scratch directory}")
export PATH="$(llvm-config-19 --bindir):$PATH"
cd "$src"
tc=bootstrap/linux-x64/towerc
f=scaffolding/tests/temporal_lexer
flags=(--jobs 1 --library --foundation scaffolding/foundation.tower)
"$tc" "$b/tower_compiler_parser_nodes.tower" "${flags[@]}" --emit llvm -o "$p/nodes.ll"
"$tc" scaffolding/compiler/utf8.tower "${flags[@]}" --emit llvm -o "$p/utf8.ll"
llvm-link "$p/nodes.ll" "$p/utf8.ll" -o "$p/all.bc"
passes='internalize,globaldce,cgscc(inline),function(sroa,mem2reg,instcombine,simplifycfg),globaldce'
opt -passes="$passes" -internalize-public-api-list=lex_table_match -inline-threshold=10000 "$p/all.bc" -o "$p/leaf.bc"
llvm-extract --delete --func=lex_table_match "$p/nodes.ll" -o "$p/no_match.bc"
opt -passes="$passes" -internalize-public-api-list=lexicon_candidate -inline-threshold=10000 "$p/no_match.bc" -o "$p/choose.bc"
"$tc" "$f/instrument.tower" "${flags[@]}" -o "$p/instrument.o"
clang "$p/instrument.o" -lLLVM-19 -o "$p/instrument"
"$p/instrument" "$p/leaf.bc" "$p/leaf-frame.bc" match
"$p/instrument" "$p/choose.bc" "$p/choose-frame.bc" select
for name in leaf choose; do
    opt -passes=verify -disable-output "$p/$name-frame.bc"
    llc -filetype=obj -relocation-model=pic "$p/$name-frame.bc" -o "$p/$name-frame.o"
done
llc -filetype=obj -relocation-model=pic "$p/choose.bc" -o "$p/plain.o"
llvm-objcopy --redefine-sym lexicon_candidate=lexer_cold_candidate "$p/plain.o" "$p/cold.o"
llvm-extract --delete --func=lexicon_candidate "$p/nodes.ll" -o "$p/caller.bc"
opt -passes='default<O2>' "$p/caller.bc" -o "$p/caller-opt.bc"
llc -filetype=obj -relocation-model=pic "$p/caller-opt.bc" -o "$p/caller.o"
"$tc" "$f/checks.tower" --jobs 1 --foundation scaffolding/foundation.tower --emit object -o "$p/checks.o"
llvm-objcopy --keep-global-symbol=main --keep-global-symbol=lexer_history_load --keep-global-symbol=lexer_match_result \
    --keep-global-symbol=__wrap_syntax_next --keep-global-symbol=__wrap_frontend_compile_sources --keep-global-symbol=lexicon_candidate "$p/checks.o" "$p/entry.o"
llvm-objcopy --redefine-sym main=lexer_driver "$b/tower-driver.o" "$p/driver.o"
read -ra inputs <<< "$(sed -n 's/^build towerc: [^ ]* \(.*\) | .*/\1/p' "$b/build.ninja")"
objects=("$p/entry.o" "$p/leaf-frame.o" "$p/choose-frame.o" "$p/cold.o")
for i in "${inputs[@]}"; do
    case "$i" in
        tower-driver.o) objects+=("$p/driver.o");;
        tower-compiler-parser-nodes.o) objects+=("$p/caller.o");;
        *) objects+=("$b/$i");;
    esac
done
clang++ "${objects[@]}" "$b/libtower-compiler-memory.a" "$(llvm-config-19 --libdir)/libLLVM.so.1" -ldl \
    -Wl,--export-dynamic-symbol=work_thread_entry,--export-dynamic-symbol=backend_register_targets,--export-dynamic-symbol=backend_thread_entry \
    -Wl,--wrap=syntax_next,--wrap=frontend_compile_sources -Wl,-Map,"$p/check.map" -o "$b/lexer-check"
