/* Configuration of libcurl for XtouchPR: arm64 iOS 15 and later, and the Linux tests. Written by hand after the output of configure; read by lib/curl_setup.h (HAVE_CONFIG_H).
   TLS: mbedTLS (third_party/mbedtls), zlib of the system, names resolved in threads, no signals, no helper programs. */
#ifndef MOC_CURL_CONFIG_H
#define MOC_CURL_CONFIG_H
#define USE_MBEDTLS 1
#define CURL_ENABLE_NTLM 1           /* gone from upstream since 8.24.0, brought back: README.provenance.md */
#define HAVE_MBEDTLS_DES_CRYPT_ECB 1
#define CURL_ENABLE_SMB 1            /* gone since 8.23.0, brought back */
#ifndef MOC_NO_SSH                   /* tests without OpenSSL (MOC_OPENSSL_PREFIX) */
#define USE_LIBSSH2 1                /* scp, sftp: third_party/libssh2 on the libcrypto of the app */
#endif
#define USE_IPV6 1
#define USE_UNIX_SOCKETS 1
#define USE_RESOLV_THREADED 1
#define CURL_HAVE_ZLIB 1
#define CURL_CA_NATIVE 1             /* no CA given: the trust store of the system (moc_curl.h) */
/* The protocols and functions of the original's 7.85.0. Not wanted: what came later and no script can reach through Lua-cURLv3. */
#define CURL_DISABLE_LDAP 1
#define CURL_DISABLE_LDAPS 1
#define CURL_DISABLE_WEBSOCKETS 1
#define CURL_DISABLE_IPFS 1
#define CURL_DISABLE_HTTPSIG 1
#define CURL_DISABLE_AWS 1
#define SIZEOF_LONG 8
#define SIZEOF_OFF_T 8
#define SIZEOF_SIZE_T 8
#define SIZEOF_TIME_T 8
#define SIZEOF_CURL_OFF_T 8
#define SIZEOF_CURL_SOCKET_T 4
#define HAVE_ARPA_INET_H 1
#define HAVE_ATOMIC 1
#define HAVE_BASENAME 1
#define HAVE_BOOL_T 1
#define HAVE_CLOCK_GETTIME_MONOTONIC 1
#define HAVE_CLOCK_GETTIME_MONOTONIC_RAW 1
#define HAVE_DECL_FSEEKO 1
#define HAVE_DIRENT_H 1
#define HAVE_FCHMOD 1
#define HAVE_FCNTL 1
#define HAVE_FCNTL_H 1
#define HAVE_FCNTL_O_NONBLOCK 1
#define HAVE_FNMATCH 1
#define HAVE_FREEADDRINFO 1
#define HAVE_FSEEKO 1
#define HAVE_GETADDRINFO 1
#define HAVE_GETADDRINFO_THREADSAFE 1
#define HAVE_GETEUID 1
#define HAVE_GETHOSTNAME 1
#define GETHOSTNAME_TYPE_ARG2 size_t
#define HAVE_GETIFADDRS 1
#define HAVE_GETPEERNAME 1
#define HAVE_GETPWUID 1
#define HAVE_GETPWUID_R 1
#define HAVE_GETSOCKNAME 1
#define HAVE_GETTIMEOFDAY 1
#define HAVE_GMTIME_R 1
#define HAVE_IFADDRS_H 1
#define HAVE_IF_NAMETOINDEX 1
#define HAVE_IOCTL_FIONBIO 1
#define HAVE_IOCTL_SIOCGIFADDR 1
#define HAVE_LIBGEN_H 1
#define HAVE_NETDB_H 1
#define HAVE_NETINET_IN_H 1
#define HAVE_NETINET_TCP_H 1
#define HAVE_NETINET_UDP_H 1
#define HAVE_NET_IF_H 1
#define HAVE_OPENDIR 1
#define HAVE_PIPE 1
#define HAVE_POLL 1
#define HAVE_POLL_H 1
#define HAVE_PWD_H 1
#define HAVE_REALPATH 1
#define HAVE_RECV 1
#define HAVE_SA_FAMILY_T 1
#define HAVE_SCHED_YIELD 1
#define HAVE_SEND 1
#define HAVE_SENDMSG 1
#define HAVE_SOCKADDR_IN6_SIN6_SCOPE_ID 1
#define HAVE_SOCKET 1
#define HAVE_SOCKETPAIR 1
#define HAVE_STDATOMIC_H 1
#define HAVE_STDBOOL_H 1
#define HAVE_STRERROR_R 1
#define HAVE_STRINGS_H 1
#define HAVE_STRUCT_SOCKADDR_STORAGE 1
#define HAVE_STRUCT_TIMEVAL 1
#define HAVE_SUSECONDS_T 1
#define HAVE_SYS_IOCTL_H 1
#define HAVE_SYS_PARAM_H 1
#define HAVE_SYS_POLL_H 1
#define HAVE_SYS_SELECT_H 1
#define HAVE_SYS_UN_H 1
#define HAVE_THREADS_POSIX 1
#define HAVE_UNISTD_H 1
/* No HAVE_SIGACTION, HAVE_SIGNAL, HAVE_ALARM, HAVE_SIGSETJMP: the library never touches a signal of the app. Writing to a closed connection is quiet by SO_NOSIGPIPE (iOS) or MSG_NOSIGNAL (Linux). */
#ifdef __APPLE__
#define CURL_OS "aarch64-apple-ios"
#define HAVE_ARC4RANDOM 1
#define HAVE_BUILTIN_AVAILABLE 1
#define HAVE_MACH_ABSOLUTE_TIME 1
#define HAVE_MEMSET_S 1
#define HAVE_POSIX_STRERROR_R 1
#define HAVE_SYS_SOCKIO_H 1
#else
#define CURL_OS "x86_64-pc-linux-gnu"
#define HAVE_ACCEPT4 1
#define HAVE_EVENTFD 1
#define HAVE_EXPLICIT_BZERO 1
#define HAVE_GLIBC_STRERROR_R 1
#define HAVE_MEMRCHR 1
#define HAVE_PIPE2 1
#define HAVE_SYS_EVENTFD_H 1
#endif
#endif
