/* tests/matrixdict.c — lõi iOS/MatrixDict.c (từ điển chữ ma trận điểm, module dm gốc): phân tích dòng (chuẩn / giản lược /
   đuôi @ / thiếu rộng / chữ chứa $ / dòng sai), xuất lại dòng chuẩn hoá, tìm chữ (nguyên từ, ghép từng ký tự UTF-8,
   độ giống, thứ tự quét), OCR (gom dòng, chọn không chồng lấn), huỷ, trần ứng viên. Chạy được với ASan/UBSan. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "MatrixDict.h"

static int fails = 0;
#define CHECK(c, m) do { if (!(c)) { printf("FAIL: %s (dòng %d)\n", m, __LINE__); fails++; } } while (0)

static int add(md_dict *d, const char *line) { char e[160] = ""; return md_dict_add_line(d, line, strlen(line), e, sizeof e); }
static const char *line_of(md_dict *d, int i) { static char b[4096]; md_dict_line(d, i, b, sizeof b); return b; }
/* vẽ mẫu (hàng theo chuỗi '#'/'.') vào mặt nạ W*H tại (x,y) */
static void draw(unsigned char *fg, int W, int x, int y, const char *const *rows, int h) {
    for (int r = 0; r < h; r++) for (int c = 0; rows[r][c]; c++) if (rows[r][c] == '#') fg[(size_t)(y + r) * W + (x + c)] = 1;
}
static int cancel_now(void *ctx) { (void)ctx; return 1; }
/* đếm số lần được hỏi; huỷ từ lần thứ ctx->at (0 = không bao giờ) */
typedef struct { long calls, at; } cctr;
static int cancel_count(void *ctx) { cctr *c = (cctr *)ctx; c->calls++; return c->at > 0 && c->calls >= c->at; }

int main(void) {
    /* ---- phân tích dòng ----
       "+" 3x3: hàng .#. / ### / .#.  -> theo cột: 010 111 010 -> 0101 1101 0000 = 5D0 */
    md_dict *d = md_dict_new();
    CHECK(d && md_dict_count(d) == 0, "từ điển mới rỗng");
    CHECK(add(d, "5D0$+$0.0.5$3.3") == 1 && md_dict_count(d) == 1, "dòng chuẩn có rộng");
    size_t wl; int w, h;
    const char *word = md_dict_glyph(d, 0, &wl, &w, &h);
    CHECK(word && wl == 1 && word[0] == '+' && w == 3 && h == 3, "chữ/kích thước");
    CHECK(strcmp(line_of(d, 0), "5D0$+$0.0.5$3.3") == 0, "xuất lại dòng chuẩn");
    CHECK(add(d, "5d0$+$5$3$3") == 1 && strcmp(line_of(d, 1), "5d0$+$5$3$3") == 0, "short form, small letters: the line comes out as it was");
    CHECK(add(d, "5D@0$+$0.0.5$3.3") == 1 && strcmp(line_of(d, 2), "5D@0$+$0.0.5$3.3") == 0, "single bits after @");
    {   /* đuôi @1: bit thứ 9 (hàng 2, cột 2) bật -> nibble 3 = 1000 */
        md_dict *t = md_dict_new();
        unsigned char nine[9] = { 0, 1, 0, 1, 1, 1, 0, 1, 1 }; md_box *hit = NULL; int hits = 0;
        CHECK(add(t, "5D@1$x$0.0.6$3.3") == 1 && md_ocr(t, nine, 3, 3, 100, &hit, &hits, NULL, NULL) == MD_FOUND && hits == 1, "@1 is the ninth point"); free(hit);
        md_dict_free(t);
    }
    /* "L" 4 hàng x 2 cột: cột0 1111, cột1 0001 -> F1; không ghi rộng -> rộng = 8 bit / 4 = 2 */
    CHECK(add(d, "F1$L$0.0.5$4") == 1 && md_dict_glyph(d, 3, &wl, &w, &h) && w == 2 && h == 4, "no width: number of bits / height");
    CHECK(add(d, "F1$a$b$-1.2.5$4.2") == 1 && strcmp(line_of(d, 4), "F1$a$b$-1.2.5$4.2") == 0, "chữ chứa $, trái âm");
    CHECK(add(d, "  F1$L$0.0.5$4.2 \r\n") == 1, "bỏ khoảng trắng/CRLF hai đầu");
    /* dòng thiếu bit (ngắn hơn rộng*cao) -> bù 0 */
    CHECK(add(d, "8$i$0.0.1$4.2") == 1 && strcmp(line_of(d, 6), "8$i$0.0.1$4.2") == 0, "missing bits");
    int n0 = md_dict_count(d);
    const char *bad[] = { "", "   ", "Z-Z$x$0.0.1$4.2", "F1$$0.0.5$4.2", "F1$x$0.0$4.2", "F1$x$0.0.0$4.2",
                          "F1$x$0.0.5$4.999", "F1@0000$x$0.0.5$4.2", "F1@2$x$0.0.5$4.2", "F1$x$a.0.5$4.2",
                          "F1$x$0.0.5", "F1$x$0.0.5$4.", "F1$x$0.0.5$.2", "F1$x$0.0.5A$4.2", "F1@$x$0.0.5$4.2",
                          "F1$x$0.0.5$1234567890", NULL };
    for (int i = 0; bad[i]; i++) {
        char e[160] = "";
        int r = md_dict_add_line(d, bad[i], strlen(bad[i]), e, sizeof e);
        if (r != 0 || e[0] == 0) { printf("FAIL: dòng sai được nhận: [%s] r=%d\n", bad[i], r); fails++; }
    }
    CHECK(md_dict_count(d) == n0, "dòng sai không thêm mẫu");
    /* taken by the original as well: other letters than A-F, further parts, a sign, no width, no height (such a glyph is nowhere) */
    const char *odd[] = { "ZZ$x$0.0.1$4.2", "F1$x$0.0.5$0.2", "F1$x$0.0.5$4.2.3", "F1$x$0.0.5$4.0", "F1$x$1.2.3.4$4.2", "F1$x$0.0.5$+4.2", "F 1$ x$0.0. 5$4.2", "F1$x$0.0.5$-4.2", NULL };
    for (int i = 0; odd[i]; i++) if (add(d, odd[i]) != 1) { printf("FAIL: not taken: [%s]\n", odd[i]); fails++; }
    CHECK(strcmp(line_of(d, n0 + 6), "F1$x$0.0.5$4.2") == 0, "blanks do not count");
    md_dict_free(d);

    /* ---- nạp nhiều dòng: dòng trống, CRLF; dòng sai -> không thêm gì + báo số dòng ---- */
    d = md_dict_new();
    const char *txt = "5D0$+$0.0.5$3.3\r\n\r\n   \nF1$L$0.0.5$4.2\n";
    char e[160] = "";
    CHECK(md_dict_load(d, txt, strlen(txt), e, sizeof e) == 2 && md_dict_count(d) == 2, "nạp 2 dòng");
    const char *txt2 = "5D0$+$0.0.5$3.3\n\nX-X$y$0.0.1$4.2\n";
    CHECK(md_dict_load(d, txt2, strlen(txt2), e, sizeof e) == -1 && strncmp(e, "dòng 3", strlen("dòng 3")) == 0
          && md_dict_count(d) == 2, "dòng sai: báo số dòng, không thêm gì");
    md_dict_free(d);

    /* ---- tìm chữ ---- */
    const char *PLUS[] = { ".#.", "###", ".#." };
    enum { W = 40, H = 20 };
    unsigned char fg[W * H];
    md_box bx[8]; int nb = 0;
    d = md_dict_new();
    add(d, "5D0$+$0.0.5$3.3");
    memset(fg, 0, sizeof fg);
    CHECK(md_find_word(d, fg, W, H, 100, "+", 1, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND && nb == 0, "ảnh trống: không thấy");
    draw(fg, W, 7, 4, PLUS, 3);
    CHECK(md_find_word(d, fg, W, H, 100, "+", 1, bx, 8, &nb, NULL, NULL) == MD_FOUND && nb == 1 && bx[0].x == 7 && bx[0].y == 4
          && bx[0].w == 3 && bx[0].h == 3 && bx[0].sim == 100 && bx[0].glyph == 0, "thấy đúng vị trí, sim 100");
    CHECK(md_find_word(d, fg, W, H, 100, "-", 1, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "chữ không có trong từ điển");
    /* thiếu 1 điểm (tâm): sim 100 không khớp; on=5 -> sim 80 cho phép 1 ô lệch -> sim kết quả 80 */
    fg[5 * W + 8] = 0;
    CHECK(md_find_word(d, fg, W, H, 100, "+", 1, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "thiếu 1 điểm: sim 100 không khớp");
    CHECK(md_find_word(d, fg, W, H, 81, "+", 1, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "sim 81: ngân sách 0 ô");
    CHECK(md_find_word(d, fg, W, H, 80, "+", 1, bx, 8, &nb, NULL, NULL) == MD_FOUND && bx[0].x == 7 && bx[0].sim == 80, "sim 80: khớp, sim 80");
    fg[5 * W + 8] = 1; fg[4 * W + 7] = 1;            /* thừa 1 điểm ở góc */
    CHECK(md_find_word(d, fg, W, H, 100, "+", 1, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "thừa 1 điểm: sim 100 không khớp");
    CHECK(md_find_word(d, fg, W, H, 88, "+", 1, bx, 8, &nb, NULL, NULL) == MD_FOUND && bx[0].sim == 88, "one surplus point of nine cells: 88, as measured on the original");
    /* thứ tự quét: theo hàng, trên trước */
    memset(fg, 0, sizeof fg);
    draw(fg, W, 2, 9, PLUS, 3); draw(fg, W, 20, 1, PLUS, 3);
    CHECK(md_find_word(d, fg, W, H, 100, "+", 1, bx, 8, &nb, NULL, NULL) == MD_FOUND && bx[0].x == 20 && bx[0].y == 1, "lấy vị trí trên trước");
    /* sát mép phải/dưới */
    memset(fg, 0, sizeof fg);
    draw(fg, W, W - 3, H - 3, PLUS, 3);
    CHECK(md_find_word(d, fg, W, H, 100, "+", 1, bx, 8, &nb, NULL, NULL) == MD_FOUND && bx[0].x == W - 3 && bx[0].y == H - 3, "sát mép");
    md_dict_free(d);

    /* ---- ghép từng ký tự UTF-8 ("相","机" là 2 mẫu riêng) ----
       相 4x4: #..# / #..# / #### / #..#  -> cột: 1111 0010 0010 1111 = F22F
       机 4x4: #### / #..# / #..# / #..#  -> cột: 1111 1000 1000 1111 = F88F */
    const char *XIANG[] = { "#..#", "#..#", "####", "#..#" };
    const char *JI[]    = { "####", "#..#", "#..#", "#..#" };
    d = md_dict_new();
    CHECK(add(d, "F22F$相$0.0.10$4.4") == 1 && add(d, "F88F$机$0.0.10$4.4") == 1, "nạp 相/机");
    memset(fg, 0, sizeof fg);
    draw(fg, W, 3, 5, XIANG, 4); draw(fg, W, 9, 6, JI, 4);          /* cách 2 cột, lệch dọc 1 */
    const char *xj = "相机";
    CHECK(md_find_word(d, fg, W, H, 100, xj, strlen(xj), bx, 8, &nb, NULL, NULL) == MD_FOUND && nb == 2
          && bx[0].x == 3 && bx[0].y == 5 && bx[1].x == 9 && bx[1].y == 6 && bx[1].glyph == 1, "ghép 相机 (cách 2, lệch dọc 1)");
    memset(fg, 0, sizeof fg);
    draw(fg, W, 3, 5, XIANG, 4); draw(fg, W, 14, 5, JI, 4);         /* cách 7 > cao 4: không phải cùng từ */
    CHECK(md_find_word(d, fg, W, H, 100, xj, strlen(xj), bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "quá xa: không ghép");
    memset(fg, 0, sizeof fg);
    draw(fg, W, 3, 5, XIANG, 4); draw(fg, W, 8, 9, JI, 4);          /* lệch dọc 4 > nửa cao */
    CHECK(md_find_word(d, fg, W, H, 100, xj, strlen(xj), bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "lệch dọc quá nửa cao: không ghép");
    memset(fg, 0, sizeof fg);
    draw(fg, W, 3, 5, JI, 4); draw(fg, W, 8, 5, XIANG, 4);          /* đảo thứ tự */
    CHECK(md_find_word(d, fg, W, H, 100, xj, strlen(xj), bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "sai thứ tự: không ghép");
    const char *xq = "相Q";
    CHECK(md_find_word(d, fg, W, H, 100, xq, strlen(xq), bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "ký tự không có trong từ điển");
    /* mẫu nguyên từ được ưu tiên (chỉ dùng mẫu nguyên từ khi có) */
    CHECK(add(d, "5D0$相机$0.0.5$3.3") == 1, "thêm mẫu nguyên từ");
    memset(fg, 0, sizeof fg);
    draw(fg, W, 3, 5, XIANG, 4); draw(fg, W, 8, 5, JI, 4);
    CHECK(md_find_word(d, fg, W, H, 100, xj, strlen(xj), bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "có mẫu nguyên từ: không ghép ký tự");
    draw(fg, W, 30, 12, PLUS, 3);
    CHECK(md_find_word(d, fg, W, H, 100, xj, strlen(xj), bx, 8, &nb, NULL, NULL) == MD_FOUND && nb == 1 && bx[0].x == 30
          && bx[0].glyph == 2, "mẫu nguyên từ");
    /* boxcap nhỏ hơn số ký tự: chỉ ghi tối đa boxcap ô */
    md_dict_free(d);
    d = md_dict_new(); add(d, "F22F$相$0.0.10$4.4"); add(d, "F88F$机$0.0.10$4.4");
    memset(fg, 0, sizeof fg); draw(fg, W, 3, 5, XIANG, 4); draw(fg, W, 8, 5, JI, 4);
    nb = -1;
    CHECK(md_find_word(d, fg, W, H, 100, xj, strlen(xj), bx, 1, &nb, NULL, NULL) == MD_FOUND && nb == 1, "boxcap 1");

    /* ---- OCR: 2 dòng, thứ tự dòng rồi x ---- */
    add(d, "5D0$+$0.0.5$3.3");
    memset(fg, 0, sizeof fg);
    draw(fg, W, 12, 2, JI, 4); draw(fg, W, 4, 3, XIANG, 4);         /* dòng 1 (lệch dọc 1): 相 rồi 机 */
    draw(fg, W, 6, 12, PLUS, 3);                                      /* dòng 2 */
    md_box *out = NULL; int no = 0;
    CHECK(md_ocr(d, fg, W, H, 100, &out, &no, NULL, NULL) == MD_FOUND && no == 3, "ocr 3 ô");
    if (out && no == 3) {
        CHECK(out[0].glyph == 0 && out[0].x == 4 && out[0].line == 0, "ocr ô 1 = 相");
        CHECK(out[1].glyph == 1 && out[1].x == 12 && out[1].line == 0, "ocr ô 2 = 机 cùng dòng");
        CHECK(out[2].glyph == 2 && out[2].line == 1, "ocr ô 3 = + dòng 2");
    }
    free(out); out = NULL;
    memset(fg, 0, sizeof fg);
    CHECK(md_ocr(d, fg, W, H, 100, &out, &no, NULL, NULL) == MD_NOTFOUND && out == NULL && no == 0, "ocr ảnh trống");
    md_dict_free(d);
    /* chọn không chồng lấn: "I" (cột 3 điểm) nằm trọn trong "+" -> chỉ nhận "+" (mẫu lớn trước khi cùng độ giống) */
    d = md_dict_new(); add(d, "E$I$0.0.3$3.1"); add(d, "5D0$+$0.0.5$3.3");
    memset(fg, 0, sizeof fg); draw(fg, W, 10, 10, PLUS, 3);
    CHECK(md_ocr(d, fg, W, H, 100, &out, &no, NULL, NULL) == MD_FOUND && no == 1 && out && out[0].glyph == 1, "không chồng lấn: chỉ +");
    free(out); out = NULL;
    /* huỷ */
    {
        enum { BW = 300, BH = 300 };
        unsigned char *big = calloc((size_t)BW * BH, 1);
        CHECK(big != NULL, "cấp phát");
        if (big) {
            CHECK(md_find_word(d, big, BW, BH, 100, "+", 1, bx, 8, &nb, cancel_now, NULL) == MD_CANCELLED, "find: huỷ");
            CHECK(md_ocr(d, big, BW, BH, 100, &out, &no, cancel_now, NULL) == MD_CANCELLED && out == NULL, "ocr: huỷ");
            free(big);
        }
    }
    md_dict_free(d);
    /* trần ứng viên: mẫu 1x1 sim 0 trên 600x400 -> 240000 > 200000 */
    {
        enum { BW = 600, BH = 400 };
        unsigned char *big = calloc((size_t)BW * BH, 1);
        d = md_dict_new(); add(d, "8$.$0.0.1$1.1");
        if (big) {
            CHECK(md_ocr(d, big, BW, BH, 0, &out, &no, NULL, NULL) == MD_TOOMANY && out == NULL, "quá nhiều ứng viên");
            free(big);
        }
        md_dict_free(d);
    }
    /* ---- R25-03: ký tự kế nằm HẲN bên phải — không dùng lại điểm/cột ---- */
    {
        unsigned char f1[16 * 4]; memset(f1, 0, sizeof f1);
        d = md_dict_new(); add(d, "8$a$0.0.1$1.1"); add(d, "F$B$0.0.4$2.2");
        f1[1 * 16 + 5] = 1;                                           /* một điểm */
        CHECK(md_find_word(d, f1, 16, 4, 100, "aa", 2, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "1x1: một điểm không thành 'aa'");
        f1[1 * 16 + 6] = 1;
        CHECK(md_find_word(d, f1, 16, 4, 100, "aa", 2, bx, 8, &nb, NULL, NULL) == MD_FOUND && nb == 2 && bx[0].x == 5 && bx[1].x == 6,
              "1x1: hai điểm liền -> 'aa'");
        memset(f1, 0, sizeof f1);
        for (int x = 2; x < 5; x++) { f1[0 * 16 + x] = 1; f1[1 * 16 + x] = 1; }   /* khối 3x2: hai 'B' 2x2 phải chồng 1 cột */
        CHECK(md_find_word(d, f1, 16, 4, 100, "BB", 2, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "mẫu rộng không chồng cột");
        f1[0 * 16 + 5] = 1; f1[1 * 16 + 5] = 1;                       /* khối 4x2 -> hai 'B' liền nhau */
        CHECK(md_find_word(d, f1, 16, 4, 100, "BB", 2, bx, 8, &nb, NULL, NULL) == MD_FOUND && bx[0].x == 2 && bx[1].x == 4, "4x2 -> 'BB'");
        /* tầng >= 2 cũng phải hẳn bên phải: 'a' (0,0) + khối 3x2 ở cột 1..3 — "aBB" cần chồng cột -> không thấy */
        memset(f1, 0, sizeof f1);
        f1[0] = 1; for (int x = 1; x < 4; x++) { f1[0 * 16 + x] = 1; f1[1 * 16 + x] = 1; }
        CHECK(md_find_word(d, f1, 16, 4, 100, "aBB", 3, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "tầng 2 không chồng cột tầng 1");
        f1[0 * 16 + 4] = 1; f1[1 * 16 + 4] = 1;
        CHECK(md_find_word(d, f1, 16, 4, 100, "aBB", 3, bx, 8, &nb, NULL, NULL) == MD_FOUND && bx[1].x == 1 && bx[2].x == 3, "aBB khi đủ 4 cột");
        md_dict_free(d);
    }
    /* ---- R25-04: quay lui — 'b' gần nhất dẫn vào ngõ cụt, 'b' thứ hai mới tới được 'c' ---- */
    {
        const char *XA[] = { "#.#", ".#.", "#.#" }, *OB[] = { "###", "#.#", "###" }, *PC[] = { ".#.", "###", ".#." };
        unsigned char f2[16 * 5]; memset(f2, 0, sizeof f2);
        d = md_dict_new();
        CHECK(add(d, "AA8$a$0.0.5$3.3") == 1 && add(d, "F78$b$0.0.8$3.3") == 1 && add(d, "5D0$c$0.0.5$3.3") == 1, "nạp a/b/c");
        draw(f2, 16, 0, 0, XA, 3); draw(f2, 16, 3, 0, OB, 3); draw(f2, 16, 6, 0, OB, 3); draw(f2, 16, 10, 0, PC, 3);
        CHECK(md_find_word(d, f2, 16, 5, 100, "abc", 3, bx, 8, &nb, NULL, NULL) == MD_FOUND && nb == 3 && bx[0].x == 0 && bx[1].x == 6
              && bx[2].x == 10, "quay lui: a(0) b(6) c(10)");
        CHECK(md_find_word(d, f2, 16, 5, 100, "abb", 3, bx, 8, &nb, NULL, NULL) == MD_FOUND && bx[1].x == 3 && bx[2].x == 6,
              "không cần quay lui: ưu tiên b gần nhất");
        md_dict_free(d);
    }
    /* ---- khoá nhớ phải gồm TẦNG: thất bại "còn 2 ký tự từ P" không được chặn "còn 1 ký tự từ P" ----
       P(5,0) R(6,0) Q(4,1): quét gặp P trước (P->R->? thất bại, ghi nhớ (1,P)); sau đó Q->P->R mới là kết quả đúng. */
    {
        unsigned char f4[16 * 4]; memset(f4, 0, sizeof f4);
        f4[0 * 16 + 5] = 1; f4[0 * 16 + 6] = 1; f4[1 * 16 + 4] = 1;
        d = md_dict_new(); add(d, "8$a$0.0.1$1.1");
        CHECK(md_find_word(d, f4, 16, 4, 100, "aaa", 3, bx, 8, &nb, NULL, NULL) == MD_FOUND && nb == 3 && bx[0].x == 4 && bx[0].y == 1
              && bx[1].x == 5 && bx[1].y == 0 && bx[2].x == 6, "ghi nhớ theo tầng: Q(4,1) P(5,0) R(6,0)");
        md_dict_free(d);
    }
    /* ---- bộ nhớ trạng thái thất bại: 61 ký tự 'a' trên hàng 60 điểm — không bùng nổ tổ hợp, không chạm trần ---- */
    {
        enum { RW = 64, RH = 3 };
        unsigned char f3[RW * RH]; memset(f3, 0, sizeof f3);
        for (int x = 0; x < 60; x++) f3[1 * RW + x] = 1;
        char w61[62]; memset(w61, 'a', 61); w61[61] = 0;
        d = md_dict_new(); add(d, "8$a$0.0.1$1.1");
        CHECK(md_find_word(d, f3, RW, RH, 100, w61, 61, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "61 'a' trên 60 điểm: NOTFOUND (không TOOMANY)");
        CHECK(md_find_word(d, f3, RW, RH, 100, w61, 60, bx, 8, &nb, NULL, NULL) == MD_FOUND && nb == 8 && bx[7].x == 7, "60 'a': thấy");
        md_dict_free(d);
    }
    /* ---- R25-02: trần bộ nhớ điểm giải mã (mẫu 512x512 BITS ngắn = 256 KiB/mẫu) ---- */
    {
        char e[200] = "";
        md_dict *ds[5];
        for (int k = 0; k < 5; k++) ds[k] = md_dict_new();
        int okc = 0;
        for (int i = 0; i < 256; i++) okc += add(ds[0], "8$x$0.0.1$512.512") == 1;
        CHECK(okc == 256, "256 mẫu 512x512 = 64 MiB: nhận đủ");
        int r = md_dict_add_line(ds[0], "8$x$0.0.1$512.512", 17, e, sizeof e);
        CHECK(r == -2 && strstr(e, "64 MiB") && md_dict_count(ds[0]) == 256, "mẫu thứ 257: vượt trần 64 MiB/từ điển");
        CHECK(add(ds[0], "8$x$0.0.1$1.1") == -2, "đầy 64 MiB: mẫu 1x1 cũng bị từ chối");
        /* nạp nguyên tử: dòng vượt trần -> -2, KHÔNG thêm gì, báo số dòng */
        {
            size_t L = 18 * 300 + 1; char *txt = malloc(L), *q = txt;
            for (int i = 0; i < 300 && txt; i++) { memcpy(q, "8$y$0.0.1$512.512\n", 18); q += 18; }
            if (txt) { *q = 0;
                CHECK(md_dict_load(ds[1], txt, (size_t)(q - txt), e, sizeof e) == -2 && strncmp(e, "dòng 257:", 10) == 0
                      && md_dict_count(ds[1]) == 0, "load 300 mẫu lớn: -2 + dòng 257, không thêm gì");
                free(txt); }
        }
        for (int k = 1; k < 4; k++) { okc = 0; for (int i = 0; i < 256; i++) okc += add(ds[k], "8$x$0.0.1$512.512") == 1; CHECK(okc == 256, "từ điển 2..4 đủ 64 MiB"); }
        r = md_dict_add_line(ds[4], "8$z$0.0.1$1.1", 13, e, sizeof e);
        CHECK(r == -2 && strstr(e, "256 MiB"), "từ điển thứ 5: vượt trần 256 MiB toàn tiến trình");
        for (int i = 0; i < 3; i++)                  /* bị từ chối phải HOÀN LẠI phần đã cộng vào bộ đếm chung */
            CHECK(md_dict_add_line(ds[4], "8$z$0.0.1$512.512", 17, e, sizeof e) == -2, "512x512 bị từ chối khi đầy");
        md_dict_free(ds[3]); ds[3] = NULL;
        okc = 0;
        for (int i = 0; i < 256; i++) okc += add(ds[4], "8$z$0.0.1$512.512") == 1;
        CHECK(okc == 256, "giải phóng 1 từ điển -> trả lại ĐỦ 64 MiB (không rò bộ đếm khi bị từ chối)");
        for (int k = 0; k < 5; k++) md_dict_free(ds[k]);
        md_dict *d6 = md_dict_new(); okc = 0;
        for (int i = 0; i < 256; i++) okc += add(d6, "8$x$0.0.1$512.512") == 1;
        CHECK(okc == 256, "sau khi giải phóng hết: lại nhận đủ 64 MiB");
        md_dict_free(d6);
    }
    /* ---- R25-09: dòng chuẩn hoá lớn nhất (512x512, chữ 1024 byte, số âm 9 chữ số) nạp lại được ---- */
    {
        size_t L = 4 + 1024 + 64; char *ln = malloc(L), *w1024 = malloc(1025);
        if (ln && w1024) {
            memset(w1024, 'w', 1024); w1024[1024] = 0;
            snprintf(ln, L, "F$%s$-123456789.-123456789.999999999$512.512", w1024);
            md_dict *a = md_dict_new(), *b = md_dict_new();
            CHECK(add(a, ln) == 1, "mẫu 512x512 + chữ 1024 byte");
            size_t need = md_dict_line(a, 0, NULL, 0);
            char *big = malloc(need + 1);
            if (big) {
                md_dict_line(a, 0, big, need + 1);
                CHECK(need == strlen(ln) && need <= MD_MAX_LINE, "the line as it was");
                char e[200] = "";
                CHECK(md_dict_add_line(b, big, need, e, sizeof e) == 1, "nạp lại dòng chuẩn hoá lớn nhất");
                size_t need2 = md_dict_line(b, 0, NULL, 0); char *big2 = malloc(need2 + 1);
                if (big2) { md_dict_line(b, 0, big2, need2 + 1); CHECK(need2 == need && strcmp(big, big2) == 0, "khứ hồi y hệt"); free(big2); }
                free(big);
            }
            md_dict_free(a); md_dict_free(b);
        }
        free(ln); free(w1024);
    }
    /* ---- R25-05: huỷ ở mọi pha tốn kém ---- */
    {
        /* (a) mẫu nguyên từ KHÔNG vừa ảnh (60x60 trên ảnh 50x50) — trước đây vòng lặp không bao giờ hỏi huỷ. MỘT mẫu: lần hỏi
           1 = đầu scan_init; lượt duyệt từ điển + ảnh tích phân (~200 đơn vị) chưa tới lần 2; vòng vị trí (2500 x 15 đơn vị)
           phải hỏi lần 2. */
        d = md_dict_new();
        CHECK(add(d, "8$x$0.0.1$60.60") == 1, "1 mẫu 60x60");
        unsigned char *s50 = calloc(50 * 50, 1);
        cctr c1 = { 0, 2 };
        if (s50) {
            CHECK(md_find_word(d, s50, 50, 50, 100, "x", 1, bx, 8, &nb, cancel_count, &c1) == MD_CANCELLED && c1.calls == 2,
                  "mẫu không vừa ảnh: vẫn hỏi huỷ");
            /* OCR bỏ qua cả mẫu không vừa (O(1)/mẫu) nhưng vẫn đếm: 9000 mẫu x 15 đơn vị -> phải hỏi lần 2 */
            int okc = 1;
            for (int i = 1; i < 9000; i++) okc += add(d, "8$x$0.0.1$60.60") == 1;
            CHECK(okc == 9000, "9000 mẫu 60x60");
            cctr c2 = { 0, 2 };
            CHECK(md_ocr(d, s50, 50, 50, 100, &out, &no, cancel_count, &c2) == MD_CANCELLED && out == NULL, "ocr mẫu không vừa: huỷ");
            free(s50);
        }
        md_dict_free(d);
        /* (b) ảnh tích phân lớn: hỏi huỷ giữa chừng */
        d = md_dict_new(); add(d, "5D0$+$0.0.5$3.3");
        unsigned char *s2k = calloc((size_t)2048 * 2048, 1);
        if (s2k) {
            cctr c3 = { 0, 0 };
            md_find_word(d, s2k, 2048, 2048, 100, "q", 1, bx, 8, &nb, cancel_count, &c3);   /* 'q' không có: chỉ dựng ảnh tích phân */
            CHECK(c3.calls >= 8, "dựng ảnh tích phân 2048x2048: hỏi huỷ nhiều lần");
            cctr c4 = { 0, 3 };
            CHECK(md_find_word(d, s2k, 2048, 2048, 100, "q", 1, bx, 8, &nb, cancel_count, &c4) == MD_CANCELLED, "huỷ trong ảnh tích phân");
            cctr c5 = { 0, 1 };
            CHECK(md_find_word(d, s2k, 2048, 2048, 100, "+", 1, bx, 8, &nb, cancel_count, &c5) == MD_CANCELLED && c5.calls == 1, "huỷ ngay đầu");
            free(s2k);
        }
        md_dict_free(d);
        /* (c) hậu xử lý OCR (chọn không chồng lấn + gom dòng) cũng hỏi huỷ: huỷ ở lần hỏi CUỐI vẫn trả CANCELLED */
        enum { OW = 200, OH = 100 };
        unsigned char *full = malloc((size_t)OW * OH);
        d = md_dict_new(); add(d, "8$.$0.0.1$1.1");
        if (full) {
            memset(full, 1, (size_t)OW * OH);
            cctr c6 = { 0, 0 };
            CHECK(md_ocr(d, full, OW, OH, 100, &out, &no, cancel_count, &c6) == MD_FOUND && no == OW * OH, "ocr 20000 ô");
            free(out); out = NULL;
            long T = c6.calls;
            /* 20000 vị trí + ảnh tích phân ~ 21300 đơn vị (~5 lần hỏi); hậu xử lý (chọn 20000 ô + gom 20000 ô) ~ 40000 đơn vị
               (~9 lần hỏi nữa). Lõi cũ không hỏi trong hậu xử lý -> chỉ ~6 lần. */
            CHECK(T >= 12, "hậu xử lý OCR có hỏi huỷ (số lần hỏi >= 12)");
            cctr c7 = { 0, T };
            CHECK(md_ocr(d, full, OW, OH, 100, &out, &no, cancel_count, &c7) == MD_CANCELLED && out == NULL, "huỷ ở lần hỏi cuối (hậu xử lý)");
            cctr c8 = { 0, T - 3 };
            CHECK(md_ocr(d, full, OW, OH, 100, &out, &no, cancel_count, &c8) == MD_CANCELLED && out == NULL, "huỷ ở lần hỏi T-3");
            free(full);
        }
        md_dict_free(d);
    }
    /* ---- R25-06: 16384 dòng tách rời (gom dòng tuyến tính) ---- */
    {
        enum { VH = 32767 };
        unsigned char *col = calloc(VH, 1);
        d = md_dict_new(); add(d, "8$.$0.0.1$1.1");
        if (col) {
            for (int y = 0; y < VH; y += 2) col[y] = 1;
            CHECK(md_ocr(d, col, 1, VH, 100, &out, &no, NULL, NULL) == MD_FOUND && no == 16384, "16384 ô");
            int okl = out != NULL;
            for (int i = 0; out && i < no; i++) if (out[i].line != i || out[i].y != 2 * i) { okl = 0; break; }
            CHECK(okl, "mỗi ô một dòng, theo thứ tự");
            free(out); out = NULL; free(col);
        }
        md_dict_free(d);
    }
    /* ---- R25-07: chữ cần tìm > MD_MAX_WORD -> MD_TOOMANY; ký tự lặp dùng chung danh sách mẫu ---- */
    {
        d = md_dict_new(); add(d, "8$a$0.0.1$1.1");
        char *lw = malloc(MD_MAX_WORD + 2);
        if (lw) {
            memset(lw, 'a', MD_MAX_WORD + 1); lw[MD_MAX_WORD + 1] = 0;
            CHECK(md_find_word(d, fg, W, H, 100, lw, MD_MAX_WORD + 1, bx, 8, &nb, NULL, NULL) == MD_TOOMANY, "chữ cần tìm > 1024 byte");
            free(lw);
        }
        md_dict_free(d);
    }

    /* tham số xấu */
    d = md_dict_new(); add(d, "5D0$+$0.0.5$3.3");
    CHECK(md_find_word(d, fg, 0, H, 100, "+", 1, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "W=0");
    CHECK(md_find_word(NULL, fg, W, H, 100, "+", 1, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "dict NULL");
    CHECK(md_find_word(d, fg, W, H, 100, "", 0, bx, 8, &nb, NULL, NULL) == MD_NOTFOUND, "chữ rỗng");
    CHECK(md_dict_glyph(d, 5, NULL, NULL, NULL) == NULL && md_dict_glyph(d, -1, NULL, NULL, NULL) == NULL, "chỉ số sai");
    md_dict_free(d);
    md_dict_free(NULL);

    if (fails) { printf("MATRIXDICT FAIL (%d)\n", fails); return 1; }
    printf("MATRIXDICT OK\n");
    return 0;
}
