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
/* Biến thể tự đóng: mô phỏng hết giờ khi timeout ≤ 1500 ms (trả 2), dài hơn -> chọn nút đầu. */
int moc_host_dialog_alert_timeout(const char *title, const char *message, const char *buttons, int timeout_ms, int *chosen){
    (void)title; (void)message; (void)buttons;
    if(timeout_ms <= 1500) return 2;
    if(chosen) *chosen = 1;
    return 0;
}
/* dialog.prompt: trả default; chọn nút CUỐI (mô phỏng "xác nhận"); timeout ≤ 1500 ms -> hết giờ. */
int moc_host_dialog_prompt(const char *title, const char *message, const char *placeholder, const char *def,
                           const char *buttons, int timeout_ms, char **out, int *chosen){
    (void)title; (void)message; (void)placeholder;
    if(timeout_ms > 0 && timeout_ms <= 1500) return 2;
    int n = 0; for(const char *p = buttons; p && *p; p++) if(*p == '\n') n++;
    if(out) *out = strdup(def ? def : "");
    if(chosen) *chosen = n > 0 ? n : 1;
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
    else if(!strcmp(key,"data_path")){ v=getenv("MOC_STUB_DATA"); if(!v) v="/stub/Documents"; }     /* test cần thư mục thật: đặt biến */
    else if(!strcmp(key,"languages")) v=getenv("MOC_STUB_LANGS");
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

/* ===================== cv.* reference (thuần C) =====================
   Bản THAM CHIẾU đúng cho op đơn giản để test MARSHALING + logic tầng C trên Linux.
   Trên iOS, CvBridge.mm hiện thực bằng OpenCV thật (chính xác/nhanh hơn, honor đủ shape/method).
   Hợp đồng: trả 0 + *out malloc(w*h*4) [engine free]; !=0 nếu lỗi. */
#ifndef MOC_NO_HOSTSTUB_CV   /* cvreal.c định nghĩa macro này để dùng OpenCV THẬT qua CvBridge.mm */
static unsigned char hs_lum(const unsigned char *p){ /* Y xấp xỉ BT.601 */
    return (unsigned char)((p[0]*299 + p[1]*587 + p[2]*114 + 500)/1000);
}
static unsigned char* hs_alloc_rgba(int w,int h){ return (unsigned char*)malloc((size_t)w*(size_t)h*4u); }

int moc_host_cv_cvt_color(const unsigned char *rgba,int w,int h,const char *mode,unsigned char **out){
    if(!rgba||!out||w<=0||h<=0||!mode) return 1;
    unsigned char *o = hs_alloc_rgba(w,h); if(!o) return 1;
    size_t n=(size_t)w*(size_t)h;
    int gray = (!strcmp(mode,"rgb2gray")||!strcmp(mode,"rgba2gray")||!strcmp(mode,"bgr2gray"));
    int swap = (!strcmp(mode,"rgb2bgr")||!strcmp(mode,"bgr2rgb"));
    for(size_t i=0;i<n;i++){ const unsigned char *p=rgba+i*4; unsigned char *d=o+i*4;
        if(gray){ unsigned char y=hs_lum(p); d[0]=d[1]=d[2]=y; d[3]=255; }
        else if(swap){ d[0]=p[2]; d[1]=p[1]; d[2]=p[0]; d[3]=p[3]; }
        else { d[0]=p[0]; d[1]=p[1]; d[2]=p[2]; d[3]=p[3]; } /* gray2rgb & khác: sao chép */
    }
    *out=o; return 0;
}
int moc_host_cv_threshold(const unsigned char *rgba,int w,int h,double thresh,double maxval,
                          const char *type,unsigned char **out,double *used_thresh){
    if(!rgba||!out||w<=0||h<=0||!type) return 1;
    size_t n=(size_t)w*(size_t)h;
    double thr=thresh;
    if(!strcmp(type,"otsu")){ /* Otsu từ histogram độ sáng */
        long hist[256]={0}; for(size_t i=0;i<n;i++) hist[hs_lum(rgba+i*4)]++;
        double total=(double)n, sum=0; for(int t=0;t<256;t++) sum+=t*(double)hist[t];
        double sumB=0,wB=0,maxVar=-1; int best=0;
        for(int t=0;t<256;t++){ wB+=hist[t]; if(wB==0) continue; double wF=total-wB; if(wF==0) break;
            sumB+=t*(double)hist[t]; double mB=sumB/wB, mF=(sum-sumB)/wF; double var=wB*wF*(mB-mF)*(mB-mF);
            if(var>maxVar){ maxVar=var; best=t; } }
        thr=best;
    }
    unsigned char *o=hs_alloc_rgba(w,h); if(!o) return 1;
    unsigned char mv=(unsigned char)(maxval<0?0:(maxval>255?255:maxval));
    unsigned char ct=(unsigned char)(thr<0?0:(thr>255?255:thr));
    for(size_t i=0;i<n;i++){ unsigned char v=hs_lum(rgba+i*4), r;
        if(!strcmp(type,"binary_inv")) r = v>ct?0:mv;
        else if(!strcmp(type,"trunc")) r = v>ct?ct:v;
        else if(!strcmp(type,"tozero")) r = v>ct?v:0;
        else if(!strcmp(type,"tozero_inv")) r = v>ct?0:v;
        else r = v>ct?mv:0; /* binary + otsu */
        unsigned char *d=o+i*4; d[0]=d[1]=d[2]=r; d[3]=255;
    }
    *out=o; if(used_thresh) *used_thresh=thr; return 0;
}
int moc_host_cv_in_range(const unsigned char *rgba,int w,int h,const unsigned char *lo,
                         const unsigned char *hi,unsigned char **out){
    if(!rgba||!out||!lo||!hi||w<=0||h<=0) return 1;
    size_t n=(size_t)w*(size_t)h; unsigned char *o=hs_alloc_rgba(w,h); if(!o) return 1;
    for(size_t i=0;i<n;i++){ const unsigned char *p=rgba+i*4; int in=1;
        for(int c=0;c<4;c++){ if(p[c]<lo[c] || p[c]>hi[c]){ in=0; break; } }
        unsigned char *d=o+i*4; unsigned char v=in?255:0; d[0]=d[1]=d[2]=v; d[3]=255;
    }
    *out=o; return 0;
}
int moc_host_cv_bitwise(const char *op,const unsigned char *a,const unsigned char *b,
                        int w,int h,unsigned char **out){
    if(!op||!a||!out||w<=0||h<=0) return 1;
    size_t bytes=(size_t)w*(size_t)h*4u; unsigned char *o=(unsigned char*)malloc(bytes); if(!o) return 1;
    int two = strcmp(op,"not")!=0; if(two && !b){ free(o); return 1; }
    for(size_t i=0;i<bytes;i++){
        if(!strcmp(op,"and")) o[i]=a[i]&b[i];
        else if(!strcmp(op,"or")) o[i]=a[i]|b[i];
        else if(!strcmp(op,"xor")) o[i]=a[i]^b[i];
        else o[i]=(unsigned char)~a[i]; /* not */
    }
    *out=o; return 0;
}
static int hs_kernel_hit(const char *shape,int dx,int dy,int r){
    if(r<=0) return (dx==0&&dy==0);
    if(!strcmp(shape,"cross")) return (dx==0||dy==0);
    if(!strcmp(shape,"ellipse")){ double a=(double)dx/r,b=(double)dy/r; return a*a+b*b<=1.0001; }
    return 1; /* rect (stub coi ellipse/cross như trên; iOS OpenCV honor đủ) */
}
static void hs_morph_pass(const unsigned char *src,int w,int h,int ksize,const char *shape,int dilate,unsigned char *dst){
    int r=ksize/2;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){
        for(int c=0;c<4;c++){
            int best = dilate?0:255;
            for(int dy=-r;dy<=r;dy++) for(int dx=-r;dx<=r;dx++){
                if(!hs_kernel_hit(shape,dx,dy,r)) continue;
                int xx=x+dx, yy=y+dy; if(xx<0||yy<0||xx>=w||yy>=h) continue;
                int v=src[((size_t)yy*w+xx)*4+c];
                if(dilate){ if(v>best) best=v; } else { if(v<best) best=v; }
            }
            dst[((size_t)y*w+x)*4+c]=(unsigned char)best;
        }
    }
}
int moc_host_cv_morphology(const unsigned char *rgba,int w,int h,const char *op,int ksize,
                           const char *shape,int iterations,unsigned char **out){
    if(!rgba||!op||!out||w<=0||h<=0||ksize<1) return 1;
    size_t bytes=(size_t)w*(size_t)h*4u;
    unsigned char *a=(unsigned char*)malloc(bytes), *b=(unsigned char*)malloc(bytes);
    if(!a||!b){ free(a); free(b); return 1; }
    #define DO_PASS(from,to,dil) hs_morph_pass((from),w,h,ksize,shape,(dil),(to))
    memcpy(a,rgba,bytes);
    int erode_first = (!strcmp(op,"erode")||!strcmp(op,"open")||!strcmp(op,"tophat"));
    int simple = (!strcmp(op,"erode")||!strcmp(op,"dilate"));
    if(simple){
        int dil = !strcmp(op,"dilate");
        for(int it=0;it<iterations;it++){ DO_PASS(a,b,dil); memcpy(a,b,bytes); }
        *out=a; free(b); return 0;
    }
    /* open=erode→dilate; close=dilate→erode; gradient=dilate−erode; tophat=src−open; blackhat=close−src */
    unsigned char *e=(unsigned char*)malloc(bytes), *d=(unsigned char*)malloc(bytes);
    if(!e||!d){ free(a);free(b);free(e);free(d); return 1; }
    DO_PASS(rgba,e,0); /* erode */
    DO_PASS(rgba,d,1); /* dilate */
    if(!strcmp(op,"gradient")){ for(size_t i=0;i<bytes;i++){ int v=d[i]-e[i]; a[i]=(unsigned char)(v<0?0:v); } *out=a; free(b);free(e);free(d); return 0; }
    if(!strcmp(op,"open")){ DO_PASS(e,b,1); memcpy(a,b,bytes); *out=a; free(b);free(e);free(d); return 0; }
    if(!strcmp(op,"close")){ DO_PASS(d,b,0); memcpy(a,b,bytes); *out=a; free(b);free(e);free(d); return 0; }
    if(!strcmp(op,"tophat")){ DO_PASS(e,b,1); for(size_t i=0;i<bytes;i++){ int v=rgba[i]-b[i]; a[i]=(unsigned char)(v<0?0:v);} *out=a; free(b);free(e);free(d); return 0; }
    if(!strcmp(op,"blackhat")){ DO_PASS(d,b,0); for(size_t i=0;i<bytes;i++){ int v=b[i]-rgba[i]; a[i]=(unsigned char)(v<0?0:v);} *out=a; free(b);free(e);free(d); return 0; }
    free(a);free(b);free(e);free(d); (void)erode_first; return 1;
    #undef DO_PASS
}
int moc_host_cv_canny(const unsigned char *rgba,int w,int h,double lo,double hi,int aperture,unsigned char **out){
    (void)aperture;
    if(!rgba||!out||w<=0||h<=0) return 1;
    unsigned char *o=hs_alloc_rgba(w,h); if(!o) return 1;
    /* Tham chiếu đơn giản: |gradient Sobel| trên độ sáng, biên = mag>hi (double-threshold rút gọn). */
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){
        int gx=0,gy=0;
        if(x>0&&x<w-1&&y>0&&y<h-1){
            #define L(xx,yy) hs_lum(rgba+((size_t)(yy)*w+(xx))*4)
            gx = -L(x-1,y-1)-2*L(x-1,y)-L(x-1,y+1)+L(x+1,y-1)+2*L(x+1,y)+L(x+1,y+1);
            gy = -L(x-1,y-1)-2*L(x,y-1)-L(x+1,y-1)+L(x-1,y+1)+2*L(x,y+1)+L(x+1,y+1);
            #undef L
        }
        double mag = (gx<0?-gx:gx)+(gy<0?-gy:gy);
        unsigned char v = (mag>hi)?255:((mag>lo)?128:0); /* strong/weak/none (rút gọn) */
        unsigned char *d=o+((size_t)y*w+x)*4; d[0]=d[1]=d[2]=v; d[3]=255;
    }
    *out=o; return 0;
}
int moc_host_cv_match_template(const unsigned char *img,int iw,int ih,const unsigned char *tpl,
                               int tw,int th,const char *method,double *score,int *x,int *y){
    (void)method;
    if(!img||!tpl||iw<=0||ih<=0||tw<=0||th<=0||tw>iw||th>ih) return 1;
    /* Tương quan chuẩn hoá (NCC) trên độ sáng; trả vị trí điểm khớp tốt nhất + score∈[-1,1]. */
    double tmean=0; size_t tn=(size_t)tw*(size_t)th;
    for(int j=0;j<th;j++) for(int i=0;i<tw;i++) tmean+=hs_lum(tpl+((size_t)j*tw+i)*4);
    tmean/=(double)tn;
    double tvar=0; for(int j=0;j<th;j++) for(int i=0;i<tw;i++){ double d=hs_lum(tpl+((size_t)j*tw+i)*4)-tmean; tvar+=d*d; }
    double best=-2; int bx=0,by=0;
    for(int oy=0;oy<=ih-th;oy++) for(int ox=0;ox<=iw-tw;ox++){
        double imean=0; for(int j=0;j<th;j++) for(int i=0;i<tw;i++) imean+=hs_lum(img+((size_t)(oy+j)*iw+(ox+i))*4);
        imean/=(double)tn;
        double num=0,ivar=0;
        for(int j=0;j<th;j++) for(int i=0;i<tw;i++){
            double iv=hs_lum(img+((size_t)(oy+j)*iw+(ox+i))*4)-imean;
            double tv=hs_lum(tpl+((size_t)j*tw+i)*4)-tmean;
            num+=iv*tv; ivar+=iv*iv;
        }
        double den=sqrt(tvar*ivar); double ncc = den>0 ? num/den : ((tvar==0&&ivar==0)?1.0:0.0);
        if(ncc>best){ best=ncc; bx=ox; by=oy; }
    }
    if(score) *score=best; if(x) *x=bx; if(y) *y=by; return 0;
}
int moc_host_cv_min_max_loc(const unsigned char *rgba,int w,int h,double *minv,int *minx,int *miny,
                            double *maxv,int *maxx,int *maxy){
    if(!rgba||w<=0||h<=0) return 1;
    int mn=256,mx=-1,mnx=0,mny=0,mxx=0,mxy=0;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int v=hs_lum(rgba+((size_t)y*w+x)*4);
        if(v<mn){ mn=v; mnx=x; mny=y; } if(v>mx){ mx=v; mxx=x; mxy=y; } }
    if(minv)*minv=mn; if(maxv)*maxv=mx; if(minx)*minx=mnx; if(miny)*miny=mny; if(maxx)*maxx=mxx; if(maxy)*maxy=mxy;
    return 0;
}

int moc_host_cv_absdiff(const unsigned char *a,const unsigned char *b,int w,int h,unsigned char **out){
    if(!a||!b||!out||w<=0||h<=0) return 1;
    size_t bytes=(size_t)w*(size_t)h*4u; unsigned char *o=(unsigned char*)malloc(bytes); if(!o) return 1;
    for(size_t i=0;i<bytes;i++){ int d=(int)a[i]-(int)b[i]; o[i]=(unsigned char)(d<0?-d:d); }
    *out=o; return 0;
}
/* find_contours THAM CHIẾU: 4-conn connected components trên pixel độ sáng>0; mỗi component → 4 góc bbox.
   (iOS dùng OpenCV findContours thật — biên theo đường viền; ở đây xấp xỉ bbox để contour_area/bounding_rect nhất quán.) */
int moc_host_cv_find_contours(const unsigned char *rgba,int w,int h,const char *mode,const char *method,
                              int **out,int *out_count){
    (void)mode;(void)method;
    if(!rgba||!out||!out_count||w<=0||h<=0) return 1;
    size_t n=(size_t)w*(size_t)h;
    unsigned char *vis=(unsigned char*)calloc(n,1); int *stack=(int*)malloc(n*sizeof(int));
    /* buffer kết quả phẳng, grow động */
    int cap=16, len=0; int *res=(int*)malloc((size_t)cap*sizeof(int));
    if(!vis||!stack||!res){ free(vis);free(stack);free(res); return 1; }
    #define PUSHR(v) do{ if(len>=cap){ cap*=2; int *t=(int*)realloc(res,(size_t)cap*sizeof(int)); if(!t){ free(vis);free(stack);free(res); return 1;} res=t; } res[len++]=(v); }while(0)
    PUSHR(0); /* ô [0] = số contour, cập nhật sau */
    int ncont=0;
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){
        size_t i=(size_t)y*w+x;
        if(vis[i]) continue;
        if(hs_lum(rgba+i*4)==0){ vis[i]=1; continue; }
        /* flood fill component */
        int sp=0; stack[sp++]=(int)i; vis[i]=1;
        int minx=x,maxx=x,miny=y,maxy=y;
        while(sp>0){ int cur=stack[--sp]; int cx=cur%w, cy=cur/w;
            if(cx<minx)minx=cx; if(cx>maxx)maxx=cx; if(cy<miny)miny=cy; if(cy>maxy)maxy=cy;
            int nb[4][2]={{cx-1,cy},{cx+1,cy},{cx,cy-1},{cx,cy+1}};
            for(int k=0;k<4;k++){ int nx=nb[k][0], ny=nb[k][1];
                if(nx<0||ny<0||nx>=w||ny>=h) continue; size_t ni=(size_t)ny*w+nx;
                if(vis[ni]) continue; if(hs_lum(rgba+ni*4)==0){ vis[ni]=1; continue; }
                vis[ni]=1; stack[sp++]=(int)ni;
            }
        }
        /* 4 góc bbox theo chiều kim đồng hồ (0-based) */
        PUSHR(4);
        PUSHR(minx); PUSHR(miny); PUSHR(maxx); PUSHR(miny);
        PUSHR(maxx); PUSHR(maxy); PUSHR(minx); PUSHR(maxy);
        ncont++;
    }
    res[0]=ncont;
    #undef PUSHR
    free(vis); free(stack);
    *out=res; *out_count=len; return 0;
}
#endif /* MOC_NO_HOSTSTUB_CV */

#ifndef MOC_NO_HOSTSTUB_ZIP   /* zipaes.c định nghĩa macro này để dùng backend minizip-ng THẬT */
/* ============================================================================
 * zip host — BẢN THAM CHIẾU STORE-only (thuần C, không nén, không phụ thuộc ngoài).
 * CHỈ để kiểm thử LOGIC engine (object-model + chống zip-slip + ngân sách) trên Linux.
 * Trên iOS host THẬT = ZIPFoundation (deflate) ở iOS/ZipHost.swift. Giá trị cờ khớp AutoBridge.c.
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
    long fsz = ftell(f); if(fsz<0){ fclose(f); return 1; } rewind(f);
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
