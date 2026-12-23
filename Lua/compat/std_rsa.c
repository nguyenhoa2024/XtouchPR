/* base^exp mod n for minirsa (Montgomery multiplication, 32-bit limbs, up to 8192 bits). Key reading and padding are in std_extra.lua. */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "lua.h"
#include "lauxlib.h"
#include "compat/std.h"
#define LIMBS 256
static void load(uint32_t *w, int k, const unsigned char *s, size_t n) { memset(w, 0, (size_t)k * 4); for (size_t i = 0; i < n; i++) w[i / 4] |= (uint32_t)s[n - 1 - i] << (8 * (i % 4)); }
static int less(const uint32_t *a, const uint32_t *b, int k) { while (k--) if (a[k] != b[k]) return a[k] < b[k]; return 0; }
static uint32_t sub(uint32_t *a, const uint32_t *b, int k) { uint64_t c = 0; for (int i = 0; i < k; i++) { uint64_t t = (uint64_t)a[i] - b[i] - c; a[i] = (uint32_t)t; c = t >> 63; } return (uint32_t)c; }
static void mont(uint32_t *r, const uint32_t *a, const uint32_t *b, const uint32_t *n, uint32_t inv, int k) {
    uint32_t t[LIMBS + 2]; memset(t, 0, (size_t)(k + 2) * 4);
    for (int i = 0; i < k; i++) {
        uint64_t c = 0; for (int j = 0; j < k; j++) { c += (uint64_t)a[j] * b[i] + t[j]; t[j] = (uint32_t)c; c >>= 32; }
        c += t[k]; t[k] = (uint32_t)c; t[k + 1] = (uint32_t)(c >> 32);
        uint32_t m = t[0] * inv; c = (uint64_t)m * n[0] + t[0]; c >>= 32;
        for (int j = 1; j < k; j++) { c += (uint64_t)m * n[j] + t[j]; t[j - 1] = (uint32_t)c; c >>= 32; }
        c += t[k]; t[k - 1] = (uint32_t)c; t[k] = t[k + 1] + (uint32_t)(c >> 32);
    }
    if (t[k] || !less(t, n, k)) sub(t, n, k);
    memcpy(r, t, (size_t)k * 4);
}
/* rsa_power(base, exponent, modulus) -> string as long as the modulus | nil, message. Big-endian. */
static int l_power(lua_State *L) {
    size_t bn, en, mn; const unsigned char *b = (const unsigned char *)luaL_checklstring(L, 1, &bn), *e = (const unsigned char *)luaL_checklstring(L, 2, &en), *m = (const unsigned char *)luaL_checklstring(L, 3, &mn);
    while (mn && !*m) { m++; mn--; } while (bn && !*b) { b++; bn--; } while (en && !*e) { e++; en--; }
    if (mn < 8 || mn > LIMBS * 4 || !(m[mn - 1] & 1) || bn > mn || en > mn + 8) { lua_pushnil(L); lua_pushliteral(L, "invalid key or data too large for key size"); return 2; }
    int k = (int)((mn + 3) / 4); uint32_t n[LIMBS], x[LIMBS], acc[LIMBS], one[LIMBS];
    load(n, k, m, mn); load(x, k, b, bn);
    if (!less(x, n, k)) { lua_pushnil(L); lua_pushliteral(L, "data too large for key size"); return 2; }
    uint32_t inv = 1; for (int i = 0; i < 5; i++) inv *= 2 - n[0] * inv; inv = 0u - inv;
    memset(acc, 0, sizeof acc); acc[0] = 1;                   /* acc = 2^(32k) mod n, then 2^(64k) mod n */
    uint32_t rr[LIMBS]; memcpy(rr, acc, sizeof rr);
    for (int i = 0; i < 64 * k; i++) { uint32_t top = rr[k - 1] >> 31; for (int j = k - 1; j > 0; j--) rr[j] = rr[j] << 1 | rr[j - 1] >> 31; rr[0] <<= 1; if (top || !less(rr, n, k)) sub(rr, n, k); if (i == 32 * k - 1) memcpy(acc, rr, sizeof acc); }
    mont(x, x, rr, n, inv, k); memset(one, 0, sizeof one); one[0] = 1;
    for (size_t i = 0; i < en; i++) { if (!(i & 15)) moc_lua_poll(L); for (int bit = 7; bit >= 0; bit--) { mont(acc, acc, acc, n, inv, k); uint32_t t[LIMBS]; mont(t, acc, x, n, inv, k); uint32_t mask = 0u - ((uint32_t)(e[i] >> bit) & 1); for (int j = 0; j < k; j++) acc[j] = (t[j] & mask) | (acc[j] & ~mask); } }      /* the same work for every bit of the exponent */
    mont(acc, acc, one, n, inv, k);
    luaL_Buffer o; unsigned char *w = (unsigned char *)luaL_buffinitsize(L, &o, mn);
    for (size_t i = 0; i < mn; i++) w[mn - 1 - i] = (unsigned char)(acc[i / 4] >> (8 * (i % 4)));
    luaL_pushresultsize(&o, mn); return 1;
}
void moc_std_rsa(lua_State *L) { lua_pushcfunction(L, l_power); lua_setfield(L, -2, "rsa_power"); }
