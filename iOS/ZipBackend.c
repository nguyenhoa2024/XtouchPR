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
#include "mz.h"
#include "mz_strm.h"
#include "mz_zip.h"
#include "mz_zip_rw.h"

#define MOC_ZIP_CREATE   1
#define MOC_ZIP_EXCL     2
#define MOC_ZIP_TRUNCATE 4
#define MOC_ZIP_RDONLY   8
#define MZB_MAX_ENTRY (256u*1024u*1024u)   /* trần 1 entry khi đọc (phòng vệ tầng backend) */

typedef struct {
    int    writing;
    void  *w;        /* mz_zip_writer (write) */
    void  *r;        /* mz_zip_reader (read)  */
    char **names;    /* cache tên entry (read mode) */
    long  *sizes;    /* cache uncompressed size */
    int    n;
    char  *password;
    int    aes;
} MzH;

static void mzh_free_cache(MzH *z){
    if(z->names){ for(int i=0;i<z->n;i++) free(z->names[i]); free(z->names); z->names=NULL; }
    free(z->sizes); z->sizes=NULL; z->n=0;
}

static int reader_enum(MzH *z){
    int cap=16;
    z->names=(char**)malloc((size_t)cap*sizeof(char*));
    z->sizes=(long*)malloc((size_t)cap*sizeof(long));
    z->n=0;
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
        z->names[z->n] = strdup(fn);
        if(!z->names[z->n]) return 1;
        z->sizes[z->n] = (long)info->uncompressed_size;
        z->n++;
        rc = mz_zip_reader_goto_next_entry(z->r);
    }
    if(rc!=MZ_END_OF_LIST && rc!=MZ_OK) return 1;
    return 0;
}

int moc_host_zip_open2(const char *path, int flags, const char *password, int aes, void **out){
    if(!out || !path) return 1;
    *out=NULL;
    MzH *z=(MzH*)calloc(1,sizeof *z);
    if(!z) return 1;
    if(password && *password){ z->password=strdup(password); if(!z->password){ free(z); return 1; } z->aes = aes?1:0; }
    int writing = ((flags & MOC_ZIP_CREATE) || (flags & MOC_ZIP_TRUNCATE)) && !(flags & MOC_ZIP_RDONLY);
    z->writing = writing;
    if(writing){
        if(flags & MOC_ZIP_EXCL){ FILE *t=fopen(path,"rb"); if(t){ fclose(t); free(z->password); free(z); return 1; } }
        z->w = mz_zip_writer_create();
        if(!z->w){ free(z->password); free(z); return 1; }
        if(z->password) mz_zip_writer_set_password(z->w, z->password);
        mz_zip_writer_set_aes(z->w, (uint8_t)(z->aes?1:0));
        mz_zip_writer_set_compress_method(z->w, MZ_COMPRESS_METHOD_DEFLATE);
        if(mz_zip_writer_open_file(z->w, path, 0, 0)!=MZ_OK){ mz_zip_writer_delete(&z->w); free(z->password); free(z); return 1; }
    } else {
        z->r = mz_zip_reader_create();
        if(!z->r){ free(z->password); free(z); return 1; }
        if(z->password) mz_zip_reader_set_password(z->r, z->password);
        if(mz_zip_reader_open_file(z->r, path)!=MZ_OK){ mz_zip_reader_delete(&z->r); free(z->password); free(z); return 1; }
        if(reader_enum(z)!=0){ mzh_free_cache(z); mz_zip_reader_close(z->r); mz_zip_reader_delete(&z->r); free(z->password); free(z); return 1; }
    }
    *out=z;
    return 0;
}

int moc_host_zip_open(const char *path, int flags, void **out){
    return moc_host_zip_open2(path, flags, NULL, 0, out);
}

int moc_host_zip_count(void *h, int *out){
    MzH *z=(MzH*)h; if(!z||!out||z->writing) return 1; *out=z->n; return 0;
}
int moc_host_zip_entry_name(void *h, int idx, char *out, size_t cap){
    MzH *z=(MzH*)h; if(!z||z->writing||idx<0||idx>=z->n||!out||!cap) return 1;
    const char *nm=z->names[idx]?z->names[idx]:""; size_t n=strlen(nm);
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
    int rc = mz_zip_reader_goto_first_entry(z->r);
    for(int i=0;i<idx && rc==MZ_OK;i++) rc=mz_zip_reader_goto_next_entry(z->r);
    if(rc!=MZ_OK) return 1;
    int32_t len = mz_zip_reader_entry_save_buffer_length(z->r);
    if(len<0 || (size_t)len > MZB_MAX_ENTRY) return 1;
    unsigned char *buf=(unsigned char*)malloc(len?(size_t)len:1);
    if(!buf) return 1;
    if(mz_zip_reader_entry_save_buffer(z->r, buf, len)!=MZ_OK){ free(buf); return 1; } /* mật khẩu sai/CRC → fail */
    *out=buf; *outlen=(size_t)len; return 0;
}
int moc_host_zip_add(void *h, const char *name, const unsigned char *data, size_t len){
    MzH *z=(MzH*)h; if(!z||!z->writing||!name) return 1;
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
    mzh_free_cache(z);
    free(z->password);
    free(z);
    return rc;
}
