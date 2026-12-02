// The selected Arm object is an opaque payload in the host ELF.
.section .tower.aarch64,"a",@progbits
.type compiled_object_payload,@object
compiled_object_payload:
.incbin "transformed.o"
.Lend:
.size compiled_object_payload, .Lend-compiled_object_payload

// Linux x86-64 ABI: return the borrowed address and write its byte count.
.text
.globl compiled_object_bytes
.hidden compiled_object_bytes
.type compiled_object_bytes,@function
compiled_object_bytes:
    movabsq $(.Lend-compiled_object_payload), %rax
    movq %rax, (%rdi)
    leaq compiled_object_payload(%rip), %rax
    ret
.size compiled_object_bytes, .-compiled_object_bytes

.section .note.GNU-stack,"",@progbits
