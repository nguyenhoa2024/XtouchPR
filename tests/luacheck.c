/* Kiểm cú pháp các script Lua (device/*.lua) trên Linux: chỉ load (compile), không chạy. */
#include <stdio.h>
#include "lua.h"
#include "lauxlib.h"

int main(int argc, char **argv) {
    int bad = 0;
    for (int i = 1; i < argc; i++) {
        lua_State *L = luaL_newstate();
        if (luaL_loadfile(L, argv[i]) != LUA_OK) {
            printf("SYNTAX FAIL %s: %s\n", argv[i], lua_tostring(L, -1));
            bad = 1;
        } else {
            printf("syntax ok %s\n", argv[i]);
        }
        lua_close(L);
    }
    return bad;
}
