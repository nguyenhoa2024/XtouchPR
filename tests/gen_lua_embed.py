# Sinh tệp C nhúng một tệp Lua (byte) + hàm luaopen_* nạp nó — dùng cho module thuần Lua phải có sẵn trong binary
# vì require của engine bị sandbox (chỉ package.preload). Dùng:
#   python3 -I tests/gen_lua_embed.py <tệp.lua> <TÊN_MẢNG> <luaopen_tên> "<dòng mô tả nguồn>" [load] > <tệp_embed.c>
import os, sys
src, arr, fn, desc = sys.argv[1:5]
load_only = len(sys.argv) > 5 and sys.argv[5] == "load"   # "load": hàm chỉ NẠP (đẩy hàm chưa gọi) — module cần tham số
data = open(src, "rb").read()
out = ["/* AUTO-GENERATED từ %s (%s). Nhúng vào binary vì require bị sandbox (không nạp đĩa)." % (os.path.basename(src), desc),
       "   Sinh lại: python3 -I tests/gen_lua_embed.py %s %s %s \"%s\"%s. KHÔNG sửa tay. */" % (src, arr, fn, desc, " load" if load_only else ""),
       '#include "lua.h"', '#include "lauxlib.h"', "extern int moc_chunk_load(lua_State *L, const char *source, size_t size, const char *name);   /* Lua/compat/chunk.c */", "static const unsigned char %s[] = {" % arr]
out += ["  " + ",".join(str(b) for b in data[i:i + 20]) + "," for i in range(0, len(data), 20)]
if load_only:
    out += ["};", "int %s(lua_State *L){" % fn,
            '  return moc_chunk_load(L,(const char*)%s,sizeof(%s),"=%s");' % (arr, arr, os.path.basename(src)), "}", ""]
else: out += ["};", "int %s(lua_State *L){" % fn,
        '  if(moc_chunk_load(L,(const char*)%s,sizeof(%s),"@%s")) return lua_error(L);' % (arr, arr, os.path.basename(src)),
        "  lua_call(L,0,1);", "  return 1;", "}", ""]
sys.stdout.write("\n".join(out))
