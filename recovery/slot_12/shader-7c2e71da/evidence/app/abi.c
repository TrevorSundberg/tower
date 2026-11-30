#include "shader_module_c.h"
typedef uint32_t (*ShaderCreate)(VkDevice, const uint32_t *, size_t, VkShaderModule *, int32_t *);
_Static_assert(__builtin_types_compatible_p(ShaderCreate, __typeof__(&tower_vk_try_create_shader_module)), "shader entry ABI");
