set -u
out=$1
shift
mkdir -p "$out"
for spec in "$@"; do
 (
 name=${spec%%=*}
 url=${spec#*=}
 date -u +%FT%TZ > "$out/$name.log"
 curl -q -sS -L --connect-timeout 8 --max-time 100 -D "$out/$name.headers" -o "$out/$name.body" -w '%{http_code} %{url_effective} redirects=%{num_redirects} bytes=%{size_download} seconds=%{time_total}\n' "$url" >> "$out/$name.log" 2>&1
 rc=$?
 echo "curl_exit=$rc" >> "$out/$name.log"
 if test -f "$out/$name.body"; then sha256sum "$out/$name.body" | cut -d' ' -f1 >> "$out/$name.log"; fi
 cat "$out/$name.log"
 ) &
done
wait
