%include "include/prelude.inc"

global _start, return, server_shut_down
extern setup_socket, socket_accept, prepare_threads, find_free_thread, create_connection_thread, error_couldnt_setup_signals, setup_signal_handlers
extern socket_fd

section .text
_start:
    call setup_signal_handlers
    cmp rax, 0
    je error_couldnt_setup_signals
    call prepare_threads
    call setup_socket
    jmp main_loop

main_loop:
    call socket_accept
    cmp rdx, 1
    je .restart
    cmp ebx, 16
    jne .discard_connection
    mov r8, rax
    mov r9, rcx
    call find_free_thread
    call create_connection_thread
.restart:
    cmp BYTE [server_shut_down], 0
    je main_loop
    jmp server_exit
.discard_connection:
    mov rax, SYS_close
    mov rdi, rcx
    syscall
    cmp BYTE [server_shut_down], 0
    je main_loop
    jmp server_exit

return:
    ret

server_exit:
    mov rax, SYS_close
    mov rdi, [socket_fd]
    syscall
    mov rax, SYS_exit_group
    mov rdi, 0
    syscall

section .bss
server_shut_down: resb 1
