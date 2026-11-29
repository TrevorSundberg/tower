#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
stage=${1-}
case ${1-} in
    vertex) file=triangle; entry=vertex ;;
    fragment) file=color; entry=pixel ;;
    push-fragment) file=color_regions_push; entry=pixel; stage=fragment ;;
    *) echo "usage: sh rebuild.sh vertex|fragment|push-fragment" >&2; exit 2 ;;
esac
cd "$root"
./linux/towerc "$file.tower" --target vulkan1.1 --shader-stage "$stage" --entry "$entry" \
    -o "$file.spv" --depfile "$file.d"
linux/bin/spirv-val --target-env vulkan1.1 "$file.spv"
bytes=$(wc -c < "$file.spv")
hash=$(sha256sum < "$file.spv")
printf '%s %s\n' "$bytes" "${hash%% *}" > "$file.id.new"
mv -f "$file.id.new" "$file.id"
