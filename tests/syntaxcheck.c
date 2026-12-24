/* moc_check_syntax (iOS/Bridge.c): what POST /check_syntax and /spawn say about a script. Answers of the original, 24 Dec 2026: any length, any bytes, compiled chunks. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "lua.h"
#include "lauxlib.h"
int moc_check_syntax(const char *code, char *out, size_t capacity);
int moc_check_syntax_n(const char *code, size_t n, char *out, size_t capacity);
static int bad;
static void is(const char *code, size_t n, const char *want){
    char out[400]; int rc = moc_check_syntax_n(code, n, out, sizeof out);
    if(want ? !rc || !strstr(out, want) : rc){ bad++; printf("FAIL %.40s (%zu bytes): %d %s, wanted %s\n", code, n, rc, out, want ? want : "no error"); }
}
static int put(lua_State *L, const void *p, size_t n, void *b){ (void)L; luaL_addlstring(b, p, n); return 0; }
int main(void){
    is("return 1", 8, NULL); is("", 0, NULL); is("x = = 1", 7, ":1: unexpected symbol near '='"); is("x='\xff\xfe'", 6, NULL); is("x='a\0b'", 7, NULL); is("x=1 \xe9=2", 7, NULL);
    is("for i=1,2 do\nprint(i)\n", 22, ":3: 'end' expected (to close 'for' at line 1) near <eof>"); is("break", 5, ":1: <break> at line 1 not inside a loop"); is("goto a", 6, ":1: no visible label 'a' for <goto> at line 1");
    char *lines = malloc(12000008); for(size_t i = 0; i < 200000; i++) memcpy(lines + i * 60, "x[#x+1] = {1, 'word', \"abcdefghijklmnop\", y.z(3)} -- line 00\n", 60);
    for(size_t i = 1; i <= 200000; i++) lines[i * 60 - 1] = '\n';
    is(lines, 12000000, NULL); memcpy(lines + 12000000, "x = = 1", 7); is(lines, 12000007, ":200001: unexpected symbol near '='"); free(lines);
    lua_State *L = luaL_newstate(); luaL_loadstring(L, "local a = 1 return a"); luaL_Buffer b; luaL_buffinit(L, &b); lua_State *K = luaL_newstate(); luaL_loadstring(K, "local a = 1 return a"); lua_dump(K, put, &b, 0); luaL_pushresult(&b);
    size_t len; const char *chunk = lua_tolstring(L, -1, &len); is(chunk, len, "precompiled chunk"); is("\033XXT", 4, "precompiled chunk"); lua_close(K); lua_close(L);
    char out[8]; if(!moc_check_syntax(NULL, out, 8) || !moc_check_syntax_n("x", 1, NULL, 0)) bad++;
    puts(bad ? "SYNTAXCHECK FAIL" : "SYNTAXCHECK OK"); return bad != 0;
}
