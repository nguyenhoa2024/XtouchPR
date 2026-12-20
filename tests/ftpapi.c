/* ftpapi.c — test FtpBackend.c bằng FTP mock server tối giản TRONG CÙNG tiến trình (pthread).
   Round-trip: moc_ftp_put rồi moc_ftp_get, so khớp nội dung. RFC959 passive, binary. localhost. */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include "FtpBackend.h"

static unsigned char g_store[65536];
static size_t g_store_len = 0;

static int read_line(int fd, char *buf, size_t cap){
    size_t n=0;
    while(n+1<cap){ char c; ssize_t r=recv(fd,&c,1,0); if(r<=0) return (int)n?(int)n:-1; buf[n++]=c; if(c=='\n') break; }
    buf[n]=0; return (int)n;
}
static void sends(int fd, const char *s){ (void)!write(fd, s, strlen(s)); }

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
            char msg[128]; snprintf(msg,sizeof msg,"227 Entering Passive Mode (127,0,0,1,%d,%d)\r\n",dport/256,dport%256);
            sends(ctrl,msg);
            datafd=accept(dl,NULL,NULL); close(dl);   /* client kết nối ngay sau khi đọc 227 */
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
    for(int s=0;s<2;s++){                 /* 2 phiên: put rồi get */
        int c=accept(g_ctrl_listen,NULL,NULL); if(c<0) break; handle_session(c);
    }
    close(g_ctrl_listen);
    return NULL;
}

int main(void){
    int ctrlport=0;
    g_ctrl_listen=listen_any(&ctrlport);
    if(g_ctrl_listen<0){ fprintf(stderr,"listen fail\n"); return 2; }
    pthread_t th; if(pthread_create(&th,NULL,server_main,NULL)!=0){ fprintf(stderr,"thread fail\n"); return 2; }

    /* chuẩn bị tệp local nguồn */
    char src[]="/tmp/moc-ftp-src.XXXXXX"; int sf=mkstemp(src);
    const char *payload="XtouchPR FTP round-trip \x01\x02\x03 end";
    (void)!write(sf,payload,strlen(payload)); close(sf);
    char dst[]="/tmp/moc-ftp-dst.XXXXXX"; int df=mkstemp(dst); close(df); remove(dst);

    char err[256];
    int rc1=moc_ftp_put("127.0.0.1",ctrlport,"u","p","remote.bin",src,5000,err,sizeof err);
    if(rc1){ fprintf(stderr,"PUT fail: %s\n",err); return 1; }
    int rc2=moc_ftp_get("127.0.0.1",ctrlport,"u","p","remote.bin",dst,5000,err,sizeof err);
    if(rc2){ fprintf(stderr,"GET fail: %s\n",err); return 1; }

    pthread_join(th,NULL);

    /* so khớp */
    FILE *f=fopen(dst,"rb"); if(!f){ fprintf(stderr,"open dst fail\n"); return 1; }
    char got[256]; size_t gl=fread(got,1,sizeof got,f); fclose(f);
    remove(src); remove(dst);
    if(gl!=strlen(payload) || memcmp(got,payload,gl)!=0){ fprintf(stderr,"MISMATCH len=%zu\n",gl); return 1; }
    printf("FTPAPI OK (round-trip %zu bytes)\n", gl);
    return 0;
}
