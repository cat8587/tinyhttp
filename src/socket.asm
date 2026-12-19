%include "include/prelude.inc"
%include "include/tls_layout.inc"

global setup_socket, socket_accept, socket_fd, close_connection, force_shutdown_connection
extern error_failed_to_create_socket, error_failed_to_bind_address, error_couldnt_listen, error_failed_to_accept_connection

section .text
setup_socket:
    mov rax, SYS_socket
    mov rdi, AF_INET
    mov rsi, SOCK_STREAM
    mov rdx, 0
    syscall

    cmp rax, 0
    jl error_failed_to_create_socket

    mov QWORD [socket_fd], rax

    mov rdi, rax
    mov rax, SYS_bind
    mov rsi, default_address
    mov rdx, default_address_len
    syscall

    cmp rax, 0
    jl error_failed_to_bind_address

    mov rax, SYS_listen
    mov rdi, [socket_fd]
    mov rsi, MAX_PENDING_CONNECTIONS
    syscall

    cmp rax, 0
    jl error_couldnt_listen
    ret

socket_accept:
    mov DWORD [receiver_address_klen], receiver_address_len
    mov rax, SYS_accept
    mov rdi, [socket_fd]
    mov rsi, receiver_address
    mov rdx, receiver_address_klen
    syscall
    cmp rax, -EINTR
    je .interrupted
    cmp rax, 0
    jl error_failed_to_accept_connection
    mov rcx, rax
    mov rax, receiver_address
    mov ebx, [receiver_address_klen]
    mov rdx, 0
    ret
.interrupted:
    mov rdx, 1
    ret

close_connection:
    mov eax, [r15 + TLS_TNUMBER_OFFS]
    shl eax, 2
    mov DWORD [socket_fds + eax], -1
    mov rax, SYS_close
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    syscall
    ret

force_shutdown_connection:
    mov rax, SYS_shutdown
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    mov rsi, SHUT_RDWR
    syscall
    call close_connection
    ret

section .data
socket_fd: dq -1

default_address:
dw AF_INET
dw 0x421F ; 8002
db 127, 0, 0, 1
dq 0
default_address_len equ $ - default_address
socket_fds: times MAX_RESPONSE_THREADS dd -1

section .bss
receiver_address: resq 2
receiver_address_len equ $ - receiver_address
receiver_address_klen: resd 1
