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
#include <time.h>
#include <sys/stat.h>
#include <poll.h>
#include <fcntl.h>
#include "FreshFile.h"         /* after every system header (Lua/mocpath.h) */

/* Mỗi phiên chạy trên một luồng, không giữ con trỏ sau khi trả kết quả. */
static _Thread_local MocFtp *active;
static double seconds(void){
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + ts.tv_nsec / 1e9;
}
static int cancelled(void){ return active && active->cancel && active->cancel(active->ctx); }
static _Thread_local double deadline;
/* The last reply after the data and the farewell: a server that has gone quiet does not hold the script for ever. Storing a large upload can take a while. */
#ifndef MOC_FTP_REPLY_MS
#define MOC_FTP_REPLY_MS 120000
#endif
#define MOC_FTP_QUIT_MS 5000
static void within(int ms){ deadline = seconds() + ms/1000.0; }
static int ready(int fd, short events){
    if(!active) return 1;
    struct pollfd p = {fd, events, 0};
    while(!cancelled()){
        int ms = 50;
        if(deadline){
            double left = (deadline - seconds()) * 1000;
            if(left <= 0) break;
            if(left < ms) ms = (int)left + 1;
        }
        int r = poll(&p,1,ms);
        if(r > 0) return 1;
        if(r < 0 && errno != EINTR) break;
    }
    return 0;
}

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
    if(timeout_ms <= 0) timeout_ms = 10000;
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
        if(active && fcntl(fd,F_SETFL,O_NONBLOCK)<0){ close(fd); fd=-1; continue; }
        if(connect(fd, p->ai_addr, p->ai_addrlen) == 0) break;
        if(active && errno==EINPROGRESS && ready(fd,POLLOUT)){
            int e=0; socklen_t len=sizeof e;
            if(!getsockopt(fd,SOL_SOCKET,SO_ERROR,&e,&len) && !e) break;
        }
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
            if(!ready(fd,POLLIN)) return -1;
            char c; ssize_t r = recv(fd, &c, 1, 0);
            if(r<0 && (errno==EINTR || (active && errno==EAGAIN))) continue;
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
        if(!ready(fd,POLLOUT)) return -1;
        ssize_t w = send(fd, line + off, (size_t)(len - off), MSG_NOSIGNAL);
        if(w<0 && (errno==EINTR || (active && errno==EAGAIN))) continue;
        if(w <= 0) return -1;
        off += w;
    }
    return ftp_read_reply(fd, reply, rcap);
}

/* Parse "227 Entering Passive Mode (h1,h2,h3,h4,p1,p2)." -> port. */
static int parse_pasv(const char *reply, int *port){
    const char *o = strchr(reply, '(');
    if(!o) return -1;
    int h1,h2,h3,h4,p1,p2;
    if(sscanf(o, "(%d,%d,%d,%d,%d,%d)", &h1,&h2,&h3,&h4,&p1,&p2) != 6) return -1;
    if(h1<0||h1>255||h2<0||h2>255||h3<0||h3>255||h4<0||h4>255||p1<0||p1>255||p2<0||p2>255 || !(p1|p2)) return -1;
    *port = p1*256 + p2;
    return 0;
}

/* Kết nối + đăng nhập. Trả fd điều khiển, -1 nếu lỗi. */
static int ftp_login(const char *host, int port, const char *user, const char *pass, int timeout_ms, char *err, size_t errcap){
    char reply[1024];
    if((user && (strpbrk(user,"\r\n") || strlen(user) > 594)) || (pass && (strpbrk(pass,"\r\n") || strlen(pass) > 594))){ set_err(err,errcap,"ftp: tham số không hợp lệ"); return -1; }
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
    return ctrl;
}
/* Chuyển binary + mở kênh dữ liệu PASV trên phiên đã đăng nhập. Trả fd dữ liệu, -1 nếu lỗi (kênh điều khiển do nơi gọi đóng). */
static int ftp_pasv(int ctrl, int timeout_ms, char *err, size_t errcap){
    char reply[1024], dip[64]; int dport = 0;
    if(ftp_cmd(ctrl, "TYPE I", reply, sizeof reply) != 200){ set_err(err,errcap,"ftp: TYPE I thất bại"); return -1; }
    if(ftp_cmd(ctrl, "PASV", reply, sizeof reply) != 227){ set_err(err,errcap,"ftp: PASV thất bại"); return -1; }
    if(parse_pasv(reply, &dport) != 0){ set_err(err,errcap,"ftp: không phân tích được PASV"); return -1; }
    /* The data come from the server itself: only the port of its answer counts (as curl does). A server behind a router names an address nobody can reach. */
    struct sockaddr_in peer; socklen_t len = sizeof peer;
    if(getpeername(ctrl, (struct sockaddr*)&peer, &len) || peer.sin_family != AF_INET || !inet_ntop(AF_INET, &peer.sin_addr, dip, sizeof dip)){ set_err(err,errcap,"ftp: không kết nối được server"); return -1; }
    return tcp_connect(dip, dport, timeout_ms, err, errcap);
}
/* Đăng nhập + mở kênh dữ liệu. Trả fd dữ liệu (>=0) + *ctrl_fd_out; -1 nếu lỗi. */
static int ftp_login_pasv(const char *host, int port, const char *user, const char *pass,
                          int timeout_ms, int *ctrl_fd_out, char *err, size_t errcap){
    int ctrl = ftp_login(host, port, user, pass, timeout_ms, err, errcap);
    if(ctrl < 0) return -1;
    int data = ftp_pasv(ctrl, timeout_ms, err, errcap);
    if(data < 0){ close(ctrl); return -1; }
    *ctrl_fd_out = ctrl;
    return data;
}
/* ftp.cmd: đăng nhập, gửi `cmd` (rỗng = bỏ qua) ở thư mục mặc định sau đăng nhập, rồi nhận dữ liệu của đường dẫn: kết thúc bằng "/" hoặc rỗng -> danh sách thư mục, còn lại -> nội dung tệp.
   Lệnh bị máy chủ từ chối (mã >= 400) hoặc phần nhận dữ liệu hỏng -> lỗi. *out do nơi gọi free(); tối đa 32 MiB. */
int moc_ftp_cmd(const char *host, int port, const char *user, const char *pass, const char *path, const char *cmd, int timeout_ms, char **out, size_t *outn, char *err, size_t errcap){
    char reply[1024], line[1100]; *out = NULL; *outn = 0;
    if(strpbrk(cmd, "\r\n") || strpbrk(path, "\r\n")){ set_err(err,errcap,"ftp.cmd: lệnh chứa xuống dòng"); return 1; }
    int ctrl = ftp_login(host, port, user, pass, timeout_ms, err, errcap), data = -1, rc = 1;
    if(ctrl < 0) return 1;
    char *buf = NULL; size_t n = 0, cap = 0, len = strlen(path); int dir = !len || path[len-1] == '/';
    if(*cmd == 1){                                                         /* "\1CMD": only this command on the control channel; *out = its reply line */
        int c = ftp_cmd(ctrl, "TYPE I", reply, sizeof reply);
        if(c > 0) c = ftp_cmd(ctrl, cmd + 1, reply, sizeof reply);
        if(c < 0) set_err(err,errcap,"ftp.cmd: mất kết nối");
        else if(!(buf = strdup(reply))) set_err(err,errcap,"ftp: thiếu bộ nhớ");
        else { within(MOC_FTP_QUIT_MS); ftp_cmd(ctrl, "QUIT", line, sizeof line); buf[n = strcspn(buf,"\r\n")] = 0; *out = buf; *outn = n; buf = NULL; rc = 0; }
        goto done;
    }
    if(*cmd){
        int c = ftp_cmd(ctrl, cmd, reply, sizeof reply);
        if(c < 0 || c >= 400){ snprintf(line, sizeof line, "ftp.cmd: %.200s", c < 0 ? "mất kết nối" : reply); line[strcspn(line,"\r\n")] = 0; set_err(err,errcap,line); goto done; }
    }
    if(dir && len){
        if((size_t)snprintf(line, sizeof line, "CWD %.*s", (int)(len > 1 ? len-1 : len), path) >= sizeof line || ftp_cmd(ctrl, line, reply, sizeof reply) != 250){ set_err(err,errcap,"ftp.cmd: không vào được thư mục trong URL"); goto done; }
    }
    if((data = ftp_pasv(ctrl, timeout_ms, err, errcap)) < 0) goto done;
    if(dir) snprintf(line, sizeof line, "LIST");
    else if((size_t)snprintf(line, sizeof line, "RETR %s", path) >= sizeof line){ set_err(err,errcap,"ftp.cmd: đường dẫn quá dài"); goto done; }
    int c = ftp_cmd(ctrl, line, reply, sizeof reply);
    if(c != 150 && c != 125){ set_err(err,errcap, dir ? "ftp.cmd: không lấy được danh sách thư mục" : "ftp.cmd: không đọc được tệp trong URL"); goto done; }
    deadline=0;
    for(;;){
        if(n == cap){ size_t nc = cap ? cap*2 : 8192; char *nb = nc > 32u*1024u*1024u ? NULL : (char*)realloc(buf, nc); if(!nb){ set_err(err,errcap,"ftp.cmd: dữ liệu quá lớn"); goto done; } buf = nb; cap = nc; }
        if(!ready(data,POLLIN)){ set_err(err,errcap,"ftp.cmd: đã huỷ"); goto done; }
        ssize_t r = recv(data, buf + n, cap - n, 0);
        if(r<0 && (errno==EINTR || (active && errno==EAGAIN))) continue;
        if(r < 0){ set_err(err,errcap,"ftp.cmd: lỗi nhận dữ liệu"); goto done; }
        if(!r) break;
        n += (size_t)r;
    }
    close(data); data = -1; within(MOC_FTP_REPLY_MS);
    c = ftp_read_reply(ctrl, reply, sizeof reply);
    if(c != 226 && c != 250){ set_err(err,errcap,"ftp.cmd: không hoàn tất (thiếu 226)"); goto done; }
    within(MOC_FTP_QUIT_MS); ftp_cmd(ctrl, "QUIT", reply, sizeof reply);
    *out = buf; *outn = n; buf = NULL; rc = 0;
done:
    if(data >= 0) close(data);
    close(ctrl); free(buf);
    return rc;
}

int moc_ftp_transfer(MocFtp *t, const char *host, int port, const char *user, const char *pass,
                     const char *remote, const char *path, int ms, char *err, size_t cap){
    int ctrl=-1, data=-1, rc=1;
    char reply[1024], cmd[1100], *buf=NULL;
    FILE *f=NULL;
    FreshFile fresh={0};
    struct stat st;
    size_t chunk=t->chunk ? t->chunk : 65536;
    t->total=-1; t->start=t->count=0; t->speed=0;
    active=t;
    deadline=seconds()+(ms>0 ? ms/1000.0 : 10);
#define FAIL(msg) do{ set_err(err,cap,msg); goto done; }while(0)
    if(!host || !remote || !path || strlen(remote)>1090 || strpbrk(remote,"\r\n") ||
       (user && (strpbrk(user,"\r\n") || strlen(user)>594)) ||
       (pass && (strpbrk(pass,"\r\n") || strlen(pass)>594))) FAIL("ftp: tham số không hợp lệ");
    if(chunk>64u*1024u*1024u || !(buf=malloc(chunk))) FAIL("ftp: bộ đệm quá lớn");
    if(!stat(path,&st) && !S_ISREG(st.st_mode)) FAIL("ftp: đường dẫn không phải tệp thường");          /* FIFO/thiết bị: mở sẽ treo luồng */
    if(t->upload){
        f=fopen(path,"rb");
        if(!f || fstat(fileno(f),&st) || !S_ISREG(st.st_mode)) FAIL("ftp: không đọc được tệp");
        t->total=st.st_size;
    }else if(t->resume){
        if(!stat(path,&st)) t->start=st.st_size;
        else if(errno!=ENOENT) FAIL("ftp: không lấy được kích thước tệp");
    }
    data=ftp_login_pasv(host,port,user,pass,ms,&ctrl,err,cap);
    if(data<0) goto done;
    if(!t->upload || t->resume){
        snprintf(cmd,sizeof cmd,"SIZE %s",remote);
        int c=ftp_cmd(ctrl,cmd,reply,sizeof reply);
        if(c==213){
            char *end;
            errno=0;
            long long n=strtoll(reply+4,&end,10);
            if(errno || n<0 || end==reply+4 || (*end!='\r' && *end!='\n')) FAIL("ftp: SIZE không hợp lệ");
            if(t->upload) t->start=n;
            else t->total=n;
        }else if(c<0 || t->start || (t->upload && c!=550)) FAIL("ftp: không xác định được vị trí tiếp tục");
    }
    if(t->start){
        if((t->total>=0 && t->start>t->total) || (t->upload && fseeko(f,t->start,SEEK_SET)))
            FAIL("ftp: vị trí tiếp tục vượt kích thước tệp");
        snprintf(cmd,sizeof cmd,"REST %lld",(long long)t->start);
        if(ftp_cmd(ctrl,cmd,reply,sizeof reply)!=350) FAIL("ftp: máy chủ từ chối REST");
    }
    snprintf(cmd,sizeof cmd,"%s %s",t->upload?"STOR":"RETR",remote);
    int c=ftp_cmd(ctrl,cmd,reply,sizeof reply);
    if(c!=150 && c!=125) FAIL("ftp: máy chủ từ chối truyền tệp");
    deadline=0;
    if(!t->upload){
        f=t->resume?fopen(path,"ab"):fresh_open(&fresh,path);
        if(!f || fstat(fileno(f),&st) || st.st_size!=t->start) FAIL("ftp: không mở được tệp đích");
    }
    double began=seconds();
    for(;;){
        size_t n=t->upload ? fread(buf,1,chunk,f) : chunk, off=0;
        if(ferror(f)) FAIL("ftp: lỗi đọc");
        while(off<n){
            if(!ready(data,t->upload?POLLOUT:POLLIN)) FAIL("ftp: đã huỷ");
            ssize_t r=t->upload ? send(data,buf+off,n-off,MSG_NOSIGNAL) : recv(data,buf+off,n-off,0);
            if(r<0 && (errno==EINTR || errno==EAGAIN)) continue;
            if(r<0 || (!r && t->upload)) FAIL("ftp: lỗi truyền dữ liệu");
            if(!r) break;
            off+=(size_t)r;
        }
        if(!off) break;
        if(off>(uint64_t)(INT64_MAX-t->start-t->count) ||
           (t->total>=0 && (int64_t)off>t->total-t->start-t->count)) FAIL("ftp: sai kích thước");
        if(!t->upload && fwrite(buf,1,off,f)!=off) FAIL("ftp: lỗi ghi");
        t->count+=(int64_t)off;
        double dt=seconds()-began;
        t->speed=dt>0?t->count/dt:0;
        if(t->progress && t->progress(t->ctx,t->total,t->start,t->count,t->speed)){
            rc=cancelled()?1:0;                                              /* hàm gọi lại bảo ngừng: giữ phần đã tải */
            goto done;
        }
        if(off<chunk) break;
    }
    close(data); data=-1; within(MOC_FTP_REPLY_MS);
    c=ftp_read_reply(ctrl,reply,sizeof reply);
    if(c!=226 && c!=250) FAIL("ftp: không hoàn tất");
    if(t->total<0) t->total=t->start+t->count;
    if(t->total!=t->start+t->count) FAIL("ftp: thiếu dữ liệu");
    rc=0;
done:
    if(f && fclose(f)){ set_err(err,cap,"ftp: lỗi đóng tệp"); rc=1; }
    if(fresh_done(&fresh,!rc)){ set_err(err,cap,"ftp: không thay được tệp đích"); rc=1; }
    if(data>=0) close(data);
    if(ctrl>=0) close(ctrl);
    free(buf);
    active=NULL;
    return rc;
#undef FAIL
}

int moc_ftp_get(const char *host, int port, const char *user, const char *pass,
                const char *remote, const char *path, int ms, char *err, size_t cap){
    MocFtp t={0};
    return moc_ftp_transfer(&t,host,port,user,pass,remote,path,ms,err,cap);
}
int moc_ftp_put(const char *host, int port, const char *user, const char *pass,
                const char *remote, const char *path, int ms, char *err, size_t cap){
    MocFtp t={.upload=1};
    return moc_ftp_transfer(&t,host,port,user,pass,remote,path,ms,err,cap);
}

int moc_ftp_command(MocFtp *t,const char *host,int port,const char *user,const char *pass,
                    const char *path,const char *cmd,int ms,char **out,size_t *n,char *err,size_t cap){
    active=t; deadline=seconds()+ms/1000.0;
    int rc=moc_ftp_cmd(host,port,user,pass,path,cmd,ms,out,n,err,cap);
    active=NULL;
    return rc;
}
