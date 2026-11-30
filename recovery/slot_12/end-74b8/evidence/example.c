#include "frame_submit.h"

VkResult finish_frame(VkQueue queue, const VkCommandBuffer *primary, VkFence fence,
                      const VkSemaphore *acquired, const VkSemaphore *present_ready)
{
    VkSubmitInfo info;
    VkResult result = tower_vk_command_end_for_submit_v1(primary, &info);
    if (result != VK_SUCCESS)
        return result;

    VkPipelineStageFlags stage = VK_PIPELINE_STAGE_ALL_COMMANDS_BIT;
    if (acquired) { /* Display caller supplies both binary semaphore slots. */
        info.waitSemaphoreCount = 1;
        info.pWaitSemaphores = acquired;
        info.pWaitDstStageMask = &stage;
        info.signalSemaphoreCount = 1;
        info.pSignalSemaphores = present_ready;
    }
    return tower_vk_queue_submit_one_v1(queue, &info, fence);
}
