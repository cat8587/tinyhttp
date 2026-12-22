%include "include/prelude.inc"
%include "include/tls_layout.inc"
%include "config/time.inc"
%include "config/socket.inc"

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
    mov rax, SYS_setsockopt
    mov rsi, SOL_SOCKET
    mov rdx, SO_REUSEADDR
    mov r10, so_reuseaddr
    mov r8, so_reuseaddr_len
    syscall

    cmp rax, 0
    jl error_failed_to_create_socket

    mov rax, SYS_bind
    mov rdi, [socket_fd]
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
    mov r9, rax
    call set_timeout
    cmp rax, 0
    jl  .failed_to_set_timeout
    mov rax, receiver_address
    mov ebx, [receiver_address_klen]
    mov rcx, r9
    mov rdx, 0
    ret
.interrupted:
    mov rdx, -2
    ret
.failed_to_set_timeout:
    mov rdx, -3
    ret

set_timeout:
    mov rax, SYS_setsockopt
    mov rdi, r9
    mov rsi, SOL_SOCKET
    mov rdx, SO_RCVTIMEO_NEW
    mov r10, socket_timeout
    mov r8, TIMESPEC_SIZE
    syscall
    cmp rax, 0
    jl  .failed
    mov rax, SYS_setsockopt
    mov rdi, r9
    mov rsi, SOL_SOCKET
    mov rdx, SO_SNDTIMEO_NEW
    mov r10, socket_timeout
    mov r8, TIMESPEC_SIZE
    syscall
    cmp rax, 0
    jl  .failed
    mov rax, 0
    ret
.failed:
    mov rax, SYS_shutdown
    mov rdi, r9
    mov rsi, SHUT_RDWR
    syscall
    mov rax, SYS_close
    mov rdi, r9
    syscall
    mov rax, -1
    ret

close_connection:
    mov eax, [r15 + TLS_TNUMBER_OFFS]
    shl eax, 2
    mov DWORD [socket_fds + rax], -1
    mov rax, SYS_close
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    syscall
    ret

force_shutdown_connection:
    mov rax, SYS_setsockopt
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    mov rsi, SOL_SOCKET
    mov rdx, SO_LINGER
    mov r10, socket_linger
    mov r8, LINGER_SIZE
    syscall
    mov rax, SYS_shutdown
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    mov rsi, SHUT_RDWR
    syscall
    call close_connection
    ret

section .data
socket_fd: dq -1
socket_fds: times MAX_RESPONSE_THREADS dd -1

section .rodata
default_address:
dw AF_INET
dw 0x401F ; 8000
db 127, 0, 0, 1
dq 0
default_address_len equ $ - default_address
so_reuseaddr: dd 1
so_reuseaddr_len equ $ - so_reuseaddr
socket_linger:
istruc linger
    at .onoff,  dd 1
    at .linger, dd 0
iend
socket_timeout:
istruc timespec
    at .t_seconds,     dq SOCKET_TIMEOUT_SECONDS
    at .t_nanoseconds, dq SOCKET_TIMEOUT_NANOSECONDS
iend

section .bss
receiver_address: resq 2
receiver_address_len equ $ - receiver_address
receiver_address_klen: resd 1
