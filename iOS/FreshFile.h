// Dùng chung cho http.download (AutoBridge.c) và ftp.download (FtpBackend.c), chỉ hàm static.
// Đường dẫn được chốt thành tuyệt đối ngay khi mở: script đổi thư mục làm việc giữa chừng không ảnh hưởng.
// Tải mới ghi vào tệp tạm cạnh đích, xong mới thay bằng rename: lỗi mạng, bấm Dừng hay trang báo lỗi của máy chủ không làm mất nội dung đang có. Đích là liên kết thì thay tệp thật.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
#include "mocpath.h"
typedef struct { char *real, *temp; } FreshFile;
static int fresh_done(FreshFile *x, int keep){                              /* gọi sau fclose; keep = thay đích, không thì bỏ bản tạm. 0 = xong */
    int bad = 0; if(x->temp && !(keep && !(bad = rename(x->temp,x->real)))) remove(x->temp);
    free(x->real); free(x->temp); x->real = x->temp = NULL; return bad;
}
/* Liên kết mà đích chưa có: đi theo từng chặng tới tên thật sẽ được tạo. buf đủ PATH_MAX. */
static const char *fresh_follow(const char *path, char *buf, size_t cap){
    struct stat st; if(strlen(path) >= cap) return NULL;
    strcpy(buf,path);
    for(int hop=0;hop<16;hop++){
        if(lstat(buf,&st) || !S_ISLNK(st.st_mode)) return buf;
        char to[4096]; ssize_t n = readlink(buf,to,sizeof to-1); if(n <= 0) return NULL;
        to[n] = 0; char *slash = strrchr(buf,'/'); size_t dir = to[0]=='/' || !slash ? 0 : (size_t)(slash-buf)+1; if(dir+(size_t)n+1 > cap) return NULL;
        memcpy(buf+dir,to,(size_t)n+1);
    }
    return NULL;
}
static FILE *fresh_open(FreshFile *x, const char *path){                    /* NULL = không mở được, hoặc đích có sẵn mà không phải tệp thường. Giữ quyền của tệp đang có */
    char pm[MOC_PATH_MAX]; path = moc_path_map(path,pm);                     /* access() below has no wrapper */
    struct stat st; FILE *f = NULL; mode_t mode = 0644; x->real = x->temp = NULL;
    if(!stat(path,&st)){ if(!S_ISREG(st.st_mode) || access(path,W_OK)) return NULL; mode = st.st_mode & 07777; x->real = realpath(path,NULL); }
    char target[4096];
    if(!x->real){                                                            /* đích chưa có: thư mục cha phải có */
        if(!(path = fresh_follow(path,target,sizeof target))) return NULL;
        const char *name = strrchr(path,'/'); name = name ? name+1 : path; size_t n = (size_t)(name-path); char *up = malloc(n+2), *dir = NULL;
        if(up){ if(n) memcpy(up,path,n); else up[n++] = '.'; up[n] = 0; dir = realpath(up,NULL); free(up); }
        if(dir && *name && (x->real = malloc(strlen(dir)+strlen(name)+2))) sprintf(x->real,"%s/%s",dir,name);
        free(dir); if(!x->real) return NULL;
    }
    size_t dir = (size_t)(strrchr(x->real,'/')-x->real)+1; int fd = -1;
    if((x->temp = malloc(dir+16))){
        memcpy(x->temp,x->real,dir); memcpy(x->temp+dir,".moctmpXXXXXX",14);
        if((fd = mkstemp(x->temp)) < 0){ free(x->temp); x->temp = NULL; }
    }
    if(fd >= 0 && (fchmod(fd,mode) || !(f = fdopen(fd,"wb")))) close(fd);
    if(!f) fresh_done(x,0);
    return f;
}
