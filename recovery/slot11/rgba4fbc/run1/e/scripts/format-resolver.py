# GDB interface to the host loader and the functions returned by the ICD resolver.
# Return breakpoints discriminate native threads and stack frames, including nested calls.
import gdb

functions = {"vkEnumeratePhysicalDevices", "vkGetPhysicalDeviceProperties",
             "vkGetPhysicalDeviceProperties2", "vkGetPhysicalDeviceProperties2KHR",
             "vkCreateDevice", "vkCreateInstance", "vkDestroyInstance"}
functions.update("vkGetPhysicalDevice"+base+suffix for base in ("QueueFamilyProperties","MemoryProperties") for suffix in ("","2","2KHR"))
functions.update(("vkGetPhysicalDeviceImageFormatProperties","vkGetPhysicalDeviceImageFormatProperties2","vkGetPhysicalDeviceImageFormatProperties2KHR","vkGetPhysicalDeviceFeatures2"))
entries = {}
returns = {}

def reg(name):
    return int(gdb.parse_and_eval("(unsigned long)$" + name))

def data(p, size):
    return bytes(gdb.selected_inferior().read_memory(p, size))

def uint(p, size):
    return int.from_bytes(data(p, size), "little")

def string(p, size):
    return data(p, size).split(b"\0", 1)[0].decode("ascii", "backslashreplace")

def core(p):
    return ("api=%u driverVersion=%u vendor=%u device=%u type=%u name=%s "
            "maxDrawIndirectCount=%u maxStorageBufferRange=%u" %
            (uint(p,4), uint(p+4,4), uint(p+8,4), uint(p+12,4), uint(p+16,4),
             string(p+20,256), uint(p+560,4), uint(p+324,4)))

def properties(p):
    fields = []
    for _ in range(64):
        if not p:
            return " ".join(fields)
        tag, nxt = uint(p,4), uint(p+8,8)
        fields.append("%#x:%u->%#x" % (p,tag,nxt))
        if tag == 1000196000:
            fields.append("driverID=%u name=%s info=%s conformance=%s" %
                          (uint(p+16,4),string(p+20,256),string(p+276,256),data(p+532,4).hex()))
        elif tag == 1000071004:
            fields.append("deviceUUID=%s driverUUID=%s LUID=%s nodeMask=%u valid=%u" %
                          (data(p+16,16).hex(), data(p+32,16).hex(),
                           data(p+48,8).hex(),uint(p+56,4),uint(p+60,4)))
        p = nxt
    raise ValueError("unterminated native chain")

class ReturnSite(gdb.Breakpoint):
    def __init__(self, pc):
        super().__init__("*%#x" % pc, internal=True)
        self.frames = {}

    def stop(self):
        key = (gdb.selected_thread().ptid, reg("rsp"))
        for fn in reversed(self.frames.pop(key, [])):
            fn()
        return False

def after_call(fn):
    sp = reg("rsp")
    pc = uint(sp,8)
    if pc not in returns:
        returns[pc] = ReturnSite(pc)
    returns[pc].frames.setdefault((gdb.selected_thread().ptid, sp+8), []).append(fn)

class Api(gdb.Breakpoint):
    def __init__(self, pc, domain, name):
        super().__init__("*%#x" % pc, internal=True)
        self.prefix = "%s %s" % (domain, name)
        self.name = name

    def stop(self):
        a, b, c, d = [reg(n) for n in ("rdi","rsi","rdx","rcx")]
        name = self.name
        prefix = self.prefix
        print("NENTER %s pc=%#x return=%#x owner=%#x b=%#x c=%#x" %
              (prefix,reg("rip"),uint(reg("rsp"),8),a,b,c))
        family_entry(prefix,name,a,b,c,d)
        format_entry(prefix,name,a,b,c,d)
        if name == "vkEnumeratePhysicalDevices":
            print("NCAP %s slot=%#x incoming=%u list=%#x" % (prefix,b,uint(b,4),c))
            def finished():
                count = uint(b,4)
                first = uint(c,8) if count and c else 0
                print("NENUM %s owner=%#x result=%d slot=%#x count=%u list=%#x first=%#x" %
                      (prefix,a,int(gdb.parse_and_eval("(int)$eax")),b,count,c,first))
            after_call(finished)
        elif name == "vkGetPhysicalDeviceProperties":
            after_call(lambda: print("NCORE %s owner=%#x out=%#x %s" % (prefix,a,b,core(b))))
        elif name in ("vkGetPhysicalDeviceProperties2","vkGetPhysicalDeviceProperties2KHR"):
            after_call(lambda: print("NCHAIN %s owner=%#x out=%#x %s %s" %
                                     (prefix,a,b,core(b+16),properties(b))))
        elif name in ("vkCreateInstance", "vkCreateDevice"):
            slot = c if name == "vkCreateInstance" else d
            after_call(lambda: print("NOWN %s result=%d value=%#x" %
                                     (prefix,int(gdb.parse_and_eval("(int)$eax")),uint(slot,8))))
        return False

def hook(pc, domain, name):
    if pc and pc not in entries:
        module = gdb.solib_name(pc) or ""
        if "libVkLayer_khronos" in module:
            domain = "validation"
        elif "libvulkan.so" in module:
            domain = "loader"
        elif "libnvidia" in module or "libGLX_nvidia" in module:
            domain = "icd"
        else:
            raise ValueError("unidentified native function " + module)
        entries[pc] = Api(pc, domain, name)
        print("NHOOK %s %s pc=%#x module=%s" % (domain,name,pc,gdb.solib_name(pc)))

class Resolver(gdb.Breakpoint):
    def __init__(self, symbol, domain):
        super().__init__(symbol, internal=True)
        self.domain = domain

    def stop(self):
        name = gdb.parse_and_eval("(char*)$rsi").string()
        if name in functions:
            after_call(lambda: hook(reg("rax"),self.domain,name))
        return False

for name in sorted(functions):
    try:
        pc = int(gdb.parse_and_eval("(unsigned long)&" + name))
    except gdb.error:
        continue
    if "libvulkan.so" in (gdb.solib_name(pc) or ""):
        hook(pc, "loader", name)
Resolver("vk_icdGetInstanceProcAddr","icd")
Resolver("vkGetInstanceProcAddr","loader")
# The debugger has just entered host vkCreateInstance when installing the hooks.
initial_instance_slot = reg("rdx")
after_call(lambda: print("NOWN loader vkCreateInstance result=%d value=%#x" %
                         (int(gdb.parse_and_eval("(int)$eax")),uint(initial_instance_slot,8))))
