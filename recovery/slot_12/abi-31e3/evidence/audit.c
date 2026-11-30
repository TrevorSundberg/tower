/* Test-only ELF link tracing at the application/loader boundary. */
#include "shader_module_c.h"
#include <assert.h>
#include <stdio.h>

uint32_t __real_tower_vk_try_create_shader_module(VkDevice, const uint32_t *, size_t,
                                                  VkShaderModule *, int32_t *);
uint32_t __wrap_tower_vk_try_create_shader_module(VkDevice d, const uint32_t *w, size_t n,
                                                  VkShaderModule *out, int32_t *result) {
    int32_t refused = INT32_MAX;
    assert(__real_tower_vk_try_create_shader_module(d, w, 0, out, &refused) == 0);
    assert(refused == 0 && *out == VK_NULL_HANDLE);
    fprintf(stderr, "refusal called=0 result=0 slot=null\n");
    uint32_t called = __real_tower_vk_try_create_shader_module(d, w, n, out, result);
    fprintf(stderr, "create %p %p %zu %u %d\n", (void *)d, (void *)*out, n, called, *result);
    return called;
}
void __real_vkDestroyShaderModule(VkDevice, VkShaderModule, const VkAllocationCallbacks *);
void __wrap_vkDestroyShaderModule(VkDevice d, VkShaderModule m, const VkAllocationCallbacks *a) {
    assert(a == NULL);
    if (m) fprintf(stderr, "destroy %p %p\n", (void *)d, (void *)m);
    __real_vkDestroyShaderModule(d, m, a);
}
