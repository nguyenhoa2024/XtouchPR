/* Thư viện nguồn mở của handbook trong engine THẬT: sqlite3, iconv, socket/mime/ltn12, openssl, lcurl/cURL, unix.
   Tham số: thư mục tạm, rồi các tệp trong tests/extlibs (mỗi tệp một lần chạy; tên có "off" -> công tắc socket tắt).
   Máy chủ trong tiến trình: HTTP, "im lặng" (nhận kết nối rồi không nói gì), FTP. AES-ECB: libcrypto (EVP) thay CommonCrypto.
   Sau đó: bấm Dừng khi đang chờ ở từng loại chờ — phải kết thúc trong 1 s với "Đã dừng". */
#define _GNU_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <errno.h>
#include <time.h>
#include <poll.h>
#include <dlfcn.h>
#include <netdb.h>
#include <fcntl.h>
#include <locale.h>
#include <signal.h>
#include <syslog.h>
#include <sys/resource.h>
#include <pthread.h>
#include <stdint.h>
#include <stdatomic.h>
#include <sys/stat.h>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <openssl/evp.h>
#include "Bridge.h"

void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
static char logs[65536]; static size_t logn; static atomic_int g_armed, g_stop;
void moc_host_log(const char*m){ size_t n = strlen(m); if(!strcmp(m,"ARM")) g_armed = 1; if(logn + n + 2 < sizeof logs){ memcpy(logs+logn,m,n); logn += n; logs[logn++] = '\n'; logs[logn] = 0; } }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=750;*h=1334;return 0;}
int  moc_host_should_stop(void){return g_stop;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}

static double now_s(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC,&t); return (double)t.tv_sec + t.tv_nsec/1e9; }
static int aes_calls;
int moc_host_aes_ecb(int enc, const unsigned char *key, size_t kl, const unsigned char *in, size_t n, unsigned char *out){
    int w = 0, ok; EVP_CIPHER_CTX *c = EVP_CIPHER_CTX_new();
    aes_calls++;
    ok = c && !(n % 16) && EVP_CipherInit_ex(c, kl == 16 ? EVP_aes_128_ecb() : kl == 24 ? EVP_aes_192_ecb() : EVP_aes_256_ecb(), NULL, key, NULL, enc)
        && EVP_CIPHER_CTX_set_padding(c, 0) && EVP_CipherUpdate(c, out, &w, in, (int)n) && w == (int)n;
    EVP_CIPHER_CTX_free(c); return !ok;
}

/* ---- phân giải tên treo: "treo.test" chặn 4 s (như DNS chết); tên khác -> libc ---- */
int getaddrinfo(const char *h, const char *s, const struct addrinfo *hi, struct addrinfo **r){
    static int (*real)(const char*,const char*,const struct addrinfo*,struct addrinfo**);
    if(h && !strcmp(h,"treo.test")){ sleep(4); return EAI_AGAIN; }
    if(h && !strcmp(h,"may.test")) h = "127.0.0.1";
    if(!real) *(void**)&real = dlsym(RTLD_NEXT,"getaddrinfo");
    return real(h,s,hi,r);
}
struct hostent *gethostbyname(const char *h){
    static struct hostent *(*real)(const char*);
    static char a4[4] = {10,1,2,3}, b4[4] = {10,1,2,4}; static char *al[] = {"bi-danh.test",NULL}, *ad[] = {a4,b4,NULL};
    static struct hostent fake = {"may.test", al, AF_INET, 4, ad};
    if(!strcmp(h,"treo.test")){ sleep(4); h_errno = TRY_AGAIN; return NULL; }
    if(!strcmp(h,"may.test")) return &fake;
    if(!strcmp(h,"khong.test")){ h_errno = HOST_NOT_FOUND; return NULL; }
    if(!real) *(void**)&real = dlsym(RTLD_NEXT,"gethostbyname");
    return real(h);
}

/* ---- máy chủ ---- */
static int listen_any(int *port){
    int fd = socket(AF_INET,SOCK_STREAM,0), one = 1; struct sockaddr_in a; socklen_t sl = sizeof a;
    memset(&a,0,sizeof a); a.sin_family = AF_INET; a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    setsockopt(fd,SOL_SOCKET,SO_REUSEADDR,&one,sizeof one);
    if(fd < 0 || bind(fd,(struct sockaddr*)&a,sizeof a) || listen(fd,16) || getsockname(fd,(struct sockaddr*)&a,&sl)) exit(3);
    *port = ntohs(a.sin_port); return fd;
}
static void put(int fd, const char *s, size_t n){ while(n){ ssize_t w = send(fd,s,n,MSG_NOSIGNAL); if(w <= 0) return; s += w; n -= (size_t)w; } }
static void puts_(int fd, const char *s){ put(fd,s,strlen(s)); }
static int http_port, mute_port, ftp_port;
static void *http_one(void *arg){
    int fd = (int)(intptr_t)arg; char *req = calloc(1, 1<<20); size_t n = 0, need = 0; char *e = NULL;
    for(;;){                                                              /* đọc đủ đầu + thân theo Content-Length */
        ssize_t r = recv(fd, req+n, (1<<20) - 1 - n, 0); if(r <= 0) break;
        n += (size_t)r; req[n] = 0;
        if(!e && (e = strstr(req,"\r\n\r\n"))){ char *cl = strcasestr(req,"content-length:"); need = cl && cl < e ? strtoul(cl+15,NULL,10) : 0; }
        if(e && n >= (size_t)(e + 4 - req) + need) break;
    }
    char method[16] = "", path[512] = ""; sscanf(req,"%15s %511s",method,path); char h[512];
    if(e){
        if(!strncmp(path,"/cham",5)){ struct pollfd p = {fd,POLLIN,0}; poll(&p,1,6000); }         /* không trả lời */
        else if(!strncmp(path,"/status/",8)){ int code = atoi(path+8); snprintf(h,sizeof h,"HTTP/1.1 %d X\r\nContent-Length: 3\r\nConnection: close\r\n\r\n",code); puts_(fd,h); if(strcmp(method,"HEAD")) puts_(fd,"loi"); }
        else if(!strncmp(path,"/lon",4)){ size_t big = 100000; char *b = malloc(big); for(size_t i=0;i<big;i++) b[i] = (char)('a' + i%26); snprintf(h,sizeof h,"HTTP/1.1 200 OK\r\nContent-Length: %zu\r\nConnection: close\r\n\r\n",big); puts_(fd,h); put(fd,b,big); free(b); }
        else if(!strncmp(path,"/doi",4)){ puts_(fd,"HTTP/1.1 302 Found\r\nLocation: /dich\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"); }
        else if(!strncmp(path,"/chunk",6)) puts_(fd,"HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\nConnection: close\r\n\r\n4\r\nabcd\r\n3\r\nxyz\r\n0\r\n\r\n");
        else if(!strncmp(path,"/ngan",5)) puts_(fd,"HTTP/1.1 200 OK\r\nContent-Length: 7\r\nConnection: close\r\n\r\nabcdxyz");
        else {                                                           /* vọng lại yêu cầu: dòng đầu + header + thân */
            snprintf(h,sizeof h,"HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nX-Moc: co\r\nContent-Length: %zu\r\nConnection: close\r\n\r\n",n); puts_(fd,h); if(strcmp(method,"HEAD")) put(fd,req,n);
        }
    }
    free(req); shutdown(fd,SHUT_RDWR); close(fd); return NULL;
}
static void *http_main(void *a){ int l = (int)(intptr_t)a; for(;;){ int c = accept(l,NULL,NULL); if(c < 0) return NULL; pthread_t t; if(pthread_create(&t,NULL,http_one,(void*)(intptr_t)c)) close(c); else pthread_detach(t); } }
static void *mute_main(void *a){ int l = (int)(intptr_t)a, n = 0; while(n++ < 256 && accept(l,NULL,NULL) >= 0){} return NULL; }   /* giữ kết nối mở, không đọc không nói */
static int line_in(int fd, char *b, size_t cap){ size_t n = 0; while(n + 1 < cap){ if(recv(fd,b+n,1,0) <= 0) return 0; if(b[n++] == '\n') break; } b[n] = 0; b[strcspn(b,"\r\n")] = 0; return 1; }
static void *ftp_main(void *a){
    int l = (int)(intptr_t)a;
    for(;;){
        int c = accept(l,NULL,NULL), d = -1; char b[1024]; if(c < 0) return NULL; puts_(c,"220 san sang\r\n"); int bad = 0;
        while(line_in(c,b,sizeof b)){
            for(int i=0;i<4 && b[i];i++) if(b[i] >= 'a' && b[i] <= 'z') b[i] -= 32;      /* LuaSocket gửi lệnh chữ thường */
            if(!strncmp(b,"USER",4)){ bad = !strcmp(b,"USER sai"); puts_(c,"331 mat khau\r\n"); } else if(!strncmp(b,"PASS",4)) puts_(c,bad ? "530 sai\r\n" : "230 ok\r\n");
            else if(!strncmp(b,"TYPE",4)) puts_(c,"200 ok\r\n");
            else if(!strncmp(b,"PASV",4)){ int p, dl = listen_any(&p); char m[96]; snprintf(m,sizeof m,"227 (127,0,0,1,%d,%d)\r\n",p/256,p%256); puts_(c,m); d = accept(dl,NULL,NULL); close(dl); }
            else if(!strncmp(b,"EPSV",4)){ int p, dl = listen_any(&p); char m[96]; snprintf(m,sizeof m,"229 ok (|||%d|)\r\n",p); puts_(c,m); d = accept(dl,NULL,NULL); close(dl); }
            else if(!strcmp(b,"RETR thu muc/tep.txt")){ puts_(c,"150 ok\r\n"); puts_(d,"noi dung ftp\n"); close(d); d = -1; puts_(c,"226 xong\r\n"); }
            else if(!strcmp(b,"PWD")) puts_(c,"257 \"/\"\r\n");
            else if(!strcmp(b,"CWD thu muc") || !strcmp(b,"CWD /")) puts_(c,"250 ok\r\n");
            else if(!strcmp(b,"SIZE tep.txt")) puts_(c,"213 13\r\n");
            else if(!strcmp(b,"RETR tep.txt")){ puts_(c,"150 ok\r\n"); puts_(d,"noi dung ftp\n"); close(d); d = -1; puts_(c,"226 xong\r\n"); }
            else if(!strcmp(b,"LIST")){ puts_(c,"150 ok\r\n"); puts_(d,"-rw- 1 tep.txt\r\n"); close(d); d = -1; puts_(c,"226 xong\r\n"); }
            else if(!strncmp(b,"QUIT",4)){ puts_(c,"221 bye\r\n"); break; } else puts_(c,"550 khong co\r\n");
        }
        if(d >= 0) close(d);
        close(c);
    }
}
static void serve(void *(*fn)(void*), int *port){ pthread_t t; int l = listen_any(port); if(pthread_create(&t,NULL,fn,(void*)(intptr_t)l)) exit(3); pthread_detach(t); }

/* ---- host HTTP: máy khách TCP thật tới 127.0.0.1, hợp đồng như iOS/HttpHost.swift (đi theo chuyển hướng, mã NSURLError trong [ ]) ---- */
typedef int (*HttpNotify)(void *,int,const void *,int64_t,int64_t,int64_t,int64_t);
static int herr(char **err, const char *m){ *err = strdup(m); return 1; }
int moc_host_http_job(const char *method,const char *url,const char *headers,const void *body,size_t len,double timeout,
                      long *status,char **rh,char **rb,size_t *out,char **err,void *ctx,HttpNotify notify,int64_t start){
    char path[1024] = "/", hostp[256] = ""; int port = 80, hop = 0; double end = now_s() + (timeout > 1e6 ? 1e6 : timeout);
    *status = 0; *rh = *rb = *err = NULL; *out = 0; (void)start;
    if(strncmp(url,"http://",7)) return herr(err,"http: url không hợp lệ");
    snprintf(hostp,sizeof hostp,"%.*s",(int)strcspn(url+7,"/"),url+7); { const char *p = url + 7 + strlen(hostp); if(*p) snprintf(path,sizeof path,"%s",p); }
    { char *c = strrchr(hostp,':'); if(c){ port = atoi(c+1); *c = 0; } }
    if(!strcmp(hostp,"khong.test")) return herr(err,"http: A server with the specified hostname could not be found. [-1003]");
    for(;; hop++){
        int fd = socket(AF_INET,SOCK_STREAM,0); struct sockaddr_in a; memset(&a,0,sizeof a); a.sin_family = AF_INET; a.sin_port = htons((uint16_t)port); inet_pton(AF_INET,hostp,&a.sin_addr);
        if(connect(fd,(struct sockaddr*)&a,sizeof a)){ close(fd); return herr(err,"http: Could not connect to the server. [-1004]"); }
        char head[1024]; int n = snprintf(head,sizeof head,"%s %s HTTP/1.1\r\nHost: %s:%d\r\n",method,path,hostp,port); put(fd,head,(size_t)n);
        for(const char *p = headers; p && *p;){ size_t k = strcspn(p,"\n"); put(fd,p,k); puts_(fd,"\r\n"); p += k; if(*p) p++; }
        if(len || !strcmp(method,"POST") || !strcmp(method,"PUT")){ snprintf(head,sizeof head,"Content-Length: %zu\r\n",len); puts_(fd,head); }
        puts_(fd,"\r\n"); if(len) put(fd,body,len);
        char *buf = malloc(1<<21); size_t have = 0; int seen = 0, rc = 0; char *e = NULL;
        for(;;){
            struct pollfd p = {fd,POLLIN,0}; int r = poll(&p,1,20);
            if(notify(ctx,0,NULL,0,0,0,0)){ rc = herr(err,"http: đã dừng theo yêu cầu"); break; }
            if(now_s() > end){ rc = herr(err,"http: hết thời gian chờ"); break; }
            if(r <= 0) continue;
            ssize_t g = recv(fd,buf+have,(1<<21)-1-have,0); if(g <= 0) break;
            have += (size_t)g; buf[have] = 0;
            if(!seen && (e = strstr(buf,"\r\n\r\n"))) seen = 1;
            if(seen && notify(ctx,3,NULL,(int64_t)len,(int64_t)len,(int64_t)(have - (size_t)(e + 4 - buf)),-1)){ rc = herr(err,"http: đã dừng theo yêu cầu"); break; }
        }
        close(fd);
        if(rc || !e){ free(buf); return rc ? rc : herr(err,"http: The network connection was lost. [-1005]"); }
        long code = strtol(buf+9,NULL,10); char *loc = strcasestr(buf,"\r\nLocation: ");
        if(code >= 301 && code <= 303 && loc && loc < e && hop < 5){ snprintf(path,sizeof path,"%.*s",(int)strcspn(loc+12,"\r"),loc+12); method = "GET"; len = 0; free(buf); continue; }
        *status = code; char *hs = calloc(1,(size_t)(e - buf) + 4), *w = hs;
        for(char *p = strstr(buf,"\r\n") + 2; p < e + 2;){ size_t k = strcspn(p,"\r"); memcpy(w,p,k); w += k; *w++ = '\n'; p += k + 2; }
        *rh = hs; *out = have - (size_t)(e + 4 - buf); *rb = malloc(*out + 1); memcpy(*rb,e+4,*out); free(buf); return 0;
    }
}

static int fails;
/* What a script can change in the process: the same before and after it. */
static void host_sig(int s){ (void)s; }
typedef struct { int fds, logmask, out; rlim_t files; mode_t mask; void (*sig[32])(int); sigset_t held; char cwd[512], loc[128], env[64]; ino_t std[3]; } Proc;
static void *try_out(void *r){ if(!ftrylockfile(stdout)){ funlockfile(stdout); *(int*)r = 1; } return NULL; }
static void look(Proc *p){
    memset(p,0,sizeof *p); for(int fd=0;fd<1024;fd++) p->fds += fcntl(fd,F_GETFD) >= 0;
    for(int fd=0;fd<3;fd++){ struct stat s; p->std[fd] = fstat(fd,&s) ? 0 : s.st_ino; }
    struct rlimit r; getrlimit(RLIMIT_NOFILE,&r); p->files = r.rlim_cur; p->mask = umask(0); umask(p->mask); p->logmask = setlogmask(0);
    for(int s=1;s<32;s++){ struct sigaction a; if(!sigaction(s,NULL,&a)) p->sig[s] = a.sa_handler; }
    sigemptyset(&p->held); pthread_sigmask(SIG_BLOCK,NULL,&p->held);
    if(!getcwd(p->cwd,sizeof p->cwd)) p->cwd[0] = 0;
    snprintf(p->loc,sizeof p->loc,"%s",setlocale(LC_ALL,NULL)); snprintf(p->env,sizeof p->env,"%s %s %s",getenv("EXT_VAR"),getenv("UX_LEFT") ? "UX_LEFT" : "",getenv("UX_LEFT2") ? "UX_LEFT2" : "");
    pthread_t t; if(!pthread_create(&t,NULL,try_out,&p->out)) pthread_join(t,NULL);
}
static void same(const char *file, const Proc *a){
    Proc b; look(&b); for(int i=0;i<600 && b.fds > a->fds;i++){ usleep(10000); look(&b); }        /* the servers close theirs a little later, and a name lookup that was given up its pipe */
#define SAME(what, ok) if(!(ok)){ fails++; printf("FAIL %s left behind: %s\n", file, what); }
    SAME("descriptors", b.fds <= a->fds) SAME("standard descriptors", !memcmp(a->std,b.std,sizeof b.std)) SAME("limit", a->files == b.files) SAME("umask", a->mask == b.mask) SAME("log mask", a->logmask == b.logmask) SAME("signal handlers", !memcmp(a->sig,b.sig,sizeof b.sig)) SAME("blocked signals", !memcmp(&a->held,&b.held,sizeof b.held))
    SAME("folder", !strcmp(a->cwd,b.cwd)) SAME("locale", !strcmp(a->loc,b.loc)) SAME("environment", !strcmp(a->env,b.env)) SAME("lock of stdout", b.out)
}
static void run(int line, const char *code, int want_rc, const char *want){
    char out[8192]; int rc = moc_auto_run(code, out, sizeof out);
    if(rc != want_rc || (want && !strstr(out,want))){ fails++; printf("FAIL %d: rc=%d %s\n", line, rc, out); }
}
static _Atomic double t_stop; static int fast;
static void *stopper(void *a){ (void)a; while(!g_armed) usleep(1000); usleep(150000); t_stop = now_s(); g_stop = 1; return NULL; }
/* Script ghi "ARM" ngay trước lúc chờ. Phải xong trong 1 s kể từ lúc bấm Dừng, lỗi "Đã dừng", và không chạy tiếp ("KHONG"). */
static void stop_case(int line, const char *name, const char *code){
    pthread_t th; g_armed = g_stop = 0; logn = 0; logs[0] = 0; char out[4096];
    pthread_create(&th,NULL,stopper,NULL); int rc = moc_auto_run(code, out, sizeof out); double dt = now_s() - t_stop;
    if(!g_armed){ g_armed = 1; }
    pthread_join(th,NULL); g_stop = 0;
    if(rc != 1 || !strstr(out,"Đã dừng") || strstr(logs,"KHONG") || dt > (fast ? 0.2 : 1.0)){ fails++; printf("FAIL %d %s: rc=%d dt=%.3f out=[%s] log=[%s]\n", line, name, rc, dt, out, logs); }
    else printf("  Dừng: %-34s %.0f ms\n", name, dt * 1000);
}
int main(int argc, char **argv){
    if(argc < 2) return 2;
    static char lua[24][786432]; int files = argc - 2; if(files > 24) return 2;
    for(int i=0;i<files;i++){ FILE *f = fopen(argv[i+2],"rb"); if(!f) return 2; size_t n = fread(lua[i],1,sizeof lua[i] - 1,f); fclose(f); if(!n || n == sizeof lua[i] - 1) return 2; }
    signal(SIGPIPE,SIG_DFL);
    if(chdir(argv[1])) return 2;
    setenv("MOC_STUB_DATA",argv[1],1); setenv("EXT_DIR",argv[1],1); setenv("EXT_VAR","gia tri",1);
    char p[16]; serve(http_main,&http_port); serve(mute_main,&mute_port); serve(ftp_main,&ftp_port);
    snprintf(p,sizeof p,"%d",http_port); setenv("HTTP_PORT",p,1); snprintf(p,sizeof p,"%d",mute_port); setenv("MUTE_PORT",p,1); snprintf(p,sizeof p,"%d",ftp_port); setenv("FTP_PORT",p,1);
    {   /* a port whose queue is full: connect() waits */
        int l = socket(AF_INET,SOCK_STREAM,0); struct sockaddr_in a; socklen_t n = sizeof a; memset(&a,0,sizeof a); a.sin_family = AF_INET; a.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
        if(bind(l,(struct sockaddr*)&a,sizeof a) || listen(l,0) || getsockname(l,(struct sockaddr*)&a,&n)) return 3;
        for(int i=0;i<4;i++){ int c = socket(AF_INET,SOCK_STREAM|SOCK_NONBLOCK,0); if(connect(c,(struct sockaddr*)&a,sizeof a) && errno != EINPROGRESS) return 3; }
        usleep(50000); snprintf(p,sizeof p,"%d",ntohs(a.sin_port)); setenv("FULL_PORT",p,1);
    }
    signal(SIGTERM,host_sig); signal(SIGUSR1,host_sig); Proc was; look(&was);
    for(int i=0;i<files;i++){
        int before = fails; logn = 0; logs[0] = 0; setenv("MOC_STUB_SOCKETS", strstr(argv[i+2],"off") ? "0" : "1", 1); double t0 = now_s();
        run(0, lua[i], 0, NULL); same(strrchr(argv[i+2],'/') + 1, &was); if(fails != before) printf("  ^ %s\n%s", argv[i+2], logs); else printf("  %-34s %.0f ms\n", strrchr(argv[i+2],'/') + 1, (now_s() - t0) * 1000);
    }
    setenv("MOC_STUB_SOCKETS","1",1);
#define SLOW "local n = 'WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM c) SELECT count(*) FROM c' "
    stop_case(__LINE__,"sqlite3 db:exec","local s = require('sqlite3') local db = s.open_memory() " SLOW "sys.log('ARM') pcall(db.exec, db, n) sys.log('KHONG')");
    stop_case(__LINE__,"sqlite3 vm:step","local s = require('sqlite3') local db = s.open_memory() " SLOW "local v = db:prepare(n) sys.log('ARM') local r = v:step() sys.log('KHONG' .. tostring(r))");
    stop_case(__LINE__,"sqlite3 db:rows","local s = require('sqlite3') local db = s.open_memory() " SLOW "sys.log('ARM') for r in db:rows(n) do end sys.log('KHONG')");
    stop_case(__LINE__,"sqlite3 progress_handler cua script","local s = require('sqlite3') local db = s.open_memory() db:progress_handler(100, function() return 0 == 1 end) " SLOW "sys.log('ARM') db:exec(n) sys.log('KHONG')");
#define LOCKED "local s = require('sqlite3') local f = file.currentdir() .. '/khoa.db' local a, b = s.open(f), s.open(f) assert(a:exec('CREATE TABLE IF NOT EXISTS t(x); BEGIN EXCLUSIVE') == 0) "
    stop_case(__LINE__,"sqlite3 busy_timeout", LOCKED "b:busy_timeout(60000) sys.log('ARM') b:exec('INSERT INTO t VALUES(1)') sys.log('KHONG')");
    stop_case(__LINE__,"sqlite3 PRAGMA busy_timeout", LOCKED "assert(b:exec('PRAGMA busy_timeout = 60000') == 0) sys.log('ARM') b:exec('INSERT INTO t VALUES(1)') sys.log('KHONG')");
    stop_case(__LINE__,"sqlite3 busy_handler", LOCKED "b:busy_handler(function() return true end) sys.log('ARM') b:exec('INSERT INTO t VALUES(1)') sys.log('KHONG')");
#define CONN "local s = require('socket') local c = assert(s.connect('127.0.0.1', tonumber(os.getenv('MUTE_PORT')))) "
    stop_case(__LINE__,"socket receive", CONN "sys.log('ARM') pcall(c.receive, c, '*a') sys.log('KHONG')");
    stop_case(__LINE__,"socket receive co timeout", CONN "c:settimeout(30) sys.log('ARM') c:receive(10) sys.log('KHONG')");
    stop_case(__LINE__,"socket accept","local s = require('socket') local v = assert(s.bind('127.0.0.1', 0)) sys.log('ARM') v:accept() sys.log('KHONG')");
    stop_case(__LINE__,"socket select", CONN "sys.log('ARM') s.select({c}, nil, 30) sys.log('KHONG')");
    stop_case(__LINE__,"socket send day bo dem", CONN "local b = ('x'):rep(1 << 20) sys.log('ARM') for i = 1, 100 do c:send(b) end sys.log('KHONG')");
    stop_case(__LINE__,"socket.sleep","local s = require('socket') sys.log('ARM') s.sleep(30) sys.log('KHONG')");
    stop_case(__LINE__,"socket udp receive","local s = require('socket') local u = s.udp() u:setsockname('127.0.0.1', 0) sys.log('ARM') u:receive() sys.log('KHONG')");
    stop_case(__LINE__,"socket.dns.toip treo","local s = require('socket') sys.log('ARM') s.dns.toip('treo.test') sys.log('KHONG')");
    {   /* hết fd: không tạo được ống báo thì trả lỗi ngay, không rơi về lời gọi DNS chặn */
        struct rlimit r, low; getrlimit(RLIMIT_NOFILE,&r); low = r; low.rlim_cur = 96; setrlimit(RLIMIT_NOFILE,&low);
        run(__LINE__, "local s = require('socket') local p = file.currentdir() .. '/fd' file.write(p, 'x') local t = {} while true do local f = io.open(p) if not f then break end t[#t + 1] = f end local t0 = sys.tick()\n"
            "for _, q in ipairs { 'toip', 'getaddrinfo', 'getnameinfo' } do local a, e = s.dns[q]('treo.test') assert(a == nil and type(e) == 'string', q) end assert(sys.tick() - t0 < 1000) for _, f in ipairs(t) do f:close() end", 0, NULL);
        setrlimit(RLIMIT_NOFILE,&r);
    }
    stop_case(__LINE__,"socket connect ten mien treo","local s = require('socket') sys.log('ARM') s.connect('treo.test', 80) sys.log('KHONG')");
    stop_case(__LINE__,"socket.http.request","local h = require('socket.http') sys.log('ARM') h.request('http://127.0.0.1:' .. os.getenv('HTTP_PORT') .. '/cham') sys.log('KHONG')");
    stop_case(__LINE__,"lcurl perform","local c = require('lcurl.safe') sys.log('ARM') c.easy{url = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT') .. '/cham'}:perform() sys.log('KHONG')");
#define LC "local c = require('lcurl.safe') local none = function() end local base, mute = 'http://127.0.0.1:' .. os.getenv('HTTP_PORT'), '127.0.0.1:' .. os.getenv('MUTE_PORT') "
    fast = 1;                                                              /* these must end within about 0.1 s */
    stop_case(__LINE__,"lcurl: name being resolved", LC "sys.log('ARM') c.easy{url = 'http://treo.test/'}:perform() sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: TLS without an answer", LC "sys.log('ARM') c.easy{url = 'https://' .. mute}:perform() sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: connecting", LC "sys.log('ARM') c.easy{url = 'http://127.0.0.1:' .. os.getenv('FULL_PORT')}:perform() sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: upload nobody reads", LC "local e = c.easy{url = 'http://' .. mute, httpheader = {'Expect:'}, postfields = ('x'):rep(50000000)} sys.log('ARM') e:perform() sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: writer that never ends", LC "c.easy{url = base .. '/ngan', writefunction = function() sys.log('ARM') while true do end end}:perform() sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: writer that sleeps", LC "c.easy{url = base .. '/ngan', writefunction = function() sys.log('ARM') sys.msleep(9000) sys.log('KHONG') end}:perform() sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: pcall around it", LC "sys.log('ARM') while true do pcall(function() c.easy{url = base .. '/cham'}:perform() end) end");
    stop_case(__LINE__,"lcurl: multi, wait", LC "local m = c.multi() for i = 1, 3 do m:add_handle(c.easy{url = base .. '/cham'}) end sys.log('ARM') while m:perform() > 0 do m:wait(5000) end sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: multi, name", LC "local m = c.multi() m:add_handle(c.easy{url = 'http://treo.test/'}) sys.log('ARM') while m:perform() > 0 do m:wait(5000) end sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: telnet", LC "sys.log('ARM') c.easy{url = 'telnet://' .. mute, upload = true, readfunction = none}:perform() sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: tftp", LC "sys.log('ARM') c.easy{url = 'tftp://127.0.0.1:9/x'}:perform() sys.log('KHONG')");
    stop_case(__LINE__,"lcurl: ftp", LC "sys.log('ARM') c.easy{url = 'ftp://' .. mute}:perform() sys.log('KHONG')");
    fast = 0;
#define UX "local u = require('unix') local r, w = u.pipe() local TCP, LO = { u.AF_INET, u.SOCK_STREAM }, { family = u.AF_INET, addr = '127.0.0.1', port = 0 } local function s() return u.socket(TCP[1], TCP[2]) end "
#define UXS(name, before, call) stop_case(__LINE__, "unix: " name, UX before " sys.log('ARM') " call " sys.log('KHONG')")
    look(&was);                                                            /* the silent server has kept its side of the connections above */
    UXS("sleep", "", "u.sleep(30)");
    UXS("read", "", "u.read(r, 1)");
    UXS("write, nobody reads", "", "u.write(w, ('x'):rep(1 << 22))");
    UXS("send, nobody reads", "local a, b = u.socketpair(u.AF_UNIX, u.SOCK_STREAM)", "u.send(a, ('x'):rep(1 << 24))");
    UXS("poll", "", "u.poll({ [r] = { events = u.POLLIN } })");
    UXS("fgetc", "local f = u.fdopen(r, 'r')", "u.fgetc(f)");
    UXS("accept", "local l = s() u.bind(l, LO) u.listen(l)", "u.accept(l)");
    UXS("recv", "local a, b = u.socketpair(u.AF_UNIX, u.SOCK_STREAM)", "u.recv(b, 9)");
    UXS("recvfrom", "local c = u.socket(u.AF_INET, u.SOCK_DGRAM) u.bind(c, LO)", "u.recvfrom(c, 9)");
    UXS("recvfromto", "local c = u.socket(u.AF_INET, u.SOCK_DGRAM) u.bind(c, LO)", "u.recvfromto(c, 9)");
    UXS("connect", "local c = s()", "u.connect(c, { family = u.AF_INET, addr = '127.0.0.1', port = tonumber(os.getenv('FULL_PORT')) })");
    UXS("getaddrinfo", "", "u.getaddrinfo('treo.test')");
    UXS("connect to a name", "local c = s()", "u.connect(c, { family = u.AF_INET, addr = 'treo.test', port = 80 })");
    UXS("open of a pipe file", "u.unlink('pf') assert(u.mkfifo('pf'))", "u.open('pf')");
    UXS("fopen of a pipe file", "u.unlink('pf') assert(u.mkfifo('pf'))", "u.fopen('pf', 'w')");
    UXS("sigwait", "", "u.sigwait({ u.SIGUSR1 })");
    UXS("sigtimedwait, everything blocked", "u.sigprocmask(u.SIG_BLOCK, '*')", "u.sigtimedwait('*', 60)");
    UXS("wait", "if u.fork() == 0 then u.sleep(30) u._exit() end", "u.wait()");
#define LOCKED_FILE "local fd = u.open('lk', 'w+') if u.fork() == 0 then u.lockf(fd, u.F_LOCK) u.write(w, 'x') u.sleep(30) u._exit() end u.read(r, 1)"
    UXS("lockf", LOCKED_FILE, "u.lockf(fd, u.F_LOCK)");
    UXS("fcntl F_SETLKW", LOCKED_FILE, "u.fcntl(fd, u.F_SETLKW, { type = u.F_WRLCK })");
    /* what ends a process ends the script: no error, nothing runs after it, and this process goes on */
    static const char *const ends[] = {"u.exit()", "u.exit(3)", "u.exit(false)", "u._exit(1)", "pcall(u.exit)", "u.raise(u.SIGABRT)", "u.raise(u.SIGTERM)", "u.kill(u.getpid(), u.SIGKILL)", "u.kill(0, u.SIGINT)", "u.alarm(1) u.sleep(9)", "u.execl('/bin/true', 'true')",
        "u.execvp('true', { 'true' })", "u.execve('/bin/true', { 'true' }, {})", "u.sigprocmask(u.SIG_BLOCK, { u.SIGTERM }) u.raise(u.SIGTERM) sys.log('held') u.sigprocmask(u.SIG_UNBLOCK, { u.SIGTERM }) u.sleep(5)"};
    for(size_t i=0;i<sizeof ends/sizeof *ends;i++){
        char code[512], out[4096]; snprintf(code,sizeof code,"local u = require('unix') %s sys.log('KHONG')",ends[i]); logn = 0; logs[0] = 0; int rc = moc_auto_run(code,out,sizeof out);
        if(rc || strstr(logs,"KHONG") || (strstr(ends[i],"held") && !strstr(logs,"held"))){ fails++; printf("FAIL %s: rc=%d %s [%s]\n",ends[i],rc,out,logs); }
    }
    same("after the unix cases", &was);
    stop_case(__LINE__,"openssl.digest 64 MB lap","local o = require('openssl') local h, b = o.digest.new('sha256'), ('x'):rep(64 << 20) sys.log('ARM') for i = 1, 200 do h:update(b) end sys.log('KHONG')");
    stop_case(__LINE__,"openssl.cipher ctr lap","local o = require('openssl') local h, b = o.cipher.encrypt_new('aes-128-ctr', 'k', 'v'), ('x'):rep(32 << 20) sys.log('ARM') for i = 1, 2000 do h:update(b) end sys.log('KHONG')");
#ifdef MOC_OSSL                                                               /* lua-openssl: waits of its BIOs and long searches for primes */
#define OS "local o = require('openssl') local bio, mute, full = o.bio, '127.0.0.1:' .. os.getenv('MUTE_PORT'), '127.0.0.1:' .. os.getenv('FULL_PORT') local function tls(b) local c = o.ssl.ctx_new('TLS') c:verify_mode(o.ssl.none) return c:ssl(b, b, false) end "
    fast = 1;
    stop_case(__LINE__,"openssl: name being resolved", OS "sys.log('ARM') bio.connect('treo.test:80') sys.log('KHONG')");
    stop_case(__LINE__,"openssl: connecting", OS "sys.log('ARM') bio.connect(full) sys.log('KHONG')");
    stop_case(__LINE__,"openssl: read", OS "local b = assert(bio.connect(mute)) sys.log('ARM') pcall(b.read, b) sys.log('KHONG')");
    stop_case(__LINE__,"openssl: write nobody reads", OS "local b, s = assert(bio.connect(mute)), ('x'):rep(50000000) sys.log('ARM') b:write(s) sys.log('KHONG')");
    stop_case(__LINE__,"openssl: accept", OS "local b = assert(bio.accept('127.0.0.1:0')) assert(b:accept(true)) sys.log('ARM') b:accept() sys.log('KHONG')");
    stop_case(__LINE__,"openssl: accept by read", OS "local b = assert(bio.accept('127.0.0.1:0')) sys.log('ARM') b:read() sys.log('KHONG')");
    stop_case(__LINE__,"openssl: handshake, bio", OS "local x = tls(assert(bio.connect(mute))) sys.log('ARM') x:connect() sys.log('KHONG')");
    stop_case(__LINE__,"openssl: handshake, number", OS "local b = assert(bio.connect(mute)) local x = o.ssl.ctx_new('TLS'):ssl(b:fd(), false) sys.log('ARM') x:handshake() sys.log('KHONG')");
    stop_case(__LINE__,"openssl: handshake, ctx:bio", OS "local b = assert(o.ssl.ctx_new('TLS'):bio(mute)) sys.log('ARM') b:handshake() sys.log('KHONG')");
    stop_case(__LINE__,"openssl: datagram", OS "local b = bio.dgram(assert(bio.connect(mute)):fd()) sys.log('ARM') b:read(10) sys.log('KHONG')");
    stop_case(__LINE__,"openssl: pcall around it", OS "sys.log('ARM') while true do pcall(function() bio.connect('treo.test:80') end) end");
    fast = 0;
    stop_case(__LINE__,"openssl: RSA key", OS "sys.log('ARM') while true do o.pkey.new('rsa', 8192) end");
    stop_case(__LINE__,"openssl: DH parameters", OS "sys.log('ARM') o.dh.generate_parameters(4096) sys.log('KHONG')");
    stop_case(__LINE__,"openssl: prime", OS "sys.log('ARM') while true do o.bn.aprime(4096) end");
    for(int i=0;i<2;i++) run(__LINE__, OS "local t = {oid = '1.2.3.4.5.6', sn = 'mocShort', ln = 'mocLong'} assert(o.asn1.new_object(t):ln() == 'mocLong')",0,NULL);      /* objects outlive the script */
    logn = 0; logs[0] = 0; run(__LINE__, OS "local b = assert(bio.connect('may.test:' .. os.getenv('HTTP_PORT'))) assert(b:write('GET /ngan HTTP/1.0\\r\\n\\r\\n')) local t = {} while true do local s = b:read(4096) if not s or s == '' then break end t[#t + 1] = s end assert(table.concat(t):find('abcdxyz', 1, true)) for i = 1, 5 do b:write('more') end sys.log(tostring(b:fd() > 0))",0,NULL);      /* no SIGPIPE */
#endif
    /* os.exit trong hàm SQL: câu lệnh bị cắt, script kết thúc bình thường, không chạy tiếp */
    logn = 0; logs[0] = 0; run(__LINE__,"local s = require('sqlite3') local db = s.open_memory() db:create_function('thoat', 0, function() os.exit() end) db:exec('WITH RECURSIVE c(x) AS (SELECT thoat() UNION ALL SELECT x+1 FROM c) SELECT count(*) FROM c') sys.log('KHONG')",0,NULL);
    if(strstr(logs,"KHONG")){ fails++; printf("FAIL os.exit trong hàm SQL\n"); }
    /* sau Dừng: lần chạy kế tiếp vẫn dùng được mọi thứ; đối tượng lỗi lcurl không bắt -> thông báo đọc được */
    run(__LINE__,"local s = require('socket') local c = assert(s.connect('127.0.0.1', tonumber(os.getenv('MUTE_PORT')))) c:settimeout(0.05) local a, e = c:receive() assert(a == nil and e == 'timeout') local d = require('sqlite3').open_memory() assert(d:exec('SELECT 1') == 0 and require('sqlite3').temp_directory() == nil)",0,NULL);
    run(__LINE__,"require('lcurl').easy{url = 'http://127.0.0.1:1/'}:perform()",1,"[CURL-EASY][COULDNT_CONNECT]");
    /* công tắc tắt: thông báo nêu tên mục Cài đặt */
    unsetenv("MOC_STUB_SOCKETS"); run(__LINE__,"require('socket.http')",1,"trong Cài đặt");
    if(fails){ printf("EXTLIBS: %d lỗi\n", fails); return 1; }
    printf("EXTLIBS OK\n"); return 0;
}
