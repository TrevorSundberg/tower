#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
case ${1-} in
    vertex) file=triangle; entry=vertex ;;
    fragment) file=color; entry=pixel ;;
    *) echo "usage: sh rebuild.sh vertex|fragment" >&2; exit 2 ;;
esac
cd "$root"
./linux/towerc "$file.tower" --target vulkan1.1 --shader-stage "$1" --entry "$entry" \
    -o "$file.spv" --depfile "$file.d"
bytes=$(wc -c < "$file.spv")
hash=$(sha256sum < "$file.spv")
printf '%s %s\n' "$bytes" "${hash%% *}" > "$file.id.new"
mv -f "$file.id.new" "$file.id"
