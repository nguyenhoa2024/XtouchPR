// Runs one Lua file with the standard libraries only: tests/engine_cleanup.lua.
#include <stdio.h>
#include "lauxlib.h"
#include "lualib.h"
int main(int n,char**v){lua_State *L=luaL_newstate();luaL_Reg libs[]={{"_G",luaopen_base},{"io",luaopen_io},{"os",luaopen_os},{"table",luaopen_table},{"math",luaopen_math},{"string",luaopen_string},{"debug",luaopen_debug},{NULL,NULL}};for(luaL_Reg*p=libs;p->name;p++){luaL_requiref(L,p->name,p->func,1);lua_pop(L,1);}int e=luaL_dofile(L,v[1]);if(e)puts(lua_tostring(L,-1));lua_close(L);return e;}
