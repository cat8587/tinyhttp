%include "include/prelude.inc"
%include "include/tls_layout.inc"

global connection_thread_main
extern force_shutdown_connection, check_request_line, close_connection

connection_thread_main:
    call check_request_line
    cmp rax, 0
    je  .invalid
    mov r9, response
    mov r10, response_len
    call send_response
    cmp rax, 0
    je .failed_to_send
    call close_connection
    ret
.invalid:
    mov r9, response_error
    mov r10, response_error_len
    call send_response
    call thread_finish_error
    ret
.failed_to_send:
    call thread_finish_error
    ret

send_response:
    mov r8, 0
.loop:
    mov rax, SYS_write
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    lea rsi, [r9 + r8]
    mov rdx, r10
    sub rdx, r8
    syscall
    cmp rax, 0
    jle .error
    cmp rax, rdx
    jl .send_more
    mov rax, 1
    ret
.error:
    mov rax, 0
    ret
.send_more:
    add r8, rax
    jmp .loop

thread_finish_error:
    call force_shutdown_connection
    ret

section .rodata
response: db 'HTTP/1.1 200 OK', 13, 10, 'Content-Type: text/html; charset=utf-8', 13, 10, 'Content-Length: 6', 13, 10, 'Connection: close', 13, 10, 13, 10, 'Hello!'
response_len equ $ - response
response_error: db 'HTTP/1.1 400 Invalid Request', 13, 10, 'Content-Type: text/plain; charset=utf-8', 13, 10, 'Content-Length: 16', 13, 10, 'Connection: close', 13, 10, 13, 10, 'Invalid request', 10
response_error_len equ $ - response_error
