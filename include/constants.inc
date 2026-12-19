; Linux kernel constants
%assign SYS_read         0
%assign SYS_write        1
%assign SYS_close        3
%assign SYS_mmap         9
%assign SYS_munmap       11
%assign SYS_rt_sigaction 13
%assign SYS_rt_sigreturn 15
%assign SYS_socket       41
%assign SYS_shutdown     48
%assign SYS_bind         49
%assign SYS_accept       43
%assign SYS_listen       50
%assign SYS_clone        56
%assign SYS_exit         60
%assign SYS_exit_group   231

%assign STDERR 2

%assign AF_INET 2
%assign SOCK_STREAM 1

%assign PROT_READ  0x01
%assign PROT_WRITE 0x02

%assign MAP_ANONYMOUS 0x20
%assign MAP_PRIVATE   0x02

%assign CLONE_CHILD_SETTID 0x01000000
%assign CLONE_FS           0x00000200
%assign CLONE_FILES        0x00000400
%assign CLONE_IO           0x80000000
%assign CLONE_THREAD       0x00010000
%assign CLONE_VM           0x00000100
%assign CLONE_SIGHAND      0x00000800

%assign SHUT_RDWR 2

%assign SA_RESTORER 0x04000000

%assign SIGINT 2

%assign EINTR 4

; Program constants
%assign MAX_PENDING_CONNECTIONS 3
%assign MAX_RESPONSE_THREADS MAX_PENDING_CONNECTIONS
%assign CHILD_STACK_SIZE 4096
