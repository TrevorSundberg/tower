# GDB hooks on the two linked Tower runtime entries, limited to this PE.
import gdb

def machine(expr):
    return int(gdb.parse_and_eval("(unsigned long)(" + expr + ")"))

class HeapReturn(gdb.Breakpoint):
    def __init__(self, pc, sp, verb, pointer):
        super().__init__("*%#x" % pc, internal=True)
        self.sp, self.verb, self.pointer = sp + 8, verb, pointer
    def stop(self):
        if machine("$rsp") == self.sp:
            print("HEAP-RETURN %s ptr=%#x result=%#x" % (self.verb,self.pointer,machine("$rax")))
            self.enabled = False
        return False

class HeapEntry(gdb.Breakpoint):
    def __init__(self, expr, verb):
        super().__init__("*%#x" % machine(expr), internal=True)
        self.verb = verb
    def stop(self):
        arg, caller = machine("$rcx"), machine("*(long*)$rsp")
        print("HEAP %s arg=%#x width=%#x pc=%#x return=%#x" %
              (self.verb,arg,machine("$rdx"),machine("$rip"),caller))
        HeapReturn(caller,machine("$rsp"),self.verb,arg)
        return False

HeapEntry("$alloc","allocate")
HeapEntry("$freeptr","free")
