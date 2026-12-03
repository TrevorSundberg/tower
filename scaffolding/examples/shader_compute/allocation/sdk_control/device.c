// SDK instance/device boundary, adapted from the packet's headless one_event.c.
#include <vulkan/vulkan.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>

struct Fixture;
extern int sdk_replay(struct Fixture *, VkDevice, VkQueue, VkPhysicalDeviceMemoryProperties *,
                      VkDeviceSize, uint32_t);

void sdk_check(const char *call, VkResult result) {
    if (result != VK_SUCCESS) {
        fprintf(stderr, "%s returned %d\n", call, result);
        exit(2);
    }
}

static VKAPI_ATTR VkBool32 VKAPI_CALL report(VkDebugUtilsMessageSeverityFlagBitsEXT severity,
    VkDebugUtilsMessageTypeFlagsEXT type, const VkDebugUtilsMessengerCallbackDataEXT *data,
    void *counter) {
    (void)severity;
    (void)type;
    atomic_fetch_add((atomic_uint *)counter, 1);
    fprintf(stderr, "%s\n", data->pMessage);
    return VK_FALSE;
}

int sdk_with_device(struct Fixture *fixture) {
    atomic_uint messages = 0;
    VkDebugUtilsMessengerCreateInfoEXT debug = {
        .sType = VK_STRUCTURE_TYPE_DEBUG_UTILS_MESSENGER_CREATE_INFO_EXT,
        .messageSeverity = VK_DEBUG_UTILS_MESSAGE_SEVERITY_WARNING_BIT_EXT |
                           VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT,
        .messageType = VK_DEBUG_UTILS_MESSAGE_TYPE_GENERAL_BIT_EXT |
                       VK_DEBUG_UTILS_MESSAGE_TYPE_VALIDATION_BIT_EXT |
                       VK_DEBUG_UTILS_MESSAGE_TYPE_PERFORMANCE_BIT_EXT,
        .pfnUserCallback = report, .pUserData = &messages};
    VkValidationFeatureEnableEXT sync = VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT;
    VkValidationFeaturesEXT validation = {.sType = VK_STRUCTURE_TYPE_VALIDATION_FEATURES_EXT,
        .pNext = &debug, .enabledValidationFeatureCount = 1, .pEnabledValidationFeatures = &sync};
    VkApplicationInfo app = {.sType = VK_STRUCTURE_TYPE_APPLICATION_INFO,
        .pApplicationName = "Compute parameters", .apiVersion = VK_API_VERSION_1_3};
    const char *layer = "VK_LAYER_KHRONOS_validation";
    const char *extensions[] = {VK_EXT_DEBUG_UTILS_EXTENSION_NAME, VK_EXT_VALIDATION_FEATURES_EXTENSION_NAME};
    VkInstanceCreateInfo info = {.sType = VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO,
        .pNext = &validation, .pApplicationInfo = &app, .enabledLayerCount = 1,
        .ppEnabledLayerNames = &layer, .enabledExtensionCount = 2, .ppEnabledExtensionNames = extensions};
    VkInstance instance;
    sdk_check("vkCreateInstance", vkCreateInstance(&info, NULL, &instance));
    PFN_vkCreateDebugUtilsMessengerEXT create = (PFN_vkCreateDebugUtilsMessengerEXT)
        vkGetInstanceProcAddr(instance, "vkCreateDebugUtilsMessengerEXT");
    PFN_vkDestroyDebugUtilsMessengerEXT destroy = (PFN_vkDestroyDebugUtilsMessengerEXT)
        vkGetInstanceProcAddr(instance, "vkDestroyDebugUtilsMessengerEXT");
    if (!create || !destroy) { fputs("missing debug utils entries\n", stderr); exit(2); }
    VkDebugUtilsMessengerEXT messenger;
    sdk_check("vkCreateDebugUtilsMessengerEXT", create(instance, &debug, NULL, &messenger));

    uint32_t count = 0;
    sdk_check("vkEnumeratePhysicalDevices", vkEnumeratePhysicalDevices(instance, &count, NULL));
    if (count != 1) { fputs("fixture requires one visible physical device\n", stderr); exit(2); }
    VkPhysicalDevice physical;
    sdk_check("vkEnumeratePhysicalDevices", vkEnumeratePhysicalDevices(instance, &count, &physical));
    VkPhysicalDeviceProperties props;
    vkGetPhysicalDeviceProperties(physical, &props);
    VkPhysicalDeviceIDProperties id = {.sType = VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_ID_PROPERTIES};
    VkPhysicalDeviceDriverProperties driver = {.sType = VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_DRIVER_PROPERTIES,
        .pNext = &id};
    VkPhysicalDeviceProperties2 props2 = {.sType = VK_STRUCTURE_TYPE_PHYSICAL_DEVICE_PROPERTIES_2,
        .pNext = &driver};
    vkGetPhysicalDeviceProperties2(physical, &props2);
    fprintf(stderr, "device=%s type=%d vendor=%x id=%x driver=%s %s version=%u uuid=",
        props.deviceName, props.deviceType, props.vendorID, props.deviceID, driver.driverName,
        driver.driverInfo, props.driverVersion);
    for (size_t i = 0; i < VK_UUID_SIZE; ++i) fprintf(stderr, "%02x", id.deviceUUID[i]);
    fputc('\n', stderr);
    vkGetPhysicalDeviceQueueFamilyProperties(physical, &count, NULL);
    VkQueueFamilyProperties family;
    count = 1;
    vkGetPhysicalDeviceQueueFamilyProperties(physical, &count, &family);
    if (!count || !family.queueCount || !(family.queueFlags & VK_QUEUE_COMPUTE_BIT)) {
        fputs("compute queue family zero required\n", stderr); exit(2);
    }
    float priority = 1;
    VkDeviceQueueCreateInfo queue_info = {.sType = VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO,
        .queueCount = 1, .pQueuePriorities = &priority};
    VkDeviceCreateInfo device_info = {.sType = VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO,
        .queueCreateInfoCount = 1, .pQueueCreateInfos = &queue_info};
    VkDevice device;
    sdk_check("vkCreateDevice", vkCreateDevice(physical, &device_info, NULL, &device));
    VkQueue queue;
    vkGetDeviceQueue(device, 0, 0, &queue);
    VkPhysicalDeviceMemoryProperties memory;
    vkGetPhysicalDeviceMemoryProperties(physical, &memory);
    int status = sdk_replay(fixture, device, queue, &memory, props.limits.minStorageBufferOffsetAlignment,
                            props.limits.maxStorageBufferRange);
    vkDestroyDevice(device, NULL);
    destroy(instance, messenger, NULL);
    vkDestroyInstance(instance, NULL);
    fprintf(stderr, "validation_warnings_errors=%u\n", atomic_load(&messages));
    return messages ? 2 : status;
}
