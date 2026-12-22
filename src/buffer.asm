%include "include/prelude.inc"
%include "include/tls_layout.inc"

global buffer_append, buffer_flush, buffer_init
extern send_response

section .text
buffer_init:
    mov QWORD [r15 + TLS_WBUFIDX_OFFS], 0
    ret

buffer_append:
    mov rsi, r9
    mov rdx, r10
    lea rdi, [r15 + TLS_WBUFFER_OFFS]
    cmp rdx, 0
    je  .done
    mov rax, TLS_WBUFFER_SIZE
    cmp rdx, rax
    jae .waytoobig
    mov rcx, [r15 + TLS_WBUFIDX_OFFS]
    add rdi, rcx
    sub rax, rcx
    cmp rdx, rax
    ja .flush_first
    mov rcx, 0
    cmp rdx, 7
    jbe .loop2
    sub rdx, 7
.loop:
    cmp rcx, rdx
    jae .begin_loop2
    mov rax, [rsi + rcx]
    mov QWORD [rdi + rcx], rax
    add rcx, 8
    jmp .loop
.begin_loop2:
    add rdx, 7
.loop2:
    cmp rcx, rdx
    jae .done
    mov al, [rsi + rcx]
    mov BYTE [rdi + rcx], al
    inc rcx
    jmp .loop2
.write_error:
    mov rax, -1
    ret
.done:
    add QWORD [r15 + TLS_WBUFIDX_OFFS], rdx
    mov rax, 0
    ret
.flush_first:
    push rsi
    push rdx
    call buffer_flush
    pop rdx
    pop rsi
    cmp rax, 0
    jl .write_error
    mov r9, rsi
    mov r10, rdx
    jmp buffer_append
.waytoobig:
    push rsi
    push rdx
    call buffer_flush
    pop rdx
    pop rsi
    cmp rax, 0
    jl .write_error
    mov r9, rsi
    mov r10, rdx
    call send_response
    cmp rax, 0
    jl .write_error
    mov rax, 0
    ret

buffer_flush:
    lea r9, [r15 + TLS_WBUFFER_OFFS]
    mov r10, [r15 + TLS_WBUFIDX_OFFS]
    cmp r10, 0
    je  .done
    call send_response
    cmp rax, 0
    jl  .error
.done:
    mov QWORD [r15 + TLS_WBUFIDX_OFFS], 0
    mov rax, 0
    ret
.error:
    mov rax, -1
    ret
