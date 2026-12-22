# Sinh MỘT tệp C nhúng nhiều module thuần Lua (byte, giữ nguyên nội dung) thành bảng tra theo tên — cho Lua/extlibs/extlibs.c. Dùng:
#   python3 -I tests/gen_lua_pack.py <TÊN_BẢNG> "<dòng mô tả nguồn>" <tên module>=<tệp.lua> … > <tệp_embed.c>
import os, sys
table, desc, items = sys.argv[1], sys.argv[2], [a.split("=", 1) for a in sys.argv[3:]]
out = ["/* AUTO-GENERATED (%s). Nhúng vào binary vì require bị sandbox (không nạp đĩa)." % desc,
       "   Sinh lại: python3 -I tests/gen_lua_pack.py %s \"%s\" %s. KHÔNG sửa tay. */" % (table, desc, " ".join("=".join(i) for i in items)),
       '#include "extlibs/extlibs.h"']
files = {}                                    # nhiều tên module cùng một tệp: chỉ nhúng một lần
for name, src in items:
    if src in files: continue
    n = files[src] = len(files)
    data = open(src, "rb").read()
    out += ["static const unsigned char B%d[] = {" % n]
    out += ["  " + ",".join(str(b) for b in data[i:i + 32]) + "," for i in range(0, len(data), 32)]
    out += ["};"]
out += ["const MocLuaModule %s[] = {" % table]
first = {src: name for name, src in reversed(items)}
out += ['  {"%s", "=ext/%s.lua", B%d, sizeof B%d},' % (name, first[src].replace(".", "/"), files[src], files[src]) for name, src in items]
out += ["  {0, 0, 0, 0}", "};", ""]
sys.stdout.write("\n".join(out))
