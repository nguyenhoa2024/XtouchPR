/* ftplua.c — test TÍCH HỢP: ftp.upload/ftp.download qua ENGINE Lua (AutoBridge.c + FtpBackend.c)
   với FTP mock server trong cùng tiến trình. Chứng minh binding Lua + backend chạy round-trip THẬT. */
#define _POSIX_C_SOURCE 200809L
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include "Bridge.h"

/* ---- mock FTP server (giống ftpapi.c, rút gọn) ---- */
static unsigned char g_store[65536]; static size_t g_store_len=0; static int g_ctrl_listen=-1;
static char g_cmds[4096];                          /* mọi lệnh ngoài đăng nhập, mỗi lệnh kèm "|" — kiểm thứ tự của ftp.cmd */
static char g_last_user[128], g_last_pass[128], g_last_stor[512], g_last_retr[512];
static void grab(char *dst, size_t cap, const char *line){ const char *v=line+5; size_t n=strcspn(v,"\r\n"); if(n>=cap) n=cap-1; memcpy(dst,v,n); dst[n]=0; }
static int read_line(int fd,char*b,size_t cap){ size_t n=0; while(n+1<cap){ char c; ssize_t r=recv(fd,&c,1,0); if(r<=0) return (int)n?(int)n:-1; b[n++]=c; if(c=='\n') break; } b[n]=0; return (int)n; }
static void sends(int fd,const char*s){ (void)!write(fd,s,strlen(s)); }
static int listen_any(int*port){ int fd=socket(AF_INET,SOCK_STREAM,0); if(fd<0) return -1; int one=1; setsockopt(fd,SOL_SOCKET,SO_REUSEADDR,&one,sizeof one);
    struct sockaddr_in a; memset(&a,0,sizeof a); a.sin_family=AF_INET; a.sin_addr.s_addr=htonl(INADDR_LOOPBACK); a.sin_port=0;
    if(bind(fd,(struct sockaddr*)&a,sizeof a)||listen(fd,4)){ close(fd); return -1; } socklen_t sl=sizeof a; getsockname(fd,(struct sockaddr*)&a,&sl); *port=ntohs(a.sin_port); return fd; }
static void session(int ctrl){ sends(ctrl,"220 mock\r\n"); char line[1200]; int datafd=-1;
    size_t start=0;
    for(;;){ int n=read_line(ctrl,line,sizeof line); if(n<=0) break;
        if(strncmp(line,"USER",4) && strncmp(line,"PASS",4)){ size_t o=strlen(g_cmds); snprintf(g_cmds+o,sizeof g_cmds-o,"%.*s|",(int)strcspn(line,"\r\n"),line); }
        if(!strncmp(line,"USER",4)){ grab(g_last_user,sizeof g_last_user,line); sends(ctrl,"331 x\r\n"); }
        else if(!strncmp(line,"PASS",4)){ grab(g_last_pass,sizeof g_last_pass,line); sends(ctrl,"230 x\r\n"); }
        else if(!strncmp(line,"TYPE",4)) sends(ctrl,"200 x\r\n");
        else if(!strncmp(line,"PASV",4)){ int dp=0,dl=listen_any(&dp); char m[128]; snprintf(m,sizeof m,"227 (127,0,0,1,%d,%d)\r\n",dp/256,dp%256); sends(ctrl,m); datafd=accept(dl,NULL,NULL); close(dl); }
        else if(!strncmp(line,"SIZE",4)){ char reply[64]; snprintf(reply,sizeof reply,"213 %zu\r\n",g_store_len); sends(ctrl,reply); }
        else if(!strncmp(line,"REST",4)){ start=strtoul(line+5,NULL,10); sends(ctrl,"350 ok\r\n"); }
        else if(!strncmp(line,"STOR",4)){ grab(g_last_stor,sizeof g_last_stor,line); sends(ctrl,"150 x\r\n"); g_store_len=start; ssize_t r; while(datafd>=0&&(r=recv(datafd,g_store+g_store_len,sizeof g_store-g_store_len,0))>0) g_store_len+=(size_t)r; if(datafd>=0){close(datafd);datafd=-1;} sends(ctrl,"226 x\r\n"); }
        else if(!strncmp(line,"RETR",4) && strstr(line,"hong")){ sends(ctrl,"150 x\r\n"); if(datafd>=0){ sends(datafd,"ab"); close(datafd); datafd=-1; } sends(ctrl,"426 x\r\n"); }
        else if(!strncmp(line,"RETR",4)){ grab(g_last_retr,sizeof g_last_retr,line); sends(ctrl,"150 x\r\n"); size_t o=start; while(datafd>=0&&o<g_store_len){ ssize_t w=send(datafd,g_store+o,g_store_len-o,0); if(w<=0)break; o+=(size_t)w; } if(datafd>=0){close(datafd);datafd=-1;} sends(ctrl,"226 x\r\n"); }
        else if(!strncmp(line,"LIST",4)){ sends(ctrl,"150 x\r\n"); if(datafd>=0){ sends(datafd,"drwx demo\r\n"); close(datafd); datafd=-1; } sends(ctrl,"226 x\r\n"); }
        else if(!strncmp(line,"CWD up",6)) sends(ctrl,"250 x\r\n");
        else if(!strncmp(line,"CWD",3)||!strcmp(line,"MKD co-san\r\n")) sends(ctrl,"550 khong duoc\r\n");
        else if(!strncmp(line,"MKD",3)) sends(ctrl,"257 x\r\n");
        else if(!strncmp(line,"QUIT",4)){ sends(ctrl,"221 x\r\n"); break; }
        else sends(ctrl,"502 x\r\n"); }
    if(datafd>=0) close(datafd);
    close(ctrl); }
static void* server_main(void*a){ (void)a; for(int s=0;s<14;s++){ int c=accept(g_ctrl_listen,NULL,NULL); if(c<0) break; session(c); } close(g_ctrl_listen); return NULL; }

/* ---- host stub tối thiểu (bổ sung cho hoststub.c; script không gọi tới nên trả no-op/thất bại) ---- */
void moc_hid_touch(int p,int f,double x,double y){ (void)p;(void)f;(void)x;(void)y; }
void moc_hid_key(const char*n,int d){ (void)n;(void)d; }
void moc_host_log(const char*m){ (void)m; }
void moc_host_toast(const char*m){ (void)m; }
int  moc_host_screen_size(double*w,double*h){ *w=1;*h=1; return 0; }
int  moc_host_should_stop(void){ return 0; }
int  moc_host_capture(int*w,int*h,unsigned char**r){ (void)w;(void)h;(void)r; return 1; }
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){ (void)b;(void)w;(void)h;(void)o;(void)c; return 1; }
int  moc_host_decode(const char*p,size_t m,int*w,int*h,unsigned char**r){ (void)p;(void)m;(void)w;(void)h;(void)r; return 1; }
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t m,int*w,int*h,unsigned char**r){ (void)d;(void)l;(void)m;(void)w;(void)h;(void)r; return 1; }
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){ (void)w;(void)h;(void)rg;(void)o;(void)ol; if(e)*e=NULL; return 1; }
int  moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){ (void)u;(void)s;(void)c;(void)w;(void)h;(void)r; return 1; }

int main(void){
    int port=0; g_ctrl_listen=listen_any(&port); if(g_ctrl_listen<0){ fprintf(stderr,"listen fail\n"); return 2; }
    pthread_t th; if(pthread_create(&th,NULL,server_main,NULL)){ fprintf(stderr,"thread fail\n"); return 2; }
    char src[]="/tmp/moc-ftplua-src.XXXXXX"; int sf=mkstemp(src); (void)!write(sf,"hello-ftp-lua-\x01\x02",16); close(sf);
    char dst[]="/tmp/moc-ftplua-dst.XXXXXX"; int df=mkstemp(dst); close(df); remove(dst);
    char script[4096];
    snprintf(script,sizeof script,
        "assert(ftp.upload{host='127.0.0.1',port=%d,user='u',pass='p',remote='r.bin',['local']='%s'})\n"
        "assert(ftp.download{host='127.0.0.1',port=%d,user='u',pass='p',remote='r.bin',['local']='%s'})\n"
        "local a=file.read('%s'); local b=file.read('%s')\n"
        "assert(a==b, 'nội dung không khớp')\n"
        /* dạng URL gốc (sz.lua): upload(local, 'ftp://user:pass@host:port/dir/', timeout) ghép tên tệp; download(url, local, timeout) */
        "file.remove('%s')\n"
        "assert(ftp.upload('%s', 'ftp://ua:p%%40ss@127.0.0.1:%d/up/dir/', 5))\n"
        "local src,dst,u='%s','%s','ftp://ua:p%%40ss@127.0.0.1:%d/up/dir/x.bin'\n"
        "local ok,i=ftp.upload(src,u,nil,false,function(t) assert(t.size_upload==4) return true end,4)\n"
        "assert(ok and i.start_pos==0 and i.resource_size==16 and i.size_upload==4 and i.speed_upload>0)\n"
        "ok,i=ftp.upload(src,u,10,true,nil,4096*1024) assert(ok and i.start_pos==4 and i.size_upload==12)\n"
        "ok,i=ftp.download(u,dst,nil,false,function(t) return t.size_download==8 end,4)\n"
        "assert(ok and i.size_download==8 and i.speed_download>0 and i.resource_size==16)\n"
        "ok,i=ftp.download('ftp://ua:p%%40ss@127.0.0.1:%d/up/dir/x.bin', '%s', 5,true) assert(ok and i.start_pos==8 and i.size_download==8)\n"
        "assert(file.read('%s')==a, 'URL round-trip')\n"
        "assert(ftp.download('ftp:///x', '/tmp/q')==false and ftp.download('ftp://h/', '/tmp/q')==false)\n"
        "ok,i=ftp.download(u:gsub('x%%.bin','hong'),dst) assert(ok==false and type(i)=='string' and file.read(dst)==a, 'tải hỏng không được đè tệp đang có')\n"
        /* ftp.cmd(URL, lệnh, hạn kết nối): lệnh chạy TRƯỚC khi vào thư mục của URL, sau đó vẫn lấy dữ liệu của URL */
        "local u = 'ftp://ua:p%%40ss@127.0.0.1:%d/'\n"
        "assert(ftp.cmd(u, 'MKD demo', 5) == 'drwx demo\\r\\n')\n"
        "assert(ftp.cmd(u..'up/', 'MKD demo/logs') == 'drwx demo\\r\\n')\n"
        "assert(ftp.cmd(u, 'NLST -a') == 'drwx demo\\r\\n')\n"                       /* có LIST/NLST: không gửi lệnh */
        "assert(ftp.cmd(u..'up/dir/x.bin', 'NOOPX') == nil)\n"                         /* máy chủ từ chối 502 */
        "local a, e = ftp.cmd(u, 'MKD co-san') assert(a == nil and e:find('550'))\n"
        "a, e = ftp.cmd(u..'khong/', 'MKD x') assert(a == nil and type(e) == 'string')\n"
        "for _, v in ipairs{{'http://h/','MKD x'},{'ftp://','MKD x'},{'ftp://h/','MKD x\\r\\nDELE y'},{'ftp://h/',''},{'ftp://h/%%0d%%0aDELE y/','MKD x'},{'ftp://h/','MKD x',-1}} do a, e = ftp.cmd(v[1], v[2], v[3]) assert(a == nil and type(e) == 'string') end\n"
        "sys.log('FTPLUA-OK')\n", port, src, port, dst, src, dst, dst, src, port, src,dst,port, port, dst, dst, port);
    char out[1024];
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc!=0) shutdown(g_ctrl_listen,SHUT_RDWR);
    pthread_join(th,NULL);
    remove(src); remove(dst);
    if(rc!=0){ fprintf(stderr,"moc_auto_run rc=%d out=%s\n",rc,out); return 1; }
    const char *base = strrchr(src,'/') + 1; char want[512]; snprintf(want,sizeof want,"/up/dir/%s",base);
    if(strcmp(g_last_user,"ua") || strcmp(g_last_pass,"p@ss") || (!strstr(g_cmds,want) || strcmp(g_last_stor,"/up/dir/x.bin")) || strcmp(g_last_retr,"/up/dir/x.bin")){
        fprintf(stderr,"URL form sai: user=%s pass=%s stor=%s (muốn %s) retr=%s\n",g_last_user,g_last_pass,g_last_stor,want,g_last_retr); return 1; }
    const char *cmdwant = "MKD demo|TYPE I|PASV|LIST|QUIT|MKD demo/logs|CWD up|TYPE I|PASV|LIST|QUIT|";
    const char *got = strstr(g_cmds,"MKD demo|");
    if(!got || strncmp(got,cmdwant,strlen(cmdwant)) || strstr(g_cmds,"NLST") || strstr(g_cmds,"DELE")){ fprintf(stderr,"thứ tự lệnh ftp.cmd sai: %s\n",g_cmds); return 1; }
    printf("FTPLUA OK\n");
    return 0;
}
