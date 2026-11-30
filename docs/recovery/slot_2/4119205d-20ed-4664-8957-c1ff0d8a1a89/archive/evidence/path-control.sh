set -euxo pipefail
q=$PWD
e=$q/evidence
prior=$q/prior/evidence/compiler/towerc
obj=tower-compiler-entities.o
oldroot=$(strings "$prior" | sed -n 's,.*@\(/home/agent/[^)]*/source\)/scaffolding/library/entity_stage_types.tower).*,\1,p' | sort -u)
test -n "$oldroot"
cd build
nm --format=posix "$obj" | awk '{print $1}' | rg -F "$q/source/" > "$e/path-symbols.txt"
test "$(wc -l < "$e/path-symbols.txt")" = 3
sed "s|$q/source/|$oldroot/|g" "$e/path-symbols.txt" | paste -d " " "$e/path-symbols.txt" - > "$e/reference-names.txt"
llvm-objcopy-19 --redefine-syms="$e/reference-names.txt" "$obj" "$q/path-control.o"
ninja -t commands towerc | tail -1 | sed "s| $obj | $q/path-control.o |; s| -o towerc | -o $q/path-control-towerc |" > "$e/relink.sh"
bash -x "$e/relink.sh"
sha256sum "$prior" "$q/path-control-towerc"
cmp "$prior" "$q/path-control-towerc"
