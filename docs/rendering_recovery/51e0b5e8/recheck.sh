set -eu
out=$1
site=https://tower-lang.org
repo=https://api.github.com/repos/TrevorSundberg/tower
sha=aba5973a74dfde35285f7e7d0b51a9379f8732d1
bash "$out/probe.sh" "$out/final" "manifest=$site/deployment-manifest.json" "project=$site/compiler/project.json" "receipt=$site/kinmen-build.json" "http=http://tower-lang.org/" "www=https://www.tower-lang.org/" "old=https://trevorsundberg.github.io/tower/" "actions=$repo/actions/runs?head_sha=$sha" "checks=$repo/commits/$sha/check-runs" "status=$repo/commits/$sha/status" "pages=$repo/git/ref/heads/gh-pages" "main=$repo/git/ref/heads/main" "recentpages=$repo/actions/workflows/pages.yml/runs?per_page=3" "deployments=$repo/deployments?sha=$sha" "latestpages=$repo/deployments?environment=github-pages&per_page=1"
cd "$out/work/playground"
export LD_LIBRARY_PATH=/tmp/tower-ff511d/libs/usr/lib/x86_64-linux-gnu
date -u +%FT%TZ > "$out/gate-final.log"
rc=0
node scripts/verify-deployment.mjs https://tower-lang.org/ >> "$out/gate-final.log" 2>&1 || rc=$?
echo "$rc" > "$out/gate-final.exit"
if test -d "$out/work/build/deployment-verification"; then
  cp -a "$out/work/build/deployment-verification" "$out/hosted-browser-output"
fi
cat "$out/gate-final.log"
exit "$rc"
