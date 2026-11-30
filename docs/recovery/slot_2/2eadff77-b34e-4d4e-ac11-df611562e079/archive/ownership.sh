#!/bin/bash
set -euo pipefail
source .lsan/out/env.sh
dir=$o/observed-perspective-edit-resize-on-2
awk '/^allocation grant/{if($3 in live || $3=="(nil)")exit 1;live[$3]=$4; grants++;sum+=$4;total+=$4;if(total>peak)peak=total}
 /^allocation free/{if(!($3 in live))exit 1;total-=live[$3];delete live[$3]; frees++}
 /^SDL create/{win=$3} /^SDL destroy/{if(win!=$3)exit 1;closed++}
 END{print "grants",grants,"frees",frees,"total requested bytes",sum,"peak live requested bytes",peak,"remaining",total,"SDL windows closed",closed;if(total || grants!=frees || !grants || closed!=1)exit 1}' "$dir/window.log" > "$o/provenance/host-ownership.log"
awk '/^allocation /{print $2,$3,$4,$5}' "$dir/window.log" |
 while read -r op p bytes pc; do
 printf '%s %s %d %s ' "$op" "$p" "$bytes" "$pc"
 addr2line -fe "$w/observed/bin/tower_vulkan_window" "$(printf '0x%x' "$((pc-1))")" | head -1
 done >> "$o/provenance/host-ownership.log"
for file in "$root/input/traced/draw.jsonl" "$o/plain_release-perspective-edit-resize-trace-1/draw.jsonl"; do
 jq -sc 'map(.vkFunc|select(.name|IN("vkCreateInstance","vkCreateXlibSurfaceKHR","vkCreateDevice","vkCreateCommandPool","vkAllocateCommandBuffers","vkCreatePipelineLayout","vkCreateSwapchainKHR","vkCreateBuffer","vkAllocateMemory","vkCreateImageView","vkCreateFence","vkCreateGraphicsPipelines","vkCreateShaderModule","vkDeviceWaitIdle","vkDestroyFence","vkDestroyImageView","vkDestroySwapchainKHR","vkDestroyBuffer","vkFreeMemory","vkDestroyPipeline","vkDestroyPipelineLayout","vkDestroyCommandPool","vkDestroyDevice","vkDestroySurfaceKHR","vkDestroyInstance","vkDestroyShaderModule","vkQueueSubmit","vkWaitForFences","vkQueuePresentKHR","vkAcquireNextImageKHR","vkCmdDraw","vkCmdUpdateBuffer"))|[.name,.return,.args.pPresentInfo.pSwapchains[0]])|sort|group_by(.)|map([length,.[0]])' "$file"
done > "$o/provenance/trace-counts.jsonl"
objdump -d --start-address=0x10ccfb --stop-address=0x10cd0a "$w/release/bin/tower_vulkan_window" > "$o/provenance/destruction.asm"
objdump -d --start-address=0x1246db --stop-address=0x1246e7 "$w/release/bin/tower_vulkan_window" >> "$o/provenance/destruction.asm"
for pc in 0x10cd04 0x10f860 0x11f141 0x12139c; do
 echo "$pc"; addr2line -fe "$w/release/bin/tower_vulkan_window" "$pc"
done >> "$o/provenance/destruction.asm"
