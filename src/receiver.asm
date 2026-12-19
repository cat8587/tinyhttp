%include "include/prelude.inc"
%include "include/tls_layout.inc"

global connection_thread_main

connection_thread_main:
    mov r14, rsp
    call check_request_line
    call send_response
    jmp thread_finish

send_response:
    mov rax, SYS_write
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    mov rsi, response
    mov rdx, response_len
    syscall
    ret

thread_finish:
    mov rax, SYS_close
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    syscall
    mov rsp, r14
    ret

find_crlf:
    mov rcx, 0
.loop:
    cmp rcx, rbx
    jae .not_found
    cmp BYTE [rsi + rcx], 13
    je .cr
    inc rcx
    jmp .loop
.cr:
    inc rcx
    cmp rcx, rbx
    jae .not_found
    cmp BYTE [rsi + rcx], 10
    je .found
    jmp .loop
.found:
    dec rcx
    mov rax, 1
    ret
.not_found:
    mov rax, 0
    ret

check_get_http1_1:
    cmp r9, prefix_get_len + suffix_http1_1_len
    jl .not_valid
    mov rcx, 0
.loop_1:
    cmp rcx, r9
    jae .not_valid
    cmp rcx, prefix_get_len
    jae .check_suffix
    mov al, [rsi + rcx]
    cmp BYTE [prefix_get + rcx], al
    jne .not_valid
    inc rcx
    jmp .loop_1
.check_suffix:
    mov rcx, r9
    dec rcx
    mov rbx, suffix_http1_1_len
    dec rbx
.loop_2:
    cmp rcx, prefix_get_len
    jb  .not_valid
    cmp rbx, 0
    je  .valid
    mov al, [rsi + rcx]
    cmp BYTE [suffix_http1_1 + rbx], al
    jne .not_valid
    dec rcx
    dec rbx
    jmp .loop_2
.valid:
    mov rax, 1
    ret
.not_valid:
    mov rax, 0
    ret

check_request_line:
    mov r8, 0
.loop:
    mov rdx, TLS_DBUFFER_SIZE
    sub rdx, r8
    cmp rdx, 0
    jle thread_finish
    mov rax, SYS_read
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    lea rsi, [r15 + TLS_DBUFFER_OFFS]
    add rsi, r8
    syscall
    mov rbx, rax
    cmp rbx, 0
    jle thread_finish
    sub rsi, r8
    add rbx, r8
    call find_crlf
    cmp rax, 1
    je .found_crlf
    add r8, rbx
    jmp .loop
.found_crlf:
    mov r9, rcx
    call check_get_http1_1
    cmp rax, 1
    jne thread_finish
    ret

section .rodata
prefix_get: db 'GET /'
prefix_get_len equ $ - prefix_get
suffix_http1_1: db ' HTTP/1.1'
suffix_http1_1_len equ $ - suffix_http1_1
response: db 'HTTP/1.1 200 OK', 13, 10, 'Content-Type: text/html; charset=utf-8', 13, 10, 'Content-Length: 6', 13, 10, 'Connection: close', 13, 10, 13, 10, 'Hello!'
response_len equ $ - response
