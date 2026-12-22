/*=========================================================================*\
* Socket compatibilization module for Unix
* LuaSocket toolkit
*
* The code is now interrupt-safe.
* The penalty of calling select to avoid busy-wait is only paid when
* the I/O call fail in the first place.
\*=========================================================================*/
#include "luasocket.h"

#include "socket.h"
#include "pierror.h"
#include "moc_luasocket.h"   /* XtouchPR: móc Dừng */

#include <string.h>
#include <signal.h>
#include <time.h>       /* XtouchPR: clock_gettime(CLOCK_MONOTONIC) */
#include <math.h>       /* XtouchPR: ceil (R34-06) */

/* XtouchPR: SIGPIPE xử lý THEO SOCKET (không đổi tín hiệu cả tiến trình). */
#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0
#endif
static void moc_nosigpipe(t_socket s) {
#ifdef SO_NOSIGPIPE
    int one = 1;
    setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one);
#else
    (void) s;
#endif
}
int (*moc_luasocket_should_stop)(void) = NULL;
int moc_luasocket_stopping(void) {
    return moc_luasocket_should_stop != NULL && moc_luasocket_should_stop() != 0;
}
void moc_luasocket_set_stop(int (*f)(void)) {
    moc_luasocket_should_stop = f;
    if (!f) moc_resolve_reset();
}
int moc_luasocket_waiting = 0;
void moc_luasocket_wait_enter(void) { __atomic_add_fetch(&moc_luasocket_waiting, 1, __ATOMIC_SEQ_CST); }
void moc_luasocket_wait_leave(void) { __atomic_sub_fetch(&moc_luasocket_waiting, 1, __ATOMIC_SEQ_CST); }
int moc_luasocket_slices = 0;
void moc_luasocket_slice_done(void) { __atomic_add_fetch(&moc_luasocket_slices, 1, __ATOMIC_SEQ_CST); }
/* Hạn của MỘT lần chờ = lúc vào + timeout_getretry (khối hoặc phần còn lại của tổng, cái nhỏ hơn) — tính lại phần còn
   lại theo đồng hồ đơn điệu sau mỗi lát/EINTR (R33-03: trước đây mỗi lát lại lấy NGUYÊN thời hạn khối -> không bao giờ
   hết hạn khi khối > 1 lát). <0 = chờ vô hạn. */
double moc_luasocket_now(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double) ts.tv_sec + (double) ts.tv_nsec / 1.0e9;
}

/*-------------------------------------------------------------------------*\
* Wait for readable/writable/connected socket with timeout
\*-------------------------------------------------------------------------*/
#ifndef SOCKET_SELECT
#include <sys/poll.h>

#define WAITFD_R        POLLIN
#define WAITFD_W        POLLOUT
#define WAITFD_C        (POLLIN|POLLOUT)
int socket_waitfd(p_socket ps, int sw, p_timeout tm) {
    int ret;
    struct pollfd pfd;
    pfd.fd = *ps;
    pfd.events = sw;
    pfd.revents = 0;
    if (timeout_iszero(tm)) return IO_TIMEOUT;  /* optimize timeout == 0 case */
    /* XtouchPR: chờ theo lát <= MOC_LUASOCKET_SLICE_MS tới HẠN của lần chờ này, hỏi Dừng giữa các lát (Dừng -> IO_CLOSED). */
    {
        double t0 = timeout_getretry(tm);
        double deadline = t0 >= 0.0 ? moc_luasocket_now() + t0 : -1.0;
        moc_luasocket_wait_enter();
        for (;;) {
            int slice = MOC_LUASOCKET_SLICE_MS, last = 0;
            if (moc_luasocket_stopping()) { moc_luasocket_wait_leave(); return IO_CLOSED; }
            if (deadline >= 0.0) {
                /* R34-05: so sánh bằng double TRƯỚC khi đổi sang int (phần còn lại rất lớn / +inf không bị ép kiểu tràn);
                   R34-06: làm tròn LÊN mili-giây — lát cuối không kết thúc trước hạn (0,4 ms còn lại không thành poll 0). */
                double left_ms = (deadline - moc_luasocket_now()) * 1e3;
                if (!(left_ms > 0.0)) { slice = 0; last = 1; }
                else if (left_ms <= (double) slice) { slice = (int) ceil(left_ms); last = 1; }
            }
            ret = poll(&pfd, 1, slice);
            moc_luasocket_slice_done();
            if (ret == -1 && errno == EINTR) continue;
            if (ret != 0) break;
            if (last && moc_luasocket_now() >= deadline) break;   /* hết hạn THẬT (đồng hồ đơn điệu) mới báo timeout */
        }
        moc_luasocket_wait_leave();
    }
    if (ret == -1) return errno;
    if (ret == 0) return IO_TIMEOUT;
    if (sw == WAITFD_C && (pfd.revents & (POLLIN|POLLERR))) return IO_CLOSED;
    return IO_DONE;
}
#else
/* XtouchPR (R35-04): nhánh select KHÔNG được vá (không lát chờ, không hỏi Dừng, ép kiểu thời hạn không chặn) — cấm biên dịch. */
#error "XtouchPR: LuaSocket chỉ hỗ trợ socket_waitfd dùng poll; không định nghĩa SOCKET_SELECT"

#define WAITFD_R        1
#define WAITFD_W        2
#define WAITFD_C        (WAITFD_R|WAITFD_W)

int socket_waitfd(p_socket ps, int sw, p_timeout tm) {
    int ret;
    fd_set rfds, wfds, *rp, *wp;
    struct timeval tv, *tp;
    double t;
    if (*ps >= FD_SETSIZE) return EINVAL;
    if (timeout_iszero(tm)) return IO_TIMEOUT;  /* optimize timeout == 0 case */
    do {
        /* must set bits within loop, because select may have modifed them */
        rp = wp = NULL;
        if (sw & WAITFD_R) { FD_ZERO(&rfds); FD_SET(*ps, &rfds); rp = &rfds; }
        if (sw & WAITFD_W) { FD_ZERO(&wfds); FD_SET(*ps, &wfds); wp = &wfds; }
        t = timeout_getretry(tm);
        tp = NULL;
        if (t >= 0.0) {
            tv.tv_sec = (int)t;
            tv.tv_usec = (int)((t-tv.tv_sec)*1.0e6);
            tp = &tv;
        }
        ret = select(*ps+1, rp, wp, NULL, tp);
    } while (ret == -1 && errno == EINTR);
    if (ret == -1) return errno;
    if (ret == 0) return IO_TIMEOUT;
    if (sw == WAITFD_C && FD_ISSET(*ps, &rfds)) return IO_CLOSED;
    return IO_DONE;
}
#endif


/*-------------------------------------------------------------------------*\
* Initializes module
\*-------------------------------------------------------------------------*/
int socket_open(void) {
    /* XtouchPR: KHÔNG signal(SIGPIPE, SIG_IGN) toàn tiến trình — xem moc_nosigpipe/MSG_NOSIGNAL. */
    return 1;
}

/*-------------------------------------------------------------------------*\
* Close module
\*-------------------------------------------------------------------------*/
int socket_close(void) {
    return 1;
}

/*-------------------------------------------------------------------------*\
* Close and inutilize socket
\*-------------------------------------------------------------------------*/
void socket_destroy(p_socket ps) {
    if (*ps != SOCKET_INVALID) {
        close(*ps);
        *ps = SOCKET_INVALID;
    }
}

/*-------------------------------------------------------------------------*\
* Select with timeout control
\*-------------------------------------------------------------------------*/
int socket_select(t_socket n, fd_set *rfds, fd_set *wfds, fd_set *efds,
        p_timeout tm) {
    int ret;
    /* XtouchPR: chờ theo lát (select sửa tập fd -> khôi phục bản gốc mỗi lát); Dừng -> -1/ECANCELED. */
    fd_set r0, w0, e0;
    if (rfds) r0 = *rfds;
    if (wfds) w0 = *wfds;
    if (efds) e0 = *efds;
    double t0 = timeout_getretry(tm);
    double deadline = t0 >= 0.0 ? moc_luasocket_now() + t0 : -1.0;   /* R33-03: hạn của lần chờ này */
    moc_luasocket_wait_enter();
    for (;;) {
        struct timeval tv;
        double t = MOC_LUASOCKET_SLICE_MS / 1000.0;
        int last = 0;
        if (moc_luasocket_stopping()) { moc_luasocket_wait_leave(); errno = ECANCELED; return -1; }
        if (deadline >= 0.0) {
            double left = deadline - moc_luasocket_now();      /* +inf/rất lớn: so sánh double, không ép kiểu (R34-05) */
            if (!(left > 0.0)) left = 0.0;
            if (left <= t) { t = left; last = 1; }
        }
        if (rfds) *rfds = r0;
        if (wfds) *wfds = w0;
        if (efds) *efds = e0;
        tv.tv_sec = (int) t;                                   /* t <= 0,1 s */
        tv.tv_usec = (int) ceil((t - tv.tv_sec) * 1.0e6);      /* làm tròn LÊN (R34-06) */
        if (tv.tv_usec >= 1000000) { tv.tv_sec += 1; tv.tv_usec -= 1000000; }
        ret = select(n, rfds, wfds, efds, &tv);
        moc_luasocket_slice_done();
        if (ret < 0 && errno == EINTR) continue;
        if (ret != 0) break;
        if (last && moc_luasocket_now() >= deadline) break;
    }
    moc_luasocket_wait_leave();
    return ret;
}

/*-------------------------------------------------------------------------*\
* Creates and sets up a socket
\*-------------------------------------------------------------------------*/
int socket_create(p_socket ps, int domain, int type, int protocol) {
    *ps = socket(domain, type, protocol);
    if (*ps != SOCKET_INVALID) { moc_nosigpipe(*ps); return IO_DONE; }
    else return errno;
}

/*-------------------------------------------------------------------------*\
* Binds or returns error message
\*-------------------------------------------------------------------------*/
int socket_bind(p_socket ps, SA *addr, socklen_t len) {
    int err = IO_DONE;
    socket_setblocking(ps);
    if (bind(*ps, addr, len) < 0) err = errno;
    socket_setnonblocking(ps);
    return err;
}

/*-------------------------------------------------------------------------*\
*
\*-------------------------------------------------------------------------*/
int socket_listen(p_socket ps, int backlog) {
    int err = IO_DONE;
    if (listen(*ps, backlog)) err = errno;
    return err;
}

/*-------------------------------------------------------------------------*\
*
\*-------------------------------------------------------------------------*/
void socket_shutdown(p_socket ps, int how) {
    shutdown(*ps, how);
}

/*-------------------------------------------------------------------------*\
* Connects or returns error message
\*-------------------------------------------------------------------------*/
int socket_connect(p_socket ps, SA *addr, socklen_t len, p_timeout tm) {
    int err;
    /* avoid calling on closed sockets */
    if (*ps == SOCKET_INVALID) return IO_CLOSED;
    /* call connect until done or failed without being interrupted */
    do if (connect(*ps, addr, len) == 0) return IO_DONE;
    while ((err = errno) == EINTR);
    /* if connection failed immediately, return error code */
    if (err != EINPROGRESS && err != EAGAIN) return err;
    /* zero timeout case optimization */
    if (timeout_iszero(tm)) return IO_TIMEOUT;
    /* wait until we have the result of the connection attempt or timeout */
    err = socket_waitfd(ps, WAITFD_C, tm);
    if (err == IO_CLOSED) {
        if (moc_luasocket_stopping()) return IO_CLOSED;   /* XtouchPR: Dừng giữa lúc kết nối */
        if (recv(*ps, (char *) &err, 0, 0) == 0) return IO_DONE;
        else return errno;
    } else return err;
}

/*-------------------------------------------------------------------------*\
* Accept with timeout
\*-------------------------------------------------------------------------*/
int socket_accept(p_socket ps, p_socket pa, SA *addr, socklen_t *len, p_timeout tm) {
    if (*ps == SOCKET_INVALID) return IO_CLOSED;
    for ( ;; ) {
        int err;
        if ((*pa = accept(*ps, addr, len)) != SOCKET_INVALID) { moc_nosigpipe(*pa); return IO_DONE; }
        err = errno;
        if (err == EINTR) continue;
        if (err != EAGAIN && err != ECONNABORTED) return err;
        if ((err = socket_waitfd(ps, WAITFD_R, tm)) != IO_DONE) return err;
    }
    /* can't reach here */
    return IO_UNKNOWN;
}

/*-------------------------------------------------------------------------*\
* Send with timeout
\*-------------------------------------------------------------------------*/
int socket_send(p_socket ps, const char *data, size_t count,
        size_t *sent, p_timeout tm)
{
    int err;
    *sent = 0;
    /* avoid making system calls on closed sockets */
    if (*ps == SOCKET_INVALID) return IO_CLOSED;
    /* loop until we send something or we give up on error */
    for ( ;; ) {
        long put;
        if (moc_luasocket_stopping()) return IO_CLOSED;   /* XtouchPR R33-04 */
        put = (long) send(*ps, data, count, MSG_NOSIGNAL);
        /* if we sent anything, we are done */
        if (put >= 0) {
            *sent = put;
            return IO_DONE;
        }
        err = errno;
        /* EPIPE means the connection was closed */
        if (err == EPIPE) return IO_CLOSED;
        /* EPROTOTYPE means the connection is being closed (on Yosemite!)*/
        if (err == EPROTOTYPE) continue;
        /* we call was interrupted, just try again */
        if (err == EINTR) continue;
        /* if failed fatal reason, report error */
        if (err != EAGAIN) return err;
        /* wait until we can send something or we timeout */
        if ((err = socket_waitfd(ps, WAITFD_W, tm)) != IO_DONE) return err;
    }
    /* can't reach here */
    return IO_UNKNOWN;
}

/*-------------------------------------------------------------------------*\
* Sendto with timeout
\*-------------------------------------------------------------------------*/
int socket_sendto(p_socket ps, const char *data, size_t count, size_t *sent,
        SA *addr, socklen_t len, p_timeout tm)
{
    int err;
    *sent = 0;
    if (*ps == SOCKET_INVALID) return IO_CLOSED;
    for ( ;; ) {
        long put;
        if (moc_luasocket_stopping()) return IO_CLOSED;   /* XtouchPR R33-04 */
        put = (long) sendto(*ps, data, count, MSG_NOSIGNAL, addr, len); 
        if (put >= 0) {
            *sent = put;
            return IO_DONE;
        }
        err = errno;
        if (err == EPIPE) return IO_CLOSED;
        if (err == EPROTOTYPE) continue;
        if (err == EINTR) continue;
        if (err != EAGAIN) return err;
        if ((err = socket_waitfd(ps, WAITFD_W, tm)) != IO_DONE) return err;
    }
    return IO_UNKNOWN;
}

/*-------------------------------------------------------------------------*\
* Receive with timeout
\*-------------------------------------------------------------------------*/
int socket_recv(p_socket ps, char *data, size_t count, size_t *got, p_timeout tm) {
    int err;
    *got = 0;
    if (*ps == SOCKET_INVALID) return IO_CLOSED;
    for ( ;; ) {
        long taken;
        if (moc_luasocket_stopping()) return IO_CLOSED;   /* XtouchPR R33-04: luồng vào liên tục không chờ -> vẫn dừng */
        taken = (long) recv(*ps, data, count, 0);
        if (taken > 0) {
            *got = taken;
            return IO_DONE;
        }
        err = errno;
        if (taken == 0) return IO_CLOSED;
        if (err == EINTR) continue;
        if (err != EAGAIN) return err;
        if ((err = socket_waitfd(ps, WAITFD_R, tm)) != IO_DONE) return err;
    }
    return IO_UNKNOWN;
}

/*-------------------------------------------------------------------------*\
* Recvfrom with timeout
\*-------------------------------------------------------------------------*/
int socket_recvfrom(p_socket ps, char *data, size_t count, size_t *got,
        SA *addr, socklen_t *len, p_timeout tm) {
    int err;
    *got = 0;
    if (*ps == SOCKET_INVALID) return IO_CLOSED;
    for ( ;; ) {
        long taken;
        if (moc_luasocket_stopping()) return IO_CLOSED;   /* XtouchPR R33-04 */
        taken = (long) recvfrom(*ps, data, count, 0, addr, len);
        if (taken > 0) {
            *got = taken;
            return IO_DONE;
        }
        err = errno;
        if (taken == 0) return IO_CLOSED;
        if (err == EINTR) continue;
        if (err != EAGAIN) return err;
        if ((err = socket_waitfd(ps, WAITFD_R, tm)) != IO_DONE) return err;
    }
    return IO_UNKNOWN;
}


/*-------------------------------------------------------------------------*\
* Write with timeout
*
* socket_read and socket_write are cut-n-paste of socket_send and socket_recv,
* with send/recv replaced with write/read. We can't just use write/read
* in the socket version, because behaviour when size is zero is different.
\*-------------------------------------------------------------------------*/
int socket_write(p_socket ps, const char *data, size_t count,
        size_t *sent, p_timeout tm)
{
    int err;
    *sent = 0;
    /* avoid making system calls on closed sockets */
    if (*ps == SOCKET_INVALID) return IO_CLOSED;
    /* loop until we send something or we give up on error */
    for ( ;; ) {
        long put;
        if (moc_luasocket_stopping()) return IO_CLOSED;   /* XtouchPR R33-04 */
        put = (long) write(*ps, data, count);
        /* if we sent anything, we are done */
        if (put >= 0) {
            *sent = put;
            return IO_DONE;
        }
        err = errno;
        /* EPIPE means the connection was closed */
        if (err == EPIPE) return IO_CLOSED;
        /* EPROTOTYPE means the connection is being closed (on Yosemite!)*/
        if (err == EPROTOTYPE) continue;
        /* we call was interrupted, just try again */
        if (err == EINTR) continue;
        /* if failed fatal reason, report error */
        if (err != EAGAIN) return err;
        /* wait until we can send something or we timeout */
        if ((err = socket_waitfd(ps, WAITFD_W, tm)) != IO_DONE) return err;
    }
    /* can't reach here */
    return IO_UNKNOWN;
}

/*-------------------------------------------------------------------------*\
* Read with timeout
* See note for socket_write
\*-------------------------------------------------------------------------*/
int socket_read(p_socket ps, char *data, size_t count, size_t *got, p_timeout tm) {
    int err;
    *got = 0;
    if (*ps == SOCKET_INVALID) return IO_CLOSED;
    for ( ;; ) {
        long taken;
        if (moc_luasocket_stopping()) return IO_CLOSED;   /* XtouchPR R33-04 */
        taken = (long) read(*ps, data, count);
        if (taken > 0) {
            *got = taken;
            return IO_DONE;
        }
        err = errno;
        if (taken == 0) return IO_CLOSED;
        if (err == EINTR) continue;
        if (err != EAGAIN) return err;
        if ((err = socket_waitfd(ps, WAITFD_R, tm)) != IO_DONE) return err;
    }
    return IO_UNKNOWN;
}

/*-------------------------------------------------------------------------*\
* Put socket into blocking mode
\*-------------------------------------------------------------------------*/
void socket_setblocking(p_socket ps) {
    int flags = fcntl(*ps, F_GETFL, 0);
    flags &= (~(O_NONBLOCK));
    fcntl(*ps, F_SETFL, flags);
}

/*-------------------------------------------------------------------------*\
* Put socket into non-blocking mode
\*-------------------------------------------------------------------------*/
void socket_setnonblocking(p_socket ps) {
    int flags = fcntl(*ps, F_GETFL, 0);
    flags |= O_NONBLOCK;
    fcntl(*ps, F_SETFL, flags);
}

/*-------------------------------------------------------------------------*\
* DNS helpers
\*-------------------------------------------------------------------------*/
int socket_gethostbyaddr(const char *addr, socklen_t len, struct hostent **hp) {
    *hp = moc_gethostbyaddr(addr, len);     /* XtouchPR: Dừng được */
    if (*hp) return IO_DONE;
    else if (h_errno) return h_errno;
    else if (errno) return errno;
    else return IO_UNKNOWN;
}

int socket_gethostbyname(const char *addr, struct hostent **hp) {
    *hp = moc_gethostbyname(addr);          /* XtouchPR: Dừng được */
    if (*hp) return IO_DONE;
    else if (h_errno) return h_errno;
    else if (errno) return errno;
    else return IO_UNKNOWN;
}

/*-------------------------------------------------------------------------*\
* Error translation functions
* Make sure important error messages are standard
\*-------------------------------------------------------------------------*/
const char *socket_hoststrerror(int err) {
    if (err <= 0) return io_strerror(err);
    switch (err) {
        case HOST_NOT_FOUND: return PIE_HOST_NOT_FOUND;
        default: return hstrerror(err);
    }
}

const char *socket_strerror(int err) {
    if (err <= 0) return io_strerror(err);
    switch (err) {
        case EADDRINUSE: return PIE_ADDRINUSE;
        case EISCONN: return PIE_ISCONN;
        case EACCES: return PIE_ACCESS;
        case ECONNREFUSED: return PIE_CONNREFUSED;
        case ECONNABORTED: return PIE_CONNABORTED;
        case ECONNRESET: return PIE_CONNRESET;
        case ETIMEDOUT: return PIE_TIMEDOUT;
        default: {
            return strerror(err);
        }
    }
}

const char *socket_ioerror(p_socket ps, int err) {
    (void) ps;
    return socket_strerror(err);
}

const char *socket_gaistrerror(int err) {
    if (err == 0) return NULL;
    switch (err) {
        case EAI_AGAIN: return PIE_AGAIN;
        case EAI_BADFLAGS: return PIE_BADFLAGS;
#ifdef EAI_BADHINTS
        case EAI_BADHINTS: return PIE_BADHINTS;
#endif
        case EAI_FAIL: return PIE_FAIL;
        case EAI_FAMILY: return PIE_FAMILY;
        case EAI_MEMORY: return PIE_MEMORY;
        case EAI_NONAME: return PIE_NONAME;
#ifdef EAI_OVERFLOW
        case EAI_OVERFLOW: return PIE_OVERFLOW;
#endif
#ifdef EAI_PROTOCOL
        case EAI_PROTOCOL: return PIE_PROTOCOL;
#endif
        case EAI_SERVICE: return PIE_SERVICE;
        case EAI_SOCKTYPE: return PIE_SOCKTYPE;
        case EAI_SYSTEM: return strerror(errno);
        default: return LUA_GAI_STRERROR(err);
    }
}
