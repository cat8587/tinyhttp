%include "include/prelude.inc"

global setup_signal_handlers
extern server_shut_down

section .text
setup_signal_handlers:
    mov QWORD [sigaction.handler], sigint_handler
    mov rax, SYS_rt_sigaction
    mov rdi, SIGINT
    mov rsi, sigaction
    mov rdx, 0
    mov r10, 8
    syscall
    cmp rax, 0
    jl  .failed
    mov rax, 1
    ret
.failed:
    mov rax, 0
    ret

sigint_handler:
    mov BYTE [server_shut_down], 1
    ret

sig_restorer:
    mov rax, SYS_rt_sigreturn
    syscall

section .data
sigaction:
.handler:
    dq 0
    dq SA_RESTORER
    dq sig_restorer
    dq 0
