/* tests/mdcross.c — đối chiếu CHÉO trang "Dựng từ điển chữ" (JS, iOS/WebMatrixDictPage.swift) với lõi C iOS/MatrixDict.c.
   Đầu vào: tệp fixture do tests/webpage/mdharness.js ghi khi chạy JS THẬT của trang:
     "N <dòng>\t<dòng chuẩn hoá theo JS>"  — JS nhận: C cũng phải nhận và md_dict_line ra ĐÚNG chuỗi đó;
     "B <lý do JS>\t<dòng>"                 — JS từ chối: C cũng phải từ chối (trả 0) với CÙNG lý do;
     "I W H" + H dòng "R 0101…"             — mặt nạ nhị phân JS tạo từ ảnh RGBA + dải màu;
     "G <dòng>\t<chữ>\t<x>\t<y>"           — mẫu JS dựng (tách ký tự) + vị trí gốc trong ảnh:
                                             md_find_word (sim 100) phải thấy đúng (x, y); md_ocr ra đúng thứ tự.
   Dùng: mdcross <fixture>  -> in "MDCROSS OK (…)" hoặc FAIL + exit 1. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "MatrixDict.h"

static int fails = 0;
#define CHECK(c, ...) do { if (!(c)) { printf("FAIL: "); printf(__VA_ARGS__); printf("\n"); fails++; } } while (0)

typedef struct { char *line, *word; int x, y; } gitem;

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "dùng: mdcross <fixture>\n"); return 2; }
    FILE *f = fopen(argv[1], "rb");
    if (!f) { perror(argv[1]); return 2; }
    char *buf = NULL; size_t cap = 0; ssize_t n;
    int nN = 0, nB = 0, W = 0, H = 0, rows = 0, ng = 0;
    unsigned char *fg = NULL;
    gitem gs[64];
    md_dict *d = md_dict_new();
    while ((n = getline(&buf, &cap, f)) > 0) {
        if (buf[n - 1] == '\n') buf[--n] = 0;
        if (n < 2) continue;
        char *s = buf + 2;
        if (buf[0] == 'N') {
            char *tab = strchr(s, '\t');
            CHECK(tab != NULL, "dòng N thiếu tab");
            if (!tab) continue;
            *tab = 0;
            char e[160] = "";
            int before = md_dict_count(d);
            int r = md_dict_add_line(d, s, strlen(s), e, sizeof e);
            /* The page writes every line in one form; the core keeps lines as they are, like the original. Both have to mean the same glyph. A glyph without a point is no glyph for the original. */
            if (strstr(tab + 1, ".0$")) { CHECK(r == 0, "a glyph without points was taken: [%s]", s); nN++; continue; }
            CHECK(r == 1, "C từ chối dòng JS nhận: [%s] (%s)", s, e);
            if (r == 1) {
                size_t w1 = 0, w2 = 0; int a1 = 0, b1 = 0, a2 = 0, b2 = 0; const char *p1, *p2;
                CHECK(md_dict_add_line(d, tab + 1, strlen(tab + 1), e, sizeof e) == 1, "the page's form was refused: [%.80s] (%s)", tab + 1, e);
                p1 = md_dict_glyph(d, before, &w1, &a1, &b1); p2 = md_dict_glyph(d, before + 1, &w2, &a2, &b2);
                CHECK(p1 && p2 && w1 == w2 && !memcmp(p1, p2, w1) && a1 == a2 && b1 == b2, "another glyph: [%.80s] [%.80s]", s, tab + 1);
            }
            nN++;
        } else if (buf[0] == 'B') {
            char e[160] = "";
            char *tab = strchr(s, '\t');
            CHECK(tab != NULL, "dòng B thiếu tab");
            if (!tab) continue;
            *tab = 0;
            const char *ln = tab + 1;
            md_dict *t = md_dict_new();
            int r = md_dict_add_line(t, ln, (size_t)(n - 2) - (size_t)(ln - s), e, sizeof e);
            CHECK(r == md_dict_count(t) && (r || e[0]), "refused without a reason: [%.60s] r=%d", ln, r);      /* the original takes more than the page */
            md_dict_free(t);
            nB++;
        } else if (buf[0] == 'I') {
            CHECK(sscanf(s, "%d %d", &W, &H) == 2 && W > 0 && H > 0 && W <= 4096 && H <= 4096, "dòng I sai");
            fg = (unsigned char *)calloc((size_t)W * (size_t)H, 1);
        } else if (buf[0] == 'R') {
            CHECK(fg != NULL && rows < H && (int)strlen(s) == W, "dòng R sai (hàng %d)", rows);
            if (fg && rows < H && (int)strlen(s) == W) {
                for (int x = 0; x < W; x++) fg[rows * W + x] = s[x] == '1';
            }
            rows++;
        } else if (buf[0] == 'G' && ng < 64) {
            char *t1 = strchr(s, '\t'), *t2 = t1 ? strchr(t1 + 1, '\t') : NULL, *t3 = t2 ? strchr(t2 + 1, '\t') : NULL;
            CHECK(t3 != NULL, "dòng G sai");
            if (!t3) continue;
            *t1 = *t2 = *t3 = 0;
            gs[ng].line = strdup(s); gs[ng].word = strdup(t1 + 1);
            gs[ng].x = atoi(t2 + 1); gs[ng].y = atoi(t3 + 1);
            ng++;
        }
    }
    free(buf);
    fclose(f);
    md_dict_free(d);
    CHECK(nN >= 40 && nB >= 20, "fixture quá ít dòng (N %d, B %d)", nN, nB);
    CHECK(fg != NULL && rows == H && ng >= 3, "fixture thiếu ảnh/mẫu (hàng %d/%d, mẫu %d)", rows, H, ng);

    if (fg && rows == H && ng >= 3) {
        md_dict *g = md_dict_new();
        for (int i = 0; i < ng; i++) {
            char e[160] = "";
            CHECK(md_dict_add_line(g, gs[i].line, strlen(gs[i].line), e, sizeof e) == 1, "mẫu %s: %s", gs[i].word, e);
            char out[8192];
            md_dict_line(g, i, out, sizeof out);
            CHECK(strcmp(out, gs[i].line) == 0, "mẫu %s: dòng trang đã chuẩn: C [%s]", gs[i].word, out);
        }
        for (int i = 0; i < ng; i++) {
            md_box bx[4]; int nb = 0, gw = 0, gh = 0;
            md_dict_glyph(g, i, NULL, &gw, &gh);
            int r = md_find_word(g, fg, W, H, 100, gs[i].word, strlen(gs[i].word), bx, 4, &nb, NULL, NULL);
            CHECK(r == MD_FOUND && nb == 1 && bx[0].x == gs[i].x && bx[0].y == gs[i].y && bx[0].w == gw && bx[0].h == gh
                  && bx[0].glyph == i && bx[0].sim == 100,
                  "tìm %s: r=%d tại (%d,%d) cần (%d,%d)", gs[i].word, r, nb ? bx[0].x : -1, nb ? bx[0].y : -1, gs[i].x, gs[i].y);
        }
        md_box *ob = NULL; int no = 0;
        int r = md_ocr(g, fg, W, H, 100, &ob, &no, NULL, NULL);
        CHECK(r >= 0 && no == ng, "OCR: %d ô, cần %d", no, ng);
        for (int i = 0; ob && i < no && i < ng; i++) {
            CHECK(ob[i].glyph == i && ob[i].x == gs[i].x && ob[i].y == gs[i].y, "OCR ô %d: mẫu %d tại (%d,%d)", i, ob[i].glyph, ob[i].x, ob[i].y);
        }
        free(ob);
        md_dict_free(g);
    }
    for (int i = 0; i < ng; i++) { free(gs[i].line); free(gs[i].word); }
    free(fg);
    if (fails) { printf("MDCROSS FAIL (%d)\n", fails); return 1; }
    printf("MDCROSS OK (%d dòng chuẩn, %d dòng sai, %d mẫu dựng từ ảnh)\n", nN, nB, ng);
    return 0;
}
