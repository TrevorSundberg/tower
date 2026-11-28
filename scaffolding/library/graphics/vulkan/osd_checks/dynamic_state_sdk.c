// Foreign recording boundary. Only this translation unit sees the Khronos types.
#include <stddef.h>
#include <stdio.h>
#include <vulkan/vulkan_core.h>

typedef VkPipelineDynamicStateCreateInfo Dynamic;
_Static_assert(_Generic(((Dynamic *)0)->pDynamicStates, const VkDynamicState *: 1, default: 0),
               "state array pointer");
_Static_assert(_Generic(((Dynamic *)0)->pNext, const void *: 1, default: 0), "extension pointer");
_Static_assert(_Generic(((VkGraphicsPipelineCreateInfo *)0)->pDynamicState,
                        const Dynamic *: 1, default: 0), "optional parent pointer");

int32_t hud_check_layout(const size_t *actual, size_t count) {
    const size_t sdk[] = {
        offsetof(Dynamic, sType), offsetof(Dynamic, pNext), offsetof(Dynamic, flags),
        offsetof(Dynamic, dynamicStateCount), offsetof(Dynamic, pDynamicStates),
        sizeof(Dynamic), _Alignof(Dynamic), sizeof(VkDynamicState), sizeof(VkDynamicState[2]) / 2,
        sizeof(const VkDynamicState *), sizeof(VkStructureType),
        sizeof(VkPipelineDynamicStateCreateFlags), sizeof(uint32_t)
    };
    if (count != sizeof(sdk) / sizeof(*sdk)) return -1;
    for (size_t i = 0; i < count; ++i) {
        if (actual[i] != sdk[i]) {
            fprintf(stderr, "layout[%zu] Tower=%zu SDK=%zu\n", i, actual[i], sdk[i]);
            return -1;
        }
    }
    return 0;
}

typedef struct {
    const VkDynamicState *states;
    uint32_t count;
    const void *next;
    unsigned calls;
} Observation;

VKAPI_ATTR VkResult VKAPI_CALL vkCreateGraphicsPipelines(
    VkDevice device, VkPipelineCache cache, uint32_t count, const VkGraphicsPipelineCreateInfo *info,
    const VkAllocationCallbacks *allocator, VkPipeline *out) {
    Observation *expected = (Observation *)device;
    ++expected->calls;
    if (count != 1 || !info || info->sType != VK_STRUCTURE_TYPE_GRAPHICS_PIPELINE_CREATE_INFO ||
        info->pNext || cache || allocator || !out) return VK_ERROR_INITIALIZATION_FAILED;
    const Dynamic *d = info->pDynamicState;
    if (!expected->states) return d ? VK_ERROR_INITIALIZATION_FAILED : VK_SUCCESS;
    if (!d || d->sType != VK_STRUCTURE_TYPE_PIPELINE_DYNAMIC_STATE_CREATE_INFO ||
        d->flags || d->pNext != expected->next || d->dynamicStateCount != expected->count ||
        d->pDynamicStates != expected->states) return VK_ERROR_INITIALIZATION_FAILED;
    if (d->pDynamicStates[0] != VK_DYNAMIC_STATE_VIEWPORT ||
        d->pDynamicStates[1] != VK_DYNAMIC_STATE_SCISSOR) return VK_ERROR_INITIALIZATION_FAILED;
    return VK_SUCCESS;
}

extern int32_t hud_record_pipeline(VkDevice, const VkDynamicState *, uint32_t, const void *);

int32_t hud_record_cases(const VkDynamicState *states, uint32_t count) {
    if (count != 2 || !states) return 1;
    const char extension_token = 0; // Identity only. Never submitted to a driver.
    Observation cases[] = { {0}, {states, count, NULL, 0}, {states, count, &extension_token, 0} };
    for (size_t i = 0; i < sizeof(cases) / sizeof(*cases); ++i) {
        Observation *o = &cases[i];
        int32_t rc = hud_record_pipeline((VkDevice)o, o->states, o->count, o->next);
        if (rc || o->calls != 1) {
            fprintf(stderr, "pipeline case %zu returned %d, recorded %u calls\n", i, rc, o->calls);
            return 1;
        }
    }
    puts("dynamic state: layout, absent descriptor, viewport/scissor, null and borrowed pNext passed");
    return 0;
}
