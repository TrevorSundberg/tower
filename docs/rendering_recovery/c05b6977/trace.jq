          map(.vkFunc|select(.)) as $calls |
          def calls($n): [$calls[]|select(.name==$n)];
          calls("vkAcquireNextImageKHR") as $a | calls("vkQueuePresentKHR") as $p |
          calls("vkQueueSubmit") as $s | calls("vkWaitForFences") as $f |
          calls("vkCmdDraw") as $d | calls("vkCmdBindVertexBuffers") as $b |
          calls("vkCreateSwapchainKHR") as $c | calls("vkDeviceWaitIdle") as $i |
          if (($p|length)>0 and ($p|length)==($a|length) and ($p|length)==($s|length) and
            ($p|length)==($d|length) and ($p|length)==($b|length) and ($f|length)==2*($p|length) and
            all(($s+$f+$c+$i)[];.return=="VK_SUCCESS") and
            all($a[];.return=="VK_SUCCESS" or .return=="VK_SUBOPTIMAL_KHR") and
            all($p[];.return=="VK_SUCCESS" or .return=="VK_SUBOPTIMAL_KHR") and
            all($d[].args;[.vertexCount,.instanceCount,.firstVertex,.firstInstance]==[6,1,0,0]) and
            all($b[].args;.bindingCount==2 and .pOffsets==[0,0]) and
            all(range($p|length); . as $k | $p[$k].args.queue==$s[$k].args.queue and
              $p[$k].args.pPresentInfo.pSwapchains==[$a[$k].args.swapchain] and
              $p[$k].args.pPresentInfo.pImageIndices==[$a[$k].args.pImageIndex]) and
            [$c[].args.pCreateInfo.imageExtent|[.width,.height]]==[[64,32],[64,32],[192,96]] and
            $p[-1].return=="VK_SUCCESS" and $p[-1].args.pPresentInfo.pSwapchains==[$c[-1].args.pSwapchain])
          then {draws:($d|length),submits:($s|length),waits:($f|length),idleWaits:($i|length),
            acquires:($a|group_by(.return)|map({result:.[0].return,count:length})),
            chains:[$c[]|.args as $chain|{settings:$chain.pCreateInfo,
            presents:([$p[]|select(.args.pPresentInfo.pSwapchains==[$chain.pSwapchain])]|group_by(.return)|map({result:.[0].return,count:length}))}]}
          else error("draw, submit, completion, swapchain or present mismatch") end
