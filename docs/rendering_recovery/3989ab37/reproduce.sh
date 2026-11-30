#!/bin/bash
# Run in a fresh, empty private directory on the qualified host.
set -euo pipefail
repo=$(realpath "${1:?Tower worktree at 19cd9732}")
packet=$(realpath "${2:?extracted qualification packet}")
native_archive=$(realpath "${3:?registered c05b6977 archive}")
scale_archive=$(realpath "${4:?registered 755d94ff archive}")
test -z "$(ls -A)"
test "$(git -C "$repo" rev-parse HEAD)" = 19cd9732fac7b563448964ac48211ec694b38d13
(cd "$packet" && sha256sum --quiet -c SHA256SUMS)
mkdir -p evidence native s4 book modern external 'Desktop with spaces' apt/{book,modern,cache/archives/partial,lists/partial}
cp "$packet"/{run.sh,tools-restore.sh,sway.conf,vk_layer_settings.txt,sdl_observer.tower,build-observer.sh,reference.sh,crop.py,pixels.sh,trace.sh,trace.jq,check-prior.py} evidence/
echo "21160e6992e54e1cff04555e9a20449b301503fce2bad9481b71b529c127cc0a  $native_archive" | sha256sum -c
echo "42a5cd30da65c7b3052f05e90395c6f9e0b3bb6a2fe66eed6fbb97e216136d75  $scale_archive" | sha256sum -c
tar xzf "$native_archive" -C native; tar xzf "$scale_archive" -C s4
(cd native && sha256sum --quiet -c SHA256SUMS); (cd s4 && sha256sum --quiet -c SHA256SUMS)
git -C "$repo" show c69e7aa84274517059c2f3ef67b27a6cf031be97:playground/examples/downloads/tower-vertex-color-19f80510-linux-x64.tar.gz >app.tar.gz
echo 'abf48bbb0f7b37f6490b92a5742206e5b49cb0d154dd2773ce8f493c2919ed72  app.tar.gz' | sha256sum -c
tar xzf app.tar.gz -C 'Desktop with spaces'
(cd 'Desktop with spaces/tower-vertex-color' && cmp SHA256SUMS "$packet/PAYLOAD.sha256" && sha256sum --quiet -c SHA256SUMS)
echo "$PWD/apt" >ram; cp s4/book.sources apt/
echo 'deb https://deb.debian.org/debian trixie main' >apt/trixie.list
bash evidence/tools-restore.sh "$PWD" >evidence/restore.log 2>&1
(cd apt && sha256sum --quiet -c "$packet/debs.sha256")
sha256sum --quiet -c "$packet/tool-hashes"
bash evidence/build-observer.sh "$repo" >evidence/observer-build.log
timeout -k 5 90 bash evidence/run.sh replay
bash evidence/reference.sh "$repo" replay >evidence/reference.log
python3 evidence/crop.py evidence/replay
bash evidence/pixels.sh replay
python3 evidence/check-prior.py
bash evidence/trace.sh replay
