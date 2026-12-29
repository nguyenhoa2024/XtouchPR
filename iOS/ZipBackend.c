/* iOS/ZipBackend.c — Zip host backend THẬT dùng minizip-ng 4.0.7 (giấy phép zlib).
 * Hỗ trợ AES-256 WinZip (mật khẩu), deflate, CRC, tên tệp UTF-8. Dùng cho CẢ iOS
 * (nền mã hoá CommonCrypto qua mz_crypt_apple.c) và Linux test (OpenSSL qua mz_crypt_openssl.c).
 * Cung cấp moc_host_zip_* mà engine (iOS/AutoBridge.c) gọi; AN TOÀN (zip-slip/bomb/ghi-file)
 * nằm Ở ENGINE, backend chỉ làm codec/container. KHÔNG tự viết thuật toán mã hoá — dùng thư viện.
 *
 * Mã lỗi minizip quan trọng: MZ_OK=0; mật khẩu SAI → CRC error (-108); THIẾU mật khẩu → -116.
 * Backend chỉ trả 0 (ok) / khác 0 (lỗi) theo hợp đồng host; engine dịch thành lỗi Lua.
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdlib.h>
#include <limits.h>
#include <string.h>
#include <stdio.h>
#include <stdint.h>
#include <time.h>
#include <errno.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/stat.h>
#include "mz.h"
#include "mz_os.h"
#include "mz_strm.h"
#include "mz_strm_buf.h"
#include "mz_zip.h"
#include "mz_zip_rw.h"
#include "ZipStream.h"

#define MOC_ZIP_CREATE   1
#define MOC_ZIP_EXCL     2
#define MOC_ZIP_TRUNCATE 4
#define MOC_ZIP_RDONLY   8
#define MZB_MAX_COUNT 4000000                /* number of entries and length of all names together: only a damaged directory has more */
#define MZB_MAX_NAMES (512u*1024u*1024u)
#define MZB_MAX_ENTRY (256u*1024u*1024u)   /* trần 1 entry khi đọc (phòng vệ tầng backend) */

typedef struct {
    int    writing;
    void  *w;        /* mz_zip_writer (write) */
    void  *r;        /* mz_zip_reader (read)  */
    char **names;    /* cache tên entry (read mode) */
    long  *sizes;    /* cache uncompressed size */
    int    n;
    int    locked;   /* first encrypted entry, -1 = none */
    char  *password;
    int    aes;
    int    at;       /* mục vừa đọc xong (con trỏ thư mục trung tâm đang đứng ở đó), -1 = chưa biết */
    void  *fds, *buf;  /* luồng theo file descriptor (moc_host_zip_open_fd) + bộ đệm của nó; NULL khi mở theo đường dẫn */
} MzH;

/* Luồng minizip trên một fd đã mở sẵn: nơi gọi mở tệp an toàn (openat, không theo liên kết) và đọc đúng tệp đó, không mở lại theo đường dẫn. */
typedef struct { mz_stream stream; int fd; int64_t pos; int32_t err; } FdStream;
static int32_t fds_is_open(void *s){ return ((FdStream*)s)->fd >= 0 ? MZ_OK : MZ_OPEN_ERROR; }
static int32_t fds_open(void *s, const char *path, int32_t mode){ (void)path; (void)mode; return fds_is_open(s); }
static int32_t fds_read(void *v, void *buf, int32_t size){
    FdStream *s = (FdStream*)v; int32_t got = 0;
    while(got < size){
        ssize_t n = pread(s->fd, (char*)buf + got, (size_t)(size - got), (off_t)s->pos);
        if(n < 0){ if(errno == EINTR) continue; s->err = errno; return MZ_READ_ERROR; }
        if(!n) break;
        got += (int32_t)n; s->pos += n;
    }
    return got;
}
static int32_t fds_write(void *v, const void *buf, int32_t size){
    FdStream *s = (FdStream*)v; int32_t done = 0;
    while(done < size){
        ssize_t n = pwrite(s->fd, (const char*)buf + done, (size_t)(size - done), (off_t)s->pos);
        if(n <= 0){ if(n < 0 && errno == EINTR) continue; s->err = errno ? errno : EIO; return MZ_WRITE_ERROR; }
        done += (int32_t)n; s->pos += n;
    }
    return done;
}
static int64_t fds_tell(void *v){ return ((FdStream*)v)->pos; }
static int32_t fds_seek(void *v, int64_t offset, int32_t origin){
    FdStream *s = (FdStream*)v; int64_t base = 0; struct stat st;
    if(origin == MZ_SEEK_CUR) base = s->pos;
    else if(origin == MZ_SEEK_END){ if(fstat(s->fd,&st)) return MZ_SEEK_ERROR; base = (int64_t)st.st_size; }
    else if(origin != MZ_SEEK_SET) return MZ_SEEK_ERROR;
    if(base + offset < 0) return MZ_SEEK_ERROR;
    s->pos = base + offset; return MZ_OK;
}
static int32_t fds_close(void *v){ (void)v; return MZ_OK; }
static int32_t fds_error(void *v){ return ((FdStream*)v)->err; }
static int fds_end(void **v){ int bad = 0; if(v && *v){ FdStream *s = (FdStream*)*v; if(s->fd >= 0) bad = close(s->fd) != 0; free(s); *v = NULL; } return bad; }
static void fds_free(void **v){ (void)fds_end(v); }
static mz_stream_vtbl fds_vtbl = { fds_open, fds_is_open, fds_read, fds_write, fds_tell, fds_seek, fds_close, fds_error, NULL, fds_free, NULL, NULL };

static void mzh_free_cache(MzH *z){
    if(z->names){ for(int i=0;i<z->n;i++) free(z->names[i]); free(z->names); z->names=NULL; }
    free(z->sizes); z->sizes=NULL; z->n=0;
}

int moc_host_zip_close(void *h, int discard);
static int reader_enum(MzH *z){
    int cap=16; size_t names=0;
    z->names=(char**)malloc((size_t)cap*sizeof(char*));
    z->sizes=(long*)malloc((size_t)cap*sizeof(long));
    z->n=0; z->locked=-1;
    if(!z->names||!z->sizes) return 1;
    int rc = mz_zip_reader_goto_first_entry(z->r);
    while(rc==MZ_OK){
        mz_zip_file *info=NULL;
        if(mz_zip_reader_entry_get_info(z->r,&info)!=MZ_OK || !info) return 1;
        if(z->n>=cap){
            if(cap>INT_MAX/2 || (size_t)cap>SIZE_MAX/2/sizeof(char*) ||
               (size_t)cap>SIZE_MAX/2/sizeof(long)) return 1;
            cap*=2;
            char **nn=(char**)realloc(z->names,(size_t)cap*sizeof(char*));
            if(!nn) return 1;
            z->names=nn; /* mzh_free_cache dọn cả hai mảng nếu bước sau thất bại */
            long *ns=(long*)realloc(z->sizes,(size_t)cap*sizeof(long));
            if(!ns) return 1;
            z->sizes=ns;
        }
        const char *fn = info->filename ? info->filename : "";
        size_t len = strlen(fn);
        if(z->n >= MZB_MAX_COUNT || (names += len + 1) > MZB_MAX_NAMES) return 1;
        z->names[z->n] = NULL;
        if(len == info->filename_size && !(z->names[z->n] = strdup(fn))) return 1;      /* tên có NUL ở giữa: để NULL -> hỏi tên báo lỗi, không cắt cụt */
        z->sizes[z->n] = (long)info->uncompressed_size;
        if(z->locked < 0 && (info->flag & MZ_ZIP_FLAG_ENCRYPTED)) z->locked = z->n;
        z->n++;
        rc = mz_zip_reader_goto_next_entry(z->r);
    }
    if(rc!=MZ_END_OF_LIST && rc!=MZ_OK) return 1;
    return 0;
}

int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out);
int moc_host_zip_open2(const char *path, int flags, const char *password, int aes, void **out){
    if(!out || !path) return 1;
    *out=NULL;
    if(((flags & MOC_ZIP_CREATE) || (flags & MOC_ZIP_TRUNCATE)) && !(flags & MOC_ZIP_RDONLY)){
        /* By descriptor: the library's own way with a path drops the error of the last buffer (mz_zip_writer_close), so on a full disk an archive without its end passed for a finished one. */
        int how = O_RDWR|O_CREAT|O_TRUNC|O_CLOEXEC|(flags & MOC_ZIP_EXCL ? O_EXCL : 0), fd = open(path, how, 0666);
        if(fd < 0 && errno == ENOENT && strrchr(path,'/')){                         /* the folder is made, as by the library */
            char *dir = strdup(path); if(dir){ *strrchr(dir,'/') = 0; if(*dir && mz_dir_make(dir) == MZ_OK) fd = open(path, how, 0666); free(dir); }
        }
        return fd < 0 ? 1 : moc_host_zip_open_fd(fd, 1, password, aes, out);
    }
    MzH *z=(MzH*)calloc(1,sizeof *z);
    if(!z) return 1;
    if(password && *password){ z->password=strdup(password); if(!z->password){ free(z); return 1; } z->aes = aes?1:0; }
    z->r = mz_zip_reader_create();
    if(!z->r){ free(z->password); free(z); return 1; }
    if(z->password) mz_zip_reader_set_password(z->r, z->password);
    mz_zip_reader_set_recover(z->r, 0);                      /* a file cut off in the middle is an error, not a shorter archive */
    if(mz_zip_reader_open_file(z->r, path)!=MZ_OK){ mz_zip_reader_delete(&z->r); free(z->password); free(z); return 1; }
    z->at = -1;
    if(reader_enum(z)!=0){ mzh_free_cache(z); mz_zip_reader_close(z->r); mz_zip_reader_delete(&z->r); free(z->password); free(z); return 1; }
    *out=z;
    return 0;
}

/* Như open2 nhưng trên fd đã mở (O_RDONLY để đọc, O_RDWR trên tệp mới rỗng để ghi). LUÔN nhận quyền sở hữu fd, kể cả khi lỗi. */
int moc_host_zip_open_fd(int fd, int writing, const char *password, int aes, void **out){
    if(out) *out = NULL;
    FdStream *s = fd >= 0 ? (FdStream*)calloc(1,sizeof *s) : NULL;
    MzH *z = (MzH*)calloc(1,sizeof *z);
    if(!s || !z || !out){ if(fd >= 0) close(fd); free(s); free(z); return 1; }
    s->stream.vtbl = &fds_vtbl; s->fd = fd;
    z->fds = s; z->at = -1; z->writing = writing;
    int ok = (z->buf = mz_stream_buffered_create()) != NULL && mz_stream_set_base(z->buf, z->fds) == MZ_OK;
    if(ok && password && *password){ ok = (z->password = strdup(password)) != NULL; z->aes = aes ? 1 : 0; }
    ok = ok && mz_stream_open(z->buf, "fd", writing ? MZ_OPEN_MODE_READWRITE|MZ_OPEN_MODE_CREATE : MZ_OPEN_MODE_READ) == MZ_OK;
    if(ok && writing){
        ok = (z->w = mz_zip_writer_create()) != NULL;
        if(ok){
            if(z->password) mz_zip_writer_set_password(z->w, z->password);
            mz_zip_writer_set_aes(z->w, (uint8_t)z->aes);
            mz_zip_writer_set_compress_method(z->w, MZ_COMPRESS_METHOD_DEFLATE);
            ok = mz_zip_writer_open(z->w, z->buf, 0) == MZ_OK;
        }
    } else if(ok){
        ok = (z->r = mz_zip_reader_create()) != NULL;
        if(ok){
            if(z->password) mz_zip_reader_set_password(z->r, z->password);
            mz_zip_reader_set_recover(z->r, 0);
            ok = mz_zip_reader_open(z->r, z->buf) == MZ_OK && reader_enum(z) == 0;
        }
    }
    if(!ok){ (void)moc_host_zip_close(z, 1); return 1; }
    *out = z;
    return 0;
}

int moc_host_zip_open(const char *path, int flags, void **out){
    return moc_host_zip_open2(path, flags, NULL, 0, out);
}

int moc_host_zip_count(void *h, int *out){
    MzH *z=(MzH*)h; if(!z||!out||z->writing) return 1; *out=z->n; return 0;
}
/* 0 = no entry needs a password or the one given opens the first that does, 1 = a password is needed, 2 = it is wrong */
int moc_host_zip_locked(void *h){
    MzH *z=(MzH*)h; if(!z||z->writing||z->locked<0) return 0;
    if(!z->password) return 1;
    int rc = mz_zip_reader_goto_first_entry(z->r); z->at = -1;
    for(int i=0; i<z->locked && rc==MZ_OK; i++) rc = mz_zip_reader_goto_next_entry(z->r);
    if(rc!=MZ_OK) return 0;                                   /* damaged: reading it says so */
    rc = mz_zip_reader_entry_open(z->r); mz_zip_reader_entry_close(z->r);
    return rc==MZ_PASSWORD_ERROR ? 2 : 0;
}
int moc_host_zip_entry_name(void *h, int idx, char *out, size_t cap){
    MzH *z=(MzH*)h; if(!z||z->writing||idx<0||idx>=z->n||!out||!cap) return 1;
    const char *nm=z->names[idx]; if(!nm) return 1;
    size_t n=strlen(nm);
    if(n>=cap) return 1;
    memcpy(out,nm,n+1);
    return 0;
}
int moc_host_zip_entry_size(void *h, int idx, long *out){
    MzH *z=(MzH*)h; if(!z||z->writing||idx<0||idx>=z->n||!out) return 1; *out=z->sizes[idx]; return 0;
}
int moc_host_zip_read(void *h, int idx, unsigned char **out, size_t *outlen){
    MzH *z=(MzH*)h; if(!z||z->writing||idx<0||idx>=z->n||!out||!outlen) return 1;
    *out=NULL; *outlen=0;
    /* Đọc lần lượt: đi tiếp từ mục đang đứng thay vì đếm lại từ đầu (giải nén n mục là O(n), không phải O(n²)). */
    int at = z->at, rc = MZ_OK;
    z->at = -1;                                              /* lỗi giữa chừng -> lần sau đi lại từ đầu */
    if(at<0 || at>idx){ rc = mz_zip_reader_goto_first_entry(z->r); at = 0; }
    for(;at<idx && rc==MZ_OK;at++) rc=mz_zip_reader_goto_next_entry(z->r);
    if(rc!=MZ_OK) return 1;
    int32_t len = mz_zip_reader_entry_save_buffer_length(z->r);
    if(len<0 || (size_t)len > MZB_MAX_ENTRY) return 1;
    unsigned char *buf=(unsigned char*)malloc(len?(size_t)len:1);
    if(!buf) return 1;
    /* Exactly as many bytes as the entry says: the library's own way into a buffer does not report a shorter entry, and the rest would be whatever the memory held. */
    int32_t got = 0, k = 0; unsigned char more;
    int good = mz_zip_reader_entry_open(z->r)==MZ_OK;
    while(good && got<len && (k = mz_zip_reader_entry_read(z->r, buf+got, len-got))>0) got += k;
    good = good && got==len && mz_zip_reader_entry_read(z->r, &more, 1)==0;
    if(mz_zip_reader_entry_close(z->r)!=MZ_OK || !good){ free(buf); return 1; }            /* a wrong password or checksum as well */
    z->at = idx;
    *out=buf; *outlen=(size_t)len; return 0;
}
int moc_host_zip_add(void *h, const char *name, const unsigned char *data, size_t len){
    MzH *z=(MzH*)h; if(!z||!z->writing||!name) return 1;
    if(!data){ if(len) return 1; data=(const unsigned char*)""; }             /* thư mục / tệp rỗng: minizip-ng đòi con trỏ khác NULL */
    if(len>MZB_MAX_ENTRY) return 1;
    mz_zip_file fi; memset(&fi,0,sizeof fi);
    fi.filename=name;
    fi.flag=MZ_ZIP_FLAG_UTF8;
    fi.zip64=MZ_ZIP64_DISABLE;
    fi.modified_date=time(NULL);
    fi.compression_method=MZ_COMPRESS_METHOD_DEFLATE;
    if(z->aes && z->password) fi.aes_version=MZ_AES_VERSION;
    if(mz_zip_writer_add_buffer(z->w,(void*)data,(int32_t)len,&fi)!=MZ_OK) return 1;
    return 0;
}
int moc_host_zip_close(void *h, int discard){
    MzH *z=(MzH*)h; if(!z) return 1; int rc=0;
    if(z->writing){ if(z->w){ if(!discard) rc=(mz_zip_writer_close(z->w)!=MZ_OK); mz_zip_writer_delete(&z->w); } }
    else { if(z->r){
        /* minizip-ng: reader_close KHÔNG đóng entry đang mở → hash (SHA) của entry cuối
         * (vd. khi read lỗi do sai mật khẩu) sẽ rò. Chủ động đóng entry trước. */
        mz_zip_reader_entry_close(z->r);
        mz_zip_reader_close(z->r); mz_zip_reader_delete(&z->r); } }
    if(z->buf){                                                                    /* đẩy nốt bộ đệm ghi rồi mới đóng fd; lỗi ghi ở đây cũng là ghi ZIP thất bại */
        if(mz_stream_close(z->buf) != MZ_OK && z->writing) rc = 1;
        if(z->writing && z->fds && fds_error(z->fds)) rc = 1;
        mz_stream_buffered_delete(&z->buf);
    }
    if(fds_end(&z->fds) && z->writing) rc = 1;
    mzh_free_cache(z);
    free(z->password);
    free(z);
    return rc;
}

/* ---- entries in pieces (ZipStream.h) ---- */
static int item_go(MzH *z, int idx){
    if(!z || z->writing || idx < 0 || idx >= z->n) return 1;
    int at = z->at, rc = MZ_OK; z->at = -1;
    if(at < 0 || at > idx){ rc = mz_zip_reader_goto_first_entry(z->r); at = 0; }
    for(; at < idx && rc == MZ_OK; at++) rc = mz_zip_reader_goto_next_entry(z->r);
    if(rc != MZ_OK) return 1;
    z->at = idx; return 0;
}
int moc_host_zip_item(void *h, int idx, MocZipItem *out){
    MzH *z = (MzH*)h; mz_zip_file *f = NULL;
    if(!out || item_go(z, idx) || mz_zip_reader_entry_get_info(z->r, &f) != MZ_OK || !f) return 1;
    int host = f->version_madeby >> 8; uint32_t mode = f->external_fa >> 16;
    if(host != MZ_HOST_SYSTEM_UNIX && host != MZ_HOST_SYSTEM_OSX_DARWIN) mode = 0;
    *out = (MocZipItem){ f->filename ? f->filename : "", f->uncompressed_size, (int64_t)f->modified_date, mode, (mode & 0170000) == 0120000, host == MZ_HOST_SYSTEM_MSDOS && !(f->flag & MZ_ZIP_FLAG_UTF8) };
    return 0;
}
int moc_host_zip_item_open(void *h){ MzH *z = (MzH*)h; return !z || z->writing || mz_zip_reader_entry_open(z->r) != MZ_OK; }
int moc_host_zip_item_read(void *h, void *buf, int room){ MzH *z = (MzH*)h; return !z || z->writing ? -1 : (int)mz_zip_reader_entry_read(z->r, buf, room); }
int moc_host_zip_item_close(void *h){ MzH *z = (MzH*)h; return !z || z->writing || mz_zip_reader_entry_close(z->r) != MZ_OK; }
/* The same fields as the original's archives: made on Darwin, version 4.5, sizes in the zip64 field, folders stored, the classic encryption when there is a password (unless AES was asked for).
   Without mz_zip_writer_entry_open, which would add a SHA-256 of every file: the original's archives have none. */
static void *zip_of(MzH *z){ void *zip = NULL; return z && z->writing && mz_zip_writer_get_zip_handle(z->w, &zip) == MZ_OK ? zip : NULL; }
int moc_host_zip_put(void *h, const char *name, int64_t mtime, uint32_t mode, int folder){
    MzH *z = (MzH*)h; void *zip = zip_of(z); if(!zip || !name) return 1;
    mz_zip_file f; memset(&f, 0, sizeof f);
    f.filename = name; f.flag = MZ_ZIP_FLAG_UTF8; f.zip64 = MZ_ZIP64_FORCE; f.version_madeby = MZ_HOST_SYSTEM_OSX_DARWIN << 8; f.modified_date = (time_t)mtime;
    f.external_fa = (0100000u | (mode & 07777u)) << 16; f.compression_method = folder ? MZ_COMPRESS_METHOD_STORE : MZ_COMPRESS_METHOD_DEFLATE;
    if(z->aes && z->password) f.aes_version = MZ_AES_VERSION;
    return mz_zip_entry_write_open(zip, &f, MZ_COMPRESS_LEVEL_BEST, 0, z->password) != MZ_OK;
}
int moc_host_zip_put_data(void *h, const void *buf, int n){ void *zip = zip_of((MzH*)h); return !zip || mz_zip_entry_write(zip, buf, n) != n; }
int moc_host_zip_put_end(void *h){ void *zip = zip_of((MzH*)h); return !zip || mz_zip_entry_close(zip) != MZ_OK; }
