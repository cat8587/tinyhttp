%include "include/prelude.inc"
%include "include/tls_layout.inc"
%include "config/fs.inc"

global open_server_root, check_supports_openat2, decode_check_path, open_target, check_target, close_target
extern error_inaccessible_root, error_nonexistent_root, error_nondir_root, error_symlink_loop_root, error_failed_to_open_root, error_openat2_not_supported

%if TLS_DBUFFER_SIZE > PATH_MAX
    %error "ERROR: Path buffer too large"
%endif

section .text
open_server_root:
    mov rax, SYS_open
    mov rdi, server_root
    mov rsi, O_RDONLY | O_DIRECTORY
    mov rdx, 0
    syscall
    cmp rax, -EPERM
    je  error_inaccessible_root
    cmp rax, -EACCESS
    je  error_inaccessible_root
    cmp rax, -ENOENT
    je  error_nonexistent_root
    cmp rax, -ENOTDIR
    je  error_nondir_root
    cmp rax, -ELOOP
    je  error_symlink_loop_root
    cmp rax, 0
    jl  error_failed_to_open_root
    mov DWORD [server_root_fd], eax
    ret

check_supports_openat2:
    mov rax, SYS_openat2
    mov rdi, -1
    mov rsi, 0
    mov rdx, 0
    mov r10, 0
    syscall
    cmp rax, -EINVAL
    jne error_openat2_not_supported
    ret

; Assumes path starts with a /
; Arguments:
;   - rsi: path pointer
;   - rdx: path length
; Returns:
;   - rax: 0 -> valid, -1 -> invalid character, -2 -> too long, -3 -> path traversal
;   - If rax = 0:
;      -> rdi: parsed path pointer
;      -> r8: parsed path length
decode_check_path:
    mov rcx, 0
    mov r8, 0
    lea rdi, [r15 + TLS_DBUFFER_OFFS]
    cmp rdx, 3 * (TLS_DBUFFER_SIZE - server_root_len - 1)
    jae .too_long
.loop:
    cmp rdx, 0
    jbe .maybe_valid
    cmp r8, (TLS_DBUFFER_SIZE - server_root_len - 1)
    jae .too_long
    mov al, [rsi + rcx]
    cmp al, 32
    jbe .invalid
    cmp al, 127
    jae .invalid
    cmp al, '%'
    je  .percent
    cmp al, '/'
    je  .slash
.write_char:
    mov BYTE [rdi + r8], al
    inc rcx
    inc r8
    dec rdx
    jmp .loop
.slash:
    cmp r8, 1
    jb  .write_char
    dec r8
    cmp BYTE [rdi + r8], '/'
    je  .write_char
    cmp r8, 2
    jb  .too_small_for_escape
    sub r8, 2
    cmp WORD [rdi + r8 + 1], 0x2e2e
    jne .no_path_escape
    cmp BYTE [rdi + r8], 0x2f
    je  .path_escape
.no_path_escape:
    add r8, 3
    jmp .write_char
.too_small_for_escape:
    inc r8
    jmp .write_char
.percent:
    cmp rdx, 3
    jb  .write_char
    mov bx, [rsi + rcx + 1]
    cmp bh, '0'
    jb  .write_char
    cmp bh, '9'
    ja  .hex_bh
    sub bh, '0'
.bh:
    cmp bl, '0'
    jb  .write_char
    cmp bl, '9'
    ja  .hex_bl
    sub bl, '0'
.bl:
    shl bl, 4
    add bl, bh
    mov al, bl
    add rcx, 2
    sub rdx, 2
    cmp bl, 0
    je  .invalid
    cmp bl, '/'
    je  .slash
    jmp .write_char
.hex_bh:
    cmp bh, 'A'
    jb  .write_char
    cmp bh, 'F'
    ja  .hex_bh_2
    sub bh, 55
    jmp .bh
.hex_bh_2:
    cmp bh, 'a'
    jb  .write_char
    cmp bh, 'f'
    ja  .write_char
    sub bh, 87
    jmp .bh
.hex_bl:
    cmp bl, 'A'
    jb  .write_char
    cmp bl, 'F'
    ja  .hex_bl_2
    sub bl, 55
    jmp .bl
.hex_bl_2:
    cmp bl, 'a'
    jb  .write_char
    cmp bl, 'f'
    ja  .write_char
    sub bl, 87
    jmp .bl
.check_escape:
    cmp r8, 3
    jb  .valid
    sub r8, 3
    cmp WORD [rdi + r8], 0x2e2f
    je  .path_escape
    add r8, 3
    jmp .valid
.path_escape:
    mov rax, -3
    ret
.too_long:
    mov rax, -2
    ret
.invalid:
    mov rax, -1
    ret
.maybe_valid:
    cmp al, '.'
    je  .check_escape
.valid:
    mov rax, 0
    mov BYTE [rdi + r8], 0
    ret

%if ALLOW_EXTERNAL_SYMLINKS = 0
%assign OPENAT2_RESOLVE RESOLVE_BENEATH | RESOLVE_NO_MAGICLINKS
%else
%assign OPENAT2_RESOLVE 0
%endif

open_target:
    mov r12, -1
    inc rsi
    cmp r8, 1
    je  .open_root
.again:
    inc r12
    cmp r12, MAX_OPENAT2_RETRY
    jae .unknown_error
    lea rdx, [r15 + TLS_OPENHOW_OFFS]
    mov QWORD [rdx + openat2_how.flags], O_RDONLY | O_NONBLOCK
    mov QWORD [rdx + openat2_how.mode], 0
    mov QWORD [rdx + openat2_how.resolve], OPENAT2_RESOLVE
    mov rax, SYS_openat2
    mov edi, [server_root_fd]
    mov r10, TLS_OPENHOW_SIZE
    syscall
    cmp rax, -EXDEV
    je  .escape
    cmp rax, -ENOENT
    je  .nonexistent
    cmp rax, -ENOTDIR
    je  .nonexistent
    cmp rax, -ELOOP
    je  .symlink_loop
    cmp rax, -EAGAIN
    je  .again
    cmp rax, -EPERM
    je  .access_denied
    cmp rax, -EACCESS
    je  .access_denied
    cmp rax, 0
    jl  .unknown_error
    mov DWORD [r15 + TLS_REQFILE_OFFS], eax
    ret
.open_root:
    mov BYTE [rsi], '.'
    mov BYTE [rsi + 1], 0
    jmp .again
.unknown_error:
    mov rax, -1
    ret
.escape:
    mov rax, -3
    ret
.nonexistent:
    mov rax, -2
    ret
.symlink_loop:
    mov rax, -4
    ret
.access_denied:
    mov rax, -5
    ret

check_target:
    mov rax, SYS_fstat
    mov edi, [r15 + TLS_REQFILE_OFFS]
    lea rsi, [r15 + TLS_STATBUF_OFFS]
    syscall
    cmp rax, 0
    jl  .unknown_error
    mov eax, [r15 + TLS_STATBUF_OFFS + stat.s_mode]
    and eax, S_IFMT
    cmp eax, S_IFDIR
    je  .dir
    cmp eax, S_IFREG
    jne .not_file_or_dir
.file:
    mov eax, [r15 + TLS_STATBUF_OFFS + stat.size]
    cmp eax, FILE_SIZE_MAX
    ja  .too_large
    mov rax, 0
    ret
.dir:
    mov rax, 1
    ret
.unknown_error:
    call close_target
    mov rax, -1
    ret
.not_file_or_dir:
    call close_target
    mov rax, -2
    ret
.too_large:
    call close_target
    mov rax, -3
    ret

close_target:
    mov rax, SYS_close
    mov edi, [r15 + TLS_REQFILE_OFFS]
    syscall
    mov DWORD [r15 + TLS_REQFILE_OFFS], -1
    ret

section .data
server_root_fd: dd -1

section .rodata
%include "config/server_root.inc"
