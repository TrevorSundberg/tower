#include "frame_submit.h"

VkResult finish_frame(VkQueue queue, const VkCommandBuffer *commands, VkFence fence,
                      const VkSemaphore *acquired, const VkSemaphore *present_ready,
                      void (*profile)(void))
{
    VkSubmitInfo info;
    VkPipelineStageFlags stage = VK_PIPELINE_STAGE_ALL_COMMANDS_BIT;
    VkResult result = tower_vk_command_end_for_submit_v1(&info, commands,
        acquired, acquired ? &stage : NULL, present_ready);
    if (result != VK_SUCCESS)
        return result;
    profile();
    return tower_vk_queue_submit_one_v1(queue, &info, fence);
}
