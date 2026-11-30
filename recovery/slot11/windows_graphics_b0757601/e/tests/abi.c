#include <stddef.h>
#include "frame_submit.h"
#include "shader_module_c.h"

typedef VkResult (*submit_fn)(VkQueue, const VkSubmitInfo *, VkFence);
typedef uint32_t (*create_fn)(VkDevice, const uint32_t *, size_t, VkShaderModule *, int32_t *);
_Static_assert(_Generic(&tower_vk_queue_submit_one_v1, submit_fn: 1, default: 0), "submit type");
_Static_assert(_Generic(&tower_vk_try_create_shader_module, create_fn: 1, default: 0), "create type");
_Static_assert(sizeof(VkResult) == 4 && (VkResult)-4 < 0, "signed VkResult");
_Static_assert(sizeof(VkFence) == 8 && sizeof(VkQueue) == 8, "handle sizes");
_Static_assert(sizeof(VkSubmitInfo) == 72 && _Alignof(VkSubmitInfo) == 8, "submit size/alignment");
#define FIELD(field, at) _Static_assert(offsetof(VkSubmitInfo, field) == at, #field)
FIELD(sType, 0);
FIELD(pNext, 8);
FIELD(waitSemaphoreCount, 16);
FIELD(pWaitSemaphores, 24);
FIELD(pWaitDstStageMask, 32);
FIELD(commandBufferCount, 40);
FIELD(pCommandBuffers, 48);
FIELD(signalSemaphoreCount, 56);
FIELD(pSignalSemaphores, 64);
