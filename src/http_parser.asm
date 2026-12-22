%include "include/prelude.inc"
%include "include/tls_layout.inc"
%include "config/time.inc"

global check_request_line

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
    mov al, [rsi + rcx]
    cmp BYTE [suffix_http1_1 + rbx], al
    jne .not_valid
    dec rcx
    dec rbx
    cmp rbx, 0
    jne .loop_2
.valid:
    mov rax, 1
    ret
.not_valid:
    mov rax, 0
    ret

; Arguments: none
; Clobbers rbx, rcx, rsi, rdi rdx, r8, r9, r10, r11
; Returns:
;  - rax: valid (bool)
;  - If valid:
;    -> rbx: path pointer
;    -> rcx: path length
;    -> rsi: header pointer
;    -> rdi: header length (only the data read)
check_request_line:
    mov r8, 0
    mov r10, 0
.loop:
    cmp r10, MAX_REQUEST_READS
    jae .invalid
    mov rdx, TLS_DBUFFER_SIZE
    sub rdx, r8
    cmp rdx, 0
    jle .invalid
    mov rax, SYS_read
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    lea rsi, [r15 + TLS_DBUFFER_OFFS]
    add rsi, r8
    syscall
    inc r10
    sub rsi, r8
    add r8, rax
    mov rbx, r8
    cmp rax, 0
    jle .invalid
    call find_crlf
    cmp rax, 0
    jne .found_crlf
    jmp .loop
.found_crlf:
    mov r9, rcx
    call check_get_http1_1
    cmp rax, 0
    jne .return_path
    ret
.return_path:
    mov rdi, r8
    sub rdi, r9
    sub rdi, 2
    lea rbx, [rsi + path_prefix_len]
    mov rcx, r9
    sub rcx, (path_prefix_len + path_suffix_len)
    lea rsi, [rsi + r9 + 2]
    ret
.invalid:
    mov rax, 0
    ret

section .rodata
prefix_get: db 'GET /'
prefix_get_len equ $ - prefix_get
suffix_http1_1: db ' HTTP/1.1'
suffix_http1_1_len equ $ - suffix_http1_1
path_prefix_len equ prefix_get_len - 1
path_suffix_len equ suffix_http1_1_len
