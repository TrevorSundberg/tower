#!/bin/bash
set -euo pipefail
source "${BORDER_ENV:-.task/evidence/commands/env}"
src=$(git rev-parse --show-toplevel)
rev=$(git rev-parse '16ed006f^{commit}')
for f in examples/tower_vulkan_window.tower library/graphics/native_window.tower; do
 git show "$rev:scaffolding/$f" | cmp - "$P/window_source/$f"
done
{ git show "$rev:docs/live_window_vsync.md"; echo; sed -n '/^# Run and edit both window shaders/,$p' "$A/RUN.md"; } >"$P/RUN.md"
sed -e "s/Alt+Enter and live VSync window at 5a5e1f6f/window with live B, V and Alt+Enter controls at ${rev:0:8}/" -e "s/with the live VSync patch at 5a5e1f6ff467d24a3dc07e02b07d08ec2616f817/with the live VSync patch at 5a5e1f6f and live decoration at $rev/" "$A/README.md" >"$P/README.md"
(cd "$P"; find . -type f ! -path ./SHA256SUMS -print0 | LC_ALL=C sort -z | xargs -0 sha256sum >SHA256SUMS; sha256sum --quiet -c SHA256SUMS)
(cd "$R/build"; tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -czf "$E/tower-window-linux-x64.tar.gz" 'Tower shaders')
mkdir -p "$R/replay"; tar xf "$E/tower-window-linux-x64.tar.gz" -C "$R/replay"
cd "$R/replay/Tower shaders"
sha256sum --quiet -c SHA256SUMS
./rebuild_window
sha256sum --quiet -c SHA256SUMS
./check_vsync
sha256sum tower_vulkan_window
