%include "include/prelude.inc"
%include "include/tls_layout.inc"

global connection_thread_main
extern force_shutdown_connection, check_request_line, close_connection, decode_check_path, open_target, check_target, close_target

connection_thread_main:
    call check_request_line
    cmp rax, 0
    je  .invalid
    mov rsi, rbx
    mov rdx, rcx
    call decode_check_path
    cmp rax, 0
    jl  .invalid
    mov rsi, rdi
    call open_target
    cmp rax, 0
    jl  .invalid
    call check_target
    cmp rax, 0
    jg  .close_invalid
    jl  .invalid
    mov r9, response_prefix
    mov r10, response_prefix_len
    call send_response
    cmp rax, 0
    jl  .failed_to_send
    call format_file_size
    call send_response
    cmp rax, 0
    jl  .failed_to_send
    mov r9, response_suffix
    mov r10, response_suffix_len
    call send_response
    cmp rax, 0
    jl  .failed_to_send
    call send_target
    cmp rax, 0
    jl  .failed_to_send
    call close_target
    call close_connection
    ret
.close_invalid:
    call close_target
.invalid:
    mov r9, response_error
    mov r10, response_error_len
    call send_response
    call thread_finish_error
    ret
.failed_to_send:
    call close_target
    call thread_finish_error
    ret

send_target:
.loop:
    mov rax, SYS_read
    mov edi, [r15 + TLS_REQFILE_OFFS]
    lea rsi, [r15 + TLS_FBUFFER_OFFS]
    mov rdx, TLS_FBUFFER_SIZE
    syscall
    cmp rax, 0
    je  .done
    jl  .error
    mov r9, rsi
    mov r10, rax
    call send_response
    cmp rax, 0
    jl .error
    jmp .loop
.done:
    mov rax, 0
    ret
.error:
    mov rax, -2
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
    mov rax, 0
    ret
.error:
    mov rax, -2
    ret
.send_more:
    add r8, rax
    jmp .loop

thread_finish_error:
    call force_shutdown_connection
    ret

format_file_size:
    mov rax, [r15 + TLS_STATBUF_OFFS + stat.size]
    lea rdi, [r15 + TLS_NBUFFER_OFFS]
    mov r10, 2
    mov rcx, 21
    mov BYTE [rdi + rcx], 10
    dec rcx
    mov BYTE [rdi + rcx], 13
    mov rbx, 10
.loop:
    dec rcx
    inc r10
    mov rdx, 0
    div rbx
    add dl, '0'
    mov [rdi + rcx], dl
    cmp rax, 0
    ja  .loop
    lea r9, [rdi + rcx]
    ret

section .rodata
response_prefix: db 'HTTP/1.1 200 OK', 13, 10, 'Content-Length: '
response_prefix_len equ $ - response_prefix
response_suffix: db 'Connection: close', 13, 10, 13, 10
response_suffix_len equ $ - response_suffix
response_error: db 'HTTP/1.1 400 Invalid Request', 13, 10, 'Content-Type: text/plain; charset=utf-8', 13, 10, 'Content-Length: 16', 13, 10, 'Connection: close', 13, 10, 13, 10, 'Invalid request', 10
response_error_len equ $ - response_error
