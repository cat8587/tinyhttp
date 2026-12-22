%include "include/prelude.inc"

global setup_signal_handlers
extern server_shut_down

section .text
setup_signal_handlers:
    mov rax, SYS_rt_sigaction
    mov rdi, SIGINT
    mov rsi, sigaction
    mov rdx, 0
    mov r10, 8
    syscall
    cmp rax, 0
    jl  .failed
    mov rax, SYS_rt_sigaction
    mov rdi, SIGPIPE
    mov rsi, sigaction2
    mov rdx, 0
    mov r10, 8
    syscall
    cmp rax, 0
    jl  .failed
    mov rax, 0
    ret
.failed:
    mov rax, -2
    ret

sigint_handler:
    mov BYTE [server_shut_down], 1
    ret

sig_restorer:
    mov rax, SYS_rt_sigreturn
    syscall

section .rodata
sigaction:
    dq sigint_handler
    dq SA_RESTORER
    dq sig_restorer
    dq 0

sigaction2:
    dq 1
    dq SA_RESTORER
    dq sig_restorer
    dq 0
