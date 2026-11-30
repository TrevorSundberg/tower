#!/bin/bash
# Start in a fresh private directory W containing evidence/ from this packet.
set -euo pipefail
cd "$W"
mkdir kit debs tools sdk
tar -xf evidence/accepted-8e36aceb.tar.gz -C kit
(cd kit && sha256sum --quiet -c SHA256SUMS)
python3 -m zipfile -e kit/tower-live-v-win64.zip run
(cd 'run/Tower VSync' && sha256sum --quiet -c SHA256SUMS)
(cd debs && awk '{print $2}' ../kit/probe/debs.sha256 | cut -d_ -f1 | xargs apt-get download && sha256sum --quiet -c ../kit/probe/debs.sha256)
for p in debs/*.deb; do dpkg-deb -x "$p" tools; done
ln -sf wineserver64 tools/usr/lib/wine/wineserver
tar -xf kit/inputs/pe-build-files.tar.gz -C sdk
mkdir -m 700 prefix
mkdir -p prefix/drive_c/windows/system32
cp tools/usr/x86_64-w64-mingw32/lib/zlib1.dll prefix/drive_c/windows/system32/
source kit/commands/env.sh
"$WINELOADER" cmd /d /c ver
