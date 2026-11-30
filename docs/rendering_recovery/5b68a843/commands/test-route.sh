#!/usr/bin/env bash
# Run the Actions comparison step on Linux, substituting only the Mac launcher/identity checks.
set -euo pipefail
d=$PWD/build/qualification
export d
source "$d/env"
route=$d/route
host=scaffolding/examples/macos_window/check_native.sh
mkdir -p "$route/$(dirname "$host")"
sed -n '/^tag_field=/,/^# Apple and the loader/{ /^# Apple and the loader/!p; }' "$host" >"$route/receipts.sh"
python3 -c 'import yaml; s=yaml.safe_load(open(".github/workflows/macos_window.yml"))["jobs"]["native"]["steps"]; print(next(step["run"] for step in s if step.get("name","").startswith("Compare shared")))' >"$route/launch.sh"
cat >"$route/$host" <<'LINUX'
#!/usr/bin/env bash
set -eu
dir=$4
mode=$5
mkdir "$dir" && cd "$dir"
trap 'gzip -1 frames.bin' EXIT
printf '%s\n' "$mode --adapter $3" >app.args
status=0
/usr/bin/time -f '%e %U %S %M %x' -o app.time timeout -k 5s 45s "$d/native/candidate" "$mode" --adapter "$3" >app.stdout 2>app.stderr || status=$?
echo "$status" >app.exit
sha256sum frames.bin | tee capture.sha256
(( status == 0 )) || exit "$status"
cmp <(gzip -dc "$d/evidence/warm-base/frames.bin.gz") frames.bin
source "$d/route/receipts.sh"
LINUX
chmod +x "$route/$host"
cd "$route"
for arch in arm64 x86_64; do
 mkdir report
 result=0
 ARCH=$arch ADAPTER=0 bash -eo pipefail launch.sh >"$d/evidence/linux-route-$arch.log" 2>&1 || result=$?
 echo "$result" >"$d/evidence/linux-route-$arch.exit"
 mv report "$d/evidence/linux-route-$arch"
 (( result == 0 )) || exit "$result"
done
