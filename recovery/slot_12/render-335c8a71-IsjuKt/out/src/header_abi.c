// Foreign boundary for the installed Vulkan C ABI. Stage selection, lifetime and
// teardown are in control.tower. Handles remain in a per-run native frame.
#include <vulkan/vulkan.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
typedef struct {
    VkInstance i; VkPhysicalDevice ph; VkDevice d; VkQueue q;
    VkDebugUtilsMessengerCreateInfoEXT debug; VkDebugUtilsMessengerEXT m;
    PFN_vkDestroyDebugUtilsMessengerEXT destroy;
    VkBuffer b; VkDeviceMemory mem; VkMemoryRequirements req;
    VkCommandPool p; VkCommandBuffer c; _Atomic unsigned messages;
} Frame;
Frame *frame(void) { setbuf(stdout, NULL); puts("entered control"); return calloc(1,sizeof(Frame)); }
unsigned count(Frame *f) { return atomic_load(&f->messages); }
void drop(Frame *f) { free(f); }
static VKAPI_ATTR VkBool32 VKAPI_CALL message(VkDebugUtilsMessageSeverityFlagBitsEXT severity,
        VkDebugUtilsMessageTypeFlagsEXT kind, const VkDebugUtilsMessengerCallbackDataEXT *data, void *user) {
    atomic_fetch_add(&((Frame*)user)->messages,1);
    printf("callback severity=%x kind=%x id=%s text=%s\n",severity,kind,data->pMessageIdName,data->pMessage);
    return VK_FALSE;
}
#define RETURN(expr,parent,obj) do { VkResult r=(expr); printf("%s result=%d owner=%p object=%p\n",#expr,r,(void*)(parent),r==VK_SUCCESS?(void*)(obj):NULL); return r; } while (0)
#define DONE(expr,parent,obj) do { void *logged_owner=(void*)(parent), *logged_handle=(void*)(obj); expr; printf("%s returned owner=%p object=%p\n",#expr,logged_owner,logged_handle); } while(0)
int instance(Frame *f, int enable) {
    VkApplicationInfo a={.sType=VK_STRUCTURE_TYPE_APPLICATION_INFO,.pApplicationName="header-control",.apiVersion=VK_API_VERSION_1_3};
    f->debug=(VkDebugUtilsMessengerCreateInfoEXT){.sType=VK_STRUCTURE_TYPE_DEBUG_UTILS_MESSENGER_CREATE_INFO_EXT,
        .messageSeverity=VK_DEBUG_UTILS_MESSAGE_SEVERITY_WARNING_BIT_EXT|VK_DEBUG_UTILS_MESSAGE_SEVERITY_ERROR_BIT_EXT,
        .messageType=7,.pfnUserCallback=message,.pUserData=f};
    VkValidationFeatureEnableEXT feature=VK_VALIDATION_FEATURE_ENABLE_SYNCHRONIZATION_VALIDATION_EXT;
    VkValidationFeaturesEXT features={.sType=VK_STRUCTURE_TYPE_VALIDATION_FEATURES_EXT,.pNext=&f->debug,
        .enabledValidationFeatureCount=1,.pEnabledValidationFeatures=&feature};
    const char *extensions[]={VK_EXT_DEBUG_UTILS_EXTENSION_NAME,VK_EXT_VALIDATION_FEATURES_EXTENSION_NAME};
    const char *layer="VK_LAYER_KHRONOS_validation";
    VkInstanceCreateInfo i={.sType=VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO,.pApplicationInfo=&a,
        .pNext=enable?(void*)&features:(void*)&f->debug,.enabledExtensionCount=enable?2:1,
        .ppEnabledExtensionNames=extensions,.enabledLayerCount=enable?1:0,.ppEnabledLayerNames=enable?&layer:NULL};
    RETURN(vkCreateInstance(&i,NULL,&f->i),NULL,f->i);
}
void destroy_instance(Frame *f) { DONE(vkDestroyInstance(f->i,NULL),NULL,f->i); }
int messenger(Frame *f) {
    PFN_vkCreateDebugUtilsMessengerEXT create=(PFN_vkCreateDebugUtilsMessengerEXT)vkGetInstanceProcAddr(f->i,"vkCreateDebugUtilsMessengerEXT");
    f->destroy=(PFN_vkDestroyDebugUtilsMessengerEXT)vkGetInstanceProcAddr(f->i,"vkDestroyDebugUtilsMessengerEXT");
    if (!f->destroy || !create) { puts("missing messenger entry"); return VK_ERROR_EXTENSION_NOT_PRESENT; }
    RETURN(create(f->i,&f->debug,NULL,&f->m),f->i,f->m);
}
void destroy_messenger(Frame *f) { DONE(f->destroy(f->i,f->m,NULL),f->i,f->m); }
int device(Frame *f) {
    uint32_t n=1; VkResult r=vkEnumeratePhysicalDevices(f->i,&n,&f->ph);
    printf("vkEnumeratePhysicalDevices result=%d count=%u\n",r,n);
    if (r || n!=1) return r?r:VK_ERROR_INITIALIZATION_FAILED;
    VkPhysicalDeviceProperties props; vkGetPhysicalDeviceProperties(f->ph,&props);
    printf("adapter=%s type=%u vendor=%x device=%x driver=%u api=%u\n",props.deviceName,props.deviceType,props.vendorID,props.deviceID,props.driverVersion,props.apiVersion);
    n=1; VkQueueFamilyProperties q; vkGetPhysicalDeviceQueueFamilyProperties(f->ph,&n,&q);
    if (props.apiVersion<VK_API_VERSION_1_3 || !n || !q.queueCount || !(q.queueFlags&VK_QUEUE_GRAPHICS_BIT)) { puts("required 1.3 graphics family 0 unavailable"); return VK_ERROR_INITIALIZATION_FAILED; }
    float priority=1; VkDeviceQueueCreateInfo qi={.sType=VK_STRUCTURE_TYPE_DEVICE_QUEUE_CREATE_INFO,.queueCount=1,.pQueuePriorities=&priority};
    VkDeviceCreateInfo di={.sType=VK_STRUCTURE_TYPE_DEVICE_CREATE_INFO,.queueCreateInfoCount=1,.pQueueCreateInfos=&qi};
    RETURN(vkCreateDevice(f->ph,&di,NULL,&f->d),f->ph,f->d);
}
void get_queue(Frame *f) { vkGetDeviceQueue(f->d,0,0,&f->q); printf("queue=%p family/index=0/0\n",(void*)f->q); }
void destroy_device(Frame *f) { DONE(vkDestroyDevice(f->d,NULL),f->ph,f->d); }
int buffer(Frame *f) {
    VkBufferCreateInfo b={.sType=VK_STRUCTURE_TYPE_BUFFER_CREATE_INFO,.size=sizeof(uint32_t),.usage=VK_BUFFER_USAGE_TRANSFER_DST_BIT};
    RETURN(vkCreateBuffer(f->d,&b,NULL,&f->b),f->d,f->b);
}
void destroy_buffer(Frame *f) { DONE(vkDestroyBuffer(f->d,f->b,NULL),f->d,f->b); }
int memory(Frame *f) {
    vkGetBufferMemoryRequirements(f->d,f->b,&f->req);
    if (!f->req.memoryTypeBits) return VK_ERROR_FEATURE_NOT_PRESENT;
    VkMemoryAllocateInfo a={.sType=VK_STRUCTURE_TYPE_MEMORY_ALLOCATE_INFO,.allocationSize=f->req.size,
        .memoryTypeIndex=__builtin_ctz(f->req.memoryTypeBits)};
    RETURN(vkAllocateMemory(f->d,&a,NULL,&f->mem),f->d,f->mem);
}
int bind_buffer(Frame *f) { RETURN(vkBindBufferMemory(f->d,f->b,f->mem,0),f->mem,f->b); }
void free_memory(Frame *f) { DONE(vkFreeMemory(f->d,f->mem,NULL),f->d,f->mem); }
int pool(Frame *f) {
    VkCommandPoolCreateInfo p={.sType=VK_STRUCTURE_TYPE_COMMAND_POOL_CREATE_INFO};
    RETURN(vkCreateCommandPool(f->d,&p,NULL,&f->p),f->d,f->p);
}
void destroy_pool(Frame *f) { DONE(vkDestroyCommandPool(f->d,f->p,NULL),f->d,f->p); }
int command(Frame *f) {
    VkCommandBufferAllocateInfo a={.sType=VK_STRUCTURE_TYPE_COMMAND_BUFFER_ALLOCATE_INFO,.commandPool=f->p,
        .level=VK_COMMAND_BUFFER_LEVEL_PRIMARY,.commandBufferCount=1};
    RETURN(vkAllocateCommandBuffers(f->d,&a,&f->c),f->p,f->c);
}
void free_command(Frame *f) { DONE(vkFreeCommandBuffers(f->d,f->p,1,&f->c),f->p,f->c); }
int reset_pool(Frame *f) { RETURN(vkResetCommandPool(f->d,f->p,0),f->d,f->p); }
int begin_record(Frame *f) {
    VkCommandBufferBeginInfo b={.sType=VK_STRUCTURE_TYPE_COMMAND_BUFFER_BEGIN_INFO};
    RETURN(vkBeginCommandBuffer(f->c,&b),f->p,f->c);
}
void control_fill(Frame *f,unsigned word) { DONE(vkCmdFillBuffer(f->c,f->b,0,sizeof(word),word),f->c,f->b); }
void barrier(Frame *f) {
    VkBufferMemoryBarrier b={.sType=VK_STRUCTURE_TYPE_BUFFER_MEMORY_BARRIER,.srcAccessMask=VK_ACCESS_TRANSFER_WRITE_BIT,
      .dstAccessMask=VK_ACCESS_TRANSFER_WRITE_BIT,.srcQueueFamilyIndex=VK_QUEUE_FAMILY_IGNORED,.dstQueueFamilyIndex=VK_QUEUE_FAMILY_IGNORED,
      .buffer=f->b,.size=VK_WHOLE_SIZE};
    DONE(vkCmdPipelineBarrier(f->c,VK_PIPELINE_STAGE_TRANSFER_BIT,VK_PIPELINE_STAGE_TRANSFER_BIT,0,0,NULL,1,&b,0,NULL),f->c,f->b);
}
int end_record(Frame *f) { RETURN(vkEndCommandBuffer(f->c),f->p,f->c); }
