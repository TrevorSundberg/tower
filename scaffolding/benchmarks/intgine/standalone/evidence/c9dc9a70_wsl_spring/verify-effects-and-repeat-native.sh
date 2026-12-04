#!/usr/bin/env bash
set -euo pipefail
for f in paired/{late_y,clamp}-*.trace; do
  case "$f" in
    *late_y*)
      awk -F, '
        /^write 0,/ { if ($2 || $3 || $4 || $5 || $6<=0 || $7!=1 || $8!=n*8 || $9!=8 || $10!=8 || initial[$6]++) exit 1; offset[$6]=$8; n++; next }
        /^write [13],/ { if (!initial[$2] || $2!=$6 || $3!=1 || $7!=1 || $4!=offset[$2] || $4!=$8 || $5!=8 || $9!=8 || $10<=0) exit 1; print substr($1,7),$4,$10; next }
        /^write / { exit 1 }
        END { if (n!=21) exit 1 }
      ' "$f" | sort -n > "$f.checked"
      diff -u <(printf '1 120 2\n1 144 2\n1 160 5\n3 120 2\n3 144 2\n3 160 5\n') "$f.checked"
      ;;
    *clamp*)
      awk -F, '
        /^write 0,/ { if ($2 || $3 || $4 || $5 || $6<=0 || $7!=1 || $8!=n*8 || $9!=8 || $10!=8 || initial[$6]++) exit 1; n++; next }
        /^write / { exit 1 }
        END { if (n!=7) exit 1 }
      ' "$f"
      ;;
  esac
done
rc=0
cmp -l frozen/1_3_1.out frozen/late_y.out > paired/changed-bytes.txt || rc=$?
test "$rc" = 1
awk '{n[int(($1-1)/8)*8]++} END {for (offset in n) print offset,n[offset]}' paired/changed-bytes.txt | sort -n | diff -u <(printf '120 2\n144 2\n160 5\n') -
dotnet=$(realpath "$1")
export DOTNET_TieredCompilation=0
for count in 17 16385; do
 for arm in base candidate candidate base; do
  out=$(mktemp "paired/native-nontiered-$count-$arm.XXXXXX")
  LD_LIBRARY_PATH="$PWD/$arm-check" taskset -c 2-5 "$dotnet" base-check/build/bin/Standalone/release/Standalone.dll measure "$count" 128 11 > "$out"
 done
done
for arm in base candidate; do
  objdump -d "$arm-check/libintgine_fixture.so" > "paired/$arm.asm"
done
