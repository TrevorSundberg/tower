set -eu
d=$1
end=$(date -u -d '2026-11-29 08:44:00' +%s)
while :; do
  stamp=$(date -u +%H%M%S)
  out="$d/rollout/$stamp"
  bash "$d/probe.sh" "$out" 'manifest=https://tower-lang.org/deployment-manifest.json' 'receipt=https://tower-lang.org/kinmen-build.json'
  if cmp -s "$out/manifest.body" "$d/qualified/manifest.body"; then break; fi
  if test "$(date -u +%s)" -ge "$end"; then break; fi
  sleep 58
done
