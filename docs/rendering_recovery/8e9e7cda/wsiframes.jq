reduce .[] as $r ({rows:[],g:0}; $r.vkFunc as $v |
 if $v.name=="vkCreateSwapchainKHR" then
   if ($v.return!="VK_SUCCESS" or $v.args.pCreateInfo.presentMode!="VK_PRESENT_MODE_FIFO_KHR" or $v.args.pCreateInfo.imageFormat!="VK_FORMAT_R8G8B8A8_UNORM") then error("unexpected create") else . end |
   .chain=$v.args.pSwapchain | .extent=$v.args.pCreateInfo.imageExtent | .create=$r.index | .g+=1
 elif $v.name=="vkAcquireNextImageKHR" then
   if (.acq!=null or $v.args.swapchain!=.chain or $v.return!="VK_SUCCESS") then error("unexpected acquisition") else . end |
   .acq=$r.index | .image=$v.args.pImageIndex | .ares=$v.return
 elif $v.name=="vkCmdBeginRendering" then
   $v.args.pRenderingInfo as $s | if $s.renderArea.extent!=.extent or .bg!=null then error("render extent or draw mismatch") else . end |
   .bg=($s.pColorAttachments[0].clearValue.color.float32 |
       if .==[0.125,0.625,0.75,1] then "209fbf" elif .==[0.875,0.375,0.125,1] then "df6020" else error("unexpected clear") end)
 elif $v.name=="vkQueuePresentKHR" then
   if ([.chain]!= $v.args.pPresentInfo.pSwapchains or [.image]!=$v.args.pPresentInfo.pImageIndices or .acq==null or .bg==null) then error("present mismatch") else . end |
   .rows += [[(.rows|length),.g,.create,.chain,.extent.width,.extent.height,.acq,.ares,.image,$r.index,$v.return,.bg]] | .acq=null | .bg=null
 else . end) | if (.rows|length)!=1081 or .acq!=null then error("incomplete run") else .rows[]|@tsv end
