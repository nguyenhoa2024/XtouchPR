/* Stub DÙNG CHUNG cho các host hook mới (clipboard/device/app...) khi test trên Linux.
   Mục đích: liên kết được + kiểm thử MARSHALING C<->Lua và hành vi tầng C. KHÔNG mô phỏng
   hành vi iOS thật (UIPasteboard/UIDevice...) — hành vi thiết bị ghi nhận riêng, chờ iPhone.
   Mỗi hook mới chỉ cần thêm ở đây một lần, rồi link vào mọi test. */
#define _DEFAULT_SOURCE 1
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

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
int moc_host_clip_get_image(int *w, int *h, unsigned char **rgba){
    if(!g_clip_img || g_clip_iw<=0 || g_clip_ih<=0) return 1;
    size_t n = (size_t)g_clip_iw*(size_t)g_clip_ih*4u;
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
    else return 1;
    return 0;
}
int moc_host_device_screen(double *w, double *h){
    if(!w || !h) return 1;
    *w = 390.0; *h = 844.0;
    return 0;
}
/* hành động: mô phỏng marshaling + đường lỗi (err = host malloc, engine tự free). */
int moc_host_device_action(const char *key, double arg, char **err){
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
int moc_host_http(const char *method, const char *url, const char *headers,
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

/* dialog: không hiện UI thật. Mô phỏng người dùng luôn bấm NÚT ĐẦU (chosen=1) và nhập = default. */
int moc_host_dialog_alert(const char *title, const char *message, const char *buttons, int *chosen){
    (void)title; (void)message; (void)buttons;
    if(chosen) *chosen = 1;
    return 0;
}
int moc_host_dialog_input(const char *title, const char *message, const char *def, char **out){
    (void)title; (void)message;
    if(out) *out = strdup(def ? def : "");
    return 0;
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
    else if(!strcmp(key,"data_path")) v="/stub/Documents";
    else if(!strcmp(key,"localized_name")) v="XtouchPR";
    else if(!strcmp(key,"language")) v="vi";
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
    for(size_t i=0;i<n;i++) buf[i] = (unsigned char)((i*31 + 7) & 0xff);
}
/* meminfo: giá trị cố định để test marshaling. */
int moc_host_meminfo(double *avail, double *total){
    if(avail) *avail = 104857600.0;     /* 100 MiB */
    if(total) *total = 2147483648.0;    /* 2 GiB */
    return 0;
}
