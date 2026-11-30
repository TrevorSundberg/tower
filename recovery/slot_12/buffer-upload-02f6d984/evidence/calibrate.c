#include <vulkan/vulkan.h>
#ifdef EXTERNAL_COPY_CALIBRATION
extern void calibration_copy(VkCommandBuffer, VkBuffer, VkBuffer, VkBufferCopy *);
#endif
/* Fixture plumbing only. Destination transfer-read visibility for the diagnostic copy. */
void fixture_record(VkCommandBuffer cmd, VkBuffer src, VkBuffer dst, VkDeviceSize size)
{
    VkBufferCopy region = { .size = size };
#ifdef EXTERNAL_COPY_CALIBRATION
    calibration_copy(cmd, src, dst, &region);
#else
    vkCmdCopyBuffer(cmd, src, dst, 1, &region);
#endif
#ifndef OMIT_FIXTURE_DEPENDENCY
    VkBufferMemoryBarrier dep = {
        .sType = VK_STRUCTURE_TYPE_BUFFER_MEMORY_BARRIER,
        .srcAccessMask = VK_ACCESS_TRANSFER_WRITE_BIT,
        .dstAccessMask = VK_ACCESS_TRANSFER_READ_BIT,
        .srcQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED,
        .dstQueueFamilyIndex = VK_QUEUE_FAMILY_IGNORED,
        .buffer = dst, .size = size
    };
    vkCmdPipelineBarrier(cmd, VK_PIPELINE_STAGE_TRANSFER_BIT, VK_PIPELINE_STAGE_TRANSFER_BIT,
                         0, 0, NULL, 1, &dep, 0, NULL);
#endif
}
