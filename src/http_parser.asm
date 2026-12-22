%include "include/prelude.inc"
%include "include/tls_layout.inc"
%include "config/time.inc"

global check_request_line, read_full_headers

; Clobbers: rcx
; Returns: rax (status code)
find_crlf:
    mov rcx, 0
    cmp rbx, 0
    je  .too_short
    dec rbx
.loop:
    cmp rcx, rbx
    jae .not_found
    cmp WORD [rsi + rcx], 0x0a0d
    je .found
    inc rcx
    jmp .loop
.found:
    cmp rcx, 0
    je .not_found
    inc rbx
    mov rax, 0
    ret
.not_found:
    inc rbx
.too_short:
    mov rax, -2
    ret

; Clobbers: rcx
; Returns: rax (status code)
find_crlfcrlf:
    mov rcx, 0
    cmp rbx, 3
    jb .too_short
    sub rbx, 3
.loop:
    cmp rcx, rbx
    jae .not_found
    cmp DWORD [rsi + rcx], 0x0a0d0a0d
    je .found
    inc rcx
    jmp .loop
.found:
    add rbx, 3
    mov rax, 0
    ret
.not_found:
    add rbx, 3
.too_short:
    mov rax, -1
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
    cmp rbx, 0
    je .valid
    dec rbx
    jmp .loop_2
.valid:
    mov rax, 0
    ret
.not_valid:
    mov rax, -2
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
;    -> r8: total read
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
    jge .found_crlf
    jmp .loop
.found_crlf:
    mov r9, rcx
    call check_get_http1_1
    cmp rax, 0
    jge .return_path
    mov QWORD [r15 + TLS_READCNT_OFFS], r10
    mov rax, -3
    ret
.return_path:
    mov rdi, r8
    sub rdi, r9
    sub rdi, 2
    lea rbx, [rsi + path_prefix_len]
    mov rcx, r9
    cmp rcx, (path_prefix_len + path_suffix_len)
    jb  .invalid
    sub rcx, (path_prefix_len + path_suffix_len)
    lea rsi, [rsi + r9 + 2]
    mov QWORD [r15 + TLS_READCNT_OFFS], r10
    mov rax, 0
    ret
.invalid:
    mov rax, -2
    mov QWORD [r15 + TLS_READCNT_OFFS], r10
    ret

; Clobbers: rax, rbx, rcx, rdx, rdi, rsi, r8, r10, r11
read_full_headers:
    mov r10, [r15 + TLS_READCNT_OFFS]
    lea r8, [r15 + TLS_DBUFFER_OFFS]
.loop:
    cmp r10, MAX_REQUEST_READS
    jae .tooslow
    mov rsi, r8
    call find_crlfcrlf
    cmp rax, 0
    jge .found
    cmp rbx, 3
    jb  .read
    sub rbx, 3
    lea rsi, [r15 + TLS_WBUFFER_OFFS]
    mov eax, [r8 + rbx]
    mov DWORD [rsi], eax
.read:
    mov rax, SYS_read
    mov edi, [r15 + TLS_SOCKTFD_OFFS]
    add rsi, 3
    mov rdx, TLS_WBUFFER_SIZE
    sub rdx, 3
    syscall
    cmp rax, 0
    jl .error
    inc r10
    mov rbx, rax
    add rbx, 3
    sub rsi, 3
    lea r8, [r15 + TLS_WBUFFER_OFFS]
    jmp .loop
.tooslow:
    mov rax, -2
    ret
.error:
    mov rax, -1
    ret
.found:
    mov rax, 0
    ret

section .rodata
prefix_get: db 'GET /'
prefix_get_len equ $ - prefix_get
suffix_http1_1: db ' HTTP/1.1'
suffix_http1_1_len equ $ - suffix_http1_1
path_prefix_len equ prefix_get_len - 1
path_suffix_len equ suffix_http1_1_len
