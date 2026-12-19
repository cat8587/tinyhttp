%include "include/prelude.inc"

global _start, return
extern setup_socket, socket_accept, prepare_threads, find_free_thread, create_connection_thread

section .text
_start:
    call prepare_threads
    call setup_socket

main_loop:
    call socket_accept
    cmp ebx, 16
    jne .discard_connection
    mov r8, rax
    mov r9, rcx
    call find_free_thread
    call create_connection_thread
    jmp main_loop
.discard_connection:
    mov rax, SYS_close
    mov rdi, rcx
    syscall
    jmp main_loop

return:
    ret
