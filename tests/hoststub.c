/* Stub DÙNG CHUNG cho các host hook mới (clipboard/device/app...) khi test trên Linux.
   Mục đích: liên kết được + kiểm thử MARSHALING C<->Lua và hành vi tầng C. KHÔNG mô phỏng
   hành vi iOS thật (UIPasteboard/UIDevice...) — hành vi thiết bị ghi nhận riêng, chờ iPhone.
   Mỗi hook mới chỉ cần thêm ở đây một lần, rồi link vào mọi test. */
#define _DEFAULT_SOURCE 1
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <math.h>
#include <stdint.h>
#include <unistd.h>
size_t moc_proc_queue_push(const char *key, const char *value);
int moc_proc_set(const char *key, const char *value);

/* clipboard: bộ nhớ tạm trong tiến trình (đủ để test round-trip get/set/has/clear). */
static char *g_clip = NULL;   /* NULL = không có text */

int moc_host_clip_get(char **out){
    if(!g_clip){ return 1; }
    char *dup = malloc(strlen(g_clip) + 1);
    if(!dup) return 1;
    strcpy(dup, g_clip);
    *out = dup;             /* engine tự free() — giống hợp đồng iOS */
    return 0;
}
int moc_host_clip_set(const char *s){
    if(!s) return 1;
    char *n = malloc(strlen(s) + 1);
    if(!n) return 1;
    strcpy(n, s);
    free(g_clip); g_clip = n;
    return 0;
}
int moc_host_clip_has(void){ return g_clip != NULL; }
int moc_host_clip_clear(void){ free(g_clip); g_clip = NULL; return 0; }

/* clipboard URL: bộ nhớ tạm riêng (round-trip). */
static char *g_clip_url = NULL;
int moc_host_clip_get_url(char **out){
    if(!g_clip_url) return 1;
    char *dup = malloc(strlen(g_clip_url)+1); if(!dup) return 1;
    strcpy(dup, g_clip_url); *out = dup; return 0;
}
int moc_host_clip_set_url(const char *url){
    if(!url) return 1;
    char *n = malloc(strlen(url)+1); if(!n) return 1;
    strcpy(n, url); free(g_clip_url); g_clip_url = n; return 0;
}
int moc_host_clip_has_url(void){ return g_clip_url != NULL; }

/* clipboard ảnh: lưu RGBA + w,h trong tiến trình (round-trip set→has→get). */
static unsigned char *g_clip_img = NULL; static int g_clip_iw=0, g_clip_ih=0;
int moc_host_clip_get_image(int *w, int *h, unsigned char **rgba, size_t limit){
    if(!g_clip_img || g_clip_iw<=0 || g_clip_ih<=0) return 1;
    size_t n = (size_t)g_clip_iw*(size_t)g_clip_ih*4u; if(n>limit) return 2;
    unsigned char *dup = malloc(n); if(!dup) return 1;
    memcpy(dup, g_clip_img, n);
    *w=g_clip_iw; *h=g_clip_ih; *rgba=dup; return 0;   /* engine tự free */
}
int moc_host_clip_set_image(int w, int h, const unsigned char *rgba){
    if(w<=0 || h<=0 || !rgba) return 1;
    size_t n=(size_t)w*(size_t)h*4u;
    unsigned char *n2 = malloc(n); if(!n2) return 1;
    memcpy(n2, rgba, n);                                /* host sao chép — KHÔNG giữ con trỏ engine */
    free(g_clip_img); g_clip_img=n2; g_clip_iw=w; g_clip_ih=h; return 0;
}
int moc_host_clip_has_image(void){ return g_clip_img != NULL; }

/* pasteboard theo UTI: lưu 1 cặp (uti,data) gần nhất trong tiến trình (đủ test round-trip). */
static char *g_pb_uti=NULL; static unsigned char *g_pb_data=NULL; static size_t g_pb_len=0;
int moc_host_pb_get(const char *uti, unsigned char **out, size_t *len){
    if(!uti || !g_pb_uti || strcmp(uti,g_pb_uti)!=0 || !g_pb_data) return 1;
    unsigned char *dup=malloc(g_pb_len?g_pb_len:1); if(!dup) return 1;
    memcpy(dup,g_pb_data,g_pb_len);
    *out=dup; *len=g_pb_len; return 0;
}
int moc_host_pb_set(const char *uti, const unsigned char *data, size_t len){
    if(!uti || !data) return 1;
    char *nu=malloc(strlen(uti)+1); if(!nu) return 1;
    unsigned char *nd=malloc(len?len:1); if(!nd){ free(nu); return 1; }
    strcpy(nu,uti); memcpy(nd,data,len);
    free(g_pb_uti); free(g_pb_data); g_pb_uti=nu; g_pb_data=nd; g_pb_len=len; return 0;
}

/* device: giá trị cố định để test marshaling C<->Lua (không phải giá trị iOS thật). */
int moc_host_device_str(const char *key, char *out, size_t cap){
    const char *v = NULL;
    if(!key || !out || cap < 2) return 1;
    if(!strcmp(key,"name")) v="StubPhone";
    else if(!strcmp(key,"model")) v="iPhone";
    else if(!strcmp(key,"system_version")) v="17.0";
    else if(!strcmp(key,"battery_state")) v="unplugged";
    else if(!strcmp(key,"idiom")) v="phone";
    else if(!strcmp(key,"orientation")) v="portrait";
    else if(!strcmp(key,"vendor_id")) v="00000000-0000-0000-0000-000000000001";
    else if(!strcmp(key,"type")) v="iPhone14,2";
    if(!v) return 1;
    snprintf(out, cap, "%s", v);
    return 0;
}
int moc_host_device_num(const char *key, double *out){
    if(!key || !out) return 1;
    if(!strcmp(key,"battery_level")) *out = 0.75;
    else if(!strcmp(key,"screen_scale")) *out = 3.0;
    else if(!strcmp(key,"brightness")) *out = 0.5;
    else if(!strcmp(key,"logical_w")) *out = 390.0;
    else if(!strcmp(key,"logical_h")) *out = 844.0;
    else if(!strcmp(key,"volume")) *out = 0.6;
    else if(!strcmp(key,"protected_data")) *out = getenv("MOC_STUB_LOCKED") ? 0.0 : 1.0;
    else return 1;
    return 0;
}
int moc_host_ocr_languages(char **out){ *out = strdup("[\"en-US\",\"zh-Hans\"]"); return *out ? 0 : 1; }
int moc_host_device_screen(double *w, double *h){
    if(!w || !h) return 1;
    *w = 390.0; *h = 844.0;
    return 0;
}
/* hành động: mô phỏng marshaling + đường lỗi (err = host malloc, engine tự free). */
__attribute__((weak)) int moc_host_device_action(const char *key, double arg, char **err){
    if(!key){ if(err) *err=strdup("key rỗng"); return 1; }
    if(!strcmp(key,"vibrate") && arg<0){ if(err) *err=strdup("mô phỏng rung lỗi"); return 1; }
    if(!strcmp(key,"set_brightness") && (arg<0.0 || arg>1.0)){ if(err) *err=strdup("độ sáng ngoài [0,1]"); return 1; }
    if(!strcmp(key,"set_brightness")||!strcmp(key,"flash")||!strcmp(key,"vibrate")||!strcmp(key,"reset_idle")||!strcmp(key,"play_sound")) return 0;
    if(err) *err=strdup("hành động không hỗ trợ");
    return 1;
}

/* http: KHÔNG gọi mạng thật. Mô phỏng để kiểm marshaling C<->Lua:
   - url "test://echo": status 200, body = "<METHOD>|<body>", echo lại headers gửi vào,
     thêm header "X-Status: ok".
   - url "test://fail": trả lỗi mạng với *err.
   - khác: lỗi "url không hỗ trợ". */
__attribute__((weak)) int moc_host_http(const char *method, const char *url, const char *headers,
                  const void *body, size_t bodylen, double timeout_s,
                  long *status, char **resp_headers, char **resp_body,
                  size_t *resp_len, char **err){
    (void)timeout_s;
    if(status) *status=0;
    if(resp_headers) *resp_headers=NULL;
    if(resp_body) *resp_body=NULL;
    if(resp_len) *resp_len=0;
    if(err) *err=NULL;
    if(!url) { if(err) *err=strdup("url NULL"); return 1; }
    if(!strcmp(url,"test://fail")){ if(err) *err=strdup("mô phỏng lỗi mạng"); return 1; }
    if(!strncmp(url,"test://inspect",14)){
        if(status) *status=200;
        if(resp_headers) *resp_headers=strdup("");
        if(resp_body && resp_len){
            size_t n=strlen(url)+64;
            *resp_body=malloc(n);
            if(!*resp_body) return 1;
            *resp_len=(size_t)snprintf(*resp_body,n,"%g|%s",timeout_s,url);
        }
        return 0;
    }
    if(strcmp(url,"test://echo")){ if(err) *err=strdup("stub: url không hỗ trợ"); return 1; }

    if(status) *status=200;
    /* body = "<METHOD>|<body-bytes>" */
    const char *m = method ? method : "GET";
    size_t mlen = strlen(m);
    size_t total = mlen + 1 + bodylen;
    char *rb = (char*)malloc(total ? total : 1);
    if(!rb){ if(err) *err=strdup("hết bộ nhớ"); return 1; }
    memcpy(rb, m, mlen);
    rb[mlen] = '|';
    if(bodylen && body) memcpy(rb+mlen+1, body, bodylen);
    if(resp_body) *resp_body=rb; else free(rb);
    if(resp_len) *resp_len=total;
    /* headers phản hồi: echo headers gửi vào + X-Status */
    size_t hin = headers ? strlen(headers) : 0;
    const char *extra = "X-Status: ok\n";
    char *rh = (char*)malloc(hin + strlen(extra) + 1);
    if(rh){
        rh[0]=0;
        if(headers) memcpy(rh, headers, hin);
        memcpy(rh+hin, extra, strlen(extra)+1);
        if(resp_headers) *resp_headers=rh; else free(rh);
    }
    return 0;
}
typedef int (*HttpNotify)(void *,int,const void *,int64_t,int64_t,int64_t,int64_t);
/* weak: tests/extlibs.c thay bằng máy khách HTTP thật qua TCP cục bộ */
__attribute__((weak)) int moc_host_http_job(const char *method,const char *url,const char *headers,const void *body,size_t len,double timeout,
                      long *status,char **rh,char **rb,size_t *out,char **err,void *ctx,HttpNotify notify,int64_t start){
    if(start>0){
        if(!strcmp(url,"test://range") && start==2 && timeout==10){
            return notify(ctx,1,NULL,5,0,0,0) || notify(ctx,2,"T",1,0,0,0) || notify(ctx,2,"|!",2,0,0,0);
        }
        *err=strdup("Requested range was not delivered by the server");
        return 1;
    }
    if(!strcmp(url,"test://404") && start<0){ *status=404; *rh=strdup(""); *rb=strdup("<html>"); *out=6; return 0; }       /* no file: a plain answer */
    if(!strcmp(url,"test://404")) return notify(ctx,1,NULL,-1,404,0,0) ? (*err=strdup("http: đã huỷ"), 1) : notify(ctx,2,"<html>",6,0,0,0);
    if(!strcmp(url,"test://broken")){ if(!notify(ctx,1,NULL,9,200,0,0)) notify(ctx,2,"abc",3,0,0,0); *err=strdup("http: mất kết nối"); return 1; }
    if(moc_host_http(method,url,headers,body,len,timeout,status,rh,rb,out,err)) return 1;
    if(start<0) return notify(ctx,3,NULL,len,len,*out,*out);
    return notify(ctx,1,NULL,*out,200,0,0) || notify(ctx,2,*rb,*out,0,0,0);
}


/* dialog: không hiện UI thật. "alert": không có ô nhập -> bấm NÚT ĐẦU; có ô nhập -> giữ chữ mặc định, bấm nút CUỐI; hạn <= 1.5 giây -> hết giờ.
   Spec do json.encode của engine tạo: chỉ dò chuỗi, đủ cho dữ liệu trong test. */
static char *moc_stub_text(const char *spec, int index){                  /* giá trị "text" thứ index, còn nguyên phần thoát JSON */
    for(const char *p = spec; (p = strstr(p, "\"text\":\"")); ){ p += 8; const char *e = p; while(*e && *e != '"') e += *e == '\\' && e[1] ? 2 : 1; if(!index--) return strndup(p, (size_t)(e - p)); p = e; }
    return NULL;
}
__attribute__((weak)) int moc_host_dialog(const char *kind, const char *spec, char **out, void *ctx, int (*cancelled)(void *)){
    if(!strcmp(kind,"form") && strstr(spec,"\"title\":\"stub\"")){                          /* tests/compat/input.lua: the first item is a button and is tapped, then "in" is typed and the dialog submitted */
        const char *id = strstr(spec, "\"id\":\""); char name[128] = ""; if(id) sscanf(id + 6, "%127[^\"]", name);
        moc_proc_queue_push(name, "{\"item\":1}"); moc_proc_queue_push(name, "{\"item\":2,\"value\":\"typed\"}"); usleep(80000);
        *out = strdup("{\"confirmed\":true,\"timed_out\":false,\"values\":{\"in\":\"typed\",\"sw\":5}}"); return 0;
    }
    if(!strcmp(kind,"alert_text")){ moc_proc_set("stub.alert_text", spec); *out = strdup("{}"); return 0; }                    /* the window shows what was typed */
    if(strcmp(kind,"alert")) return 1;
    if(strstr(spec,"\"message\":\"nobody answers\"")){ for(int i = 0; i < 400 && !(cancelled && cancelled(ctx)); i++) usleep(10000); }      /* open until the engine closes it, 4 s at most */
    const char *b = strstr(spec, "\"buttons\":["), *t = strstr(spec, "\"timeout\":"); int n = 0; double limit = t ? atof(t + 10) : 0;
    if(b) for(b += 11; *b && *b != ']'; b++) if(*b == '"'){ n++; b = strchr(b + 1, '"'); if(!b) break; }
    char *a = moc_stub_text(spec, 0), *c = moc_stub_text(spec, 1); size_t cap = strlen(spec) + 200; *out = malloc(cap);
    int late = limit > 0 && limit <= 1.5;
    snprintf(*out, cap, "{\"timed_out\":%s,\"button\":%d,\"texts\":[%s%s%s%s%s]}", late ? "true" : "false", late ? 0 : a && n > 0 ? n : 1,
        a ? "\"" : "", a ? a : "", a ? "\"" : "", c ? ",\"" : "", c ? c : ""); if(c){ size_t k = strlen(*out); snprintf(*out + k - 2, cap - k + 2, "\"]}"); }
    free(a); free(c); return 0;
}

/* app: giá trị cố định + mở URL mô phỏng (chỉ "http"/"https" coi như mở được). */
int moc_host_app_str(const char *key, char *out, size_t cap){
    const char *v = NULL;
    if(!key || !out || cap < 2) return 1;
    if(!strcmp(key,"bundle_id")) v="com.xtouchpr.XXTExplorer";
    else if(!strcmp(key,"version")) v="1.0";
    else if(!strcmp(key,"build")) v="1";
    else if(!strcmp(key,"name")) v="XtouchPR";
    else if(!strcmp(key,"bundle_path")) v="/stub/XtouchPR.app";
    else if(!strcmp(key,"data_path")){ v=getenv("MOC_STUB_DATA"); if(!v) v="/stub/Documents"; }     /* test cần thư mục thật: đặt biến */
    else if(!strcmp(key,"languages")) v=getenv("MOC_STUB_LANGS");
    else if(!strcmp(key,"localized_name")) v="XtouchPR";
    else if(!strcmp(key,"language")) v="vi";
    else if(!strcmp(key,"ports")) v="46980,46953,46981,46982";
    else if(!strcmp(key,"interface_language")) v="vi";
    else if(!strcmp(key,"serial")) v="STUBSERIAL01";
    else if(!strcmp(key,"preferences")) v="/stub/Library/Preferences/com.xtouchpr.XXTExplorer.plist";
    else if(!strcmp(key,"script_sockets")) v=getenv("MOC_STUB_SOCKETS");                           /* công tắc LuaSocket: mặc định tắt */
    if(!v) return 1;
    snprintf(out, cap, "%s", v);
    return 0;
}
int moc_host_app_num(const char *key, double *out){
    if(!key || !out) return 1;
    if(!strcmp(key,"used_memory")) *out = 12345678.0;
    else if(!strcmp(key,"is_front")) *out = 1.0;
    else return 1;
    return 0;
}
int moc_host_app_can_open(const char *url){
    if(!url) return 1;
    return (!strncmp(url,"http://",7) || !strncmp(url,"https://",8)) ? 0 : 1;
}
int moc_host_app_open(const char *url){ return moc_host_app_can_open(url); }

/* random: XÁC ĐỊNH để test tái lập (KHÔNG phải CSPRNG thật — chỉ kiểm marshaling/định dạng). */
void moc_host_random(unsigned char *buf, size_t n){
    if(getenv("MOC_STUB_RANDOM")){ FILE *f = fopen("/dev/urandom","rb"); size_t got = f ? fread(buf,1,n,f) : 0; if(f) fclose(f); if(got == n) return; }      /* tests that make keys */
    for(size_t i=0;i<n;i++) buf[i] = (unsigned char)((i*31 + 7) & 0xff);
}
/* meminfo: giá trị cố định để test marshaling. */
int moc_host_meminfo(double *avail, double *total){
    if(avail) *avail = 104857600.0;     /* 100 MiB */
    if(total) *total = 2147483648.0;    /* 2 GiB */
    return 0;
}

/* cv.*: đúng mã C mà bản dựng không có OpenCV dùng (iOS/CvFallback.h), không phải bản riêng của test. */
#ifndef MOC_NO_HOSTSTUB_CV   /* cvreal.c định nghĩa macro này để dùng OpenCV THẬT qua CvBridge.mm */
#include "CvFallback.h"
#endif /* MOC_NO_HOSTSTUB_CV */

#ifndef MOC_NO_HOSTSTUB_ZIP   /* zipaes.c định nghĩa macro này để dùng backend minizip-ng THẬT */
/* ============================================================================
 * zip host — BẢN THAM CHIẾU STORE-only (thuần C, không nén, không phụ thuộc ngoài).
 * CHỈ để kiểm thử LOGIC engine (object-model + chống zip-slip + ngân sách) trên Linux.
 * Trên iOS host THẬT = minizip-ng ở iOS/ZipBackend.c. Giá trị cờ khớp AutoBridge.c.
 * ========================================================================== */
#define MOC_ZIP_CREATE   1
#define MOC_ZIP_EXCL     2
#define MOC_ZIP_TRUNCATE 4
#define MOC_ZIP_RDONLY   8

typedef struct { char *name; unsigned char *data; size_t len; uint32_t crc; } ZEnt;
typedef struct { ZEnt *e; int n, cap; char *path; int create; } ZArc;

static uint32_t hs_crc32(const unsigned char *p, size_t n){
    uint32_t c = 0xFFFFFFFFu;
    for(size_t i=0;i<n;i++){ c ^= p[i];
        for(int k=0;k<8;k++) c = (c>>1) ^ (0xEDB88320u & (uint32_t)(-(int32_t)(c&1))); }
    return c ^ 0xFFFFFFFFu;
}
static void le16(unsigned char *b, uint16_t v){ b[0]=v&0xff; b[1]=(v>>8)&0xff; }
static void le32(unsigned char *b, uint32_t v){ for(int i=0;i<4;i++) b[i]=(v>>(8*i))&0xff; }
static uint16_t rd16(const unsigned char *b){ return (uint16_t)(b[0] | (b[1]<<8)); }
static uint32_t rd32(const unsigned char *b){ return (uint32_t)b[0]|((uint32_t)b[1]<<8)|((uint32_t)b[2]<<16)|((uint32_t)b[3]<<24); }

static int zarc_push(ZArc *a, const char *name, const unsigned char *data, size_t len){
    if(a->n >= a->cap){ int nc = a->cap? a->cap*2 : 8; ZEnt *ne = realloc(a->e, (size_t)nc*sizeof(ZEnt));
        if(!ne) return 1; a->e = ne; a->cap = nc; }
    ZEnt *z = &a->e[a->n];
    z->name = malloc(strlen(name)+1); if(!z->name) return 1; strcpy(z->name,name);
    z->data = malloc(len?len:1); if(!z->data){ free(z->name); return 1; }
    if(len) memcpy(z->data,data,len);
    z->len = len; z->crc = hs_crc32(data,len);
    a->n++; return 0;
}
/* Nạp .zip STORE hiện có bằng cách quét tuần tự local file header (sig 0x04034b50). */
static int zarc_load(ZArc *a, const char *path){
    FILE *f = fopen(path,"rb"); if(!f) return 1;
    if(fseek(f,0,SEEK_END)!=0){ fclose(f); return 1; }
    long fsz = ftell(f); if(fsz<0 || fsz>(1L<<30)){ fclose(f); return 1; } rewind(f);
    unsigned char *buf = malloc(fsz?(size_t)fsz:1); if(!buf){ fclose(f); return 1; }
    size_t rd = fread(buf,1,(size_t)fsz,f); fclose(f);
    if(rd!=(size_t)fsz){ free(buf); return 1; }
    size_t off = 0;
    while(off+30 <= (size_t)fsz && rd32(buf+off)==0x04034b50u){
        uint16_t method = rd16(buf+off+8);
        uint32_t csize  = rd32(buf+off+18);
        uint16_t nlen   = rd16(buf+off+26);
        uint16_t elen   = rd16(buf+off+28);
        if(method != 0 || rd32(buf+off+22)!=csize){ free(buf); return 1; }           /* chỉ hỗ trợ STORE */
        size_t ndo = off+30;
        if(ndo+nlen+elen+csize > (size_t)fsz){ free(buf); return 1; }
        if(hs_crc32(buf+ndo+nlen+elen,csize)!=rd32(buf+off+14)){ free(buf); return 1; }
        char *nm = malloc((size_t)nlen+1); if(!nm){ free(buf); return 1; }
        memcpy(nm,buf+ndo,nlen); nm[nlen]=0;
        if(zarc_push(a, nm, buf+ndo+nlen+elen, csize)){ free(nm); free(buf); return 1; }
        free(nm);
        off = ndo + nlen + elen + csize;
    }
    int valid = rd>=22 && rd32(buf+rd-22)==0x06054b50u &&
                rd16(buf+rd-12)==a->n && rd32(buf+rd-6)==off;
    free(buf); return !valid;
}
/* Ghi .zip STORE (local headers + central directory + EOCD). */
static int zarc_write(ZArc *a){
    size_t total = 0;
    for(int i=0;i<a->n;i++){ size_t nl=strlen(a->e[i].name); total += 30+nl+a->e[i].len + 46+nl; }
    total += 22;
    unsigned char *buf = malloc(total?total:1); if(!buf) return 1;
    size_t off = 0; uint32_t *locoff = malloc((size_t)(a->n?a->n:1)*sizeof(uint32_t));
    if(!locoff){ free(buf); return 1; }
    for(int i=0;i<a->n;i++){
        ZEnt *z=&a->e[i]; size_t nl=strlen(z->name); locoff[i]=(uint32_t)off;
        le32(buf+off,0x04034b50u); le16(buf+off+4,20); le16(buf+off+6,0); le16(buf+off+8,0);
        le16(buf+off+10,0); le16(buf+off+12,0); le32(buf+off+14,z->crc);
        le32(buf+off+18,(uint32_t)z->len); le32(buf+off+22,(uint32_t)z->len);
        le16(buf+off+26,(uint16_t)nl); le16(buf+off+28,0);
        memcpy(buf+off+30,z->name,nl); if(z->len) memcpy(buf+off+30+nl,z->data,z->len);
        off += 30+nl+z->len;
    }
    uint32_t cdoff=(uint32_t)off, cdsz=0;
    for(int i=0;i<a->n;i++){
        ZEnt *z=&a->e[i]; size_t nl=strlen(z->name);
        le32(buf+off,0x02014b50u); le16(buf+off+4,20); le16(buf+off+6,20); le16(buf+off+8,0);
        le16(buf+off+10,0); le16(buf+off+12,0); le16(buf+off+14,0); le32(buf+off+16,z->crc);
        le32(buf+off+20,(uint32_t)z->len); le32(buf+off+24,(uint32_t)z->len);
        le16(buf+off+28,(uint16_t)nl); le16(buf+off+30,0); le16(buf+off+32,0);
        le16(buf+off+34,0); le16(buf+off+36,0); le32(buf+off+38,0); le32(buf+off+42,locoff[i]);
        memcpy(buf+off+46,z->name,nl);
        off += 46+nl; cdsz += (uint32_t)(46+nl);
    }
    le32(buf+off,0x06054b50u); le16(buf+off+4,0); le16(buf+off+6,0);
    le16(buf+off+8,(uint16_t)a->n); le16(buf+off+10,(uint16_t)a->n);
    le32(buf+off+12,cdsz); le32(buf+off+16,cdoff); le16(buf+off+20,0);
    off += 22;
    free(locoff);
    FILE *f = fopen(a->path,"wb"); if(!f){ free(buf); return 1; }
    size_t wr = fwrite(buf,1,off,f); int cerr = fclose(f); free(buf);
    return (wr!=off || cerr) ? 1 : 0;
}
static void zarc_free(ZArc *a){
    for(int i=0;i<a->n;i++){ free(a->e[i].name); free(a->e[i].data); }
    free(a->e); free(a->path); free(a);
}

int moc_host_zip_open(const char *path, int flags, void **out){
    if(!path || !out) return 1;
    ZArc *a = calloc(1,sizeof *a); if(!a) return 1;
    a->path = malloc(strlen(path)+1); if(!a->path){ free(a); return 1; } strcpy(a->path,path);
    a->create = (flags & MOC_ZIP_CREATE) ? 1 : 0;
    if(a->create){
        if(flags & MOC_ZIP_EXCL){ FILE *t=fopen(path,"rb"); if(t){ fclose(t); zarc_free(a); return 1; } }
        /* CREATE (TRUNCATE hay không) → bắt đầu rỗng; ghi khi close */
    } else {
        if(zarc_load(a,path)!=0){ zarc_free(a); return 1; }   /* RDONLY: nạp sẵn */
    }
    *out = a; return 0;
}
/* open2: stub zarc KHÔNG hỗ trợ mã hoá → nếu có mật khẩu thì từ chối; ngược lại = open thường.
 * (Bài test AES THẬT dùng backend minizip-ng trong tests/zipaes.c, không dùng zarc.) */
int moc_host_zip_open2(const char *path, int flags, const char *password, int aes, void **out){
    (void)aes;
    if(password && *password) return 1;   /* zarc không mã hoá */
    return moc_host_zip_open(path, flags, out);
}
int moc_host_zip_count(void *h, int *out){ ZArc *a=h; if(!a||!out) return 1; *out=a->n; return 0; }
int moc_host_zip_entry_name(void *h, int idx, char *out, size_t cap){
    ZArc *a=h; if(!a||!out||idx<0||idx>=a->n) return 1;
    size_t nl=strlen(a->e[idx].name); if(nl+1>cap) return 1;
    memcpy(out,a->e[idx].name,nl+1); return 0;
}
int moc_host_zip_entry_size(void *h, int idx, long *out){
    ZArc *a=h; if(!a||!out||idx<0||idx>=a->n) return 1; *out=(long)a->e[idx].len; return 0;
}
int moc_host_zip_read(void *h, int idx, unsigned char **out, size_t *outlen){
    ZArc *a=h; if(!a||!out||!outlen||idx<0||idx>=a->n) return 1;
    size_t len=a->e[idx].len; unsigned char *b=malloc(len?len:1); if(!b) return 1;
    if(len) memcpy(b,a->e[idx].data,len);
    *out=b; *outlen=len; return 0;      /* engine free() */
}
int moc_host_zip_add(void *h, const char *name, const unsigned char *data, size_t len){
    ZArc *a=h; if(!a||!name||(!data&&len)) return 1; if(a->n>=20000) return 1;
    return zarc_push(a,name,data?data:(const unsigned char*)"",len);
}
/* entries in pieces (iOS/ZipStream.h), on the same simple archive */
#include "ZipStream.h"
static int z_item = -1; static size_t z_at; static char *z_name; static unsigned char *z_data; static size_t z_len;
int moc_host_zip_item(void *h, int i, MocZipItem *o){ ZArc *a=h; if(!a||!o||i<0||i>=a->n) return 1; z_item=i; *o=(MocZipItem){a->e[i].name,(int64_t)a->e[i].len,1600000000,0,0,0}; return 0; }
int moc_host_zip_item_open(void *h){ (void)h; z_at=0; return z_item<0; }
int moc_host_zip_item_read(void *h, void *b, int room){ ZArc *a=h; size_t n=a->e[z_item].len-z_at; if(n>(size_t)room) n=(size_t)room; memcpy(b,a->e[z_item].data+z_at,n); z_at+=n; return (int)n; }
int moc_host_zip_item_close(void *h){ (void)h; return 0; }
int moc_host_zip_put(void *h, const char *name, int64_t t, uint32_t mode, int folder){ (void)h;(void)t;(void)mode;(void)folder; free(z_name); free(z_data); z_name=strdup(name); z_data=NULL; z_len=0; return !z_name; }
int moc_host_zip_put_data(void *h, const void *b, int n){ (void)h; unsigned char *m=realloc(z_data,z_len+(size_t)n+1); if(!m) return 1; z_data=m; memcpy(m+z_len,b,(size_t)n); z_len+=(size_t)n; return 0; }
int moc_host_zip_put_end(void *h){ int r=moc_host_zip_add(h,z_name,z_data?z_data:(const unsigned char*)"",z_len); free(z_name); free(z_data); z_name=NULL; z_data=NULL; z_len=0; return r; }
int moc_host_zip_close(void *h, int discard){
    ZArc *a=h; if(!a) return 1;
    int rc=0;
    if(a->create && !discard) rc = zarc_write(a);
    zarc_free(a); return rc;
}
#endif /* MOC_NO_HOSTSTUB_ZIP */
double moc_host_cfversion(void){ return 0.0; }

/* ---- Permission Manager stub (Linux): trạng thái XÁC ĐỊNH theo cap để test logic C
   (enum: 0=denied 1=granted 2=not_determined 3=restricted 4=unavailable; -1=cap lạ).
   KHÔNG phản ánh thiết bị thật — chỉ kiểm mapping/gate/list trên Linux. ---- */
int moc_host_perm_status(const char *cap){
    if(!cap) return -1;
    if(!strcmp(cap,"camera"))            return 2;  /* not_determined -> binding tự xử host */
    if(!strcmp(cap,"contacts"))          return 2;
    if(!strcmp(cap,"photos"))            return 0;  /* denied -> perm_gate CHẶN sớm */
    if(!strcmp(cap,"photos_add"))        return 3;  /* restricted */
    if(!strcmp(cap,"local_network"))     return 2;
    if(!strcmp(cap,"background_refresh"))return 1;  /* granted */
    if(!strcmp(cap,"hid"))               return 4;  /* unavailable (không entitlement trong test) */
    if(!strcmp(cap,"screen_capture"))    return 4;
    if(!strcmp(cap,"accelerometer"))     return 4;
    if(!strcmp(cap,"app_group"))         return 4;
    return -1;   /* cap lạ */
}
int moc_host_perm_request(const char *cap){ return moc_host_perm_status(cap); }

/* ---- clear.* OWN-SCOPE: stub Linux chỉ xác nhận marshaling + đường thành công (trả 0).
   KHÔNG mô phỏng xoá keychain/cookie/cache thật — hành vi thật chỉ trên iPhone. ---- */
int moc_host_clear_cookies(char *err, size_t cap){ (void)err; (void)cap; return 0; }
int moc_host_clear_caches(char *err, size_t cap){ (void)err; (void)cap; return 0; }
int moc_host_clear_keychain(char *err, size_t cap){ (void)err; (void)cap; return 0; }

/* Lua/moctree.h: deletion of folders has no protection in the engine, as in the original. A test program ends here instead of deleting anything outside the scratch folders of the machine. */
#include <limits.h>
extern void (*moc_test_fence)(const char *);
static void test_fence(const char *target){
    char p[PATH_MAX * 2 + 2], dir[PATH_MAX * 3 + 4], root[PATH_MAX + 1], name[PATH_MAX * 2 + 2]; const char *const roots[] = {"/tmp", getenv("TMPDIR")}; size_t n = strlen(target); int ok = 0;
    if(!n) return;                                                             /* an error, nothing is touched */
    if(n < PATH_MAX && strcmp(target, "every process")){
        strcpy(p, target); while(n > 1 && p[n-1] == '/') p[--n] = 0;
        char *s = strrchr(p, '/'); snprintf(name, sizeof name, "%s", s ? s + 1 : p);
        if(s) s[s == p] = 0; else strcpy(p, ".");
        char *up = realpath(p, NULL); if(!up) return;                          /* where the entry itself is: a link to elsewhere is only removed. No such folder: nothing to remove */
        if(up && *name && strcmp(name, ".") && strcmp(name, "..")){
            snprintf(dir, sizeof dir, "%s/%s", up, name);
            for(int i = 0; i < 2 && !ok; i++) if(roots[i] && realpath(roots[i], root)){ size_t k = strlen(root); ok = k > 3 && !strncmp(dir, root, k) && dir[k] == '/' && dir[k+1]; }
        }
        free(up);
    }
    if(ok) return;
    fprintf(stderr, "TEST FENCE: refused to touch %s\n", target); fflush(NULL); _exit(97);
}
__attribute__((constructor)) static void test_fence_on(void){ moc_test_fence = test_fence; }

#if defined(__linux__) && __has_include(<openssl/evp.h>)
#include <dlfcn.h>
#include <openssl/evp.h>
/* The handbook runner does not link libcrypto. Keep the extlibs runner's strong hook. */
__attribute__((weak)) int moc_host_aes_ecb(int enc, const unsigned char *key, size_t kl,
                                          const unsigned char *in, size_t n, unsigned char *out) {
    void *lib = dlopen("libcrypto.so", RTLD_LOCAL | RTLD_NOW);
    if (!lib) return 1;
#define LOAD(fn) __typeof__(&fn) p_##fn = dlsym(lib, #fn)
    LOAD(EVP_CIPHER_CTX_new); LOAD(EVP_CIPHER_CTX_free); LOAD(EVP_CipherInit_ex);
    LOAD(EVP_CIPHER_CTX_set_padding); LOAD(EVP_CipherUpdate);
#undef LOAD
    const EVP_CIPHER *(*cipher)(void) = dlsym(lib, kl==16 ? "EVP_aes_128_ecb" : kl==24 ? "EVP_aes_192_ecb" : "EVP_aes_256_ecb");
    int w=0, ok=0;
    if (cipher && p_EVP_CIPHER_CTX_new && p_EVP_CIPHER_CTX_free && p_EVP_CipherInit_ex &&
        p_EVP_CIPHER_CTX_set_padding && p_EVP_CipherUpdate && n<=INT_MAX && n%16==0) {
        EVP_CIPHER_CTX *ctx=p_EVP_CIPHER_CTX_new();
        ok=ctx && p_EVP_CipherInit_ex(ctx,cipher(),NULL,key,NULL,enc) &&
           p_EVP_CIPHER_CTX_set_padding(ctx,0) && p_EVP_CipherUpdate(ctx,out,&w,in,(int)n) && w==(int)n;
        p_EVP_CIPHER_CTX_free(ctx);
    }
    dlclose(lib);
    return !ok;
}
#endif

/* ----- wificonf, ethconf, app.local_network_permissions, localization, simulated_location (Lua/compat/system_net.c, system_sim.c) -----
   An imitation of what iOS/NetConfig.c, iOS/LocationSim.c and iOS/SystemHost.swift answer. The proc key stub.netconfig chooses: "none" = iOS refuses, "bare" = only the stored settings.
   stub.locsim = "refuse": no entitlement. Every call to the location manager adds a letter to stub.locsim.ops (S stop, C clear, A append, F flush, G start). */
char *moc_proc_get_copy(const char *key, size_t *n);
static int stub_is(const char *key, const char *value){ char *v = moc_proc_get_copy(key, NULL); int r = v && !strcmp(v, value); free(v); return r; }
#define SV_IP4(body) "<key>IPv4</key><dict>" body "</dict>"
#define SV_FACE(dev, hw, name) "<key>Interface</key><dict><key>DeviceName</key><string>" dev "</string><key>Hardware</key><string>" hw "</string><key>Type</key><string>Ethernet</string><key>UserDefinedName</key><string>" name "</string></dict><key>UserDefinedName</key><string>" name "</string>"
#define SV_PROXY "<key>Proxies</key><dict><key>ExceptionsList</key><array><string>*.local</string><string>169.254/16</string></array><key>FTPPassive</key><integer>1</integer></dict>"
#define SV_WIFI(id, ip4, dns) "<key>" id "</key><dict>" SV_FACE("en0", "AirPort", "Wi-Fi") SV_IP4(ip4) "<key>IPv6</key><dict><key>ConfigMethod</key><string>Automatic</string></dict><key>DNS</key><dict>" dns "</dict>" SV_PROXY "</dict>"
#define SV_DHCP "<key>ConfigMethod</key><string>DHCP</string>"
#define SV_SET(id, name, wifi) "<key>" id "</key><dict><key>UserDefinedName</key><string>" name "</string><key>Network</key><dict><key>Global</key><dict><key>IPv4</key><dict><key>ServiceOrder</key><array>" \
    "<string>S-AWDL</string><string>S-ETH</string><string>" wifi "</string><string>S-CELL1</string><string>S-CELL2</string><string>S-VPN</string></array></dict></dict><key>Service</key><dict>" \
    SV_LINK("S-AWDL") SV_LINK("S-ETH") SV_LINK(wifi) SV_LINK("S-CELL1") SV_LINK("S-CELL2") SV_LINK("S-VPN") "</dict></dict></dict>"
#define SV_LINK(id) "<key>" id "</key><dict><key>__LINK__</key><string>/NetworkServices/" id "</string></dict>"
char *moc_netconfig_copy(size_t *size, char **why){
    static const char HEAD[] = "<?xml version=\"1.0\" encoding=\"UTF-8\"?><plist version=\"1.0\"><dict><key>CurrentSet</key><string>/Sets/SET-HOME</string><key>NetworkServices</key><dict>"
        SV_WIFI("S-WIFI-AUTO", SV_DHCP, "") SV_WIFI("S-WIFI-CAFE", SV_DHCP, "")
        SV_WIFI("S-WIFI-HOME", "<key>Addresses</key><array><string>192.168.1.50</string></array><key>ConfigMethod</key><string>Manual</string><key>Router</key><string>192.168.1.1</string><key>SubnetMasks</key><array><string>255.255.255.0</string></array>",
            "<key>ServerAddresses</key><array><string>8.8.8.8</string><string>1.1.1.1</string></array>")
        "<key>S-ETH</key><dict>" SV_FACE("en2", "Ethernet", "Ethernet Adaptor (en2)") SV_IP4(SV_DHCP) "<key>DNS</key><dict></dict></dict>"
        "<key>S-AWDL</key><dict>" SV_FACE("awdl0", "AirPort", "AWDL") "</dict>"
        "<key>S-CELL1</key><dict>" SV_FACE("ip1", "com.apple.CommCenter", "com.apple.CommCenter (ip1)") "<key>com.apple.CommCenter</key><dict><key>Available</key><integer>1</integer><key>Version</key><integer>1</integer></dict></dict>"
        "<key>S-CELL2</key><dict>" SV_FACE("ip2", "com.apple.CommCenter", "com.apple.CommCenter (ip2)") "</dict>"
        "<key>S-VPN</key><dict><key>UserDefinedName</key><string>VPN</string></dict>"
        "</dict><key>Sets</key><dict>" SV_SET("SET-AUTO", "Automatic", "S-WIFI-AUTO") SV_SET("SET-HOME", "home", "S-WIFI-HOME") SV_SET("SET-CAFE", "cafe 5G", "S-WIFI-CAFE") "</dict>";
    static const char LIVE[] = "<key>PrimaryService</key><string>S-WIFI-HOME</string><key>CurrentWiFi</key><string>home</string><key>SavedWiFi</key><array><string>cafe 5G</string><string>home</string><string>plain</string></array>";
    if(stub_is("stub.netconfig", "none")){ if(why) *why = strdup("network configuration: iOS does not let this application read it"); return NULL; }
    int bare = stub_is("stub.netconfig", "bare");
    char *s = malloc(sizeof HEAD + sizeof LIVE + 32); if(!s) return NULL;
    int n = snprintf(s, sizeof HEAD + sizeof LIVE + 32, "%s%s</dict></plist>", HEAD, bare ? "" : LIVE);
    if(size) *size = (size_t)n;
    return s;
}
/* Nothing is written: the service goes to stub.netconfig.service and the property list to stub.netconfig.written. stub.netconfig = "readonly": iOS refuses; a service the list above lacks: as iOS/NetConfig.c. */
int moc_netconfig_write(const char *service, const char *plist, size_t size, char **why);
int moc_netconfig_write(const char *service, const char *plist, size_t size, char **why){
    (void)size;
    if(stub_is("stub.netconfig", "readonly")){ if(why) *why = strdup("network configuration: iOS refused to lock the network settings (Permission denied)"); return 0; }
    if(strncmp(service, "S-", 2)){ if(why) *why = strdup("network configuration: iOS has no such network service"); return 0; }
    moc_proc_set("stub.netconfig.service", service); moc_proc_set("stub.netconfig.written", plist);
    return 1;
}
char *moc_netconfig_local_network(const char *bundle, char **why){
    if(!strcmp(bundle, "com.stub.allowed")) return strdup("0\t1\t0\t0");
    if(!strcmp(bundle, "com.stub.fresh")) return strdup("1\t0\t0\t0");
    if(!strcmp(bundle, "com.stub.denied")) return strdup("1\t1\t0\t2");
    if(!strcmp(bundle, "com.stub.refused") && why) *why = strdup("app.local_network_permissions: iOS refused: stub");
    return NULL;
}
char *moc_host_interface_language(const char *set, char **why){
    static char chosen[16] = "system";
    if(set){
        static const char *const have[] = { "system", "vi", "en", "zh-Hans", "zh-Hant", "ja", "ko", "es", "pt-BR", "ru", "fr", "de", NULL }; int known = 0;
        for(int i = 0; have[i]; i++) if(!strcmp(set, have[i])) known = 1;
        if(!known){ if(why) *why = strdup("localization: XtouchPR has no interface in that language"); return NULL; }
        snprintf(chosen, sizeof chosen, "%s", set);
    }
    return strdup(chosen);
}
#include "../iOS/LocationSim.h"
static MocSimPlayback stub_playback = {0, 0, -1, -1, -1};
static void stub_op(char c){ char *v = moc_proc_get_copy("stub.locsim.ops", NULL); size_t n = v ? strlen(v) : 0; char *w = malloc(n + 2); if(w){ if(n) memcpy(w, v, n); w[n] = c; w[n + 1] = 0; if(n < 4000) moc_proc_set("stub.locsim.ops", w); free(w); } free(v); }
const char *moc_locsim_refusal(void){ return stub_is("stub.locsim", "refuse") ? "simulated_location: this build is not signed with the entitlement com.apple.locationd.simulation, iOS ignores simulated locations without it" : NULL; }
void *moc_locsim_open(void){ static int one; stub_playback = (MocSimPlayback){0, 0, -1, -1, -1}; return &one; }
void moc_locsim_close(void *m){ (void)m; }
void moc_locsim_append(void *m, const MocSimLocation *o){
    (void)m; char line[240]; snprintf(line, sizeof line, "%.6f %.6f %.1f %.1f %.1f %.2f %.3f", o->latitude, o->longitude, o->altitude, o->horizontal_accuracy, o->vertical_accuracy, o->course, o->speed);
    moc_proc_set("stub.locsim.last", line); stub_op('A');
}
void moc_locsim_flush(void *m){ (void)m; stub_op('F'); }
void moc_locsim_start(void *m){ (void)m; stub_op('G'); }
void moc_locsim_stop(void *m){ (void)m; stub_op('S'); }
void moc_locsim_clear(void *m){ (void)m; stub_op('C'); }
void moc_locsim_playback(void *m, MocSimPlayback *p, int fields){
    (void)m; if(!fields){ *p = stub_playback; return; }
    if(fields & MOC_LOCSIM_DELIVERY) stub_playback.delivery_behavior = p->delivery_behavior;
    if(fields & MOC_LOCSIM_REPEAT) stub_playback.repeat_behavior = p->repeat_behavior;
    if(fields & MOC_LOCSIM_DISTANCE) stub_playback.distance = p->distance;
    if(fields & MOC_LOCSIM_INTERVAL) stub_playback.interval = p->interval;
    if(fields & MOC_LOCSIM_SPEED) stub_playback.speed = p->speed;
}

#include "videohost.h"                                                    /* iOS/VideoHost.h over a raw container: image.cv.videoio with avc1 */
