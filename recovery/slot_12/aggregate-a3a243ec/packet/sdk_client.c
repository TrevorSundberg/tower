/* Standalone C SDK consumer. The link selects raw SDK, provider object or DSO. */
#include "image_format_preflight.h"
#include <inttypes.h>
#include <stdio.h>

size_t fixture_sdk_images(const VkImageCreateInfo **first);
VkResult fixture_preflight(VkPhysicalDevice, const VkImageCreateInfo *, VkImageFormatProperties *, VkBool32 *);

int main(void)
{
    const VkApplicationInfo app = {.sType = VK_STRUCTURE_TYPE_APPLICATION_INFO,
        .pApplicationName = "image format preflight SDK client", .apiVersion = VK_API_VERSION_1_3};
    const VkInstanceCreateInfo ci = {.sType = VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO, .pApplicationInfo = &app};
    VkInstance instance;
    VkResult r = vkCreateInstance(&ci, NULL, &instance);
    if (r != VK_SUCCESS) { fprintf(stderr, "vkCreateInstance %d\n", r); return 1; }
    uint32_t n = 1;
    VkPhysicalDevice physical;
    r = vkEnumeratePhysicalDevices(instance, &n, &physical);
    if ((r != VK_SUCCESS && r != VK_INCOMPLETE) || n != 1) {
        fprintf(stderr, "vkEnumeratePhysicalDevices %d count %u\n", r, n);
        vkDestroyInstance(instance, NULL);
        return 1;
    }
    VkPhysicalDeviceDriverProperties driver = {.sType = VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_DRIVER_PROPERTIES};
    VkPhysicalDeviceProperties2 device = {.sType = VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_PROPERTIES_2, .pNext = &driver};
    vkGetPhysicalDeviceProperties2(physical, &device);
    printf("index=0 name=%s type=%u api=%u driver=%s %s\n", device.properties.deviceName,
        device.properties.deviceType, device.properties.apiVersion, driver.driverName, driver.driverInfo);
    const VkImageCreateInfo *images;
    const size_t count = fixture_sdk_images(&images);
    int status = 0;
    for (size_t i = 0; i <= count; ++i) {
        VkImageCreateInfo info = images[i % count];
        if (i == count) info.extent.width = 0;
        VkImageFormatProperties p;
        VkBool32 supported;
#ifdef RAW_SDK
        r = fixture_preflight(physical, &info, &p, &supported);
#else
        r = tower_vk_image_format_preflight_v1(physical, &info, &p, &supported);
#endif
        if (r != VK_SUCCESS) { fprintf(stderr, "query %zu returned %d\n", i, r); status = 1; break; }
        printf("type=%d format=%d flags=%u usage=%u tiling=%d extent=%ux%ux%u mips=%u layers=%u samples=%u "
            "supported=%u max=%ux%ux%u,%u,%u sampleCounts=%u maxResourceSize=%" PRIu64 "\n",
            info.imageType, info.format, info.flags, info.usage, info.tiling, info.extent.width, info.extent.height,
            info.extent.depth, info.mipLevels, info.arrayLayers, info.samples, supported,
            p.maxExtent.width, p.maxExtent.height, p.maxExtent.depth, p.maxMipLevels, p.maxArrayLayers,
            p.sampleCounts, p.maxResourceSize);
        if (supported != (i < count ? VK_TRUE : VK_FALSE)) { status = 1; break; }
    }
    vkDestroyInstance(instance, NULL);
    return status;
}
