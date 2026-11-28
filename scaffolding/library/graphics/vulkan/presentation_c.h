#ifndef TOWER_VULKAN_PRESENTATION_C_H
#define TOWER_VULKAN_PRESENTATION_C_H

#include <vulkan/vulkan.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct TowerVkPresenter TowerVkPresenter;
enum TowerVkFrameStatus {
    TOWER_VK_PRESENTED = 0, TOWER_VK_RETRY = 1, TOWER_VK_SUSPENDED = 2, TOWER_VK_FAILED = 3
};

/* Select FIFO with vsync or IMMEDIATE without it. On refusal leave chosen untouched. */
VkBool32 tower_vk_choose_present_mode_v1(const VkPresentModeKHR *modes, uint32_t count,
    VkBool32 vsync, VkPresentModeKHR *chosen);

/* Borrow the live presenting queue, swapchain, acquired index and its selected binary semaphore. */
VkResult tower_vk_present_wait_one_v1(VkQueue queue, VkSwapchainKHR chain, uint32_t index, VkSemaphore ready);

/* Optional. Borrows names for this call. The caller owns the Vulkan 1.3 instance
 * and destroys it with vkDestroyInstance(instance, NULL). NULL signals failure. */
VkInstance tower_vk_create_present_instance_v1(const char *const *extensions, uint32_t count);

/* Supply a surface from this instance and the same Vulkan loader. Keep both
 * live through detach. Retire and destroy any previous swapchain first.
 * Tower creates a logical device on the enumerated adapter. NULL signals failure. */
TowerVkPresenter *tower_vk_attach_surface_v1(VkInstance instance, VkSurfaceKHR surface, uint32_t adapter);

/* Serialize all presenter calls. Supply physical drawable pixels (zero on
 * minimize), an equality token for the current display, a supported VkPresentModeKHR
 * and float32 RGBA. TOWER_VK_FAILED requires detach. */
uint32_t tower_vk_present_clear_v1(TowerVkPresenter *owner, uint32_t width, uint32_t height,
    uint32_t display_token, VkPresentModeKHR mode, const VkClearColorValue *color);

/* Consumes the presenter even on device loss. Returns 1 on clean retirement. */
uint32_t tower_vk_detach_surface_v1(TowerVkPresenter *owner);

#ifdef __cplusplus
}
#endif
#endif
