def calls($n): map(select(.name==$n));
def must($ok;$m): if $ok then . else error($m) end;
map(select(.vkFunc?) | .vkFunc + {i:.index}) as $all | $all
| calls("vkCreateWaylandSurfaceKHR") as $s | calls("vkCreateDevice") as $d
| calls("vkDestroyDevice") as $dd | calls("vkDestroySurfaceKHR") as $ds
| calls("vkCreateSwapchainKHR") as $c | calls("vkDestroySwapchainKHR") as $dc
| must(($s|length)==1 and ($d|length)==1 and ($ds|length)==1 and ($dd|length)==1;"device/surface count")
| must($dd[0].args.device==$d[0].args.pDevice and $ds[0].args.surface==$s[0].args.pSurface and $dc[-1].i<$dd[0].i and $dd[0].i<$ds[0].i;"device/surface retirement")
| must(($c|length)==($dc|length) and all($c[];.args.pCreateInfo.surface==$s[0].args.pSurface and .args.device==$d[0].args.pDevice and .return=="VK_SUCCESS");"chain creation")
| [range($c|length) as $i | $c[$i] as $create | $dc[$i] as $destroy | $create.args.pSwapchain as $h
  | $create.args.pCreateInfo.imageExtent as $extent
  | must($destroy.args.swapchain==$h and $create.i<$destroy.i and ($c[$i+1]==null or $destroy.i<$c[$i+1].i);"overlapping chain generations")
  | map(select(.i>$create.i and .i<$destroy.i))
  | calls("vkDeviceWaitIdle") as $idle | calls("vkQueuePresentKHR") as $p | calls("vkCreateFence") as $f | calls("vkDestroyFence") as $df
  | calls("vkCreateImageView") as $views | calls("vkDestroyImageView") as $dv
  | calls("vkGetSwapchainImagesKHR")[-1].args.pSwapchainImages as $images
  | calls("vkAcquireNextImageKHR") as $ac | calls("vkQueueSubmit") as $sub
  | calls("vkWaitForFences") as $wait
  | must(($p|length)>0 and ($p|length)==($ac|length) and ($p|length)==($sub|length) and ($wait|length)==2*($p|length);"frame counts")
  | must(($idle|length)==1 and $idle[0].return=="VK_SUCCESS" and $p[-1].i<$idle[0].i and ($f|length)==1 and ($df|length)==1 and $df[0].args.fence==$f[0].args.pFence and $df[0].i>$idle[0].i;"idle/fence retirement")
  | must(($views|map(.args.pCreateInfo.image))==$images and ($views|map(.args.pView))==($dv|map(.args.imageView)) and all($dv[];.i>$idle[0].i);"image views")
  | must(all(range($p|length); . as $k | $ac[$k].args.swapchain==$h and $ac[$k].args.fence==$f[0].args.pFence and $sub[$k].args.fence==$f[0].args.pFence and $wait[2*$k].args.pFences==[$f[0].args.pFence] and $wait[2*$k+1].args.pFences==[$f[0].args.pFence] and $ac[$k].i<$wait[2*$k].i and $wait[2*$k].i<$sub[$k].i and $sub[$k].i<$wait[2*$k+1].i and $wait[2*$k+1].i<$p[$k].i and $p[$k].args.pPresentInfo.pSwapchains==[$h] and $p[$k].args.pPresentInfo.pImageIndices==[$ac[$k].args.pImageIndex]);"frame sequence")
  | must(all(($ac+$sub+$wait+$p)[];.return=="VK_SUCCESS");"failed frame")
  | calls("vkCmdDraw") as $draw | calls("vkCmdBindPipeline") as $bind
  | if $shader then
     $bind[0].args.pipeline as $pipeline
     | ($all|map(select(.name=="vkCreateGraphicsPipelines" and .args.pPipelines==[$pipeline]))) as $gp
     | ($all|map(select(.name=="vkDestroyPipeline" and .args.pipeline==$pipeline))) as $dp
     | must(($gp|length)==1 and $gp[0].return=="VK_SUCCESS" and $gp[0].i<$bind[0].i and $gp[0].args.pCreateInfos[0].pNext.pColorAttachmentFormats==[$create.args.pCreateInfo.imageFormat] and ($dp|length)==1 and $dp[0].i>$idle[0].i and $dp[0].i<$dd[0].i and ($gp[0].args.pCreateInfos[0]|[.pStages[]|[.module,.pName,.stage]]==[[8,"main","VK_SHADER_STAGE_VERTEX_BIT"],[9,"main","VK_SHADER_STAGE_FRAGMENT_BIT"]] and .pViewportState.pScissors[0].extent==$extent);"pipeline lifetime or extent")
     | must(($bind|length)==($p|length) and ($draw|length)==($p|length) and all(range($p|length);. as $k|$bind[$k].args.pipeline==$pipeline and $ac[$k].i<$bind[$k].i and $bind[$k].i<$draw[$k].i and $draw[$k].i<$sub[$k].i and $draw[$k].args.vertexCount==3 and $draw[$k].args.instanceCount==1);"bind/draw")
    else must(($draw|length)==0;"unexpected draw") end
  | {chain:$h,pipeline:$bind[0].args.pipeline,extent:$extent,frames:($p|length),draws:($draw|length),first:$create.i,lastPresent:$p[-1].i,idle:$idle[0].i,destroyFence:$df[0].i,views:($dv|map(.i)),destroyChain:$destroy.i}]
| {surface:$s[0].args.pSurface,device:$d[0].args.pDevice,generations:.,destroyDevice:$dd[0].i,destroySurface:$ds[0].i}
