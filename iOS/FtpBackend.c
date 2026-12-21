/* FtpBackend.c — FTP client thuần C (RFC959, passive mode, binary).
   Dùng chung iOS (BSD sockets) + Linux. Không thư viện ngoài. An toàn bộ nhớ + đóng fd mọi nhánh. */
#define _POSIX_C_SOURCE 200809L
#include "FtpBackend.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <netdb.h>

/* Ghi vào socket mà đầu kia đã đóng: mặc định hệ điều hành gửi SIGPIPE -> app bị giết. Chặn THEO TỪNG lần ghi/socket
   (không đổi cách xử lý tín hiệu của cả tiến trình): Linux -> cờ MSG_NOSIGNAL; Apple (không có cờ đó) -> SO_NOSIGPIPE
   đặt trên socket ở set_timeout. Lần ghi khi ấy trả -1/EPIPE -> báo lỗi như mọi lỗi mạng khác. */
#ifndef MSG_NOSIGNAL
#define MSG_NOSIGNAL 0
#endif

static void set_err(char *err, size_t cap, const char *msg){
    if(err && cap){ snprintf(err, cap, "%s", msg); }
}

static void set_timeout(int fd, int timeout_ms){
    if(timeout_ms <= 0) timeout_ms = 30000;
    struct timeval tv;
    tv.tv_sec = timeout_ms / 1000;
    tv.tv_usec = (timeout_ms % 1000) * 1000;
    setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
    setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv);
#ifdef SO_NOSIGPIPE
    { int one = 1; setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, sizeof one); }
#endif
}

/* Kết nối TCP tới host:port (IPv4). Trả fd hoặc -1. */
static int tcp_connect(const char *host, int port, int timeout_ms, char *err, size_t errcap){
    char portstr[16]; snprintf(portstr, sizeof portstr, "%d", port);
    struct addrinfo hints, *res = NULL, *p;
    memset(&hints, 0, sizeof hints);
    hints.ai_family = AF_INET;            /* FTP PASV 227 trả IPv4 -> dùng IPv4 cho control luôn */
    hints.ai_socktype = SOCK_STREAM;
    if(getaddrinfo(host, portstr, &hints, &res) != 0 || !res){
        set_err(err, errcap, "ftp: không phân giải được host");
        if(res) freeaddrinfo(res);
        return -1;
    }
    int fd = -1;
    for(p = res; p; p = p->ai_next){
        fd = socket(p->ai_family, p->ai_socktype, p->ai_protocol);
        if(fd < 0) continue;
        set_timeout(fd, timeout_ms);
        if(connect(fd, p->ai_addr, p->ai_addrlen) == 0) break;
        close(fd); fd = -1;
    }
    freeaddrinfo(res);
    if(fd < 0) set_err(err, errcap, "ftp: không kết nối được server");
    return fd;
}

/* Đọc một dòng phản hồi FTP (tới '\n'), trả mã 3 chữ số, hoặc -1. buf giữ dòng cuối đọc được.
   Xử lý phản hồi nhiều dòng "ddd-...": đọc tới dòng "ddd " (space). */
static int ftp_read_reply(int fd, char *buf, size_t cap){
    char line[1024];
    int code = -1;
    for(;;){
        size_t n = 0;
        /* đọc 1 dòng từng byte (control conn nhỏ) */
        while(n + 1 < sizeof line){
            char c; ssize_t r = recv(fd, &c, 1, 0);
            if(r <= 0){ return -1; }
            line[n++] = c;
            if(c == '\n') break;
        }
        line[n] = 0;
        if(buf && cap){ snprintf(buf, cap, "%s", line); }
        if(n >= 4 && line[0]>='0'&&line[0]<='9' && line[1]>='0'&&line[1]<='9' && line[2]>='0'&&line[2]<='9'){
            int c3 = (line[0]-'0')*100 + (line[1]-'0')*10 + (line[2]-'0');
            if(line[3] == ' '){ code = c3; break; }   /* dòng cuối của reply */
            /* line[3]=='-' -> reply nhiều dòng, tiếp tục đọc */
        }
    }
    return code;
}

/* Gửi "CMD\r\n" rồi đọc reply. Trả mã, hoặc -1. */
static int ftp_cmd(int fd, const char *cmd, char *reply, size_t rcap){
    char line[1100];
    int len = snprintf(line, sizeof line, "%s\r\n", cmd);
    if(len <= 0 || (size_t)len >= sizeof line) return -1;
    ssize_t off = 0;
    while(off < len){
        ssize_t w = send(fd, line + off, (size_t)(len - off), MSG_NOSIGNAL);
        if(w <= 0) return -1;
        off += w;
    }
    return ftp_read_reply(fd, reply, rcap);
}

/* Parse "227 Entering Passive Mode (h1,h2,h3,h4,p1,p2)." -> ip (chuỗi) + port. */
static int parse_pasv(const char *reply, char *ip, size_t ipcap, int *port){
    const char *o = strchr(reply, '(');
    if(!o) return -1;
    int h1,h2,h3,h4,p1,p2;
    if(sscanf(o, "(%d,%d,%d,%d,%d,%d)", &h1,&h2,&h3,&h4,&p1,&p2) != 6) return -1;
    if(h1<0||h1>255||h2<0||h2>255||h3<0||h3>255||h4<0||h4>255||p1<0||p1>255||p2<0||p2>255) return -1;
    snprintf(ip, ipcap, "%d.%d.%d.%d", h1,h2,h3,h4);
    *port = p1*256 + p2;
    return 0;
}

/* Đăng nhập + chuyển binary + mở PASV. Trả fd data (>=0) + *ctrl_ok; -1 nếu lỗi. */
static int ftp_login_pasv(const char *host, int port, const char *user, const char *pass,
                          int timeout_ms, int *ctrl_fd_out, char *err, size_t errcap){
    char reply[1024];
    int ctrl = tcp_connect(host, port>0?port:21, timeout_ms, err, errcap);
    if(ctrl < 0) return -1;
    if(ftp_read_reply(ctrl, reply, sizeof reply) != 220){ set_err(err,errcap,"ftp: banner không phải 220"); close(ctrl); return -1; }
    char cmd[600];
    snprintf(cmd, sizeof cmd, "USER %s", (user && *user)?user:"anonymous");
    int c = ftp_cmd(ctrl, cmd, reply, sizeof reply);
    if(c == 331){
        snprintf(cmd, sizeof cmd, "PASS %s", (pass)?pass:"anonymous@");
        c = ftp_cmd(ctrl, cmd, reply, sizeof reply);
    }
    if(c != 230){ set_err(err,errcap,"ftp: đăng nhập thất bại"); close(ctrl); return -1; }
    if(ftp_cmd(ctrl, "TYPE I", reply, sizeof reply) != 200){ set_err(err,errcap,"ftp: TYPE I thất bại"); close(ctrl); return -1; }
    if(ftp_cmd(ctrl, "PASV", reply, sizeof reply) != 227){ set_err(err,errcap,"ftp: PASV thất bại"); close(ctrl); return -1; }
    char dip[64]; int dport = 0;
    if(parse_pasv(reply, dip, sizeof dip, &dport) != 0){ set_err(err,errcap,"ftp: không phân tích được PASV"); close(ctrl); return -1; }
    int data = tcp_connect(dip, dport, timeout_ms, err, errcap);
    if(data < 0){ close(ctrl); return -1; }
    *ctrl_fd_out = ctrl;
    return data;
}

int moc_ftp_get(const char *host, int port, const char *user, const char *pass,
                const char *remote, const char *localpath, int timeout_ms, char *err, size_t errcap){
    if(!host || !remote || !localpath){ set_err(err,errcap,"ftp.get: tham số thiếu"); return 1; }
    int ctrl = -1;
    int data = ftp_login_pasv(host, port, user, pass, timeout_ms, &ctrl, err, errcap);
    if(data < 0) return 1;
    char reply[1024], cmd[1100];
    snprintf(cmd, sizeof cmd, "RETR %s", remote);
    int c = ftp_cmd(ctrl, cmd, reply, sizeof reply);
    if(c != 150 && c != 125){ set_err(err,errcap,"ftp.get: RETR bị từ chối"); close(data); close(ctrl); return 1; }
    FILE *f = fopen(localpath, "wb");
    if(!f){ set_err(err,errcap,"ftp.get: không mở được tệp local"); close(data); close(ctrl); return 1; }
    char bufr[8192]; ssize_t r; int ok = 1;
    while((r = recv(data, bufr, sizeof bufr, 0)) > 0){
        if(fwrite(bufr, 1, (size_t)r, f) != (size_t)r){ ok = 0; break; }
    }
    if(r < 0) ok = 0;
    fclose(f);
    close(data);                                   /* đóng data -> server gửi 226 */
    int fin = ftp_read_reply(ctrl, reply, sizeof reply);
    ftp_cmd(ctrl, "QUIT", reply, sizeof reply);
    close(ctrl);
    if(!ok){ set_err(err,errcap,"ftp.get: lỗi nhận/ghi dữ liệu"); remove(localpath); return 1; }
    if(fin != 226 && fin != 250){ set_err(err,errcap,"ftp.get: không hoàn tất (thiếu 226)"); return 1; }
    return 0;
}

int moc_ftp_put(const char *host, int port, const char *user, const char *pass,
                const char *remote, const char *localpath, int timeout_ms, char *err, size_t errcap){
    if(!host || !remote || !localpath){ set_err(err,errcap,"ftp.put: tham số thiếu"); return 1; }
    FILE *f = fopen(localpath, "rb");
    if(!f){ set_err(err,errcap,"ftp.put: không mở được tệp local"); return 1; }
    int ctrl = -1;
    int data = ftp_login_pasv(host, port, user, pass, timeout_ms, &ctrl, err, errcap);
    if(data < 0){ fclose(f); return 1; }
    char reply[1024], cmd[1100];
    snprintf(cmd, sizeof cmd, "STOR %s", remote);
    int c = ftp_cmd(ctrl, cmd, reply, sizeof reply);
    if(c != 150 && c != 125){ set_err(err,errcap,"ftp.put: STOR bị từ chối"); fclose(f); close(data); close(ctrl); return 1; }
    char bufr[8192]; size_t rd; int ok = 1;
    while((rd = fread(bufr, 1, sizeof bufr, f)) > 0){
        size_t off = 0;
        while(off < rd){
            ssize_t w = send(data, bufr + off, rd - off, MSG_NOSIGNAL);
            if(w <= 0){ ok = 0; break; }
            off += (size_t)w;
        }
        if(!ok) break;
    }
    if(ferror(f)) ok = 0;
    fclose(f);
    close(data);                                   /* đóng data -> server gửi 226 */
    int fin = ftp_read_reply(ctrl, reply, sizeof reply);
    ftp_cmd(ctrl, "QUIT", reply, sizeof reply);
    close(ctrl);
    if(!ok){ set_err(err,errcap,"ftp.put: lỗi gửi dữ liệu"); return 1; }
    if(fin != 226 && fin != 250){ set_err(err,errcap,"ftp.put: không hoàn tất (thiếu 226)"); return 1; }
    return 0;
}
