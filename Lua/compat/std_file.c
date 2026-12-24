#ifndef _DEFAULT_SOURCE
#define _DEFAULT_SOURCE
#endif
/* Files for std.lua: what file.* asks the system, in as few calls as possible (a path costs an app in its sandbox twice what it costs the original), and lines of a text. */
#include <errno.h>
#include <string.h>
#include "compat.h"
#include "compat/std.h"
#include "mocpath.h"

/* file_state(path) -> 'file', size | 'directory' | another kind of lfs.attributes, size | nil, the message of lfs.attributes */
static int l_state(lua_State *L) {
    const char *p = luaL_checkstring(L, 1); struct stat s;
    if (stat(p, &s)) { lua_pushnil(L); lua_pushfstring(L, "cannot obtain information from file '%s': %s", p, strerror(errno)); return 2; }
    mode_t m = s.st_mode; lua_pushstring(L, S_ISREG(m) ? "file" : S_ISDIR(m) ? "directory" : S_ISLNK(m) ? "link" : S_ISSOCK(m) ? "socket" : S_ISFIFO(m) ? "named pipe" : S_ISCHR(m) ? "char device" : S_ISBLK(m) ? "block device" : "other");
    if (S_ISDIR(m)) return 1;
    lua_pushinteger(L, (lua_Integer)s.st_size); return 2;
}
/* text_lines(text [, true]) -> its lines | their number. A mark of UTF-8 at the beginning is dropped, a CR before a line break too; an empty text has none; after a last line break there is one more. */
static int l_lines(lua_State *L) {
    size_t n; const char *s = luaL_checklstring(L, 1, &n), *q; if (n >= 3 && !memcmp(s, "\xEF\xBB\xBF", 3)) { s += 3; n -= 3; }
    const char *e = s + n; lua_Integer k = 0; int count = lua_toboolean(L, 2); if (!count) lua_newtable(L);
    if (n) for (;;) {
        q = memchr(s, '\n', (size_t)(e - s)); k++;
        if (!count) { const char *z = q ? q : e; if (q && z > s && z[-1] == '\r') z--; lua_pushlstring(L, s, (size_t)(z - s)); lua_rawseti(L, -2, k); }
        if (!q) break;
        s = q + 1;
    }
    if (count) lua_pushinteger(L, k);
    return 1;
}
void moc_std_file(lua_State *L) { static const luaL_Reg f[] = {{"file_state", l_state}, {"text_lines", l_lines}, {NULL, NULL}}; luaL_setfuncs(L, f, 0); }
