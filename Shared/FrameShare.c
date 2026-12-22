/* Xem FrameShare.h. Một khung duy nhất + khoá đếm tuần tự (seq lẻ = đang ghi): bên đọc chép ra rồi so lại seq, không khoá tệp — iOS kết thúc tiến trình bị treo khi
   đang giữ khoá tệp trong App Group (0xdead10cc). Kích thước mọi khung kiểm theo dung lượng tệp THẬT ở bên đọc: tệp hỏng không làm đọc ra ngoài vùng ánh xạ. */
#ifndef _DEFAULT_SOURCE
#define _DEFAULT_SOURCE 1
#endif
#include "FrameShare.h"
#include <fcntl.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

#define MAGIC 0x3153464du                     /* "MFS1" */
#define HEAD 16384u                           /* một trang trên thiết bị arm64 */
#define MAX_SIDE 8192
#define MAX_BYTES ((size_t)8192 * 8192 * 4)

typedef struct {
    _Atomic uint32_t magic, seq;
    int32_t width, height, format, matrix, orientation, stopped;
    uint64_t size0, size1;                    /* byte từng mặt phẳng, dữ liệu liền nhau không đệm hàng */
    double stamp;
    _Atomic uint64_t wanted;                  /* bit của double: lần đọc gần nhất */
} Head;

struct MocFrameShare { int fd, writer; size_t mapped; unsigned char *base; };

static double now(void){ struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return (double)t.tv_sec + (double)t.tv_nsec / 1e9; }
static Head *head(MocFrameShare *s){ return (Head*)(void*)s->base; }

static int map(MocFrameShare *s, size_t need){
    struct stat st;
    if(fstat(s->fd, &st) || !S_ISREG(st.st_mode)) return 1;
    size_t have = st.st_size > 0 ? (size_t)st.st_size : 0;
    if(have < need){
        if(!s->writer || need > HEAD + MAX_BYTES || ftruncate(s->fd, (off_t)need)) return 1;
        have = need;
    }
    if(have > HEAD + MAX_BYTES) have = HEAD + MAX_BYTES;
    if(s->base && s->mapped == have) return 0;
    void *p = mmap(NULL, have, PROT_READ | PROT_WRITE, MAP_SHARED, s->fd, 0);
    if(p == MAP_FAILED) return 1;
    if(s->base) munmap(s->base, s->mapped);
    s->base = p; s->mapped = have;
    return 0;
}

MocFrameShare *moc_frame_open(const char *path, int writer){
    int fd = open(path, O_RDWR | O_CLOEXEC | O_NOFOLLOW | (writer ? O_CREAT : 0), 0600);
    if(fd < 0) return NULL;
    MocFrameShare *s = calloc(1, sizeof *s);
    if(!s){ close(fd); return NULL; }
    s->fd = fd; s->writer = writer;
    if(map(s, HEAD)){ moc_frame_close(s); return NULL; }
    if(writer && atomic_load(&head(s)->magic) != MAGIC){ memset(s->base, 0, sizeof(Head)); head(s)->stopped = 1; atomic_store(&head(s)->magic, MAGIC); }
    if(writer && (atomic_load(&head(s)->seq) & 1u)){                                             /* lần ghi trước bị giết giữa chừng: khung dở KHÔNG được coi là khung */
        head(s)->stopped = 1; head(s)->width = head(s)->height = 0;
        atomic_thread_fence(memory_order_seq_cst);
        atomic_fetch_add(&head(s)->seq, 1u);
    }
    if(atomic_load(&head(s)->magic) != MAGIC){ moc_frame_close(s); return NULL; }
    return s;
}
void moc_frame_close(MocFrameShare *s){
    if(!s) return;
    if(s->base) munmap(s->base, s->mapped);
    if(s->fd >= 0) close(s->fd);
    free(s);
}
int moc_frame_wanted(MocFrameShare *s, double seconds){
    uint64_t bits = atomic_load(&head(s)->wanted); double t; memcpy(&t, &bits, sizeof t);
    double age = now() - t;
    return t > 0 && age >= 0 && age <= seconds;
}
static void want(MocFrameShare *s){ double t = now(); uint64_t bits; memcpy(&bits, &t, sizeof bits); atomic_store(&head(s)->wanted, bits); }

static int planes(int format, int w, int h, size_t *row0, size_t *n0, size_t *row1, int *rows1){
    if(w < 2 || h < 2 || w > MAX_SIDE || h > MAX_SIDE) return 1;
    if(format == MOC_FRAME_BGRA){ *row0 = (size_t)w * 4; *row1 = 0; *rows1 = 0; }
    else if(format == MOC_FRAME_420F || format == MOC_FRAME_420V){ *row0 = (size_t)w; *row1 = (size_t)((w + 1) / 2) * 2; *rows1 = (h + 1) / 2; }
    else return 1;
    *n0 = *row0 * (size_t)h;
    return 0;
}
static void copy_rows(unsigned char *d, const unsigned char *p, size_t stride, size_t row, int rows){
    if(stride == row){ memcpy(d, p, row * (size_t)rows); return; }
    for(int y = 0; y < rows; y++) memcpy(d + (size_t)y * row, p + (size_t)y * stride, row);
}
int moc_frame_write(MocFrameShare *s, int format, int matrix, int w, int h, const void *p0, size_t s0, const void *p1, size_t s1, int orientation){
    size_t row0, n0, row1; int rows1;
    if(!s || !s->writer || !p0 || planes(format, w, h, &row0, &n0, &row1, &rows1) || s0 < row0 || (rows1 && (!p1 || s1 < row1))) return 1;
    size_t n1 = row1 * (size_t)rows1;
    if(map(s, HEAD + n0 + n1)) return 1;
    Head *H = head(s);
    atomic_fetch_add(&H->seq, 1u);
    atomic_thread_fence(memory_order_seq_cst);
    H->width = w; H->height = h; H->format = format; H->matrix = matrix; H->orientation = orientation; H->stopped = 0; H->size0 = n0; H->size1 = n1;
    copy_rows(s->base + HEAD, p0, s0, row0, h);
    if(rows1) copy_rows(s->base + HEAD + n0, p1, s1, row1, rows1);
    H->stamp = now();
    atomic_thread_fence(memory_order_seq_cst);
    atomic_fetch_add(&H->seq, 1u);
    return 0;
}
void moc_frame_touch(MocFrameShare *s){
    if(!s || !s->writer || head(s)->stopped || head(s)->width <= 0) return;
    atomic_fetch_add(&head(s)->seq, 1u); head(s)->stamp = now(); atomic_fetch_add(&head(s)->seq, 1u);
}
void moc_frame_stop(MocFrameShare *s){
    if(!s || !s->writer) return;
    atomic_fetch_add(&head(s)->seq, 1u); head(s)->stopped = 1; atomic_fetch_add(&head(s)->seq, 1u);
}

/* Ảnh chụp đầu tệp nhất quán; 0 = xong. */
static int snapshot(MocFrameShare *s, Head *out, uint32_t *seq){
    for(int i = 0; i < 40; i++){
        uint32_t a = atomic_load(&head(s)->seq);
        if(!(a & 1u)){
            memcpy(out, s->base, sizeof *out);
            atomic_thread_fence(memory_order_seq_cst);
            if(atomic_load(&head(s)->seq) == a){ *seq = a; return 0; }
        }
        struct timespec t = {0, 1000000}; nanosleep(&t, NULL);
    }
    return 1;
}
double moc_frame_age(MocFrameShare *s){
    Head H; uint32_t seq;
    if(!s || snapshot(s, &H, &seq) || H.stopped || H.width <= 0) return -1;
    double a = now() - H.stamp;
    return a < 0 ? -1 : a;                    /* đồng hồ lùi = máy đã khởi động lại: khung cũ */
}
static unsigned char clamp(int v){ return v < 0 ? 0 : v > 255 ? 255 : (unsigned char)v; }
static void to_rgba(const Head *H, const unsigned char *src, unsigned char *out){
    size_t px = (size_t)H->width * (size_t)H->height;
    if(H->format == MOC_FRAME_BGRA){
        for(size_t i = 0; i < px; i++){ out[i*4] = src[i*4+2]; out[i*4+1] = src[i*4+1]; out[i*4+2] = src[i*4]; out[i*4+3] = 255; }
        return;
    }
    /* hệ số × 65536; dải video: Y 16…235, C 16…240 */
    int video = H->format == MOC_FRAME_420V, hd = H->matrix == MOC_FRAME_BT709;
    int ky = video ? 76309 : 65536;
    double c = video ? 255.0 / 224.0 : 1.0;
    int rv = (int)((hd ? 1.5748 : 1.402) * c * 65536), gu = (int)((hd ? 0.187324 : 0.344136) * c * 65536), gv = (int)((hd ? 0.468124 : 0.714136) * c * 65536), bu = (int)((hd ? 1.8556 : 1.772) * c * 65536);
    const unsigned char *uv = src + H->size0;
    size_t row1 = (size_t)((H->width + 1) / 2) * 2;
    for(int y = 0; y < H->height; y++){
        const unsigned char *Y = src + (size_t)y * (size_t)H->width, *C = uv + (size_t)(y / 2) * row1;
        for(int x = 0; x < H->width; x++, out += 4){
            int l = (Y[x] - (video ? 16 : 0)) * ky + 32768, u = C[(x / 2) * 2] - 128, v = C[(x / 2) * 2 + 1] - 128;
            out[0] = clamp((l + rv * v) >> 16); out[1] = clamp((l - gu * u - gv * v) >> 16); out[2] = clamp((l + bu * u) >> 16); out[3] = 255;
        }
    }
}
/* Co giãn song tuyến tính, tâm điểm ảnh trùng nhau. */
static void scale(const unsigned char *src, int sw, int sh, unsigned char *out, int w, int h){
    for(int y = 0; y < h; y++){
        double fy = (y + 0.5) * sh / h - 0.5; if(fy < 0) fy = 0;
        int y0 = (int)fy, y1 = y0 + 1 < sh ? y0 + 1 : sh - 1; int ty = (int)((fy - y0) * 256);
        for(int x = 0; x < w; x++){
            double fx = (x + 0.5) * sw / w - 0.5; if(fx < 0) fx = 0;
            int x0 = (int)fx, x1 = x0 + 1 < sw ? x0 + 1 : sw - 1; int tx = (int)((fx - x0) * 256);
            const unsigned char *a = src + ((size_t)y0 * sw + x0) * 4, *b = src + ((size_t)y0 * sw + x1) * 4, *c = src + ((size_t)y1 * sw + x0) * 4, *d = src + ((size_t)y1 * sw + x1) * 4;
            for(int k = 0; k < 4; k++){
                int top = a[k] * (256 - tx) + b[k] * tx, bottom = c[k] * (256 - tx) + d[k] * tx;
                *out++ = (unsigned char)((top * (256 - ty) + bottom * ty + 32768) >> 16);
            }
        }
    }
}
int moc_frame_read(MocFrameShare *s, double max_age, int want_w, int want_h, int *w, int *h, int *orientation, unsigned char **rgba){
    if(!s || !rgba) return 3;
    want(s);
    unsigned char *raw = NULL; size_t cap = 0; Head H; int rc = 2;
    for(int attempt = 0; attempt < 8; attempt++){
        uint32_t seq; size_t row0, n0, row1; int rows1;
        if(snapshot(s, &H, &seq)) break;
        double age = now() - H.stamp;
        if(H.stopped || H.width <= 0 || age < 0 || age > max_age){ rc = 1; break; }
        if(planes(H.format, H.width, H.height, &row0, &n0, &row1, &rows1) || H.size0 != n0 || H.size1 != row1 * (size_t)rows1){ rc = 3; break; }
        size_t need = n0 + row1 * (size_t)rows1;
        if(map(s, HEAD + need)){ rc = 3; break; }                                      /* bên ghi đã nới tệp */
        if(need > cap){ unsigned char *p = realloc(raw, need); if(!p){ rc = 3; break; } raw = p; cap = need; }
        memcpy(raw, s->base + HEAD, need);
        atomic_thread_fence(memory_order_seq_cst);
        if(atomic_load(&head(s)->seq) == seq){ rc = 0; break; }                        /* không bị ghi đè khi đang chép */
    }
    if(!rc && want_w > 0 && want_h > 0 && (H.width > H.height) != (want_w > want_h)) rc = 4;   /* cùng một ảnh chụp với khung sẽ co giãn */
    if(rc){ free(raw); return rc; }
    size_t px = (size_t)H.width * (size_t)H.height * 4;
    unsigned char *out = malloc(px);
    if(!out){ free(raw); return 3; }
    to_rgba(&H, raw, out);
    free(raw);
    int ow = H.width, oh = H.height;
    if(want_w > 0 && want_h > 0 && (want_w != ow || want_h != oh)){
        if(want_w > MAX_SIDE || want_h > MAX_SIDE){ free(out); return 3; }
        unsigned char *big = malloc((size_t)want_w * (size_t)want_h * 4);
        if(!big){ free(out); return 3; }
        scale(out, ow, oh, big, want_w, want_h);
        free(out); out = big; ow = want_w; oh = want_h;
    }
    if(w) *w = ow;
    if(h) *h = oh;
    if(orientation) *orientation = H.orientation;
    *rgba = out;
    return 0;
}
