-- Every name of the original's unix module. tests/darwin-headers.sh reads both lists too and looks for them in the source as Apple's headers leave it.
local unix = require 'unix' local missing, n = {}, 0
local all = [[
AF_INET AF_INET6 AF_UNIX AF_UNSPEC AI_ADDRCONFIG AI_ALL AI_CANONNAME AI_NUMERICHOST AI_NUMERICSERV AI_PASSIVE AI_V4MAPPED AT_EACCESS AT_FDCWD AT_REMOVEDIR AT_SYMLINK_FOLLOW
AT_SYMLINK_NOFOLLOW CLOCK_MONOTONIC CLOCK_REALTIME E2BIG EACCES EADDRINUSE EADDRNOTAVAIL EAFNOSUPPORT EAGAIN EAI_AGAIN EAI_BADFLAGS EAI_FAIL EAI_FAMILY EAI_MEMORY EAI_NONAME EAI_OVERFLOW
EAI_SERVICE EAI_SOCKTYPE EAI_SYSTEM EALREADY EBADF EBADMSG EBUSY ECANCELED ECHILD ECONNABORTED ECONNREFUSED ECONNRESET EDEADLK EDESTADDRREQ EDOM EDQUOT EEXIST EFAULT EFBIG EHOSTUNREACH EIDRM
EILSEQ EINPROGRESS EINTR EINVAL EIO EISCONN EISDIR ELOOP EMFILE EMLINK EMSGSIZE EMULTIHOP ENAMETOOLONG ENETDOWN ENETRESET ENETUNREACH ENFILE ENOBUFS ENODATA ENODEV ENOENT ENOEXEC ENOLCK
ENOLINK ENOMEM ENOMSG ENOPROTOOPT ENOSPC ENOSR ENOSTR ENOSYS ENOTCONN ENOTDIR ENOTEMPTY ENOTRECOVERABLE ENOTSOCK ENOTSUP ENOTTY ENXIO EOPNOTSUPP EOVERFLOW EOWNERDEAD EPERM EPIPE EPROTO
EPROTONOSUPPORT EPROTOTYPE ERANGE EROFS ESPIPE ESRCH ESTALE ETIME ETIMEDOUT ETXTBSY EWOULDBLOCK EXDEV FD_CLOEXEC FNM_NOESCAPE FNM_NOMATCH FNM_PATHNAME FNM_PERIOD F_DUPFD F_DUPFD_CLOEXEC
F_GETFD F_GETFL F_GETLK F_GETOWN F_LOCK F_OK F_RDLCK F_SETFD F_SETFL F_SETLK F_SETLKW F_SETOWN F_TEST F_TLOCK F_ULOCK F_UNLCK F_WRLCK IFF_BROADCAST IFF_DEBUG IFF_LOOPBACK IFF_MULTICAST
IFF_NOARP IFF_NOTRAILERS IFF_POINTOPOINT IFF_PROMISC IFF_RUNNING IFF_UP IPPROTO_ICMP IPPROTO_IP IPPROTO_IPV6 IPPROTO_TCP IPPROTO_UDP IPV6_V6ONLY IP_PKTINFO IP_TTL LC_ALL LC_COLLATE LC_CTYPE
LC_MONETARY LC_NUMERIC LC_TIME LOG_ALERT LOG_AUTH LOG_AUTHPRIV LOG_CONS LOG_CRIT LOG_CRON LOG_DAEMON LOG_DEBUG LOG_EMERG LOG_ERR LOG_FTP LOG_INFO LOG_LOCAL0 LOG_LOCAL1 LOG_LOCAL2 LOG_LOCAL3
LOG_LOCAL4 LOG_LOCAL5 LOG_LOCAL6 LOG_LOCAL7 LOG_LPR LOG_MAIL LOG_MASK LOG_NDELAY LOG_NEWS LOG_NOTICE LOG_NOWAIT LOG_ODELAY LOG_PERROR LOG_PID LOG_UPTO LOG_USER LOG_UUCP LOG_WARNING MAP_ANON
MAP_ANONYMOUS MAP_FILE MAP_FIXED MAP_PRIVATE MAP_SHARED MAXPATHLEN MCL_CURRENT MCL_FUTURE MSG_DONTWAIT MSG_EOR MSG_NOSIGNAL MSG_OOB MSG_PEEK MSG_WAITALL NI_DGRAM NI_NAMEREQD NI_NOFQDN
NI_NUMERICHOST NI_NUMERICSERV NSIG O_ACCMODE O_APPEND O_CLOEXEC O_CREAT O_DIRECTORY O_DSYNC O_EXCL O_NDELAY O_NOCTTY O_NOFOLLOW O_NONBLOCK O_RDONLY O_RDWR O_SYNC O_TRUNC O_WRONLY POLLERR
POLLHUP POLLIN POLLNVAL POLLOUT POLLPRI POLLRDBAND POLLRDNORM POLLWRBAND POLLWRNORM PROT_EXEC PROT_NONE PROT_READ PROT_WRITE REG_BADBR REG_BADPAT REG_BADRPT REG_EBRACE REG_EBRACK
REG_ECOLLATE REG_ECTYPE REG_EESCAPE REG_EPAREN REG_ERANGE REG_ESPACE REG_ESUBREG REG_EXTENDED REG_ICASE REG_NEWLINE REG_NOMATCH REG_NOSUB REG_NOTBOL REG_NOTEOL RLIMIT_CORE RLIMIT_CPU
RLIMIT_DATA RLIMIT_FSIZE RLIMIT_NOFILE RLIMIT_STACK RLIM_INFINITY RLIM_SAVED_CUR RLIM_SAVED_MAX RUSAGE_CHILDREN RUSAGE_SELF R_OK SA_NOCLDSTOP SA_NOCLDWAIT SA_NODEFER SA_ONSTACK SA_RESETHAND
SA_RESTART SA_SIGINFO SEEK_CUR SEEK_END SEEK_SET SHUT_RD SHUT_RDWR SHUT_WR SIGABRT SIGALRM SIGBUS SIGCHLD SIGCONT SIGFPE SIGHUP SIGILL SIGINT SIGKILL SIGPIPE SIGQUIT SIGSEGV SIGSTOP SIGTERM
SIGTRAP SIGTSTP SIGTTIN SIGTTOU SIGURG SIGUSR1 SIGUSR2 SIGXCPU SIGXFSZ SIG_BLOCK SIG_DFL SIG_ERR SIG_IGN SIG_SETMASK SIG_UNBLOCK SIOCATMARK SOCK_DGRAM SOCK_RAW SOCK_SEQPACKET SOCK_STREAM
SOL_SOCKET SOMAXCONN SO_ACCEPTCONN SO_BROADCAST SO_DEBUG SO_DONTROUTE SO_ERROR SO_KEEPALIVE SO_LINGER SO_OOBINLINE SO_RCVBUF SO_RCVLOWAT SO_RCVTIMEO SO_REUSEADDR SO_SNDBUF SO_SNDLOWAT
SO_SNDTIMEO SO_TYPE STDERR_FILENO STDIN_FILENO STDOUT_FILENO S_ISBLK S_ISCHR S_ISDIR S_ISFIFO S_ISLNK S_ISREG S_ISSOCK TIOCGWINSZ TIOCNOTTY TIOCSCTTY TIOCSWINSZ WCONTINUED WNOHANG WSTOPPED
WUNTRACED W_OK X_OK _PC_FILESIZEBITS _PC_NAME_MAX _PC_PATH_MAX _PC_PIPE_BUF _SC_LINE_MAX _SC_OPEN_MAX _SC_PAGESIZE _SC_PAGE_SIZE _exit accept access alarm arc4random arc4random_buf
arc4random_stir arc4random_uniform bind bitand bitor chdir chmod chown chroot clearerr clock_gettime close closedir closelog compl connect dup dup2 execl execlp execve execvp exit faccessat
fchmod fchown fcntl fdopen fdopendir fdup feof ferror fgetc fileno flockfile fnmatch fopen fork fpathconf fpipe fstat fsync ftrylockfile funlockfile gai_strerror getaddrinfo getc getcwd
getegid getenv geteuid getgid getgrgid getgrnam getgroups gethostname getifaddrs getmode getnameinfo getopt getpeername getpgid getpgrp getpid getppid getprogname getpwnam getpwuid getrlimit
getrusage getsockname gettimeofday getuid grantpt ioctl isatty issetugid kill lchown link listen lockf lseek lstat mkdir mkfifo mkpath open opendir openlog pathconf pipe poll posix_fopenpt
posix_openpt pread ptsname pwrite raise read readdir readlink realpath recv recvfrom recvfromto regcomp regerror regexec regfree rename rewinddir rmdir send sendto sendtofrom setegid setenv
seteuid setgid setgroups setlocale setlogmask setpgid setrlimit setsid setsockopt setuid shutdown sigaction sigaddset sigdelset sigemptyset sigfillset sigismember sigprocmask sigtimedwait
sigwait sleep socket socketpair stat strerror strsignal symlink sysconf syslog tcgetpgrp tcgetsid tcsetpgrp timegm truncate tzset umask uname unlink unlockpt unsetenv wait waitpid write xor
]]
local darwin = [[
AT_SYMLINK_NOFOLLOW_ANY F_GETNOSIGPIPE F_GETPATH F_GETPATH_NOFIRMLINK F_SETNOSIGPIPE IFF_SIMPLEX IP_RECVDSTADDR NI_NUMERICSCOPE O_EXEC O_SEARCH SO_NOSIGPIPE TIOCGSIZE TIOCSSIZE
]]
if unix.uname('sysname') == 'Darwin' then all = all .. darwin end
local kinds = { SIG_DFL = 'userdata', SIG_ERR = 'userdata', SIG_IGN = 'userdata', LOG_MASK = 'function', LOG_UPTO = 'function', RLIM_INFINITY = 'number', RLIM_SAVED_CUR = 'number', RLIM_SAVED_MAX = 'number' }
for name in all:gmatch '%S+' do
  n = n + 1 local want = kinds[name] or name:find('^S_IS') and 'function' or name:find('^_?[A-Z]') and 'integer' or 'function' local v = rawget(unix, name)
  if want == 'integer' and math.type(v) ~= 'integer' or want ~= 'integer' and type(v) ~= want then missing[#missing + 1] = name end
end
assert(#missing == 0, 'missing: ' .. table.concat(missing, ' ')) assert(n >= 535)
for _, name in ipairs { 'openat', 'fopenat', 'fstatat', 'mkdirat', 'renameat', 'unlinkat', 'symlinkat', 'readlinkat' } do assert(type(rawget(unix, name)) == 'function', name) end                  -- in the library, not in the original's build
for _, name in ipairs { 'S_IFMT', 'S_IFREG', 'S_IRWXU', 'S_ISVTX', 'RLIMIT_AS', 'SIGWINCH', 'LOG_KERN', '_SC_CLK_TCK' } do assert(math.type(unix[name]) == 'integer', name) end                      -- ours had these before
assert(type(unix.environ) == 'table' and unix.no_such_name == nil and require 'unix' == unix)
