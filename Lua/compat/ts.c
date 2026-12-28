/* Natives of ts.lua: the `pos` and `color` objects and the color similarity of the original. See compat.h.
   Names, operators, messages and numbers follow what the original answered to the calls in tests/compat/ts_objects.lua. */
#include "compat.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define POS_MT "pos{method}"
#define COLOR_MT "color{method}"
typedef struct { int x, y, c; } Pos;
typedef struct { int c; } Color;
static const char CALLBACKS = 0;                                          /* registry key: {pixel, pixels, methods} */

/* 0..100. Fitted on 912 answers of the original without a miss (one, two and three channels, all distances). */
static int similarity(int a, int b){
    double p = 1;
    for(int shift = 0; shift < 24; shift += 8) p *= (255 - abs(((a >> shift) & 255) - ((b >> shift) & 255))) / 255.0;
    int s = (int)floor(98.84 * p + 1.995);
    return s < 3 ? 0 : s > 100 ? 100 : s;
}
static int l_similarity(lua_State *L){ lua_pushinteger(L, similarity((int)luaL_checkinteger(L, 1), (int)luaL_checkinteger(L, 2))); return 1; }

/* Positions and packed colors are kept without a sign. */
static int magnitude(lua_Integer v){ unsigned u = (unsigned)v; return (int)((u & 0x80000000u ? 0u - u : u) & 0x7fffffffu); }

/* Lua 5.4 names a metamethod "add" where 5.3 says "__add": scripts see the 5.3 text. */
static int bad(lua_State *L, int i, const char *fn, const char *why){ return luaL_error(L, "bad argument #%d to '%s' (%s)", i, fn, why); }
static const char *type_of(lua_State *L, int i){
    if(luaL_getmetafield(L, i, "__name") == LUA_TSTRING) return lua_tostring(L, -1);
    return luaL_typename(L, i);
}
static lua_Integer meta_int(lua_State *L, int i, const char *fn){
    int ok; lua_Integer v = lua_tointegerx(L, i, &ok); if(ok) return v;
    if(lua_isnumber(L, i)) return bad(L, i, fn, "number has no integer representation");
    return bad(L, i, fn, lua_pushfstring(L, "number expected, got %s", type_of(L, i)));
}
static Pos *check_pos(lua_State *L, int i){ Pos *p = luaL_testudata(L, i, POS_MT); if(!p) luaL_argerror(L, i, "pos expected"); return p; }
static Pos *meta_pos(lua_State *L, int i, const char *fn){ Pos *p = luaL_testudata(L, i, POS_MT); if(!p) bad(L, i, fn, "pos expected"); return p; }
static void push_pos(lua_State *L, int x, int y, int c){ Pos *p = lua_newuserdatauv(L, sizeof *p, 0); *p = (Pos){x, y, c}; luaL_setmetatable(L, POS_MT); }
static void push_color(lua_State *L, int c){ Color *p = lua_newuserdatauv(L, sizeof *p, 0); p->c = c; luaL_setmetatable(L, COLOR_MT); }

static void callback(lua_State *L, int n){ lua_rawgetp(L, LUA_REGISTRYINDEX, &CALLBACKS); lua_rawgeti(L, -1, n); lua_remove(L, -2); }
static int pixel(lua_State *L, int x, int y){
    callback(L, 1); lua_pushinteger(L, x); lua_pushinteger(L, y); lua_call(L, 2, 1);
    int c = (int)lua_tointeger(L, -1); lua_pop(L, 1); return c;
}

/* ---------- pos ---------- */
/* The new object is on the stack while the arguments are read, so a missing one is reported as userdata. */
static int l_pos_new(lua_State *L){
    Pos *p = lua_newuserdatauv(L, sizeof *p, 0); int top = lua_gettop(L);
    p->x = magnitude(luaL_checkinteger(L, 1)); p->y = magnitude(luaL_checkinteger(L, 2)); p->c = magnitude(luaL_checkinteger(L, 3));
    lua_settop(L, top); luaL_setmetatable(L, POS_MT); return 1;
}
static int l_pos_call(lua_State *L){
    lua_settop(L, 4); if(lua_isnil(L, 4)){ lua_pushinteger(L, 0); lua_replace(L, 4); }
    int v[3]; for(int i = 0; i < 3; i++) v[i] = magnitude(meta_int(L, i + 2, "pos"));
    push_pos(L, v[0], v[1], v[2]); return 1;
}
static int l_pos_is(lua_State *L){ lua_pushboolean(L, luaL_testudata(L, 1, POS_MT) != NULL); return 1; }
static int l_pos_unpack(lua_State *L){ Pos *p = check_pos(L, 1); lua_pushinteger(L, p->x); lua_pushinteger(L, p->y); lua_pushinteger(L, p->c); return 3; }
/* Counter-clockwise from the right, as on paper: y grows downwards on the screen. PI as rounded by the original (90 comes out as 89.999999999708). */
#define PI10 3.1415926536
static double angle(const Pos *a, const Pos *b){ return atan2((double)a->y - b->y, (double)b->x - a->x) * 180 / PI10; }
static double distance(const Pos *a, const Pos *b){ return hypot((double)a->x - b->x, (double)a->y - b->y); }
static int l_pos_angle(lua_State *L){ Pos *a = check_pos(L, 1), *b = check_pos(L, 2); lua_pushnumber(L, angle(a, b)); return 1; }
static int l_pos_distance(lua_State *L){ Pos *a = check_pos(L, 1), *b = check_pos(L, 2); lua_pushnumber(L, distance(a, b)); return 1; }
static int whole(double v){ return v != v ? 0 : v > 2147483647.0 ? 2147483647 : v < -2147483647.0 ? -2147483647 : (int)v; }
static int l_pos_polar(lua_State *L){
    double a = luaL_checknumber(L, 2) * PI10 / 180, r = luaL_checknumber(L, 3); Pos *p = check_pos(L, 1);    /* the numbers are read first */
    push_pos(L, abs(whole(p->x + r * cos(a))), abs(whole(p->y - r * sin(a))), p->c); return 1;
}
static int l_pos_compare(lua_State *L){                                    /* the pixel under the point with the given color, or with its own */
    if(!luaL_testudata(L, 1, POS_MT)) luaL_checkinteger(L, 1);             /* the original asks for a number here */
    Pos *p = check_pos(L, 1); int c = lua_isnoneornil(L, 2) ? p->c : (int)luaL_checkinteger(L, 2);
    lua_pushinteger(L, similarity(pixel(L, p->x, p->y), c)); return 1;
}
static int l_pos_index(lua_State *L){
    Pos *p = meta_pos(L, 1, "__index"); const char *k = lua_type(L, 2) == LUA_TSTRING ? lua_tostring(L, 2) : "";
    if(k[0] && !k[1]) switch(k[0]){
        case 'x': lua_pushinteger(L, p->x); return 1;
        case 'y': lua_pushinteger(L, p->y); return 1;
        case 'c': lua_pushinteger(L, p->c); return 1;
        case 'r': lua_pushinteger(L, (p->c >> 16) & 255); return 1;
        case 'g': lua_pushinteger(L, (p->c >> 8) & 255); return 1;
        case 'b': lua_pushinteger(L, p->c & 255); return 1;
        default: break;
    }
    if(k[0]){ callback(L, 3); lua_pushvalue(L, 2); if(lua_rawget(L, -2) != LUA_TNIL) return 1; }
    return bad(L, 2, "__index", "x/y/r/g/b/c expected");
}
static int set_channel(int color, char k, lua_Integer v){ int s = k == 'r' ? 16 : k == 'g' ? 8 : 0; return (color & ~(255 << s)) | (int)(v & 255) << s; }
static int l_pos_newindex(lua_State *L){
    Pos *p = meta_pos(L, 1, "__newindex"); const char *k = lua_type(L, 2) == LUA_TSTRING ? lua_tostring(L, 2) : "";
    if(!k[0] || k[1] || !strchr("xyrgbc", k[0])) return bad(L, 2, "__newindex", "x/y/r/g/b/c expected");
    int v = magnitude(meta_int(L, 3, "__newindex"));
    if(k[0] == 'x') p->x = v; else if(k[0] == 'y') p->y = v; else if(k[0] == 'c') p->c = v; else p->c = set_channel(p->c, k[0], v);
    return 0;
}
static int l_pos_tostring(lua_State *L){ Pos *p = check_pos(L, 1); char s[80]; snprintf(s, sizeof s, "pos (%d, %d, 0x%06x)", p->x, p->y, (unsigned)p->c); lua_pushstring(L, s); return 1; }
/* a + b: mean similarity of the points with the screen; a number counts as a similarity already known. */
static int l_pos_add(lua_State *L){
    Pos *a = luaL_testudata(L, 1, POS_MT), *b = luaL_testudata(L, 2, POS_MT); lua_Integer sum;
    if(a && b){
        callback(L, 2); lua_pushinteger(L, a->x); lua_pushinteger(L, a->y); lua_pushinteger(L, b->x); lua_pushinteger(L, b->y); lua_call(L, 4, 2);
        sum = similarity((int)lua_tointeger(L, -2), a->c) + similarity((int)lua_tointeger(L, -1), b->c);
    } else {
        lua_Integer n = a && lua_isnil(L, 2) ? 0 : meta_int(L, a ? 2 : 1, "__add"); Pos *p = a ? a : b;
        sum = (lua_Integer)((lua_Unsigned)n + (lua_Unsigned)similarity(pixel(L, p->x, p->y), p->c));
    }
    lua_pushinteger(L, sum / 2); return 1;
}
static int l_pos_mod(lua_State *L){                                        /* p % n: n points to the right */
    Pos *p = meta_pos(L, 1, "__mod"); int ok; double n = lua_tonumberx(L, 2, &ok);
    if(!ok) return bad(L, 2, "__mod", lua_pushfstring(L, "number expected, got %s", type_of(L, 2)));
    push_pos(L, n > 0 ? whole(p->x + n) : p->x, p->y, p->c); return 1;
}
static int l_pos_pow(lua_State *L){ Pos *a = meta_pos(L, 1, "__pow"), *b = meta_pos(L, 2, "__pow"); lua_pushnumber(L, angle(a, b)); return 1; }
static int l_pos_concat(lua_State *L){ Pos *a = meta_pos(L, 1, "__concat"), *b = meta_pos(L, 2, "__concat"); lua_pushnumber(L, distance(a, b)); return 1; }
static int l_pos_lt(lua_State *L){ meta_pos(L, 1, "__lt"); meta_pos(L, 2, "__lt"); lua_pushboolean(L, 0); return 1; }      /* always false in the original */
static int l_pos_le(lua_State *L){ meta_pos(L, 1, "__le"); meta_pos(L, 2, "__le"); lua_pushboolean(L, 1); return 1; }      /* Lua 5.3: not (b < a) */
static int l_pos_len(lua_State *L){
    Pos *p = check_pos(L, 1); lua_createtable(L, 3, 3); const int v[3] = {p->x, p->y, p->c};
    for(int i = 0; i < 3; i++){ lua_pushinteger(L, v[i]); lua_pushvalue(L, -1); lua_rawseti(L, -3, i + 1); lua_setfield(L, -2, &"x\0y\0c"[i * 2]); }
    return 1;
}

/* ---------- color ---------- */
static int l_color_new(lua_State *L){
    int n = lua_gettop(L); if(n == 0){ push_color(L, 0); return 1; }
    Color *p = lua_newuserdatauv(L, sizeof *p, 0);
    if(n == 1) p->c = magnitude(luaL_checkinteger(L, 1)) & 0xffffff;
    else { int c = 0; for(int i = 1; i <= 3; i++) c = c << 8 | (magnitude(luaL_checkinteger(L, i)) & 255); p->c = c; }
    lua_settop(L, n + 1); luaL_setmetatable(L, COLOR_MT); return 1;
}
static int l_color_call(lua_State *L){
    int n = lua_gettop(L) - 1, c = 0;
    if(n == 1) c = magnitude(meta_int(L, 2, "color")) & 0xffffff;
    else if(n > 1){ lua_settop(L, 4); for(int i = 2; i <= 4; i++) c = c << 8 | (magnitude(meta_int(L, i, "color")) & 255); }
    push_color(L, c); return 1;
}
static int l_color_is(lua_State *L){ lua_pushboolean(L, luaL_testudata(L, 1, COLOR_MT) != NULL); return 1; }
static Color *check_color(lua_State *L, int i){ return luaL_checkudata(L, i, COLOR_MT); }
static int l_color_index(lua_State *L){
    Color *p = check_color(L, 1); const char *k = lua_type(L, 2) == LUA_TSTRING ? lua_tostring(L, 2) : "";
    if(k[0] && !k[1]) switch(k[0]){
        case 'c': lua_pushinteger(L, p->c); return 1;
        case 'r': lua_pushinteger(L, (p->c >> 16) & 255); return 1;
        case 'g': lua_pushinteger(L, (p->c >> 8) & 255); return 1;
        case 'b': lua_pushinteger(L, p->c & 255); return 1;
        case 'x': { char s[16]; snprintf(s, sizeof s, "%06x", (unsigned)p->c); lua_pushstring(L, s); return 1; }
        default: break;
    }
    return bad(L, 2, "__index", "r/g/b/c/x expected");
}
static int l_color_newindex(lua_State *L){
    Color *p = check_color(L, 1); const char *k = lua_type(L, 2) == LUA_TSTRING ? lua_tostring(L, 2) : "";
    if(!k[0] || k[1] || !strchr("rgbcx", k[0])) return bad(L, 2, "__newindex", "r/g/b/c/x expected");
    if(k[0] == 'x'){                                                       /* hexadecimal text, also when given as a number */
        const char *s = lua_tostring(L, 3); if(!s) return bad(L, 3, "__newindex", lua_pushfstring(L, "string expected, got %s", type_of(L, 3)));
        p->c = (int)(strtoull(s, NULL, 16) & 0xffffff); return 0;
    }
    lua_Integer v = meta_int(L, 3, "__newindex");
    p->c = k[0] == 'c' ? magnitude(v) & 0xffffff : set_channel(p->c, k[0], v); return 0;
}
static int l_color_tostring(lua_State *L){
    int c = check_color(L, 1)->c; char s[64]; snprintf(s, sizeof s, "color (0x%06x)(0x%02x, 0x%02x, 0x%02x)", (unsigned)c, (c >> 16) & 255u, (c >> 8) & 255u, c & 255u); lua_pushstring(L, s); return 1;
}
static int l_color_value(lua_State *L){ lua_pushinteger(L, check_color(L, 1)->c); return 1; }
static int l_color_unm(lua_State *L){ lua_pushinteger(L, 0u - (unsigned)check_color(L, 1)->c); return 1; }
static int l_color_bnot(lua_State *L){ lua_pushinteger(L, ~(unsigned)check_color(L, 1)->c); return 1; }
static int l_color_eq(lua_State *L){ lua_pushboolean(L, check_color(L, 1)->c == check_color(L, 2)->c); return 1; }
/* The left operand has to be a color; upvalues: metamethod name, operator. */
static int l_color_arith(lua_State *L){
    const char *fn = lua_tostring(L, lua_upvalueindex(1)); int op = (int)lua_tointeger(L, lua_upvalueindex(2));
    Color *a = luaL_testudata(L, 1, COLOR_MT), *b = luaL_testudata(L, 2, COLOR_MT);
    if(!a) return bad(L, 1, fn, lua_pushfstring(L, COLOR_MT " expected, got %s", type_of(L, 1)));
    lua_Integer x = a->c, y = b ? b->c : meta_int(L, 2, fn), r = 0;
    switch(op){
        case '+': r = (lua_Integer)((lua_Unsigned)x + (lua_Unsigned)y); break;
        case '-': r = (lua_Integer)((lua_Unsigned)x - (lua_Unsigned)y); break;
        case '*': r = (lua_Integer)((lua_Unsigned)x * (lua_Unsigned)y); break;
        case '/': r = y ? x / y : 0; break;
        case '^': { double v = pow((double)x, (double)y); r = v >= 9223372036854775808.0 ? LUA_MAXINTEGER : v != v ? 0 : (lua_Integer)v; break; }
        case '&': r = x & y; break;
        case '|': r = x | y; break;
        case '~': r = x ^ y; break;
        case '<': case '>': if(op == '>') y = y == LUA_MININTEGER ? LUA_MAXINTEGER : -y;
            r = y <= -64 || y >= 64 ? 0 : y >= 0 ? (lua_Integer)((lua_Unsigned)x << y) : (lua_Integer)((lua_Unsigned)x >> -y); break;
        default: break;
    }
    lua_pushinteger(L, r); return 1;
}

static void class_mt(lua_State *L, const char *name, lua_CFunction call){          /* t (top): t.__index = t, callable */
    lua_pushvalue(L, -1); lua_setfield(L, -2, "__index");
    lua_createtable(L, 0, 3); lua_pushvalue(L, -1); lua_setfield(L, -2, "__index");
    lua_pushstring(L, name); lua_setfield(L, -2, "__name"); lua_pushcfunction(L, call); lua_setfield(L, -2, "__call");
    lua_setmetatable(L, -2);
}
/* objects(color, pixel, pixels) -> pos, methods: `methods` is what objects answer to; ts.lua adds the functions written in Lua. */
static int l_objects(lua_State *L){
    static const luaL_Reg pos_mt[] = {{"__index", l_pos_index}, {"__newindex", l_pos_newindex}, {"__tostring", l_pos_tostring}, {"__add", l_pos_add}, {"__mod", l_pos_mod}, {"__pow", l_pos_pow},
        {"__concat", l_pos_concat}, {"__lt", l_pos_lt}, {"__le", l_pos_le}, {"__len", l_pos_len}, {NULL, NULL}};
    static const luaL_Reg pos_fns[] = {{"new", l_pos_new}, {"is", l_pos_is}, {NULL, NULL}};
    static const luaL_Reg shared[] = {{"unpack", l_pos_unpack}, {"angle_between", l_pos_angle}, {"angleBetween", l_pos_angle}, {"distance_between", l_pos_distance}, {"distanceBetween", l_pos_distance},
        {"polar_projection", l_pos_polar}, {"polarProjection", l_pos_polar}, {"cmp_color", l_pos_compare}, {"cmpColor", l_pos_compare}, {"compare_color", l_pos_compare}, {NULL, NULL}};
    static const luaL_Reg color_mt[] = {{"__index", l_color_index}, {"__newindex", l_color_newindex}, {"__tostring", l_color_tostring}, {"__len", l_color_value}, {"__call", l_color_value}, {"__unm", l_color_unm},
        {"__bnot", l_color_bnot}, {"__eq", l_color_eq}, {NULL, NULL}};
    static const struct { const char *name; int op; } ops[] = {{"__add", '+'}, {"__sub", '-'}, {"__mul", '*'}, {"__div", '/'}, {"__idiv", '/'}, {"__pow", '^'}, {"__band", '&'}, {"__bor", '|'}, {"__bxor", '~'},
        {"__shl", '<'}, {"__shr", '>'}};
    luaL_checktype(L, 1, LUA_TTABLE); lua_settop(L, 3);
    lua_createtable(L, 0, 28); luaL_setfuncs(L, pos_fns, 0); luaL_setfuncs(L, shared, 0);           /* 4: pos */
    lua_createtable(L, 0, 16); luaL_setfuncs(L, shared, 0);                                        /* 5: methods */
    if(luaL_newmetatable(L, POS_MT)) luaL_setfuncs(L, pos_mt, 0);
    lua_pop(L, 1);
    if(luaL_newmetatable(L, COLOR_MT)){
        luaL_setfuncs(L, color_mt, 0);
        for(size_t i = 0; i < sizeof ops / sizeof *ops; i++){ lua_pushstring(L, ops[i].name); lua_pushinteger(L, ops[i].op); lua_pushcclosure(L, l_color_arith, 2); lua_setfield(L, -2, ops[i].name); }
    }
    lua_pop(L, 1);
    lua_createtable(L, 3, 0); lua_pushvalue(L, 2); lua_rawseti(L, -2, 1); lua_pushvalue(L, 3); lua_rawseti(L, -2, 2); lua_pushvalue(L, 5); lua_rawseti(L, -2, 3);
    lua_rawsetp(L, LUA_REGISTRYINDEX, &CALLBACKS);
    lua_pushvalue(L, 4); class_mt(L, "poscall{class}", l_pos_call); lua_pop(L, 1);
    lua_pushvalue(L, 1);
    lua_pushcfunction(L, l_color_new); lua_setfield(L, -2, "new"); lua_pushcfunction(L, l_color_is); lua_setfield(L, -2, "is");
    class_mt(L, "colorcall{class}", l_color_call); lua_pop(L, 1);
    return 2;
}

/* ---------- finger watch (iOS/CompatTouchWatch.c) ---------- */
extern int moc_touch_watch(int on) __attribute__((weak));                                  /* 0 = listening / stopped */
extern int moc_touch_next(double *x, double *y) __attribute__((weak));                     /* 1 = a finger went down at x, y (0..1 of the upright screen) */
static int l_touch_watch(lua_State *L){
    int on = lua_toboolean(L, 1); if(!moc_touch_watch || !moc_touch_next){ lua_pushboolean(L, 0); return 1; }
    lua_pushboolean(L, moc_touch_watch(on) == 0); return 1;
}
static int l_touch_next(lua_State *L){
    double x, y; if(!moc_touch_next || !moc_touch_next(&x, &y)) return 0;
    lua_pushnumber(L, x); lua_pushnumber(L, y); return 2;
}
void moc_compat_ts_leave(lua_State *L){ (void)L; if(moc_touch_watch) moc_touch_watch(0); }

/* direct(f) -> f behind a C function: `return pos:click('x')` keeps the calling line in front of an error, as with the functions of the original (a C function never takes the place of its caller). */
static int direct_done(lua_State *L, int status, lua_KContext x){ (void)status; (void)x; return lua_gettop(L); }
static int l_direct_call(lua_State *L){ lua_pushvalue(L, lua_upvalueindex(1)); lua_insert(L, 1); lua_callk(L, lua_gettop(L) - 1, LUA_MULTRET, 0, direct_done); return lua_gettop(L); }
static int l_direct(lua_State *L){ luaL_checktype(L, 1, LUA_TFUNCTION); lua_settop(L, 1); lua_pushcclosure(L, l_direct_call, 1); return 1; }

extern int moc_load_compat_ts_body(lua_State *L);
static int l_body(lua_State *L){ if(moc_load_compat_ts_body(L)) return lua_error(L); return 1; }
static const luaL_Reg FNS[] = {{"body", l_body}, {"objects", l_objects}, {"similarity", l_similarity}, {"touch_watch", l_touch_watch}, {"touch_next", l_touch_next}, {"direct", l_direct}, {NULL, NULL}};
void moc_compat_ts(lua_State *L) { luaL_setfuncs(L, FNS, 0); }
