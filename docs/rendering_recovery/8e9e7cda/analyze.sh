#!/bin/bash
set -euo pipefail
b=$1
export LD_LIBRARY_PATH="$b/book/usr/lib/x86_64-linux-gnu"
export PATH="$b/book/usr/bin:$PATH"
for name in fixed-quiet fixed-capture resize-capture resize-quiet; do
 e="$b/out/$name"
 t="$b/offline/$name"
 mkdir -p "$t"
 : >"$t/fresh.tmp"
 gfxrecon-convert --output "$t/api.jsonl" "$e/game.gfxr" >"$e/convert.log" 2>&1
 rg 'vkAcquireNextImageKHR|vkCreateSwapchainKHR|vkQueuePresentKHR|vkDestroySurfaceKHR|vkCreateWaylandSurfaceKHR|vkDestroySwapchainKHR|vkCmdBeginRendering' "$t/api.jsonl" >"$e/wsi-and-clear.jsonl"
 jq -sr -f "$b/out/wsiframes.jq" "$e/wsi-and-clear.jsonl" >"$t/presents"
 awk -f "$b/out/commits.awk" "$e/game.stderr" >"$t/commits"
 paste "$t/presents" "$t/commits" >"$t/joined"
 awk -F'\t' 'NF!=25 || $1!=$13 || $2!=$14 || $5!=$15 || $6!=$16 || $9!=$17 {print "alignment error",NR,$0;bad++} END{if(bad || NR!=1081)exit 1}' "$t/joined"
 { echo -e 'frame\tgeneration\tcreate_call\tswapchain\twidth\theight\tacquire_call\tacquire_result\timage_index\tpresent_call\tpresent_result\tclear_rgb8\twl_frame\twl_gen\twl_width\twl_height\twl_index\tbuffer_id\tack_serial\tattach_ms\tcommit_ms\tfeedback_ms\tfeedback_obj\tattach_line\tcommit_line'; cat "$t/joined"; } >"$e/frames.tsv"
 awk -F'\t' -v OFS='\t' 'BEGIN{print "frame","transition","interval_ms","from_result"} NR>1{print $1,($2==gen?"reuse":($5==w && $6==h?"same_size":"extent_change")),sprintf("%.3f",$21-prev),res} {gen=$2;w=$5;h=$6;prev=$21;res=$11}' "$t/joined" >"$e/intervals.tsv"
 jq -rs '
 [.[]|.vkFunc] as $v | [$v[]|select(.name=="vkCreateSwapchainKHR")|.args] as $c |
 [$v[]|select(.name=="vkDestroySwapchainKHR")|.args.swapchain] as $retired |
 if ($c|map(.pSwapchain))!=$retired then error("retirement mismatch") else . end |
 range(0;$c|length) as $i | $c[$i] as $s |
 [$v[]|select(.name=="vkQueuePresentKHR" and .args.pPresentInfo.pSwapchains==[$s.pSwapchain])] as $p |
 [$i+1,$s.pSwapchain,$s.pCreateInfo.imageExtent.width,$s.pCreateInfo.imageExtent.height,($p|length),($p|map(select(.return=="VK_SUCCESS"))|length),($p|map(select(.return=="VK_SUBOPTIMAL_KHR"))|length),$p[-1].return,
 (if $c[$i+1]==null then "exit" elif $s.pCreateInfo.imageExtent==$c[$i+1].pCreateInfo.imageExtent then "same_size" else "extent_change" end)]|@tsv' "$e/wsi-and-clear.jsonl" >"$e/chains.tsv"
 rg 'locks:|Direct scan-out (enabled|disabled)$|Failed to get backend DRM FD|Handling command .*mode --custom' "$e/sway.log" >"$e/scanout.log"
 rg 'get_surface_feedback|feedback_v1@[0-9]+\.(done|tranche_flags|tranche_formats|format_table|main_device)|wl_output@[0-9]+\.(mode|scale)|xdg_(surface@36.(ack_configure|configure)|toplevel@33.configure)' "$e/game.stderr" >"$e/feedback-configure.log"
 for line in 'effective_window_mode=2' 'VK_KHR_wayland_surface' 'discrete GPU (hardware)' '615.71.09' 'device_uuid=ede38fa85d359c56d65f1daa39181f4c' 'presented_frames=1080'; do rg -Fx "$line" "$e/game.log"; done
 for state in game sway observer; do [[ $(cat "$e/$state.exit") == 0 ]]; done
 cmp "$e/before.outputs" "$e/after.outputs"
 cmp "$e/before.png" "$e/after.png"
 cmp "$e/before.png" "$b/prior/before.png"
 for state in before after; do
   jq -e '[..|objects|select(.type?=="workspace" and .output=="HEADLESS-1")]|length==1 and .[0].nodes==[] and .[0].floating_nodes==[]' "$e/$state.tree" >/dev/null
   jq 'walk(if type=="object" and .type?=="workspace" and .output=="HEADLESS-1" then del(.representation) else . end)' "$e/$state.tree" >"$t/$state.tree"
 done
 cmp "$t/before.tree" "$t/after.tree"
 cut -d' ' -f1 "$e/installed.live.sha256" >"$t/live.hashes"
 cut -d' ' -f1 "$b/prior/installed.live.sha256" >"$t/expected.hashes"
 cmp "$t/live.hashes" "$t/expected.hashes"
 pid=$(sed -n '1s@.* /proc/\([0-9]*\)/exe@\1@p' "$e/installed.live.sha256")
 for s in 650 2490 4250 5900; do
   w=640; h=400
   if [[ $name == resize-* && $s == 2490 ]]; then w=912; h=517; fi
   jq -e --argjson w "$w" --argjson h "$h" 'length==1 and (.[0]|.name=="HEADLESS-1" and .active and .scale==1 and .transform=="normal" and .current_mode=={width:$w,height:$h,refresh:60000})' "$e/sample-$s.outputs" >/dev/null
   jq -e --argjson p "$pid" --argjson w "$w" --argjson h "$h" '[..|objects|select(.pid?==$p and .visible and .focused and .fullscreen_mode==1 and .shell=="xdg_shell" and .window_rect=={x:0,y:0,width:$w,height:$h})]|length==1' "$e/sample-$s.tree" >/dev/null
   if [[ $name == *quiet ]]; then test ! -e "$e/sample-$s.png"; continue; fi
   pngtopnm "$e/sample-$s.png" >"$t/pixels.ppm"
   bg=''
   for rgb in 209fbf df6020; do
     if cmp -s "$t/pixels.ppm" "$b/offline/$w-$h-$rgb.ppm"; then bg=$rgb; fi
   done
   test -n "$bg"
   sum=$(sha256sum "$t/pixels.ppm"|cut -d' ' -f1)
   # Nearest committed frame before request and first after screencopy ready.
   read -r request ready < <(awk '/capture_output\(new id/{a=$1}/\.ready\(/{r=$1}END{gsub(/[][]/,"",a);gsub(/[][]/,"",r);print a,r}' "$e/grim-$s.stderr")
   awk -F'\t' -v OFS='\t' -v req="$request" -v ready="$ready" -v s="$s" -v bg="$bg" -v sum="$sum" -v w="$w" -v h="$h" '
     $21<req {f=$1; ts=$21; color=$12; width=$5; height=$6; next}
     !start{if(f=="" || color!=bg || width!=w || height!=h || req-ts>100 || ready<=req) exit 1; start=1}
     {if($12!=bg || $5!=w || $6!=h)exit 1}
     $21>ready {print s,w,h,bg,sum,req,ready,f,ts,$1,$21;done=1;exit}
     END{if(!done)exit 1}' "$t/joined" >>"$t/fresh.tmp"
 done
 if [[ $name == *capture ]]; then
   { echo -e 'target_ms\twidth\theight\trgb8\tppm_sha256\trequest_wl_ms\tready_wl_ms\tframe_before\tcommit_before_ms\tframe_after\tcommit_after_ms';tail -4 "$t/fresh.tmp"; } >"$e/freshness.tsv"
 fi
done
