#include "shader_module_c.h"
#include <assert.h>

int main(void) {
    VkShaderModule module = VK_NULL_HANDLE;
    int32_t result = -99;
    uint32_t called = tower_vk_try_create_shader_module(VK_NULL_HANDLE, NULL, 0, &module, &result);
    assert(called == 0 && result == 0 && module == VK_NULL_HANDLE);
    return 0;
}
