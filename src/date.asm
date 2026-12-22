%include "include/prelude.inc"

struc date_time
   dt_year:     resw 1
   dt_month:    resb 1
   dt_day:      resb 1
   dt_hour:     resb 1
   dt_minute:   resb 1
   dt_second:   resb 1
endstruc

section .text
; Arguments:
;   rdi: date 1
;   rsi: date 2
; Return:
;   rax: 0 if date_2 < date_1
;   rax: 1 if date_2 = date_1
;   rax: 2 if date_2 > date_1
; Clobbers: bx
date_cmp:
   mov ax, [rdi + dt_year]
   mov bx, [rsi + dt_year]
   cmp bx, ax
   ja  .gt
   jb  .lt
   mov al, [rdi + dt_month]
   mov bl, [rsi + dt_month]
   cmp bl, al
   ja  .gt
   jb  .lt
   mov al, [rdi + dt_day]
   mov bl, [rsi + dt_day]
   cmp bl, al
   ja  .gt
   jb  .lt
   mov al, [rdi + dt_hour]
   mov bl, [rsi + dt_hour]
   cmp bl, al
   ja  .gt
   jb  .lt
   mov al, [rdi + dt_minute]
   mov bl, [rsi + dt_minute]
   cmp bl, al
   ja  .gt
   jb  .lt
   mov al, [rdi + dt_second]
   mov bl, [rsi + dt_second]
   cmp bl, al
   ja  .gt
   jb  .lt
   mov rax, 1
   ret
.lt:
   mov rax, 0
   ret
.gt:
   mov rax, 2
   ret

check_date_valid:
   mov ax, [rsi + dt_year]
   cmp ax, 0
   je  .invalid
   mov rax, 0
   mov al, [rsi + dt_month]
   cmp al, 12
   ja  .invalid
   cmp al, 0
   je  .invalid
   shl al, 2
   mov bl, [dt_months + rax]
   mov al, [rsi + dt_day]
   cmp al, 0
   je  .invalid
   cmp al, bl
   ja  .check_leap_dt_day
.check_time:
   mov al, [rsi + dt_hour]
   cmp al, 24
   jae .invalid
   mov al, [rsi + dt_minute]
   cmp al, 60
   jae .invalid
   mov al, [rsi + dt_second]
   cmp al, 60
   jae .invalid
   mov rax, 1
   ret
.valid_dt_day:
   mov al, [rsi + dt_hour]
   cmp al, 24
   jae .invalid
   mov al, [rsi + dt_minute]
   cmp al, 60
   jae .invalid
   mov al, [rsi + dt_second]
   cmp al, 60
   jae .invalid
.valid:
   mov rax, 0
   ret
.check_leap_dt_day:
   cmp bl, 28
   jne .invalid
   cmp al, 29
   ja  .invalid
   mov ax, [rsi + dt_year]
   call is_leap_dt_year
   cmp rax, 0
   je  .invalid
   jmp .check_time
.invalid:
   mov rax, -2
   ret

is_leap_dt_year:
   movzx rax, ax
   mov rcx, 4
   mov rdx, 0
   div rcx
   cmp rdx, 0
   jne .not
   mov rcx, 25
   mov rdx, 0
   div rcx
   cmp rdx, 0
   jne .yes
   mov rcx, 4
   mov rdx, 0
   div rcx
   cmp rdx, 0
   jne .not
.yes:
   mov rax, 1
   ret
.not:
   mov rax, 0
   ret

section .rodata
dt_months:
   db  0,  'NO!'
   db  31, 'Jan'
   db  28, 'Feb'
   db  31, 'Mar'
   db  30, 'Apr'
   db  31, 'May'
   db  30, 'Jun'
   db  30, 'Jul'
   db  31, 'Aug'
   db  30, 'Sep'
   db  31, 'Oct'
   db  30, 'Nov'
   db  31, 'Dec'
