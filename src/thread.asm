%include "include/prelude.inc"
%include "include/tls_layout.inc"
%include "config/time.inc"
%include "config/socket.inc"

global prepare_threads, thread_exit, find_free_thread, create_connection_thread
extern error_oom, return, error_failed_to_start_thread, connection_thread_main, force_shutdown_connection, server_shut_down

section .text
prepare_threads:
    mov rax, SYS_mmap
    mov rdi, 0
    mov rsi, MAX_RESPONSE_THREADS * (CHILD_STACK_SIZE + TLS_SIZE)
    mov rdx, PROT_READ | PROT_WRITE
    mov r10, MAP_ANONYMOUS | MAP_PRIVATE
    mov r8,  -1
    mov r9,  0
    syscall

    cmp rax, 0
    jl error_oom
    mov QWORD [thread_stacks], rax
    add rax, MAX_RESPONSE_THREADS * CHILD_STACK_SIZE
    mov QWORD [thread_tlss], rax
    ret

find_free_thread:
    mov r14, 0
.loop:
    cmp BYTE [thread_maybe_alive + r14], 0
    je .found
    inc r14
    cmp r14, MAX_RESPONSE_THREADS
    jae .not_found
    jmp .loop
.not_found:
    call kernel_pause
    cmp BYTE [server_shut_down], 0
    jne .failed
    jmp find_free_thread
.found:
    mov rax, 0
    ret
.failed:
    mov rax, -2
    ret

%if TLS_SIZE < (TLS_INITIAL_OFFS + TLS_INITIAL_SIZE)
    %error "TLS too small"
%endif

initialize_tls:
    mov rax, [r8]
    mov QWORD [r15 + TLS_ADDRESS_OFFS], rax
    mov rax, [r8 + 8]
    mov QWORD [r15 + TLS_ADDRESS_OFFS + 8], rax
    mov DWORD [r15 + TLS_TNUMBER_OFFS], r14d
    mov DWORD [r15 + TLS_SOCKTFD_OFFS], r9d
    ret

; Arguments:
;   r8  -> received address
;   r9  -> socket fd
;   r14 -> thread number
create_connection_thread:
    mov rax, r14
    inc rax
    mov rcx, CHILD_STACK_SIZE
    mul rcx
    add rax, [thread_stacks]
    sub rax, 8
    mov rsi, rax
    mov rax, r14
    mov rcx, TLS_SIZE
    mul rcx
    add rax, [thread_tlss]
    mov r15, rax
    call initialize_tls

    mov rdi,  CLONE_FS | CLONE_FILES | CLONE_IO | CLONE_THREAD | CLONE_VM | CLONE_SIGHAND
    mov rdx, 0
    mov r10, 0
    mov r8,  0
    mov BYTE [thread_maybe_alive + r14], 1
    mov rax, SYS_clone
    syscall

    cmp rax, -EINTR
    je .interrupted
    cmp rax, 0
    jl .failed_to_start_thread
    je .child
    ret
.failed_to_start_thread:
    mov BYTE [thread_maybe_alive + r14], 0
    jmp error_failed_to_start_thread
.interrupted:
    call force_shutdown_connection
    ret
.child:
    push r14
    mov rax, 0
    mov rbx, 0
    mov rcx, 0
    mov rdx, 0
    mov rsi, 0
    mov rdi, 0
    mov r8,  0
    mov r9,  0
    mov r10, 0
    mov r11, 0
    mov r12, 0
    mov r13, 0
    mov r14, 0
    ; r15: thread local storage
    call connection_thread_main
    pop r14
    jmp thread_exit

thread_exit:
    mov BYTE [thread_maybe_alive + r14], 0
    mov rax, SYS_exit
    mov rdi, 0
    syscall

kernel_pause:
    mov rax, SYS_nanosleep
    mov rdi, sleep_delay
    mov rsi, 0
    syscall
    ret

section .bss
thread_stacks: resq 1
thread_tlss: resq 1
thread_maybe_alive: resb MAX_RESPONSE_THREADS

section .rodata
sleep_delay:
istruc timespec
    at .t_seconds,     dq PAUSE_SECONDS
    at .t_nanoseconds, dq PAUSE_NANOSECONDS
iend
