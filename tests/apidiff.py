#!/usr/bin/env python3
# Trích mọi `ns.func(` trong 141 script gốc, diff với tập đã hiện thực (C luaL_Reg + PRELUDE).
import re, sys, os, glob

REF = ".ai/mktouch/extracted"
AB = "iOS/AutoBridge.c"
NS = ("screen image cv color file string table json plist crypto base64 zip sys "
      "device app thread timer dialog clipboard http utils touch key pasteboard "
      "proc keyboard pasteboard screen").split()
NS = sorted(set(NS))

# 1) call sites trong script gốc
calls = {}
for f in glob.glob(os.path.join(REF, "**", "*.lua"), recursive=True):
    try:
        t = open(f, encoding="utf-8", errors="replace").read()
    except Exception:
        continue
    for m in re.finditer(r'\b([a-z][a-z0-9_]*)\.([a-z][a-z0-9_]*)\s*[\(({]', t):
        ns, fn = m.group(1), m.group(2)
        if ns in NS:
            calls.setdefault(ns, {}).setdefault(fn, 0)
            calls[ns][fn] += 1
    # cũng bắt ns.func không theo sau ( (gán, truyền)
    for m in re.finditer(r'\b([a-z][a-z0-9_]*)\.([a-z][a-z0-9_]*)\b', t):
        ns, fn = m.group(1), m.group(2)
        if ns in NS:
            calls.setdefault(ns, {}).setdefault(fn, 0)

# 2) tập đã hiện thực: C luaL_Reg {"name", ... } + PRELUDE `function ns.x` / `ns.x =` / `ns.x=`
ab = open(AB, encoding="utf-8", errors="replace").read()
impl = {}
# C: tên trong mọi luaL_Reg (không gắn namespace trực tiếp, gom chung)
creg = set(re.findall(r'\{"([a-z][a-z0-9_]*)"\s*,', ab))
# PRELUDE: function ns.x(  /  ns.x = / ns.x=  / "  function ns.x"
for m in re.finditer(r'function\s+([a-z][a-z0-9_]*)\.([a-z][a-z0-9_]*)', ab):
    impl.setdefault(m.group(1), set()).add(m.group(2))
for m in re.finditer(r'\b([a-z][a-z0-9_]*)\.([a-z][a-z0-9_]*)\s*=', ab):
    impl.setdefault(m.group(1), set()).add(m.group(2))

# Lua 5.4 built-in (string/table) — luôn có sẵn, KHÔNG phải gap
LUA_BUILTIN = {
    "string": {"byte","char","dump","find","format","gmatch","gsub","len","lower",
               "match","rep","reverse","sub","upper","pack","unpack","packsize","gfind"},
    "table": {"concat","insert","remove","sort","pack","unpack","move"},
}
# Tạo qua C lua_setfield (detector regex không thấy) — ĐÃ hiện thực
KNOWN_IMPL = {
    "json": {"null","array_mt"},
}

def is_impl(ns, fn):
    if fn in impl.get(ns, set()):
        return True
    if fn in LUA_BUILTIN.get(ns, set()):
        return True
    if fn in KNOWN_IMPL.get(ns, set()):
        return True
    # C function đăng ký chung — nếu tên có trong creg và namespace là một trong các bảng C
    if fn in creg:
        return True
    return False

print("# DIFF: API gốc có call-site THỰC (>0) NHƯNG CHƯA hiện thực (loại Lua built-in + x0-noise)")
any_missing = False
total_impl = 0
total_missing = 0
for ns in sorted(calls):
    impl_fns = sorted(fn for fn in calls[ns] if is_impl(ns, fn) and calls[ns][fn] > 0)
    missing = sorted(fn for fn in calls[ns] if not is_impl(ns, fn) and calls[ns][fn] > 0)
    total_impl += len(impl_fns)
    total_missing += len(missing)
    if missing:
        any_missing = True
        print(f"\n## {ns}  (thiếu {len(missing)} / đã có {len(impl_fns)})")
        for fn in missing:
            print(f"  - {ns}.{fn}  (call-site x{calls[ns][fn]})")
print(f"\n# TỔNG: API gốc có call-site thực ĐÃ hiện thực = {total_impl} · CÒN THIẾU = {total_missing}")
if not any_missing:
    print("  (không còn — mọi ns.func gốc có call-site thực đều đã hiện thực/built-in/C-reg)")
