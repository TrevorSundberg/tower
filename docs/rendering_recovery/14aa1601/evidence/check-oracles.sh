set -euxo pipefail
q=$PWD
e=$q/evidence
o=$e/oracles
s=$q/source/scaffolding
export LC_ALL=C PATH="$(llvm-config-19 --bindir):$PATH"
test "$(id -u)" -ne 0
test "$(jq '.tests | length' "$e/registered/tests.json")" = 30
rg -F '100% tests passed, 0 tests failed out of 30' "$e"/{registered,ctest-enabled}/test.log
for mode in registered ctest-enabled; do
  log="$e/$mode/test.log"
  id_for() { awk -v test="$1" '$1=="Start" && $3==test {gsub(/:/,"",$2);print $2}' "$log"; }
  for name in file-frame-repair file-watch insert entry-graph-check entry-fast-check entry-graph-check32 entry-fast-check32 oracles-interpret oracles-interpret-fast; do
    num=$(id_for "tower-temporal-$name"); test -n "$num"
    sed -n "s/^$num: //p" "$log" | sed -E '/^(Test command:|Working Directory:|Test timeout computed to be:|Environment variables:| +TEMPORAL_)/d' > "$o/$mode-$name.stdout"
  done
  cmp "$o/file.expected" "$o/$mode-file-frame-repair.stdout"
  sed '1d' "$o/$mode-file-watch.stdout" > "$o/$mode-watch.events"
  head -1 "$o/$mode-file-watch.stdout" | rg '^temporal_watch_[a-zA-Z0-9]{6}$'
  cmp "$o/watch.expected" "$o/$mode-watch.events"
  echo 42 | cmp - "$o/$mode-insert.stdout"
  for f in "$o/$mode"-entry-*.stdout; do echo 'temporal execution passed' | cmp - "$f"; done
  cmp "$o/$mode-oracles-interpret.stdout" "$o/$mode-oracles-interpret-fast.stdout"
done
cmp "$q/prior/evidence/oracles/canonical-worked.stdout" "$o/registered-oracles-interpret.stdout"
cmp "$q/prior/evidence/oracles/file-direct.stdout" "$o/registered-file-frame-repair.stdout"
TEMPORAL_FILE="$q/build/temporal-file-frame/image" "$q/build/temporal-file-frame/checks" > "$o/current-direct.stdout"
cmp "$o/registered-file-frame-repair.stdout" "$o/current-direct.stdout"
# 25 bytes of 255 at the final update of the new loop (offset 8 cycles through 255).
test "$(wc -c < "$q/build/temporal-file-frame/image")" = 25
od -An -tu1 -v "$q/build/temporal-file-frame/image" > "$o/final-image.txt"
test "$(awk '{for(i=1;i<=NF;i++) if ($i!=255) bad++;} END {print bad+0}' "$o/final-image.txt")" = 0
git -C source diff --exit-code 8dc02c4b HEAD -- scaffolding/tests/{temporal_entry_guest.tower,temporal_execution.tower,temporal_file_frame,temporal_file_checks.tower,temporal_file_watch_checks.tower,temporal_insert.tower,temporal_oracles} cmake/{TowerDriver,TowerExecutionTests}.cmake
git -C source diff 50addac9 HEAD -- scaffolding/tests/temporal_file_frame scaffolding/backend > "$e/widening.diff"
