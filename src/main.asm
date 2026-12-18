%include "include/prelude.inc"

global _start
section .text

_start:
    mov rax, SYS_exit
    mov rdi, 0
    syscall
