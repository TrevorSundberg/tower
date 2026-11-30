# Additional GDB hooks for resolving the device dispatch table in this trial.
queue_names = {"vkGetDeviceQueue", "vkQueueSubmit", "vkDestroyDevice"}
device_resolvers = {}

class QueueCall(gdb.Breakpoint):
    def __init__(self, pc, domain, name):
        super().__init__("*%#x" % pc, internal=True)
        self.domain, self.name = domain, name

    def stop(self):
        owner = reg("rdi")
        print("QCALL %s %s owner=%#x pc=%#x" % (self.domain,self.name,owner,reg("rip")))
        if self.name == "vkGetDeviceQueue":
            slot, family, index = reg("rcx"),reg("rsi") & 0xffffffff,reg("rdx") & 0xffffffff
            after_call(lambda: print("QRETURN %s device=%#x family=%u index=%u queue=%#x" %
                                     (self.domain,owner,family,index,uint(slot,8))))
        return False

def observe_queue(pc, name):
    module = gdb.solib_name(pc) or ""
    if not pc or pc in entries:
        return
    if "libVkLayer_khronos" in module:
        domain = "validation"
    elif "libvulkan.so" in module:
        domain = "loader"
    elif "libnvidia" in module or "libGLX_nvidia" in module:
        domain = "icd"
    else:
        return
    print("QHOOK %s %s pc=%#x module=%s" % (domain,name,pc,module))
    entries[pc] = QueueCall(pc,domain,name)

class DeviceResolver(gdb.Breakpoint):
    def stop(self):
        name = gdb.parse_and_eval("(char*)$rsi").string()
        if name in queue_names:
            after_call(lambda: observe_queue(reg("rax"),name))
        return False

def observe_resolver(pc):
    if pc and pc not in device_resolvers:
        device_resolvers[pc] = DeviceResolver("*%#x" % pc, internal=True)

class InstanceResolver(gdb.Breakpoint):
    def stop(self):
        name = gdb.parse_and_eval("(char*)$rsi").string()
        if name == "vkGetDeviceProcAddr":
            after_call(lambda: observe_resolver(reg("rax")))
        elif name in queue_names:
            after_call(lambda: observe_queue(reg("rax"),name))
        return False

InstanceResolver("vk_icdGetInstanceProcAddr",internal=True)
InstanceResolver("vkGetInstanceProcAddr",internal=True)
observe_resolver(int(gdb.parse_and_eval("(unsigned long)&vkGetDeviceProcAddr")))
for name in sorted(queue_names):
    observe_queue(int(gdb.parse_and_eval("(unsigned long)&" + name)),name)
