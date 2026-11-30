#include "shader_module_c.h"
#include <assert.h>

_Static_assert(sizeof(uint32_t) == 4 && sizeof(int32_t) == 4 && sizeof(VkResult) == 4,
               "32-bit status and words");
_Static_assert(sizeof(size_t) == 8 && sizeof(void *) == 8 && sizeof(VkDevice) == 8
               && sizeof(VkShaderModule) == 8, "Linux x64 handles and count");

/* Called after the counted loader has read and checked the control bytes.
 * The destination belongs to the fixture and is initialized to null. */
uint32_t c_shader_load(VkDevice device, const uint32_t *words, size_t count,
                       VkShaderModule *destination, int32_t *result) {
    assert(*destination == VK_NULL_HANDLE);
    VkShaderModule candidate = VK_NULL_HANDLE;
    *result = INT32_MAX;
    uint32_t called = tower_vk_try_create_shader_module(device, words, count, &candidate, result);
    if (called == 1 && *result == VK_SUCCESS) {
        assert(candidate != VK_NULL_HANDLE);
        *destination = candidate;
    } else {
        assert(candidate == VK_NULL_HANDLE);
    }
    return called;
}
