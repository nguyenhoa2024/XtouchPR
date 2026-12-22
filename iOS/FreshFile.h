// Dùng chung cho http.download (AutoBridge.c) và ftp.download (FtpBackend.c), chỉ hàm static.
// Tải mới ghi vào tệp tạm cạnh đích, xong mới thay bằng rename: lỗi mạng, bấm Dừng hay trang báo lỗi của máy chủ không làm mất nội dung đang có. Đích là liên kết thì thay tệp thật.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/stat.h>
typedef struct { char *real, *temp; } FreshFile;
static FILE *fresh_open(FreshFile *x, const char *path){                    /* NULL = không mở được, hoặc đích có sẵn mà không phải tệp thường */
    struct stat st; FILE *f = NULL; x->real = x->temp = NULL;
    if(!stat(path,&st)){ if(!S_ISREG(st.st_mode)) return NULL; x->real = realpath(path,NULL); }
    if(!x->real && !(x->real = strdup(path))) return NULL;
    const char *slash = strrchr(x->real,'/'); size_t dir = slash ? (size_t)(slash-x->real)+1 : 0; int fd = -1;
    if((x->temp = malloc(dir+16))){
        memcpy(x->temp,x->real,dir); memcpy(x->temp+dir,".moctmpXXXXXX",14);
        if((fd = mkstemp(x->temp)) < 0){ free(x->temp); x->temp = NULL; }
    }
    if(fd >= 0 && (fchmod(fd,0644) || !(f = fdopen(fd,"wb")))) close(fd);
    return f;
}
static int fresh_done(FreshFile *x, int keep){                              /* gọi sau fclose; keep = thay đích, không thì bỏ bản tạm. 0 = xong */
    int bad = 0; if(x->temp && !(keep && !(bad = rename(x->temp,x->real)))) remove(x->temp);
    free(x->real); free(x->temp); x->real = x->temp = NULL; return bad;
}
