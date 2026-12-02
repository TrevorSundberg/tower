#ifndef SHADER_FILE
#define SHADER_FILE "selected.spv"
#endif
#ifndef SHADER_ACCESSOR
#define SHADER_ACCESSOR linked_mix_bytes
#endif
// The selected compute stage is an opaque payload in the host ELF.
.section .tower.spirv,"a",@progbits
.balign 4
.type mix_payload,@object
mix_payload:
.incbin SHADER_FILE
.Lend:
.size mix_payload, .Lend-mix_payload

// Linux x86-64 ABI: return the borrowed address and write its byte count.
.text
.globl SHADER_ACCESSOR
.hidden SHADER_ACCESSOR
.type SHADER_ACCESSOR,@function
SHADER_ACCESSOR:
    movabsq $(.Lend-mix_payload), %rax
    movq %rax, (%rdi)
    leaq mix_payload(%rip), %rax
    ret
.size SHADER_ACCESSOR, .-SHADER_ACCESSOR

.section .note.GNU-stack,"",@progbits
