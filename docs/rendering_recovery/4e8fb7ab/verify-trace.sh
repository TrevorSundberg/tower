#!/bin/bash
set -euo pipefail
b=$1
cd "$b/e"
r=/dev/shm/castle-4e8fb7ab
"$b/book/usr/bin/gfxrecon-convert" --output "$r/traced.jsonl" game.gfxr
rg 'vkAcquireNextImageKHR|vkCreateSwapchainKHR|vkQueuePresentKHR|vkDestroySurfaceKHR|vkCreateWaylandSurfaceKHR' "$r/traced.jsonl" > "$r/wsi.jsonl"
cmp "$r/wsi.jsonl" wsi.jsonl
jq -se '
  def calls($n): [.[]|.vkFunc|select(.name==$n)];
  calls("vkCreateWaylandSurfaceKHR") as $s |
  calls("vkCreateSwapchainKHR") as $c |
  calls("vkAcquireNextImageKHR") as $a |
  calls("vkQueuePresentKHR") as $p |
  calls("vkDestroySurfaceKHR") as $d |
  select(($s|length)==1 and $s[0].return=="VK_SUCCESS" and ($d|length)==1 and $d[0].args.surface==$s[0].args.pSurface) |
  select(all($c[]; .return=="VK_SUCCESS" and .args.pCreateInfo.surface==$s[0].args.pSurface and .args.pCreateInfo.imageFormat=="VK_FORMAT_R8G8B8A8_UNORM" and .args.pCreateInfo.presentMode=="VK_PRESENT_MODE_FIFO_KHR")) |
  select(($a|length)==1081 and ($p|length)==($a|length)) |
  select(all(range(0; $a|length); . as $i |
    $a[$i].return=="VK_SUCCESS" and
    ($p[$i].return=="VK_SUCCESS" or $p[$i].return=="VK_SUBOPTIMAL_KHR") and
    $p[$i].args.pPresentInfo.pSwapchains==[$a[$i].args.swapchain] and
    $p[$i].args.pPresentInfo.pImageIndices==[$a[$i].args.pImageIndex])) |
  [$c[]|.args as $chain |
    [$p[]|select(.args.pPresentInfo.pSwapchains==[$chain.pSwapchain])]|{chain:$chain.pSwapchain,extent:$chain.pCreateInfo.imageExtent,frames:length,success:map(select(.return=="VK_SUCCESS"))|length}] |
  reduce .[] as $item ([];
    if .[-1].extent==$item.extent then
      .[-1].chains+=[$item.chain] | .[-1].frames+=$item.frames | .[-1].success+=$item.success
    else .+[{extent:$item.extent,chains:[$item.chain],frames:$item.frames,success:$item.success}] end) |
  select(map([.extent.width,.extent.height])==[[720,450],[640,400],[912,517],[640,400]] and all(.[];.success>0) and (map(.frames)|add)==1081)
' wsi.jsonl > wsi-phases.json
jq -c '.[]|{extent,chains,frames,success}' wsi-phases.json
test "$(rg -c 'get_xdg_surface\(new id' game.stderr)" = 1
test "$(rg -c '\.get_toplevel\(new id' game.stderr)" = 1
test "$(rg -c 'xdg_toplevel@33.set_fullscreen\(wl_output@28\)' game.stderr)" = 1
rg 'wl_output@28\.(mode|scale|name)|xdg_(toplevel@33|surface@36)\.(configure|set_fullscreen|unset_fullscreen|destroy)|get_xdg_surface\(new id|get_toplevel\(new id|wl_surface@3.destroy' game.stderr > wayland-lifetime.log
for stage in initial changed restored; do
  first=$(awk '/game.stderr$/{print $1}' "$stage.start-lines")
  last=$(awk '/game.stderr$/{print $1}' "$stage.end-lines")
  sed -n "$((first+1)),${last}p" game.stderr > "$r/phase.stderr"
  rg -q 'wl_surface@3.attach\(wl_buffer@' "$r/phase.stderr"
  printf '%s wl_surface@3 commits in captured phase-change interval: ' "$stage"
  rg -c 'wl_surface@3.commit\(' "$r/phase.stderr"
  if head -n "$last" game.stderr | rg 'xdg_toplevel@33\.(unset_fullscreen|destroy)|wl_surface@3.destroy'; then exit 1; fi
done
