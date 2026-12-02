// One read-only COFF section per returned DXIL range. The section extent
// and the Windows x64 accessor length come from the same assembler labels.
.macro stage name, section
.section \section,"dr"
.p2align 2
.L\name:
.incbin "\name\().dxil"
.Lend\name:
.text
.globl linked_\name
linked_\name:
    movq $(.Lend\name-.L\name), (%rcx)
    leaq .L\name(%rip), %rax
    ret
.endm
stage vertex, .towerVS
stage fragment, .towerPS
