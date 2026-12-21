/* tests/mdtpl.c — kiểm mã Lua do "Mã mẫu" của trang /matrix_dict sinh ra (R28-02) bằng CHÍNH bộ phân tích Lua 5.4 của
   dự án (các tệp .c trong Lua/). Fixture do tests/webpage/mdharness.js ghi (JS thật của trang), mỗi dòng một bản ghi, trường mã hex
   (byte UTF-8) để không vướng ký tự phân cách:
     E <TAB> hex(biểu thức) <TAB> hex(giá trị)  — `return <biểu thức>` phải dịch được và trả ĐÚNG chuỗi byte giá trị
                                                  (luaQ / luaLong: chuỗi Lua "…" đã thoát ký tự / chuỗi dài [=…=[)
     C <TAB> hex(chunk) <TAB> nhóm               — chunk (mã mẫu đã sinh) phải dịch được (không chạy: gọi dm/nLog)
     X <TAB> hex(chunk) <TAB> nhóm               — chunk PHẢI lỗi CÚ PHÁP (LUA_ERRSYNTAX; đối chứng: cách cũ [==[ cố định với "]==]")
   Nhóm bắt buộc (R30-06 — thiếu cả nhóm không lọt): r28 = 6 mẫu mặc định + 1 đối chứng; r29 = 6 mẫu sau khi đổi cấu hình
   bản cũ + 1 đối chứng (mã cũ cùng dữ liệu).
   Dùng: mdtpl <fixture>  ->  "MDTPL OK (E n, C m, X k)" */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "lua.h"
#include "lauxlib.h"

static int fails = 0;

static int hexval(int c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return c - 'a' + 10;
    if (c >= 'A' && c <= 'F') return c - 'A' + 10;
    return -1;
}

/* giải mã hex [s, s+n) vào bộ đệm mới; *outn = số byte. NULL nếu sai. */
static char *unhex(const char *s, size_t n, size_t *outn) {
    if (n % 2) return NULL;
    char *o = malloc(n / 2 + 1);
    if (!o) return NULL;
    for (size_t i = 0; i < n; i += 2) {
        int a = hexval((unsigned char)s[i]), b = hexval((unsigned char)s[i + 1]);
        if (a < 0 || b < 0) { free(o); return NULL; }
        o[i / 2] = (char)(a * 16 + b);
    }
    o[n / 2] = 0;
    *outn = n / 2;
    return o;
}

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "dùng: mdtpl <fixture>\n"); return 2; }
    FILE *f = fopen(argv[1], "rb");
    if (!f) { perror(argv[1]); return 2; }
    lua_State *L = luaL_newstate();
    if (!L) { fprintf(stderr, "không tạo được lua_State\n"); return 2; }
    char *line = NULL;
    size_t cap = 0;
    ssize_t len;
    int ne = 0, nc = 0, nx = 0, rec = 0;
    static const char *const groups[] = { "r28", "r29" };
    int gc[2] = { 0, 0 }, gx[2] = { 0, 0 };
    while ((len = getline(&line, &cap, f)) > 0) {
        rec++;
        if (line[len - 1] == '\n') line[--len] = 0;
        if (len == 0) continue;
        char kind = line[0];
        char *t1 = strchr(line, '\t');
        if (!t1) { printf("FAIL: bản ghi %d: thiếu TAB\n", rec); fails++; continue; }
        char *a = t1 + 1, *t2 = strchr(a, '\t');
        size_t an = t2 ? (size_t)(t2 - a) : strlen(a), srcn = 0, valn = 0;
        char *src = unhex(a, an, &srcn);
        if (!src) { printf("FAIL: bản ghi %d: hex sai\n", rec); fails++; continue; }
        if (kind == 'E') {
            char *val = t2 ? unhex(t2 + 1, strlen(t2 + 1), &valn) : NULL;
            if (!val) { printf("FAIL: bản ghi %d: thiếu giá trị\n", rec); fails++; free(src); continue; }
            luaL_Buffer b;
            luaL_buffinit(L, &b);
            luaL_addstring(&b, "return ");
            luaL_addlstring(&b, src, srcn);
            luaL_pushresult(&b);
            size_t cn;
            const char *code = lua_tolstring(L, -1, &cn);
            int st = luaL_loadbuffer(L, code, cn, "=expr");
            if (st == LUA_OK) st = lua_pcall(L, 0, 1, 0);
            size_t gn = 0;
            const char *got = (st == LUA_OK && lua_type(L, -1) == LUA_TSTRING) ? lua_tolstring(L, -1, &gn) : NULL;
            if (!got || gn != valn || memcmp(got, val, valn) != 0) {
                printf("FAIL: E bản ghi %d: %s (nguồn %zu byte, mong %zu byte, được %zu)\n", rec,
                       st == LUA_OK ? "giá trị khác" : lua_tostring(L, -1), srcn, valn, gn);
                fails++;
            }
            lua_settop(L, 0);
            free(val);
            ne++;
        } else if (kind == 'C' || kind == 'X') {
            int g = -1;
            for (int i = 0; t2 && i < 2; i++) if (strcmp(t2 + 1, groups[i]) == 0) g = i;
            if (g < 0) { printf("FAIL: bản ghi %d: nhóm lạ / thiếu\n", rec); fails++; free(src); continue; }
            int st = luaL_loadbuffer(L, src, srcn, "=chunk");
            if (kind == 'C' && st != LUA_OK) {
                printf("FAIL: C bản ghi %d không dịch được: %s\n", rec, lua_tostring(L, -1));
                fails++;
            }
            if (kind == 'X' && st != LUA_ERRSYNTAX) {
                printf("FAIL: X bản ghi %d lẽ ra lỗi CÚ PHÁP nhưng trạng thái %d\n", rec, st);
                fails++;
            }
            lua_settop(L, 0);
            if (kind == 'C') { nc++; gc[g]++; } else { nx++; gx[g]++; }
        } else {
            printf("FAIL: bản ghi %d: loại lạ '%c'\n", rec, kind);
            fails++;
        }
        free(src);
    }
    free(line);
    fclose(f);
    lua_close(L);
    if (ne < 50) { printf("FAIL: fixture quá ít (E %d)\n", ne); fails++; }
    for (int i = 0; i < 2; i++)
        if (gc[i] < 6 || gx[i] < 1) { printf("FAIL: nhóm %s thiếu bản ghi (C %d, X %d)\n", groups[i], gc[i], gx[i]); fails++; }
    if (fails) { printf("MDTPL FAIL (%d)\n", fails); return 1; }
    printf("MDTPL OK (E %d, C %d, X %d)\n", ne, nc, nx);
    return 0;
}
