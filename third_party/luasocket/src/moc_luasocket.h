#ifndef MOC_LUASOCKET_H
#define MOC_LUASOCKET_H
#include <sys/socket.h>
/* XtouchPR: móc Dừng cho LuaSocket vendored. Engine (iOS/AutoBridge.c) gán con trỏ này = moc_host_should_stop trước
   khi mở socket.core; NULL = không bao giờ dừng (hành vi upstream). Mọi chờ chặn hỏi nó tối thiểu mỗi 100 ms. */
extern int (*moc_luasocket_should_stop)(void);
int moc_luasocket_stopping(void);
void moc_luasocket_set_stop(int (*f)(void));
#define MOC_LUASOCKET_SLICE_MS 100
/* Số lần chờ chặn ĐANG diễn ra (poll/select/socket.sleep) — đọc bằng __atomic_load_n; cho test biết LuaSocket đã thật sự
   vào chờ trước khi bấm Dừng (R33-10). */
extern int moc_luasocket_waiting;
void moc_luasocket_wait_enter(void);
void moc_luasocket_wait_leave(void);
double moc_luasocket_now(void);
/* Số LÁT chờ đã xong (poll/select/nanosleep trả về) — test dùng để chỉ bấm Dừng khi một lát chờ THẬT đã chạy (R34-10). */
extern int moc_luasocket_slices;
void moc_luasocket_slice_done(void);
/* Phân giải tên Dừng được (moc_resolve.c); chữ ký như hàm libc cùng tên. */
struct addrinfo; struct sockaddr; struct hostent;
int moc_getaddrinfo(const char *host, const char *serv, const struct addrinfo *hints, struct addrinfo **res);
int moc_getnameinfo(const struct sockaddr *sa, socklen_t salen, char *host, socklen_t hostlen, char *serv, socklen_t servlen, int flags);
struct hostent *moc_gethostbyname(const char *name);
struct hostent *moc_gethostbyaddr(const char *addr, socklen_t len);
void moc_resolve_reset(void);
#endif
