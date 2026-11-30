        $lines = Get-Content "$dir/app.stdout"
        foreach ($receipt in 'windows','VK_KHR_win32_surface','SwiftShader Device (Subzero)','CPU (software)','driver_id=10',
            'physical_device_index=0','swapchain_width=64','swapchain_height=32','swapchain_width=192','swapchain_height=96',
            'presented_swapped_colors=0','presented_swapped_colors=1') {
            if ($lines -cnotcontains $receipt) { throw "Missing game receipt $receipt" }
        }
        foreach ($call in 'vkCmdBindVertexBuffers','vkCmdDraw','vkAcquireNextImageKHR','vkQueueSubmit','vkQueuePresentKHR') {
            $pattern = if ($call.StartsWith('vkCmd')) { "^$call\(.* returns void:" } else { "^$call\(.* returns VkResult VK_SUCCESS" }
            if (!(Select-String -LiteralPath "$dir/vulkan.txt" -Pattern $pattern -Quiet)) { throw "Missing Vulkan trace receipt $call" }
        }
        Get-FileHash "$dir/*.bgrx" | Export-Csv "$dir/desktop.csv" -NoTypeInformation
