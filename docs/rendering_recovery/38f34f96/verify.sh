#!/bin/bash
# Offline re-audit. Requires Linux x86-64, GFXReconstruct 0.9.18, jq, Netpbm.
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d); trap 'rm -r -- "$tmp"' EXIT
tar xf tower-window-linux-x64.tar.gz -C "$tmp"
P="$tmp/Tower shaders"; (cd "$P"; sha256sum --quiet -c SHA256SUMS)
for tag in baseline decorated borderless wayland; do
  gfxrecon-convert "$tag/window.gfxr" --output "$tmp/trace" >/dev/null
  jq -esf commands/trace.jq "$tmp/trace" >"$tmp/retirement"
  cmp "$tag/retirement.json" "$tmp/retirement"
  modes=$(jq -r '[.generations[].mode|sub("^VK_PRESENT_MODE_";"")|sub("_KHR$";"")]|join(" ")' "$tmp/retirement")
  expected='FIFO IMMEDIATE FIFO FIFO FIFO IMMEDIATE IMMEDIATE FIFO'
  if [[ $tag == wayland || $tag == baseline ]]; then expected=FIFO; fi
  test "$modes" = "$expected"
  mkdir "$tmp/$tag"; gfxrecon-extract --dir "$tmp/$tag" "$tag/window.gfxr" >/dev/null; cmp "$tmp/$tag/sh8" "$P/triangle.spv"; cmp "$tmp/$tag/sh9" "$P/color.spv"
  cmp "$tag/modules/sh8" "$P/triangle.spv"; cmp "$tag/modules/sh9" "$P/color.spv"
  echo "$tag $modes $(jq -r '[.generations[].frames]|add' "$tmp/retirement") frames"
done
for tag in baseline decorated borderless exclusive wayland; do
  for file in "$tag"/*.png; do
    stub=${file%.png}
    if [[ $tag == wayland ]]; then
      read -r x y w h < <(jq -r '..|objects|select(.shell?=="xdg_shell" and .focused)|[.rect.x+.window_rect.x,.rect.y+.window_rect.y,.window_rect.width,.window_rect.height]|@tsv' "$stub.tree")
      pngtopnm "$file" | pamcut -left "$x" -top "$y" -width "$w" -height "$h" | pamdepth 255 | pamtopnm >"$tmp/shot"
    else
      read -r w h < <(awk '/Width:/{w=$2} /Height:/{print w,$2}' "$stub.geometry")
      pngtopnm "$file" | pamdepth 255 | pamtopnm >"$tmp/shot"
    fi
    tail -c "$((w*h*3))" "$tmp/shot" >"$tmp/rgb"; oracle/cpu_rgb "$w" "$h" >"$tmp/ref"
    cmp "$tmp/ref" "$tmp/rgb"
    echo "$stub ${w}x$h $(sha256sum <"$tmp/rgb")"
  done
done
geometry() { rg "Window id:|Absolute upper-left [XY]:|Width:|Height:|Border width:" "$1"; }
for tag in borderless decorated; do
  cmp "$tag/initial.geometry" "$tag/immediate.geometry"; cmp "$tag/initial.properties" "$tag/immediate.properties"
  diff -u <(geometry "$tag/resized.geometry") <(geometry "$tag/restored.geometry"); cmp "$tag/resized.properties" "$tag/restored.properties"
  cmp "$tag/fullscreen.geometry" "$tag/full_immediate.geometry"; cmp "$tag/fullscreen.properties" "$tag/full_immediate.properties"
done
rg -qx 'refused_present_mode=0' wayland/game.log; rg -qx 'retained_present_mode=2' wayland/game.log
jq -es '[.[]|select(.vkFunc?.name=="vkGetPhysicalDeviceSurfacePresentModesKHR")][-1] as $query |
  $query.vkFunc.args.pPresentModes==["VK_PRESENT_MODE_MAILBOX_KHR","VK_PRESENT_MODE_FIFO_KHR"] and
  ([.[]|select(.index>$query.index and .vkFunc?.name=="vkQueuePresentKHR" and .vkFunc?.return=="VK_SUCCESS")]|length)==68' wayland/window.jsonl >/dev/null
