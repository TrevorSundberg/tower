# Debian 12 replay. Run from the Tower checkout after copying this record directory
# to .local-check/record. The package list and SHA256s are from the qualified run.
set -euo pipefail
source .local-check/record/env.sh
export d
mkdir -p "$d/deb" "$d/usrroot" "$d/prior"
tar -xzf "$r/d5c589c8-evidence.tar.gz" -C "$d/prior"
(cd "$d/prior" && sha256sum --quiet -c SHA256SUMS)
xargs -n1 bash "$r/getdeb" < "$r/apt-packages"
bash "$r/getdeb" netpbm libnetpbm11 libpng16-16 x11-apps
(cd "$d/deb" && sha256sum --quiet -c "$r/debian.sha256")
cp "$r/binaries/libSDL3.so.0" "$d/"
jq --arg lib "$archlib/libvulkan_lvp.so" '.ICD.library_path=$lib' "$d/usrroot/usr/share/vulkan/icd.d/lvp_icd.x86_64.json" > "$d/lvp.json"
sed "s|/home/agent/.openhands/worktrees/[^=]*/.wayland-review/usrroot|$d/usrroot|g" "$d/prior/weston.ini" > "$r/weston.ini"
bash "$r/build.sh" merged
