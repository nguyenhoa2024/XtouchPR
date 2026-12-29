/* ftpapi.c — test FtpBackend.c bằng FTP mock server tối giản TRONG CÙNG tiến trình (pthread).
   Round-trip: moc_ftp_put rồi moc_ftp_get, so khớp nội dung. RFC959 passive, binary. localhost.
   Phiên 3 (FA29): máy chủ RST kết nối dữ liệu giữa lúc tải lên 16 MiB -> moc_ftp_put phải TRẢ LỖI; tiến trình KHÔNG được
   chết vì SIGPIPE (test không bỏ qua SIGPIPE toàn cục — máy chủ giả tự ghi bằng MSG_NOSIGNAL). */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <signal.h>
#include <poll.h>
#include <errno.h>
#include <time.h>
#include <sys/stat.h>
#include "FtpBackend.h"

static unsigned char g_store[65536];
static size_t g_store_len = 0;

static int read_line(int fd, char *buf, size_t cap){
    size_t n=0;
    while(n+1<cap){ char c; ssize_t r=recv(fd,&c,1,0); if(r<=0) return (int)n?(int)n:-1; buf[n++]=c; if(c=='\n') break; }
    buf[n]=0; return (int)n;
}
static void sends(int fd, const char *s){ (void)!send(fd, s, strlen(s), MSG_NOSIGNAL); }
static int g_elsewhere = 0, g_quiet = 0;   /* PASV names an address where nobody listens; after the data nothing more is said */
static int g_abort_stor = 0;   /* phiên 3: STOR -> RST kết nối dữ liệu + điều khiển (máy chủ sập) */
static int g_rst_reached = 0;  /* R33-11/R34-11: 2 = máy chủ nhận >= 64 KiB rồi mới RST (client đang gửi); 1 hết giờ, 3 EOF, 4 lỗi */
static int write_all(int fd, const void *p, size_t n){
    const char *c = (const char*)p;
    while(n){ ssize_t w = write(fd, c, n); if(w < 0){ if(errno == EINTR) continue; return -1; } c += w; n -= (size_t)w; }
    return 0;
}

/* Mở listener 127.0.0.1:0, trả fd + *port. */
static int listen_any(int *port){
    int fd=socket(AF_INET,SOCK_STREAM,0); if(fd<0) return -1;
    int one=1; setsockopt(fd,SOL_SOCKET,SO_REUSEADDR,&one,sizeof one);
    struct sockaddr_in a; memset(&a,0,sizeof a); a.sin_family=AF_INET; a.sin_addr.s_addr=htonl(INADDR_LOOPBACK); a.sin_port=0;
    if(bind(fd,(struct sockaddr*)&a,sizeof a)!=0){ close(fd); return -1; }
    if(listen(fd,4)!=0){ close(fd); return -1; }
    socklen_t sl=sizeof a; getsockname(fd,(struct sockaddr*)&a,&sl); *port=ntohs(a.sin_port);
    return fd;
}

static void handle_session(int ctrl){
    sends(ctrl,"220 mock ready\r\n");
    char line[1200];
    int datafd=-1;
    for(;;){
        int n=read_line(ctrl,line,sizeof line); if(n<=0) break;
        if(!strncmp(line,"USER",4)) sends(ctrl,"331 need password\r\n");
        else if(!strncmp(line,"PASS",4)) sends(ctrl,"230 logged in\r\n");
        else if(!strncmp(line,"TYPE",4)) sends(ctrl,"200 type ok\r\n");
        else if(!strncmp(line,"PASV",4)){
            int dport=0; int dl=listen_any(&dport);
            char msg[128]; snprintf(msg,sizeof msg,"227 Entering Passive Mode (%s,%d,%d)\r\n",g_elsewhere?"127,0,0,9":"127,0,0,1",dport/256,dport%256);
            sends(ctrl,msg);
            struct pollfd come={dl,POLLIN,0}; datafd=poll(&come,1,4000)==1?accept(dl,NULL,NULL):-1; close(dl);   /* client kết nối ngay sau khi đọc 227 */
        }
        else if(!strncmp(line,"SIZE",4)){
            char reply[64];
            snprintf(reply,sizeof reply,"213 %zu\r\n",g_store_len);
            sends(ctrl,reply);
        }
        else if(!strncmp(line,"STOR",4) && g_abort_stor){
            /* Máy chủ sập giữa lúc nhận: RST CẢ kết nối dữ liệu lẫn điều khiển. Client: send dữ liệu -> ECONNRESET;
               đọc trả lời điều khiển -> ECONNRESET (lỗi đã "tiêu"); gửi QUIT -> EPIPE = SIGPIPE nếu không chặn. */
            sends(ctrl,"150 ok to send\r\n");
            struct linger lg = { 1, 0 };
            if(datafd>=0){
                /* R34-11: chỉ ghi "đã tới" khi THẬT SỰ nhận >= 64 KiB dữ liệu tải lên (client đang gửi giữa chừng tệp 16 MiB);
                   hết giờ / EOF / lỗi socket ghi riêng. */
                static char sink[65536]; size_t got = 0; g_rst_reached = 1;   /* 1 = hết giờ */
                while(got < sizeof sink){
                    struct pollfd pf = { datafd, POLLIN, 0 };
                    int pr = poll(&pf, 1, 2000);
                    if(pr == 0) break;                                           /* hết giờ (giữ 1) */
                    if(pr < 0){ if(errno == EINTR) continue; g_rst_reached = 4; break; }   /* R35-08: lỗi poll riêng */
                    ssize_t n = recv(datafd, sink, sizeof sink - got, 0);
                    if(n == 0){ g_rst_reached = 3; break; }                    /* EOF: client không gửi giữa chừng */
                    if(n < 0){ if(errno == EINTR || errno == EAGAIN) continue; g_rst_reached = 4; break; }
                    got += (size_t)n;
                }
                if(got >= sizeof sink) g_rst_reached = 2;               /* 2 = đã nhận >= 64 KiB, client đang gửi */
                setsockopt(datafd, SOL_SOCKET, SO_LINGER, &lg, sizeof lg);
                close(datafd); datafd=-1;
            }
            setsockopt(ctrl, SOL_SOCKET, SO_LINGER, &lg, sizeof lg);
            close(ctrl);
            return;
        }
        else if(!strncmp(line,"STOR",4)){
            sends(ctrl,"150 ok to send\r\n");
            g_store_len=0; ssize_t r;
            while(datafd>=0 && (r=recv(datafd,g_store+g_store_len,sizeof g_store-g_store_len,0))>0){ g_store_len+=(size_t)r; }
            if(datafd>=0){ close(datafd); datafd=-1; }
            sends(ctrl,"226 transfer complete\r\n");
        }
        else if(!strncmp(line,"RETR",4)){
            sends(ctrl,"150 opening data\r\n");
            size_t off=0; while(datafd>=0 && off<g_store_len){ ssize_t w=send(datafd,g_store+off,g_store_len-off,0); if(w<=0) break; off+=(size_t)w; }
            if(datafd>=0){ close(datafd); datafd=-1; }
            if(g_quiet){ char c; while(recv(ctrl,&c,1,0)>0){} break; }
            sends(ctrl,"226 transfer complete\r\n");
        }
        else if(!strncmp(line,"QUIT",4)){ sends(ctrl,"221 bye\r\n"); break; }
        else sends(ctrl,"502 not implemented\r\n");
    }
    if(datafd>=0) close(datafd);
    close(ctrl);
}

static int g_ctrl_listen=-1;
static void* server_main(void *arg){
    (void)arg;
    for(int s=0;s<5;s++){                 /* 3 phiên: put, get, put bị máy chủ huỷ giữa chừng */
        if(s==2) g_abort_stor=1;
        int c=accept(g_ctrl_listen,NULL,NULL); if(c<0) break; handle_session(c);
    }
    close(g_ctrl_listen);
    return NULL;
}

static void *one_session(void *arg){ int l=*(int*)arg, c=accept(l,NULL,NULL); if(c>=0) handle_session(c); return NULL; }
static double clock_now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return (double)t.tv_sec+(double)t.tv_nsec/1e9; }
/* A file of the server, with its own listener: 0 = done. */
static int fetch(const char *dst, char *err, size_t cap){
    int port=0, l=listen_any(&port); pthread_t th; if(l<0 || pthread_create(&th,NULL,one_session,&l)) return -1;
    int rc=moc_ftp_get("127.0.0.1",port,"u","p","remote.bin",dst,3000,err,cap);
    pthread_join(th,NULL); close(l); return rc;
}
static int stop_now(void *ctx){ (void)ctx; return 1; }

int main(void){
    int ctrlport=0;
    g_ctrl_listen=listen_any(&ctrlport);
    if(g_ctrl_listen<0){ fprintf(stderr,"listen fail\n"); return 2; }
    pthread_t th; if(pthread_create(&th,NULL,server_main,NULL)!=0){ fprintf(stderr,"thread fail\n"); return 2; }

    /* chuẩn bị tệp local nguồn */
    char src[]="/tmp/moc-ftp-src.XXXXXX"; int sf=mkstemp(src);
    const char *payload="XtouchPR FTP round-trip \x01\x02\x03 end";
    if(sf < 0 || write_all(sf,payload,strlen(payload))){ fprintf(stderr,"tạo tệp nguồn lỗi\n"); return 1; }
    close(sf);
    char dst[]="/tmp/moc-ftp-dst.XXXXXX"; int df=mkstemp(dst);
    if(df < 0){ fprintf(stderr,"mkstemp lỗi\n"); return 1; }
    close(df); remove(dst);

    char err[256];
    int rc1=moc_ftp_put("127.0.0.1",ctrlport,"u","p","remote.bin",src,5000,err,sizeof err);
    if(rc1){ fprintf(stderr,"PUT fail: %s\n",err); return 1; }
    int rc2=moc_ftp_get("127.0.0.1",ctrlport,"u","p","remote.bin",dst,5000,err,sizeof err);
    if(rc2){ fprintf(stderr,"GET fail: %s\n",err); return 1; }

    /* phiên 3: tải lên 16 MiB, máy chủ RST giữa chừng -> lỗi (không SIGPIPE) */
    struct sigaction sa; sigaction(SIGPIPE, NULL, &sa);
    if(sa.sa_handler == SIG_IGN){ fprintf(stderr,"test sai: SIGPIPE đang bị bỏ qua — không kiểm được\n"); return 1; }
    char big[]="/tmp/moc-ftp-big.XXXXXX"; int bf=mkstemp(big);
    if(bf < 0){ fprintf(stderr,"mkstemp lỗi\n"); return 1; }
    { static char blk[65536]; memset(blk,'x',sizeof blk);
      for(int i=0;i<256;i++) if(write_all(bf,blk,sizeof blk)){ fprintf(stderr,"ghi tệp 16 MiB lỗi\n"); close(bf); remove(big); return 1; }
      struct stat stb; if(fstat(bf,&stb) || stb.st_size != 16L*1024*1024){ fprintf(stderr,"tệp 16 MiB sai kích thước\n"); close(bf); remove(big); return 1; }
      close(bf); }
    int rc3=moc_ftp_put("127.0.0.1",ctrlport,"u","p","big.bin",big,5000,err,sizeof err);
    remove(big);
    if(rc3==0){ fprintf(stderr,"PUT bị huỷ lẽ ra lỗi nhưng báo thành công\n"); return 1; }

    MocFtp t={.resume=1,.chunk=4};
    char why[128];
    if(!moc_ftp_transfer(&t,"127.0.0.1",ctrlport,"u","p","remote.bin",dst,0,why,sizeof why)
       || !strstr(why,"REST") || t.start!=(int64_t)strlen(payload)) return 1;
    t.cancel=stop_now;
    if(!moc_ftp_transfer(&t,"127.0.0.1",ctrlport,"u","p","remote.bin",dst,0,why,sizeof why)) return 1;
    pthread_join(th,NULL);
    if(g_rst_reached != 2){ fprintf(stderr,"máy chủ chưa tới nhánh RST khi client đang gửi (g_rst_reached=%d) — test không chứng minh gì\n", g_rst_reached); return 1; }

    /* the data come from the server that was asked, whatever address it names */
    char two[]="/tmp/moc-ftp-two.XXXXXX"; int tf=mkstemp(two); if(tf<0) return 1; close(tf);
    g_elsewhere=1; if(fetch(two,why,sizeof why)){ fprintf(stderr,"another address in the PASV answer: %s\n",why); return 1; } g_elsewhere=0;
    /* a server that says nothing after the data: an error in the time of MOC_FTP_REPLY_MS */
    alarm(30); g_quiet=1; double began=clock_now(); int quiet=fetch(two,why,sizeof why); double took=clock_now()-began; g_quiet=0; alarm(0); remove(two);
    if(!quiet || took>10){ fprintf(stderr,"quiet server: rc %d after %.1f s\n",quiet,took); return 1; }
    /* so khớp */
    FILE *f=fopen(dst,"rb"); if(!f){ fprintf(stderr,"open dst fail\n"); return 1; }
    char got[256]; size_t gl=fread(got,1,sizeof got,f); fclose(f);
    remove(src); remove(dst);
    if(gl!=strlen(payload) || memcmp(got,payload,gl)!=0){ fprintf(stderr,"MISMATCH len=%zu\n",gl); return 1; }
    printf("FTPAPI OK (round-trip %zu bytes; huỷ giữa chừng -> lỗi \"%s\", không SIGPIPE)\n", gl, err);
    return 0;
}
