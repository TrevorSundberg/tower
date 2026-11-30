set -euxo pipefail
for variant in reference production; do
  llvm-strip-19 -o "$variant.stripped" "evidence/$variant/towerc"
done
sha256sum {reference,production}.stripped
cmp {reference,production}.stripped
