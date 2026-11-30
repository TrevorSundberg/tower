map(.vkFunc | select(.name? != null)) as $calls |
def op($name): [$calls[] | select(.name==$name)];
op("vkAcquireNextImageKHR") as $a | op("vkQueuePresentKHR") as $p |
op("vkQueueSubmit") as $s | op("vkCmdBindPipeline") as $b |
op("vkCmdDraw") as $d | op("vkCmdBindVertexBuffers") as $v |
op("vkCreateGraphicsPipelines") as $c |
($a|length) as $n |
{frames:$n, extents:[op("vkCreateSwapchainKHR")[].args.pCreateInfo.imageExtent],
 shaders:[op("vkCreateShaderModule")[]|[.args.pShaderModule,.args.pCreateInfo.codeSize]],
 pipeline:$c[0].args.pPipelines, stages:$c[0].args.pCreateInfos[0].pStages,
 updates:[op("vkCmdUpdateBuffer")[].args|[.dstBuffer,.dataSize]],
 waits:(op("vkWaitForFences")|length),
 verified:($n>0 and ([$s,$p,$b,$d,$v]|all(length==$n)) and
 ($c|length)==1 and $c[0].return=="VK_SUCCESS" and
 ($c[0].args.pCreateInfos[0].pStages|map(.module))==[39,40] and
 ($c[0].args.pPipelines)==[41] and
 (op("vkWaitForFences")|all(.return=="VK_SUCCESS")) and
 all(range($n); . as $i |
 $p[$i].return=="VK_SUCCESS" and $s[$i].return=="VK_SUCCESS" and $a[$i].return=="VK_SUCCESS" and
 $p[$i].args.pPresentInfo.pSwapchains==[$a[$i].args.swapchain] and
 $p[$i].args.pPresentInfo.pImageIndices==[$a[$i].args.pImageIndex] and
 $b[$i].args.pipeline==41 and $b[$i].args.commandBuffer==$d[$i].args.commandBuffer and
 $v[$i].args.commandBuffer==$d[$i].args.commandBuffer and $v[$i].args.pOffsets==[0,0] and
 $v[$i].args.pBuffers==[27,29] and $d[$i].args.vertexCount==3 and $d[$i].args.instanceCount==1 and
 $s[$i].args.pSubmits[0].pCommandBuffers==[$d[$i].args.commandBuffer] and
 $s[$i].args.queue==$p[$i].args.queue))}
