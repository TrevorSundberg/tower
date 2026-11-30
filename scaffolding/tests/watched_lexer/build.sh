#!/usr/bin/env bash
# Private experiment using objects from build_linux_x64.sh --edit ordinary.
set -euo pipefail
src=$(cd "$(dirname "$0")/../../.." && pwd)
b=$(realpath "${1:?Linux edit build}")
p=$(realpath "${2:?private object directory}")
cd "$src"
llvm=${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}
sdk=${TOWER_SYSROOT:-/}
export PATH="$llvm/bin:$PATH"
tc="$src/bootstrap/linux-x64/towerc"
flags=(--library --jobs 1 --foundation scaffolding/foundation.tower)
hooks=(lr_runtime_action lexicon_candidate syntax_match_token syntax_source_create syntax_source_release lexicon_destroy)
"$tc" scaffolding/compiler/units/parser.tower "${flags[@]}" --emit llvm -o "$p/parser.ll"
"$tc" scaffolding/compiler/utf8.tower "${flags[@]}" --emit llvm -o "$p/utf8.ll"
llvm-link "$p/parser.ll" "$p/utf8.ll" -o "$p/all.bc"
passes='internalize,globaldce,cgscc(inline),function(sroa,mem2reg,instcombine,simplifycfg),globaldce'
opt -passes="$passes" -internalize-public-api-list=lex_table_match -inline-threshold=10000 "$p/all.bc" -o "$p/match.bc"
llvm-extract --delete --func=lex_table_match "$p/parser.ll" -o "$p/no-match.bc"
opt -passes="$passes" -internalize-public-api-list=lexicon_candidate -inline-threshold=10000 "$p/no-match.bc" -o "$p/select.bc"
"$tc" scaffolding/tests/temporal_lexer/instrument.tower "${flags[@]}" -o "$p/instrument.o"
"$tc" --sysroot "$sdk" --link-executable "$p/instrument.o" "$llvm/lib/libLLVM.so.19.1" -o "$p/instrument"
for name in match select; do
    "$p/instrument" "$p/$name.bc" "$p/$name-frame.bc" "$name"
    opt -passes=verify -disable-output "$p/$name-frame.bc"
    llc -filetype=obj -relocation-model=pic "$p/$name-frame.bc" -o "$p/$name.o"
done
names=$(IFS=,; echo "${hooks[*]}")
opt -passes="internalize,globaldce,default<O2>" -internalize-public-api-list="$names" "$p/parser.ll" -o "$p/plain.bc"
llc -filetype=obj -relocation-model=pic "$p/plain.bc" -o "$p/plain.o"
llvm-objcopy "${hooks[@]/#/--keep-global-symbol=}" "$p/plain.o" "$p/local.o"
rename=()
for name in "${hooks[@]}"; do rename+=("--redefine-sym=$name=cold_$name"); done
llvm-objcopy "${rename[@]}" "$p/local.o" "$p/cold.o"
# Keep real candidate and contextual LR calls visible inside the normal chooser.
llvm-extract --delete --func=lexicon_candidate --func=lr_runtime_action "$p/parser.ll" -o "$p/choice-body.bc"
opt -passes='internalize,globaldce,default<O2>' -internalize-public-api-list=lexicon_choose "$p/choice-body.bc" -o "$p/choice-opt.bc"
llc -filetype=obj -relocation-model=pic "$p/choice-opt.bc" -o "$p/choice.o"
llvm-objcopy --redefine-sym=lexicon_choose=cold_lexicon_choose --redefine-sym=lr_runtime_action=watched_lr_action "$p/choice.o" "$p/outer.o"
caller_hooks=("${hooks[@]:1}" lexicon_choose)
llvm-extract --delete "${caller_hooks[@]/#/--func=}" "$p/parser.ll" -o "$p/caller.bc"
opt -passes='default<O2>' "$p/caller.bc" -o "$p/caller-opt.bc"
llc -filetype=obj -relocation-model=pic "$p/caller-opt.bc" -o "$p/caller.o"
"$tc" scaffolding/tests/watched_lexer/watch.tower --jobs 1 --foundation scaffolding/foundation.tower --emit object -o "$p/watch.o"
keep=(main __wrap_node_payload_dispose watched_lr_action lexicon_choose __wrap_tower_reallocate __wrap_tower_deallocate lexer_history_load lexer_match_result __wrap_frontend_compile_sources "${hooks[@]}")
llvm-objcopy "${keep[@]/#/--keep-global-symbol=}" "$p/watch.o" "$p/entry.o"
llvm-objcopy --redefine-sym=main=lexer_driver "$b/tower-driver.o" "$p/driver.o"
# The Linux edit builder leaves these exact frozen objects in its private directory.
objects=("$p/entry.o" "$p/driver.o" "$p/caller.o" "$p/cold.o" "$p/outer.o" "$p/match.o" "$p/select.o")
cd "$b"
for o in tower-compiler-*.o tower-shared-*.o tower-backend-*.o; do
    case "$o" in tower-compiler-parser-nodes.o|tower-compiler-host.o) continue;; esac
    objects+=("$o")
done
objects+=(backend_registry_runtime.o runtime-legacy-storage.o host.a "$llvm/lib/libLLVM.so.19.1" -ldl)
clang --sysroot="$sdk" -fuse-ld=lld -Wl,--export-dynamic-symbol=work_thread_entry,--export-dynamic-symbol=backend_register_targets,--export-dynamic-symbol=backend_thread_entry \
    -Wl,--wrap=node_payload_dispose,--wrap=tower_reallocate,--wrap=tower_deallocate,--wrap=frontend_compile_sources -Wl,-Map,"$p/link.map" "${objects[@]}" -o package/watched-lexer
