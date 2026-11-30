/* Deliberate provider fault for the external ABI control. */
#include "allocation_check.h"
VkBool32 tower_vk_plan_image_allocation_v1(VkDevice device, VkImage image, const VkMemoryType *types,
        uint32_t count, VkMemoryPropertyFlags required, VkMemoryAllocateInfo *out) {
    VkBool32 ok = osd_check_allocation(device, image, types, count, required, out);
    return ok ? 2 : 0;
}
#include "allocation_sdk.c"
