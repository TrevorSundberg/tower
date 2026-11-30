set -euxo pipefail
q=$PWD
p=$q/evidence/widen
s=$q/source/scaffolding
c=$q/evidence/production/towerc
export PATH="$(llvm-config-19 --bindir):$PATH"
ulimit -c 0
cd "$p"
cmp guest.tower "$s/tests/temporal_file_frame/guest.tower"
cmp "$q/evidence/production/share/tower/library/temporal_ranges.tower" "$s/library/temporal_ranges.tower"
seq 0 255 > byte.expected
echo 32640 >> byte.expected
for mode in interpret interpret-fast; do
 "$c" byte_sweep.tower --jobs 1 "--$mode" > "$mode.stdout"
 cmp byte.expected "$mode.stdout"
done
"$c" byte_sweep.tower --jobs 1 --emit exe --cc "$(command -v clang)" --depfile sweep.d -o sweep
./sweep > native.stdout
cmp byte.expected native.stdout
rg -F "$q/evidence/production/share/tower/library/temporal_ranges.tower" sweep.d
profile="$s/tests/temporal_frame/execution.profile"
"$c" guest.tower --library --jobs 1 --raw-ir ordinary.ll -o ordinary.o
"$c" guest.tower --library --jobs 1 --execution-profile "$profile" --raw-ir framed.ll -o framed.o
sed -n '/^define .*@byte_property(/,/^}/p' ordinary.ll > byte-function.ll
rg 'zext i8 .* to i32' byte-function.ll
if rg 'tower_trap' byte-function.ll; then exit 1; fi
readelf -Wr framed.o > framed.relocations
test "$(rg -c 'temporal_record_load' framed.relocations)" = 6
test "$(rg -c 'temporal_record_store' framed.relocations)" = 4
# Exercise refusal in the predecessor and the current checked / effect paths.
for item in old checked_conversions signed_conversion effect; do
  driver=$c; src=$item.tower; diag=tower_trap
  if [[ $item == old ]]; then driver=$q/prior/evidence/production/towerc; src=guest.tower; fi
  if [[ $item == effect ]]; then diag=puts; fi
  rc=0; "$driver" "$src" --jobs 1 --library --execution-profile "$profile" -o "$item-refused.o" > "$item-refusal.log" 2>&1 || rc=$?
  echo "$rc" > "$item.exit"
  test "$rc" = 1
  rg "$diag" "$item-refusal.log"
  test ! -e "$item-refused.o"
done
