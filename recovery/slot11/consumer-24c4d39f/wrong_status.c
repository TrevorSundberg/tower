#include "/tmp/consumer-24c4d39f/clean/scaffolding/library/graphics/vulkan/osd_checks/preflight_check.h"

/* Independent SDK control for the external C application. */
VkResult tower_vk_image_format_preflight_v1(VkPhysicalDevice physical, const VkImageCreateInfo *info,
                             VkImageFormatProperties *properties, VkBool32 *supported) {
    VkImageFormatProperties caps;
    VkResult result = vkGetPhysicalDeviceImageFormatProperties(physical, info->format, info->imageType,
        info->tiling, info->usage, info->flags, &caps);
    if (result != VK_SUCCESS) return VK_SUCCESS;
    *properties = caps;
    *supported = info->extent.width && info->extent.width <= caps.maxExtent.width &&
                 info->extent.height && info->extent.height <= caps.maxExtent.height &&
                 info->extent.depth && info->extent.depth <= caps.maxExtent.depth &&
                 info->mipLevels && info->mipLevels <= caps.maxMipLevels &&
                 info->arrayLayers && info->arrayLayers <= caps.maxArrayLayers &&
                 (info->samples & caps.sampleCounts);
    return VK_SUCCESS;
}
