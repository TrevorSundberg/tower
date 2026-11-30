set -euo pipefail
source .local-check/record/env.sh
for cpus in 0 0-3; do
 for rep in 0 1 2 3; do
   for exe in pre final; do
     out="$r/measure-$cpus-$rep-$exe"
     /usr/bin/time -f '%e %U %S %M' -o "$out.time" taskset -c "$cpus" timeout -k 2 10 "$d/$exe" --adapter 0 --frames 30 > "$out.stdout" 2>"$out.stderr"
     rg -Fx 'presented_frames=30' "$out.stdout"
   done
   cmp "$r/measure-$cpus-$rep-pre.stdout" "$r/measure-$cpus-$rep-final.stdout"
 done
done
