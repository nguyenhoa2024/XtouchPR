/* tests/mdwork.c — lõi iOS/MatrixDict.c, hai nhánh cần build riêng:
   (1) trần phép thử khi ghép có quay lui: build với -DMD_MAX_CHAIN_WORK=200 -> tìm cạn kiệt trả MD_TOOMANY (không treo);
   (2) R25-08: md_ocr chạy SONG SONG trên các từ điển khác nhau (4 luồng) cho kết quả y hệt chạy tuần tự — không còn
       biến toàn cục khi sắp xếp. Chạy cả dưới ThreadSanitizer (tests/run-automation.sh dùng ASan/UBSan; TSan trong
       bộ sanitizer). Dùng: cc -DMD_MAX_CHAIN_WORK=200 -pthread tests/mdwork.c iOS/MatrixDict.c */
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "MatrixDict.h"

#if MD_MAX_CHAIN_WORK > 1000
#error "build tests/mdwork.c với -DMD_MAX_CHAIN_WORK=200"
#endif

static int fails = 0;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL: %s (dòng %d)\n", m, __LINE__); fails++; } } while (0)
static int add(md_dict *d, const char *line) { char e[160] = ""; return md_dict_add_line(d, line, strlen(line), e, sizeof e); }

enum { W = 96, H = 40, ROUNDS = 40 };
static unsigned char fg[W * H];
typedef struct { md_dict *d; md_box *base; int nbase; int bad; } job;

static void *run(void *p) {
    job *j = (job *)p;
    for (int r = 0; r < ROUNDS; r++) {
        md_box *out = NULL; int n = 0;
        if (md_ocr(j->d, fg, W, H, 100, &out, &n, NULL, NULL) != MD_FOUND || n != j->nbase
            || memcmp(out, j->base, (size_t)n * sizeof(md_box)) != 0) j->bad++;
        free(out);
    }
    return NULL;
}

int main(void) {
    /* (1) trần phép thử: 61 'a' trên hàng 60 điểm — tìm cạn kiệt (mọi điểm đầu) vượt 200 phép thử -> MD_TOOMANY */
    {
        unsigned char f3[64 * 3]; memset(f3, 0, sizeof f3);
        for (int x = 0; x < 60; x++) f3[64 + x] = 1;
        char w61[62]; memset(w61, 'a', 61); w61[61] = 0;
        md_dict *d = md_dict_new(); add(d, "8$a$0.0.1$1.1");
        md_box bx[4]; int nb = 0;
        CHECK(md_find_word(d, f3, 64, 3, 100, w61, 61, bx, 4, &nb, NULL, NULL) == MD_TOOMANY && nb == 0, "vượt trần phép thử -> MD_TOOMANY");
        CHECK(md_find_word(d, f3, 64, 3, 100, "aaa", 3, bx, 4, &nb, NULL, NULL) == MD_FOUND && nb == 3, "chữ ngắn vẫn thấy dưới trần");
        md_dict_free(d);
    }
    /* (2) 4 từ điển khác nhau (số mẫu, cỡ khác nhau) chạy song song */
    const char *L[] = { "5D0$+$0.0.5$3.3", "E$I$0.0.3$3.1", "F$B$0.0.4$2.2", "AA8$x$0.0.5$3.3", "F78$o$0.0.8$3.3", "8$.$0.0.1$1.1" };
    /* ảnh: lưới các mẫu đã biết (+, I, khối 2x2, x, o) xen kẽ, rải đều 4 hàng */
    static const char *const PLUS[] = { ".#.", "###", ".#." }, *XG[] = { "#.#", ".#.", "#.#" }, *OG[] = { "###", "#.#", "###" };
    for (int gy = 0; gy < 4; gy++) for (int gx = 0; gx < 16; gx++) {
        int x0 = gx * 6 + 1, y0 = gy * 10 + 1, t = (gx + gy) % 5;
        for (int r = 0; r < 3; r++) for (int c = 0; c < 3; c++) {
            int on = t == 0 ? PLUS[r][c] == '#' : t == 1 ? c == 1 : t == 2 ? (r < 2 && c < 2) : t == 3 ? XG[r][c] == '#' : OG[r][c] == '#';
            if (on) fg[(y0 + r) * W + x0 + c] = 1;
        }
    }
    job jobs[4];
    for (int k = 0; k < 4; k++) {
        jobs[k].d = md_dict_new(); jobs[k].bad = 0;
        for (int i = 0; i <= k + 2 && i < 6; i++) add(jobs[k].d, L[(i + k) % 6]);
        md_box *out = NULL; int n = 0;
        int r = md_ocr(jobs[k].d, fg, W, H, 100, &out, &n, NULL, NULL);
        CHECK(r == MD_FOUND && n >= 10, "chạy tuần tự lấy chuẩn");
        jobs[k].nbase = n; jobs[k].base = out;
    }
    pthread_t th[4];
    for (int k = 0; k < 4; k++) pthread_create(&th[k], NULL, run, &jobs[k]);
    for (int k = 0; k < 4; k++) pthread_join(th[k], NULL);
    for (int k = 0; k < 4; k++) { CHECK(jobs[k].bad == 0, "song song = tuần tự"); md_dict_free(jobs[k].d); free(jobs[k].base); }
    if (fails) { printf("MDWORK FAIL (%d)\n", fails); return 1; }
    printf("MDWORK OK\n");
    return 0;
}
