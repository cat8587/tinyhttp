%include "include/prelude.inc"

%macro declare_error 2
section .text
global error_%1
error_%1:
    mov rax, SYS_write
    mov rdi, STDERR
    mov rsi, %1
    mov rdx, %1_len
    syscall

    jmp error_exit

section .rodata
%1: db %2, 10
%1_len equ $ - %1
%endmacro

section .text
error_exit:
    mov rax, SYS_exit_group
    mov rdi, 1
    syscall

declare_error failed_to_create_socket, 'Failed to create socket'
declare_error failed_to_bind_address, 'Failed to bind socket address'
declare_error couldnt_listen, 'Failed to listen to incoming connections'
declare_error failed_to_accept_connection, 'Failed to accept an incoming connection'
declare_error oom, 'Out of memory! Oh no!!'
declare_error failed_to_start_thread, 'Failed to create child thread'
declare_error couldnt_setup_signals, 'Failed to setup signal handlers'
