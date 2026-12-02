// The selected compute stage is an opaque payload in the host ELF.
.section .tower.spirv,"a",@progbits
.balign 4
.type mix_payload,@object
mix_payload:
.incbin "selected.spv"
.Lend:
.size mix_payload, .Lend-mix_payload

// Linux x86-64 ABI: return the borrowed address and write its byte count.
.text
.globl linked_mix_bytes
.hidden linked_mix_bytes
.type linked_mix_bytes,@function
linked_mix_bytes:
    movabsq $(.Lend-mix_payload), %rax
    movq %rax, (%rdi)
    leaq mix_payload(%rip), %rax
    ret
.size linked_mix_bytes, .-linked_mix_bytes

.section .note.GNU-stack,"",@progbits
