/* FtpBackend.h — FTP client thuần C (BSD sockets), dùng chung iOS + Linux.
   RFC959 passive-mode, binary. Trả 0 nếu OK; !=0 nếu lỗi (ghi thông điệp vào err). */
#ifndef MOC_FTP_BACKEND_H
#define MOC_FTP_BACKEND_H
#include <stddef.h>

/* Tải tệp từ server về localpath. port<=0 -> 21. timeout_ms<=0 -> 30000. */
int moc_ftp_get(const char *host, int port,
                const char *user, const char *pass,
                const char *remote, const char *localpath,
                int timeout_ms, char *err, size_t errcap);

/* Tải tệp từ localpath lên server. */
int moc_ftp_put(const char *host, int port,
                const char *user, const char *pass,
                const char *remote, const char *localpath,
                int timeout_ms, char *err, size_t errcap);

#endif
