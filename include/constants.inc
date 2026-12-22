; Linux kernel constants
%assign SYS_read         0
%assign SYS_write        1
%assign SYS_open         2
%assign SYS_close        3
%assign SYS_fstat        5
%assign SYS_mmap         9
%assign SYS_munmap       11
%assign SYS_rt_sigaction 13
%assign SYS_rt_sigreturn 15
%assign SYS_nanosleep    35
%assign SYS_sendfile     40
%assign SYS_socket       41
%assign SYS_shutdown     48
%assign SYS_bind         49
%assign SYS_accept       43
%assign SYS_listen       50
%assign SYS_setsockopt   54
%assign SYS_clone        56
%assign SYS_exit         60
%assign SYS_exit_group   231
%assign SYS_openat2      437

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
%assign SIGPIPE 13

%assign EPERM   1
%assign ENOENT  2
%assign EINTR   4
%assign EAGAIN  11
%assign EACCESS 13
%assign EXDEV   18
%assign ENOTDIR 20
%assign EINVAL  22
%assign ENFILE  23
%assign EMFILE  24
%assign ENOSYS  38
%assign ELOOP   40

%assign O_RDONLY    0x00000000
%assign O_DIRECTORY 0x00010000
%assign O_NONBLOCK  0x00000800

%assign RESOLVE_BENEATH        0x08
%assign RESOLVE_NO_MAGICLINKS  0x02

%assign SOL_SOCKET 1
%assign SO_REUSEADDR    2
%assign SO_LINGER       13
%assign SO_RCVTIMEO_NEW 66
%assign SO_SNDTIMEO_NEW 67

struc openat2_how
  .flags:   resq 1
  .mode:    resq 1
  .resolve: resq 1
endstruc

struc stat
  .device:       resq 1
  .inode:        resq 1
  .num_links:    resq 1
  .s_mode:       resd 1
  .uid:          resd 1
  .gid:          resd 1
  .padding0:     resd 1
  .rdevice:      resq 1
  .size:         resq 1
  .block_size:   resq 1
  .blocks:       resq 1
  .atime:        resq 1
  .atime_nsec:   resq 1
  .mtime:        resq 1
  .mtime_nsec:   resq 1
  .ctime:        resq 1
  .ctime_nsec:   resq 1
  .unused:       resq 3
endstruc

struc timespec
  .t_seconds:     resq 1
  .t_nanoseconds: resq 1
endstruc

struc linger
  .onoff:   resd 1
  .linger:  resd 1
endstruc

%assign STAT_SIZE 144
%assign OPENAT2_HOW_SIZE 24
%assign TIMESPEC_SIZE 16
%assign LINGER_SIZE 8

%assign S_IFREG 0x8000
%assign S_IFDIR 0x4000
%assign S_IFMT  0xf000

%assign PATH_MAX 4096

; Program constants
%assign CHILD_STACK_SIZE 4096
