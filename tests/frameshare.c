/* Khung hình dùng chung app <-> phần mở rộng ghi màn hình (Shared/FrameShare.c): HAI TIẾN TRÌNH thật ghi/đọc cùng tệp, chuyển màu, co giãn, tệp hỏng.
   KHÔNG chứng minh ReplayKit chạy trên iPhone. Dùng: frameshare <thư mục tạm> */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <signal.h>
#include <fcntl.h>
#include <time.h>
#include <sys/wait.h>
#include "FrameShare.h"
static int fails;
#define CHECK(c, ...) do { if(!(c)){ fails++; printf("FAIL %d: ", __LINE__); printf(__VA_ARGS__); printf("\n"); } } while(0)
#define W 64
#define H 48
static int near3(const unsigned char *p, int r, int g, int b, int tol){ return abs(p[0]-r) <= tol && abs(p[1]-g) <= tol && abs(p[2]-b) <= tol && p[3] == 255; }

int main(int argc, char **argv){
    if(argc < 2) return 2;
    char path[4096]; snprintf(path, sizeof path, "%s/khung.bin", argv[1]); unlink(path);
    CHECK(!moc_frame_open(path, 0), "đọc khi chưa có tệp");
    MocFrameShare *w = moc_frame_open(path, 1), *r = moc_frame_open(path, 0);
    CHECK(w && r, "mở"); if(!w || !r) return 1;
    int ow, oh, o; unsigned char *px = NULL;
    CHECK(moc_frame_age(r) < 0 && moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 1, "chưa có khung");
    CHECK(moc_frame_wanted(w, 1) == 1, "lần đọc đánh dấu có người cần");

    /* BGRA có đệm hàng */
    static unsigned char bgra[H][W*4+32];
    for(int y = 0; y < H; y++) for(int x = 0; x < W; x++){ unsigned char *p = bgra[y] + x*4; p[0] = (unsigned char)x; p[1] = (unsigned char)y; p[2] = 200; p[3] = 7; }
    CHECK(moc_frame_write(w, MOC_FRAME_BGRA, 0, W, H, bgra, sizeof bgra[0], NULL, 0, 6) == 0, "ghi BGRA");
    CHECK(moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 0 && ow == W && oh == H && o == 6 && near3(px + (10*W+33)*4, 200, 10, 33, 0), "đọc BGRA"); free(px);
    CHECK(moc_frame_read(r, 5, W*2, H*2, &ow, &oh, &o, &px) == 0 && ow == W*2 && oh == H*2 && near3(px + (21*W*2+67)*4, 200, 10, 33, 1), "phóng 2×: %d %d %d", px[(21*W*2+67)*4], px[(21*W*2+67)*4+1], px[(21*W*2+67)*4+2]); free(px);
    CHECK(moc_frame_age(r) >= 0 && moc_frame_age(r) < 5, "tuổi");
    usleep(30000); CHECK(moc_frame_read(r, 0.01, 0, 0, &ow, &oh, &o, &px) == 1, "khung quá cũ");

    moc_frame_touch(w); CHECK(moc_frame_read(r, 0.02, 0, 0, &ow, &oh, &o, &px) == 0 && near3(px + (10*W+33)*4, 200, 10, 33, 0), "màn hình đứng yên"); free(px);

    /* 420: đỏ, lục, lam, xám theo chuẩn */
    static unsigned char Y[H][W], C[H/2][W];
    struct { int fmt, mat, y, cb, cr, r, g, b; } color[] = {
        { MOC_FRAME_420F, MOC_FRAME_BT601, 76, 85, 255, 255, 0, 0 }, { MOC_FRAME_420F, MOC_FRAME_BT601, 150, 44, 21, 0, 255, 0 }, { MOC_FRAME_420F, MOC_FRAME_BT601, 29, 255, 107, 0, 0, 255 },
        { MOC_FRAME_420F, MOC_FRAME_BT709, 54, 99, 255, 255, 0, 0 }, { MOC_FRAME_420F, MOC_FRAME_BT709, 182, 30, 12, 0, 255, 0 }, { MOC_FRAME_420V, MOC_FRAME_BT709, 63, 102, 240, 255, 0, 0 },
        { MOC_FRAME_420V, MOC_FRAME_BT601, 235, 128, 128, 255, 255, 255 }, { MOC_FRAME_420V, MOC_FRAME_BT601, 16, 128, 128, 0, 0, 0 }, { MOC_FRAME_420F, MOC_FRAME_BT709, 128, 128, 128, 128, 128, 128 } };
    for(size_t i = 0; i < sizeof color/sizeof *color; i++){
        memset(Y, color[i].y, sizeof Y); for(int y = 0; y < H/2; y++) for(int x = 0; x < W; x += 2){ C[y][x] = (unsigned char)color[i].cb; C[y][x+1] = (unsigned char)color[i].cr; }
        CHECK(moc_frame_write(w, color[i].fmt, color[i].mat, W, H, Y, W, C, W, 1) == 0 && moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 0, "420 %zu", i);
        CHECK(near3(px + (H*W-1)*4, color[i].r, color[i].g, color[i].b, 3), "màu %zu: %d %d %d", i, px[(H*W-1)*4], px[(H*W-1)*4+1], px[(H*W-1)*4+2]); free(px);
    }
    /* kích thước lẻ + khung lớn hơn (nới tệp, bên đọc ánh xạ lại) */
    int bw = 1171, bh = 2533; unsigned char *big = calloc((size_t)bw * bh, 1), *bc = malloc((size_t)(bw+1) * ((bh+1)/2)); memset(bc, 128, (size_t)(bw+1) * ((bh+1)/2)); big[(size_t)bw*bh-1] = 255;
    CHECK(moc_frame_write(w, MOC_FRAME_420F, 0, bw, bh, big, (size_t)bw, bc, (size_t)bw+1, 1) == 0 && moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 0 && ow == bw && oh == bh
          && near3(px + ((size_t)bw*bh-1)*4, 255, 255, 255, 0) && near3(px, 0, 0, 0, 0), "khung lẻ lớn"); free(px);
    CHECK(moc_frame_write(w, 9, 0, W, H, Y, W, C, W, 1) && moc_frame_write(w, 0, 0, 1, H, Y, W, C, W, 1) && moc_frame_write(w, 0, 0, 99999, H, Y, 99999, C, 99999, 1) && moc_frame_write(w, 0, 0, W, H, Y, W-1, C, W, 1)
          && moc_frame_write(w, 0, 0, W, H, Y, W, NULL, W, 1) && moc_frame_write(r, 0, 0, W, H, Y, W, C, W, 1), "tham số xấu bị từ chối");
    moc_frame_stop(w); moc_frame_touch(w); CHECK(moc_frame_age(r) < 0 && moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 1, "đã dừng");

    moc_frame_write(w, MOC_FRAME_420F, 0, 60, 40, Y, W, C, W, 1);
    CHECK(moc_frame_read(r, 5, 40, 60, &ow, &oh, &o, &px) == 4 && moc_frame_read(r, 5, 120, 80, &ow, &oh, &o, &px) == 0 && ow == 120, "hướng khung kiểm trên cùng ảnh chụp"); free(px);
    moc_frame_stop(w);

    /* Hai tiến trình: mỗi khung một màu đồng nhất, bên đọc không bao giờ thấy khung lẫn màu. Chỉ đếm khung do tiến trình con đưa ra và đã kiểm. */
    fflush(stdout);
    pid_t pid = fork();
    if(pid == 0){
        MocFrameShare *c = moc_frame_open(path, 1); unsigned char *f = malloc(1600*1200*4);
        for(unsigned i = 0; c; i++){ memset(f, (int)(i % 251), 1600*1200*4); moc_frame_write(c, MOC_FRAME_BGRA, 0, 400, 300, f, 1600, NULL, 0, (int)(i % 251)); if(i % 4 == 0) usleep(200); }
        _exit(1);
    }
    int good = 0, busy = 0, torn = 0, kinds = 0; char seen[251] = {0};
    for(time_t end = time(NULL) + 5; good < 1500 && time(NULL) < end;){
        int rc = moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px);
        if(rc == 0){
            int v = px[0], bad = ow != 400 || oh != 300 || v != o || v >= 251;
            for(size_t k = 0; !bad && k < 400u*300u; k += 97) bad = px[k*4] != v || px[k*4+1] != v || px[k*4+2] != v;
            if(bad) torn++; else { good++; if(!seen[v]){ seen[v] = 1; kinds++; } }
            free(px);
        } else { busy++; usleep(500); }
    }
    CHECK(torn == 0 && good >= 500 && kinds > 50, "khung lẫn: %d, tốt %d, khác nhau %d, bận %d", torn, good, kinds, busy);
    kill(pid, SIGKILL); waitpid(pid, NULL, 0);

    /* Bên ghi chết ĐÚNG lúc đang ghi (seq lẻ): không bao giờ trả khung dở — trước và sau khi bên ghi mở lại — cho tới khi có khung mới hoàn chỉnh. */
    alarm(60);
    int caught = 0;
    for(int round = 0; round < 40 && !caught; round++){
        pid = fork();
        if(pid == 0){
            MocFrameShare *c = moc_frame_open(path, 1); unsigned char *f = malloc(4000*3000*4); memset(f, 9, 4000*3000*4);
            for(;;) moc_frame_write(c, MOC_FRAME_BGRA, 0, 4000, 3000, f, 16000, NULL, 0, 9);
        }
        int fd = open(path, O_RDONLY); unsigned seq = 0;
        for(int k = 0; k < 200000; k++){ if(pread(fd, &seq, 4, 4) == 4 && (seq & 1u)){ kill(pid, SIGSTOP); usleep(3000); if(pread(fd, &seq, 4, 4) == 4 && (seq & 1u)) caught = 1; else kill(pid, SIGCONT); if(caught) break; } }
        kill(pid, SIGKILL); waitpid(pid, NULL, 0); close(fd);
    }
    CHECK(caught, "không bắt được lúc đang ghi");
    CHECK(moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 2 && moc_frame_age(r) < 0, "bên ghi chết giữa chừng: khung dở không được trả");
    MocFrameShare *w2 = moc_frame_open(path, 1);
    CHECK(w2 && moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 1 && moc_frame_age(r) < 0, "mở lại bên ghi: khung dở vẫn bị từ chối");
    moc_frame_touch(w2); CHECK(moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 1, "nhịp tim không làm sống lại khung dở");
    CHECK(moc_frame_write(w2, MOC_FRAME_BGRA, 0, W, H, bgra, sizeof bgra[0], NULL, 0, 1) == 0 && moc_frame_read(r, 5, 0, 0, &ow, &oh, &o, &px) == 0 && ow == W, "khung mới sau khi mở lại"); free(px);
    moc_frame_close(w2); moc_frame_close(w); moc_frame_close(r);

    /* tệp hỏng: đầu tệp ngẫu nhiên, cắt cụt — không đọc ra ngoài (ASan/SIGBUS) */
    srand(7);
    for(int i = 0; i < 400; i++){
        unsigned char junk[256]; for(size_t k = 0; k < sizeof junk; k++) junk[k] = (unsigned char)rand();
        FILE *f = fopen(path, "r+b"); if(!f) break;
        if(i % 3){ junk[0] = 'M'; junk[1] = 'F'; junk[2] = 'S'; junk[3] = '1'; junk[4] &= 0xFE; memset(junk + 28, 0, 4); int d[2] = { rand() % 9000, rand() % 9000 }; memcpy(junk + 8, d, 8); int m = rand() % 3; memcpy(junk + 16, &m, 4); }
        fwrite(junk, 1, sizeof junk, f); fclose(f);
        if(i % 5 == 0 && truncate(path, rand() % 40000)) break;
        MocFrameShare *x = moc_frame_open(path, 0);
        if(x){ if(moc_frame_read(x, 1e18, 0, 0, &ow, &oh, &o, &px) == 0) free(px); moc_frame_close(x); }
        if(i % 5 == 0 && truncate(path, 16384 + 4000000)) break;
    }
    char link[4096]; snprintf(link, sizeof link, "%s/lk", argv[1]); unlink(link);
    CHECK(symlink(path, link) == 0 && !moc_frame_open(link, 1), "không theo liên kết");
    free(big); free(bc);
    printf(fails ? "FRAMESHARE: %d lỗi\n" : "FRAMESHARE OK\n", fails); return fails != 0;
}
