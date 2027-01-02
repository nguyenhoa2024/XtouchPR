/* Natives of std.lua. See compat.h. */
#include <ctype.h>
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "compat.h"
#include "compat/std.h"
#include "extlibs/extlibs.h"

/* ---------- strings ---------- */
static int trim_(lua_State *L, int how) {                     /* as in the original, a NUL ends the text */
    const char *s = luaL_checkstring(L, 1); size_t n = strlen(s), i = 0;
    if (how & 1) while (i < n && isspace((unsigned char)s[i])) i++;
    if (how & 2) while (n > i && isspace((unsigned char)s[n - 1])) n--;
    lua_pushlstring(L, s + i, n - i); return 1;
}
static int l_trim(lua_State *L) { return trim_(L, 3); }
static int l_ltrim(lua_State *L) { return trim_(L, 1); }
static int l_rtrim(lua_State *L) { return trim_(L, 2); }
static int l_atrim(lua_State *L) { const char *s = luaL_checkstring(L, 1); size_t n = strlen(s); luaL_Buffer b; char *o = luaL_buffinitsize(L, &b, n), *w = o; for (size_t i = 0; i < n; i++) if (!isspace((unsigned char)s[i])) *w++ = s[i]; luaL_pushresultsize(&b, (size_t)(w - o)); return 1; }
static const char *find(lua_State *L, const char *s, size_t n, const char *p, size_t k) {
    size_t done = 0;
    if (k == 1) return memchr(s, *p, n);
    while (n >= k) { const char *q = memchr(s, *p, n - k + 1); if (!q) return NULL; if (!memcmp(q, p, k)) return q; if ((done += k) > 1u << 28) { done = 0; moc_lua_poll(L); } n -= (size_t)(q + 1 - s); s = q + 1; }
    return NULL;
}
/* split(text, separator [, count]) -> parts [, what follows the first `count` parts] */
static int l_split(lua_State *L) {
    size_t n, k; const char *s = luaL_checklstring(L, 1, &n), *p = luaL_checklstring(L, 2, &k), *q; lua_Integer max = luaL_optinteger(L, 3, 0), i = 0;
    luaL_argcheck(L, k > 0, 2, "separator cannot be empty");
    lua_newtable(L);
    while ((q = find(L, s, n, p, k))) {
        lua_pushlstring(L, s, (size_t)(q - s)); lua_rawseti(L, -2, ++i); n -= (size_t)(q - s) + k; s = q + k;
        if (max > 0 && i == max) { lua_pushlstring(L, s, n); return 2; }
    }
    lua_pushlstring(L, s, n); lua_rawseti(L, -2, i + 1); return 1;
}
static int hexval(int c) { return c >= '0' && c <= '9' ? c - '0' : (c |= 32) >= 'a' && c <= 'f' ? c - 'a' + 10 : -1; }
static int l_from_hex(lua_State *L) {
    const char *s = luaL_checkstring(L, 1); size_t n = strlen(s); if (n % 2) { lua_pushnil(L); lua_pushliteral(L, "length error"); return 2; }
    luaL_Buffer b; char *o = luaL_buffinitsize(L, &b, n / 2 + 1);
    for (size_t i = 0; i < n; i += 2) { int a = hexval(s[i]), c = hexval(s[i + 1]); if (a < 0 || c < 0) { unsigned char bad = (unsigned char)s[a < 0 ? i : i + 1]; char q[8]; snprintf(q, sizeof q, isprint(bad) ? "%c" : "\\x%02x", bad); lua_pushnil(L); lua_pushfstring(L, "invalid hex character `%s` at position %I", q, (LUAI_UACINT)(i + 1)); return 2; } o[i / 2] = (char)(a << 4 | c); }
    luaL_pushresultsize(&b, n / 2); return 1;
}
static int l_to_hex(lua_State *L) {
    size_t n, a, z; const char *s = luaL_checklstring(L, 1, &n), *pre = luaL_optstring(L, 2, ""), *post = luaL_optstring(L, 3, ""); a = strlen(pre); z = strlen(post); static const char H[] = "0123456789abcdef";
    if (n > ((size_t)512 << 20) / (2 + a + z)) return luaL_error(L, "resulting string too large");
    luaL_Buffer b; char *o = luaL_buffinitsize(L, &b, n * (2 + a + z) + 1), *w = o;
    if (!(a | z)) {                                                              /* the usual case: two letters at a time out of a table */
        char t[256][2]; if (n >= 256) { for (int i = 0; i < 256; i++) { t[i][0] = H[i >> 4]; t[i][1] = H[i & 15]; } for (size_t i = 0; i < n; i++) memcpy(o + 2 * i, t[(unsigned char)s[i]], 2); }
        else for (size_t i = 0; i < n; i++) { o[2 * i] = H[(unsigned char)s[i] >> 4]; o[2 * i + 1] = H[s[i] & 15]; }
        luaL_pushresultsize(&b, 2 * n); return 1;
    }
    for (size_t i = 0; i < n; i++) { memcpy(w, pre, a); w += a; *w++ = H[(unsigned char)s[i] >> 4]; *w++ = H[s[i] & 15]; memcpy(w, post, z); w += z; }
    luaL_pushresultsize(&b, (size_t)(w - o)); return 1;
}

/* ---------- permission strings ---------- */
static int l_mode_str(lua_State *L) {
    lua_Integer m = luaL_checkinteger(L, 1); char s[10];
    for (int i = 0; i < 9; i++) s[i] = m & (0400 >> i) ? "rwx"[i % 3] : '-';
    if (m & 04000) s[2] = m & 0100 ? 's' : 'S';
    if (m & 02000) s[5] = m & 010 ? 's' : 'S';
    if (m & 01000) s[8] = m & 1 ? 't' : 'T';
    lua_pushlstring(L, s, 9); return 1;
}
static int l_str_mode(lua_State *L) {
    int whole = 0;
    lua_Integer given = lua_type(L, 1) == LUA_TNUMBER ? lua_tointegerx(L, 1, &whole) : 0; if (whole) { lua_pushinteger(L, given); return 1; }          /* a number is a mode already */
    if (lua_type(L, 1) != LUA_TSTRING) return luaL_argerror(L, 1, "invalid mode: must be a integer or a string");
    size_t n; const char *s = luaL_checklstring(L, 1, &n); lua_Integer m = 0;
    if (n == 3 || n == 4) { for (size_t i = 0; i < n; i++) { if (s[i] < '0' || s[i] > '7') return luaL_argerror(L, 1, lua_pushfstring(L, "invalid mode: `%s` contains invalid character '%c' at position %d", s, s[i], (int)i + 1)); m = m * 8 + (s[i] - '0'); } lua_pushinteger(L, m); return 1; }
    if (n != 9) return luaL_argerror(L, 1, lua_pushfstring(L, "invalid mode: `%s` length is not 9 or 4", s));
    for (int i = 0; i < 9; i++) {
        lua_Integer bit = 0400 >> i, sp = i == 2 ? 04000 : i == 5 ? 02000 : 01000; char c = s[i], x = i == 8 ? 't' : 's';
        if (c == "rwx"[i % 3]) m |= bit; else if (i % 3 == 2 && c == x) m |= bit | sp; else if (i % 3 == 2 && c == x - 32) m |= sp;
        else if (c != '-') return luaL_argerror(L, 1, lua_pushfstring(L, "invalid mode: `%s` contains invalid character '%c' at position %d", s, c, i + 1));
    }
    lua_pushinteger(L, m); return 1;
}

/* ---------- Lua parts loaded on first use ---------- */
extern int moc_std_regex(lua_State *L);                       /* std_regex.c */
extern int moc_load_compat_std_posix(lua_State *L), moc_load_compat_std_shell(lua_State *L), moc_load_compat_std_extra(lua_State *L), moc_load_compat_std_filters(lua_State *L),
    moc_load_compat_std_awk(lua_State *L), moc_load_compat_std_sed(lua_State *L), moc_load_compat_std_tar(lua_State *L), moc_load_compat_std_more(lua_State *L),
    moc_load_compat_std_lang(lua_State *L), moc_load_compat_std_builtins(lua_State *L), moc_load_compat_std_grep(lua_State *L);
extern const MocLuaModule MOC_LUAPOSIX_LUA[];                /* std_luaposix_embed.c */
/* The parts of the shell see the libraries as they were before the script began: scripts call their own variables "file" or "app" too. */
void moc_std_keep_globals(lua_State *L) {
    lua_newtable(L); lua_pushglobaltable(L); lua_pushnil(L);
    while (lua_next(L, -2)) { lua_pushvalue(L, -2); lua_insert(L, -2); lua_rawset(L, -5); }
    lua_createtable(L, 0, 1); lua_insert(L, -2); lua_setfield(L, -2, "__index"); lua_setmetatable(L, -2); lua_setfield(L, LUA_REGISTRYINDEX, "moc.shell.globals");
}
static int l_part(lua_State *L) {
    static const char *const names[] = {"posix", "shell", "extra", "filters", "awk", "sed", "tar", "more", "lang", "builtins", "grep", NULL}; int (*const load[])(lua_State *) = {moc_load_compat_std_posix, moc_load_compat_std_shell, moc_load_compat_std_extra, moc_load_compat_std_filters, moc_load_compat_std_awk, moc_load_compat_std_sed, moc_load_compat_std_tar, moc_load_compat_std_more, moc_load_compat_std_lang, moc_load_compat_std_builtins, moc_load_compat_std_grep};
    int k = luaL_checkoption(L, 1, NULL, names); lua_settop(L, 1); if (load[k](L)) return lua_error(L);
    if (strcmp(names[k], "posix") && strcmp(names[k], "extra") && lua_getfield(L, LUA_REGISTRYINDEX, "moc.shell.globals") == LUA_TTABLE) { if (!lua_setupvalue(L, -2, 1)) lua_pop(L, 1); } else lua_settop(L, 2);
    return 1;
}
static int l_luaposix(lua_State *L) {
    const char *n = luaL_checkstring(L, 1);
    for (const MocLuaModule *m = MOC_LUAPOSIX_LUA; m->name; m++) if (!strcmp(m->name, n)) { if (luaL_loadbufferx(L, (const char *)m->data, m->size, m->chunk, "t")) return lua_error(L); return 1; }
    return 0;
}
/* textfn(f, k, name): f behind a C function whose first k arguments are texts (numbers count as text). A C function keeps the calling line in front of an error even in `return string.md5(x)`,
   where a Lua function takes the place of its caller. name: used when the caller has none for it (pcall(string.md5)); "?": a Lua function in the original,
   its errors name nobody and a missing argument is nil. */
static int textfn_done(lua_State *L, int status, lua_KContext x) { (void)status; (void)x; return lua_gettop(L); }
static int textfn_call(lua_State *L) {
    int n = lua_gettop(L), k = (int)lua_tointeger(L, lua_upvalueindex(2)); const char *name = lua_tostring(L, lua_upvalueindex(3));
    for (int i = 1; i <= k; i++) {
        int t = lua_type(L, i); if (t == LUA_TSTRING) continue;
        if (t == LUA_TNUMBER) { lua_tostring(L, i); continue; }
        if (*name == '?') { lua_pushfstring(L, "bad argument #%d to '?' (string expected, got %s)", i, t == LUA_TNONE ? "nil" : lua_typename(L, t)); return lua_error(L); }      /* a Lua function in the original: no name, no line */
        const char *got = t == LUA_TNONE ? "no value" : luaL_getmetafield(L, i, "__name") == LUA_TSTRING ? lua_tostring(L, -1) : lua_typename(L, t); lua_Debug a; int arg = i;
        if (lua_getstack(L, 0, &a) && lua_getinfo(L, "n", &a) && a.name) {
            if (!strcmp(a.namewhat, "method") && --arg == 0) return luaL_error(L, "calling '%s' on bad self (string expected, got %s)", a.name, got);
            name = a.name;
        }
        return luaL_error(L, "bad argument #%d to '%s' (string expected, got %s)", arg, name, got);
    }
    lua_settop(L, n < 3 ? 3 : n); lua_pushvalue(L, lua_upvalueindex(1)); lua_insert(L, 1); lua_callk(L, lua_gettop(L) - 1, LUA_MULTRET, 0, textfn_done); return lua_gettop(L);
}
static int l_textfn(lua_State *L) { luaL_checktype(L, 1, LUA_TFUNCTION); luaL_checkinteger(L, 2); luaL_checkstring(L, 3); lua_settop(L, 3); lua_pushcclosure(L, textfn_call, 3); return 1; }
void moc_compat_std(lua_State *L) {
    static const luaL_Reg fns[] = {{"trim", l_trim}, {"ltrim", l_ltrim}, {"rtrim", l_rtrim}, {"atrim", l_atrim}, {"split", l_split}, {"from_hex", l_from_hex}, {"to_hex", l_to_hex}, {"mode_str", l_mode_str}, {"str_mode", l_str_mode},
        {"shell_regex", moc_std_regex}, {"part", l_part}, {"luaposix", l_luaposix}, {"textfn", l_textfn}, {NULL, NULL}};
    luaL_setfuncs(L, fns, 0); moc_std_proc(L); moc_std_more(L); moc_std_libs(L); moc_std_posix(L); moc_std_rsa(L); moc_std_plist(L); moc_std_file(L); lua_pushcfunction(L, moc_rs_lua); lua_setfield(L, -2, "root");
}
