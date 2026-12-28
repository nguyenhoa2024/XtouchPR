#!/usr/bin/env python3
"""The table of every command: docs/API-MATRIX-20261225.md, docs/api/matrix-*.md, docs/api/untested.txt. Never edited by hand.

  python3 -I scripts/api_matrix.py                                  write the documents from the recorded data in docs/api/
  python3 -I scripts/api_matrix.py check                            compare only (exit 1 when they differ)
  python3 -I scripts/api_matrix.py collect <trace folder> <names file ...>   data of a run of the instrumented engine (tests/apitrace/README.txt) -> docs/api/implementation.tsv, pc-calls.tsv

Data, all plain text:
  original-20260402.tsv, original-20261225.tsv   names of the two originals as a script sees them
  implementation.tsv   which function stands behind each name of XtouchPR (asked in the engine itself) and where its source is
  pc-calls.tsv         calls that TESTS really made on the PC, with their outcome (recorded by the engine, not searched in texts)
  phone-0.49.tsv, phone-checks.tsv, js-missing.txt   what the released build answered on the phone
  notes.tsv            differences, missing parts and rights that are written down in docs/ (with the place)
"""
import collections, glob, os, re, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); API = os.path.join(ROOT, "docs", "api"); DOC = os.path.join(ROOT, "docs", "API-MATRIX-20261225.md")
def path(*a): return os.path.join(ROOT, *a)
def text(p):
    with open(p, encoding="utf-8", errors="replace") as f: return f.read()
def rows(name, n):
    p = os.path.join(API, name)
    if not os.path.exists(p): return []
    out = []
    for l in text(p).split("\n"):
        if l and not l.startswith("# "): a = l.split("\t"); out.append(a + [""] * (n - len(a)))
    return out

# ---------------------------------------------------------------- where a function is written
class Sources:
    def __init__(self):
        self.chunks, self.cache = {}, {}
        for p in glob.glob(path("Lua", "**", "*.lua"), recursive=True): self.chunks.setdefault(os.path.basename(p), os.path.relpath(p, ROOT))
        for p in glob.glob(path("Lua", "**", "*_embed.c"), recursive=True):       # the head of a pack names its files: module=path
            with open(p, encoding="utf-8", errors="replace") as f: head = f.read(60000)
            for m, q in re.findall(r"([\w.\-]+)=([\w./\-]+\.lua)", head): self.chunks["ext/" + m.replace(".", "/") + ".lua"] = q
            for b, m, c in re.findall(r"(B\d+|\{\")(\w[\w.]*)?\", \"=ext/([^\"]+)", head): pass
        self.pre = self.literal("PRELUDE"); self.shared = self.literal("SHARED_LUA")
        self.csrc = {}
        for d in ("Lua", "iOS", "tests", "third_party"):
            for p in glob.glob(path(d, "**", "*.[cmh]"), recursive=True) + glob.glob(path(d, "**", "*.mm"), recursive=True):
                if not p.endswith("_embed.c"): self.csrc.setdefault(os.path.basename(p), []).append(os.path.relpath(p, ROOT))
    def literal(self, name):
        """line of the Lua text inside a C string constant -> line of AutoBridge.c"""
        ls = text(path("iOS", "AutoBridge.c")).split("\n"); out = [0]
        for i, l in enumerate(ls):
            if re.match(r"static const char %s\[\]|static const char \*const %s\b|static const char \*%s\b" % (name, name, name), l):
                line = 1; out.append(i + 1)
                for j in range(i, len(ls)):
                    s = re.sub(r'^[^"]*=', "", ls[j]) if j == i else ls[j]
                    for _ in re.findall(r"\\n", re.sub(r"\\\\", "", s)): line += 1; out.append(j + 1 if s.rstrip().rstrip(";").endswith('\\n"') is False else j + 2)
                    if re.search(r'"\s*;\s*(/\*.*)?$', ls[j]): return out
        return out
    def lua(self, src, line):
        n = int(line)
        if src == "=xtouchpr": return "iOS/AutoBridge.c:%d" % (self.pre[n] if n < len(self.pre) else self.pre[-1])
        if not src.startswith("="): return "iOS/AutoBridge.c:%d" % (self.shared[n] if n < len(self.shared) else self.shared[-1])
        s = src[1:]; p = self.chunks.get(s) or self.chunks.get(os.path.basename(s))
        return "%s:%d" % (p, n) if p else s + ":%d" % n
    def c(self, file, sym):
        k = (file, sym)
        if k not in self.cache:
            self.cache[k] = ""; sym = re.sub(r"\.(isra|constprop|part|cold)\.\d+", "", sym)
            cand = self.csrc.get(file, []) if file else [p for v in self.csrc.values() for p in v if not p.startswith("tests")]
            more = [p for p in self.csrc.get(file, []) for _ in (0,)] and [q for q in (r for v in self.csrc.values() for r in v) if q.endswith(".h") and os.path.dirname(q) in {os.path.dirname(p) for p in cand}] if file else []
            if file and not cand: cand = [p for v in self.csrc.values() for p in v if not p.startswith("tests")]
            rx = re.compile(r"^(?:[A-Za-z_][\w \t*]*[ \t*])?%s[ \t]*\([^;{]*(?:\{|$)" % re.escape(sym), re.M)
            for p in cand + more:
                m = rx.search(text(path(p)))
                if m: self.cache[k] = "%s:%d" % (p, text(path(p))[:m.start()].count("\n") + 1); break
            else:
                for p in (q for v in self.csrc.values() for q in v if q.startswith("third_party/lunix") or q.startswith("third_party/luaposix")) if os.path.basename(file) in ("lunix.c", "std_posix.c") else ():
                    m = rx.search(text(path(p)))
                    if m: self.cache[k] = "%s:%d" % (p, text(path(p))[:m.start()].count("\n") + 1); break
                if cand and not self.cache[k]:                                             # written by a macro: the first line with the name
                    t = text(path(cand[0])); short = sym.split("_", 1)[-1]; m = re.search(r"\b%s\b" % re.escape(sym), t) or re.search(r"\b%s\b" % re.escape(short), t)
                    self.cache[k] = cand[0] + (":%d" % (t[:m.start()].count("\n") + 1) if m else "") if file else ""
        return self.cache[k]
STD = re.compile(r"^C:l(base|str|tab|io|os|math|utf8|co|db|aux)\w*\.c:")
def parts(key):
    """C:file:sym|x|(inner)... -> own (kind, file, name) and the inner keys"""
    depth, cur, out = 0, "", []
    for ch in key:
        if ch == "(": depth += 1
        if ch == ")": depth -= 1
        if ch == "|" and depth == 0: out.append(cur); cur = ""
        else: cur += ch
    out.append(cur); return out[0], [x[1:-1] for x in out[1:] if x.startswith("(")]
def locate(S, key):
    head, inner = parts(key)
    if head.startswith("L:"): m = re.match(r"L:(.*):(\d+)$", head); own = S.lua(m[1], m[2]) if m else ""
    elif head.startswith("C:"): _, f, s = head.split(":", 2); own = S.c(f, s)
    else: own = ""
    deep = []
    for k in inner: a, b = locate(S, k); deep += [x for x in [a] + ([b] if b else []) if x and x != own]
    return own, (sorted(deep, key=lambda x: (not re.search(r"\.[cmh]m?:", x),))[0] if deep else "")

# ---------------------------------------------------------------- collect
NOT_TESTS = re.compile(r"fuzz|soak|stress|gcbench|names\.lua$|apitrace")
def fnv(b):
    h = 1469598103934665603
    for c in b[-400:]: h = ((h ^ c) * 1099511628211) & 0xFFFFFFFFFFFFFFFF
    return "h%016x" % h
CHANGED_BY_RECORDER = ("duplex basic.js", "class inheritance.js")      # two cases of jsnet_stream.lua: "instanceof" of a class that got a Proxy differs, their calls are left out
def collect_js(trace, tests, want, calls):
    """js-*.txt of tests/apitrace/js.inc: test, name, end, place, reason. The place starts with the name of the case; its line is the first one of the test file with that name."""
    lines = {}
    for p in glob.glob(os.path.join(trace, "js-*.txt")):
        for l in text(p).split("\n"):
            a = l.split("\t")
            if len(a) != 5 or a[1] == "#lost" or want.get(("js", "", a[1])) != "function": continue
            test, case = tests.get(a[0]), re.sub(r":\d+(:\d+)?$", "", a[3])
            if not test or NOT_TESTS.search(test) or case in CHANGED_BY_RECORDER: continue
            mark = ""
            if "observed_refjs" in test:      # one source for each question; what the test does around them proves nothing, a question with a deliberate difference does not prove equality
                q = re.match(r"refjs-(equal|differs)-", case)
                if not q: continue
                mark = "" if q[1] == "equal" else "~"
            if (test, case) not in lines:
                t = text(path(test)); n = case[:-3] if case.endswith(".js") else ""; i = min([x for x in (t.find("'%s'" % n), t.find('"%s"' % n)) if x >= 0] or [-1]) if n else -1; lines[test, case] = ":%d" % (t[:i].count("\n") + 1) if i >= 0 else ""
            c = calls["js", "", a[1]]; c[0 if a[2] == "returned" else 2] += 1
            if a[2] == "returned": c[3][mark + test + lines[test, case]] += 1
            elif a[4]: c[4][re.sub(r"/(?:home|tmp)/\S*", "<box>", a[4])] += 1
def collect_web(trace, want, calls):
    """web.txt of tests/webserver/client.py: address, status, code of the answer, line, reason"""
    for l in text(os.path.join(trace, "web.txt")).split("\n"):
        a = l.split("\t")
        if len(a) != 5 or ("web", "", a[0]) not in want: continue
        good = a[1] == "200" and a[2] == "0"; c = calls["web", "", a[0]]; c[0 if good else 1] += 1
        if good: c[3]["tests/webserver/client.py:" + a[3]] += 1
        elif a[4]: c[4][a[4]] += 1
def collect(trace, names):
    S = Sources(); tests = {}
    for p in glob.glob(path("tests", "**", "*.lua"), recursive=True):
        with open(p, "rb") as f: b = f.read()
        tests[fnv(b)] = tests[fnv(b.split(b"\0")[0])] = os.path.relpath(p, ROOT)
    want = {tuple(a[:3]): a[3] for a in rows("original-20261225.tsv", 4)}; known, bykey, base = {}, collections.defaultdict(set), collections.defaultdict(set)
    for p in names:
        for l in text(p).split("\n"):
            a = l.split("\t")
            if len(a) == 6 and not l.startswith("#"):
                k = tuple(a[:3]); v = (a[3], a[4], a[5], os.path.basename(p))
                if k not in known or (known[k][0] != want.get(k) and a[3] == want.get(k)): known[k] = v      # small hosts have stand-ins for libraries they lack
                if a[3] == "function": bykey[a[4]].add(k)
    tails = collections.defaultdict(list)
    for k, v in known.items():
        if v[0] == "function" and k[0] != "object": tails[k[2].split(".")[-1]].append(k)
    lines = collections.Counter(parts(v[1])[0] for v in known.values() if v[0] == "function"); luas = {}
    def registered(k, at):
        """made by a wrapper that serves many names: the line that names it"""
        f = at.rsplit(":", 1)[0]; last = k[2].split(".")[-1]
        for g in [f] + sorted(q for q in glob.glob(path(f.rsplit(".", 1)[0].split("_")[0] + "*.lua")) if q.endswith(".lua")):
            g = os.path.relpath(g, ROOT) if os.path.isabs(g) else g
            if not g.endswith(".lua"): continue
            if g not in luas: luas[g] = text(path(g)).split("\n")
            for rx in (r"""['"](?:[\w.]+[.:])?%s['"]""", r"""[.\s,{]%s\s*(?:,[^=]*)?=[^=]""", r"\b%s\b"):
                for n, l in enumerate(luas[g], 1):
                    if re.search(rx % re.escape(last), l.split("--")[0]): return g + ":%d" % n
        return at
    alias = {}
    for p in names:                                                  # the same function object under several names
        ids = collections.defaultdict(list)
        for l in text(p).split("\n"):
            a = l.split("\t")
            if len(a) == 6 and a[3] == "function" and a[5]: ids[a[5]].append(tuple(a[:3]))
        for v in ids.values():
            v.sort(key=lambda k: (k[0] != "global", len(k[1]) + len(k[2]), k))
            for k in v[1:]: alias.setdefault(k, v[0])
    for k, v in bykey.items(): base[parts(k)[0]] |= v
    calls = collections.defaultdict(lambda: [0, 0, 0, collections.Counter(), collections.Counter()]); native = collections.defaultdict(collections.Counter); lost = collections.Counter(); objs = {}
    for p in glob.glob(os.path.join(trace, "*.tsv")):
        ls = text(p).split("\n"); prog = ls[0].split("\t")[-1]
        for l in ls[1:]:
            a = l.split("\t")
            if len(a) != 9: continue
            fn, site, tag, frm, via, n, out, ref, why = a; n, out, ref = int(n), int(out), int(ref)
            if not tag:
                if fn.startswith("C:") and not STD.match(fn) and frm.startswith("L:"): native[frm][parts(fn)[0]] += n
                continue
            if via and not re.search(r"pcall|guarded", via): continue
            test = tests.get(tag) or "tests/" + prog + " (C)"
            if NOT_TESTS.search(test) or NOT_TESTS.search(prog): continue
            where = test + (":" + frm.lstrip("S:") if test.endswith(".lua") and frm.startswith(":") else "")
            ks = bykey.get(fn) or set(); kind, _, rest = site.partition(" "); name, _, obj = rest.partition("@")
            if kind == "method" and obj:
                k = ("object", obj, name); objs.setdefault(k, fn)
                if k not in ks: ks = set(ks) | {k}
            if not ks:
                b = base.get(parts(fn)[0]) or set(); c = {k for k in b if name and k[2].split(".")[-1] == name}; ks = c or (b if len(b) == 1 else set())
            if not ks and name and re.match("L:=|C:", fn): fam = lambda key: re.split(r"[_.]", parts(key)[0].rsplit(":", 1)[0])[0]; ks = {k for k in tails.get(name, ()) if fam(known[k][1]) == fam(fn)}      # the same name in the same family of files: held values changed the key, or a forwarder of the lazy part
            if not ks and kind == "global" and ("global", "", name) in known and not re.match(r"L:(:|\[|S:|return |local )", fn): ks = {("global", "", name)}      # a forwarder that gave its place to the real function
            if not ks: lost[(fn[:90], site)] += n; continue
            for k in ks:
                c = calls[k]; c[0] += out - ref; c[1] += ref; c[2] += n - out
                if out > ref: c[3][where] += 1
                if why: c[4][re.sub(r"/home/.*?(?=/(?:home|ft|spd|names2|new|observed-noexec|khong)(?:/|\b)|$)", "<box>", why)] += 1      # no folder of the machine that ran the tests
    collect_js(trace, tests, want, calls); collect_web(trace, want, calls)
    with open(os.path.join(API, "implementation.tsv"), "w", encoding="utf-8") as f:
        f.write("# Names of XtouchPR asked one by one in the engine on the PC (tests/apitrace/names.lua). GENERATED by scripts/api_matrix.py collect\n# group\tmodule or object\tname\ttype\tdefined at\tdoes its work at\tsame function as\n")
        for k in sorted(set(known) | set(objs)):
            t, key = (known[k][0], known[k][1]) if k in known else ("function", objs[k]); own = deep = ""
            if t == "function":
                own, deep = locate(S, key)
                if lines[parts(key)[0]] > 3 and own:
                    r = registered(k, own if own.endswith(tuple("0123456789")) and ".lua:" in own else deep if ".lua:" in deep else "Lua/compat/" + os.path.basename(own))
                    if r != own and ":" in r: own, deep = r, deep if re.search(r"\.[cmh]:", deep) else own
                if not deep and key.startswith("L:"):
                    for q, _ in native[parts(key)[0]].most_common(6):
                        d = locate(S, q)[0]
                        if d and not d.startswith("tests/"): deep = d; break
            a = alias.get(k); f.write("\t".join([*k, t, own, deep, show(a) if a else ""]) + "\n")
    with open(os.path.join(API, "pc-calls.tsv"), "w", encoding="utf-8") as f:
        f.write("# Calls made by test scripts on the PC, recorded inside the engine: answered, refused (nil or false with a reason), ended with an error; test lines; first reason. GENERATED by scripts/api_matrix.py collect\n")
        for k in sorted(calls):
            c = calls[k]; files = collections.OrderedDict()
            for w, _ in sorted(c[3].items(), key=lambda x: (x[0].startswith("~"), "observed" not in x[0], x[0])): files.setdefault(w.rsplit(":", 1)[0] if ".lua:" in w else w, w)
            f.write("\t".join([*k, *(str(min(x, 9999)) for x in c[:3]), str(len(files)), "; ".join(list(files.values())[:4]), (c[4].most_common(1) or [("",)])[0][0]]) + "\n")
    print("names", len(known), "functions called by tests", len(calls), "calls without a name:", *(x for x in lost.most_common(100000) if re.match("L:=|C:", x[0][0]) and x[0][1].split(" ")[0] in ("field", "method", "global")), sep="\n  ")

# ---------------------------------------------------------------- the phone checks: which names they call
def lua_code(s):
    """the text without comments, strings emptied"""
    out, i = [], 0; rx = re.compile(r"--\[(=*)\[|--|\[(=*)\[|[\"']")
    while True:
        m = rx.search(s, i)
        if not m: out.append(s[i:]); return "".join(out)
        out.append(s[i:m.start()]); t = m[0]
        if t in "\"'":
            j = m.end()
            while j < len(s) and s[j] not in (t, "\n"): j += 2 if s[j] == "\\" else 1
            body = s[m.end():j]; out.append('"' + (body if re.fullmatch(r"[\w.\-]+", body) else "") + '"'); i = j + 1
        elif t == "--": j = s.find("\n", i := m.end()); i = len(s) if j < 0 else j
        else: q = "]" + (m[1] if t.startswith("--") else m[2] or "") + "]"; j = s.find(q, m.end()); i = len(s) if j < 0 else j + len(q); out.append("" if t.startswith("--") else '""')
def called_in(src, names, methods):
    """names called in a script: name(...), or handed over as an argument (pcall(name, ...), check('x', test, name)); never type(name) or a condition"""
    s = lua_code(src); mods = {}; got = {}
    for v, m in re.findall(r"\b(\w+)\s*=\s*(?:assert\s*\(\s*)?require\s*\(?\s*\"([\w.\-]+)\"", s): mods[v] = m
    for m in re.finditer(r"(?<![\w.:])([A-Za-z_]\w*(?:\.\w+)*)\s*(?=([(,){\"]))", s):
        n, after, before = m[1], m[2], s[max(0, m.start() - 12):m.start()].rstrip()
        if after == "(" or after in "{\"" or (before.endswith((",", "(")) and not before.endswith("type(")):
            a, _, b = n.partition("."); k = ("module", mods[a], b) if a in mods and b else ("global", "", n)
            if k not in names and a in mods and b: k = ("global", "", mods[a] + "." + b)
            if k in names: got.setdefault(k, s[:m.start()].count("\n") + 1)
    for m in re.finditer(r":(\w+)\s*[(\"{]", s):
        for k in methods.get(m[1], ()): got.setdefault(k, s[:m.start()].count("\n") + 1)
    return got

# ---------------------------------------------------------------- the table
STATUS = [("SOURCE-ONLY", "có trong mã kiểm thử, chưa có kết quả riêng cho lệnh"), ("FULL-VERIFIED", "chạy đúng trên PC và trên iPhone (0.49), có mốc đối chiếu với bản gốc hoặc tài liệu"), ("TEST-PASS", "đã được bài kiểm gọi và chạy đúng ở nơi ghi trong cột kết quả"),
    ("UNVERIFIED", "bài kiểm chạy đúng, nhưng chưa có mốc đối chiếu nào với bản gốc hay tài liệu công khai, hoặc tài liệu ghi rõ là chưa đối chiếu"), ("MISMATCH", "có và chạy, khác bản gốc ở chỗ đã ghi"),
    ("INCOMPLETE", "có và chạy, còn một phần chưa làm"), ("SOURCE-READY", "bài kiểm mới chỉ gọi với đối số sai (kiểm câu lỗi), chưa có lượt gọi đúng"), ("DEVICE-TEST-PENDING", "trên PC chỉ trả lời “không có iOS”; cần chạy trên máy và chưa có bài kiểm trên máy"),
    ("ENTITLEMENT-PENDING", "mã đã có, chờ quyền Apple"), ("TEST-SKIP", "có mã, chưa bài kiểm nào gọi tới"), ("PLATFORM-UNSUPPORTED", "iOS không cho làm"), ("TEST-FAIL", "bài kiểm thất bại"), ("MISSING", "bản gốc mới có, XtouchPR không có")]
GROUPS = {"global": "Biến toàn cục", "module": "Mô-đun qua require", "object": "Phương thức của đối tượng", "js": "Môi trường JavaScript (jscore)", "web": "Điểm gọi qua web"}
def show(k): g, m, n = k; return {"global": n, "module": "require('%s')%s" % (m, "" if n == "(call)" else "." + n), "object": "%s:%s" % (m, n), "js": n, "web": n}[g]
def ns(k): g, m, n = k; return {"global": n.split(".")[0] if "." in n else "(hàm toàn cục)", "module": m.split(".")[0] if m.split(".")[0] in ("posix", "copas", "mqtt", "websocket", "path", "socket", "lyaml", "ssl", "cURL", "yolo") else m, "object": m, "js": "js", "web": "web"}[g]
def generate():
    old = {tuple(a[:3]): a[3] for a in rows("original-20260402.tsv", 4)}; new = {tuple(a[:3]): a[3] for a in rows("original-20261225.tsv", 4)}; phone = {tuple(a[:3]): a[3] for a in rows("phone-0.49.tsv", 4)}
    impl = {tuple(a[:3]): a[3:] for a in rows("implementation.tsv", 7)}; calls = {tuple(a[:3]): a[3:] for a in rows("pc-calls.tsv", 9)}; notes = rows("notes.tsv", 6); public = {a[0] for a in rows("public-docs.txt", 1)}; jsmiss = {a[1]: a[0] for a in rows("js-missing.txt", 2)}
    results = {a[0]: a[1:] for a in rows("phone-checks.tsv", 6)}; const = {tuple(a[:3]): a[3] for a in rows("constants.tsv", 4)}
    names = set(old) | set(new) | {k for k in set(impl) | set(phone) if k[0] in ("global", "module", "object")}; ours = set(impl) | {k for k in phone if k[0] != "js"}
    methods = collections.defaultdict(list)
    for k in names:
        if k[0] == "object": methods[k[2]].append(k)
    methods = {n: v for n, v in methods.items() if len(v) == 1}             # a method name that several objects have proves nothing in a text
    onphone = {}
    for p in sorted(glob.glob(path("tests", "device", "*_check.lua"))):
        s = os.path.basename(p)[:-4].replace("_check", "")
        if s in results:
            for k, line in called_in(text(p), names, methods).items(): onphone.setdefault(k, ("tests/device/%s_check.lua:%d" % (s, line), results[s]))
    asked = replays(); observed = "".join(text(path("docs", d)) for d in ("ORIGINAL-20261225.md", "COMPAT-STD.md", "HANDBOOK-PARITY.md")); words = set(re.findall(r"[A-Za-z_][\w.:]*", observed))
    def note(k, what):
        for a in notes:
            if a[0] == k[0] and re.fullmatch(a[1], k[1]) and re.fullmatch(a[2], k[2]) and a[3] == what: return a
    kind = lambda k: new[k] if k in new else old[k] if old.get(k, "?") != "?" else impl.get(k, [phone.get(k)])[0]; funcs = [k for k in names if kind(k) == "function"]
    funcs += [k for k in names if k[0] == "web"]; table = {}
    js_src, web_src = js_index(), web_index()
    for k in funcs:
        tag = "NEW" if k in new and k not in old and k[0] in ("global", "module", "object") else "REMOVED" if k in old and k not in new else ""
        if note(k, "CHANGED"): tag = (tag + " CHANGED").strip()
        i = impl.get(k, ["", "", "", ""]); c = calls.get(k); src = i[1] + (" → " + i[2] if i[2] else ""); test = res = lack = ""; st = ""; has = k in ours
        ap = note(k, "APPLE-SOURCE")
        if ap and not has: has, src, st = True, ap[5], "DEVICE-TEST-PENDING"      # objects only the phone's own services give
        mo = note(k, "MODEL-SOURCE")
        if mo and not has: has, src, st = True, mo[5], "TEST-SKIP"      # objects made only with a model file nobody here has
        r = note(k, "RIGHT"); right = r[4] if r else ""
        if k[0] == "js":
            has = k[2] not in jsmiss or jsmiss[k[2]] == "DIFF"; f = js_src.get(k[2].split(".")[-1].split(" ")[-1]); src = "Lua/compat/jsnode, Lua/compat/ffi_js*.c"
            if c and int(c[0]) and c[4].startswith("~"): test, res, st, lack = c[4].replace("~", ""), "PC đạt, có phần khác", "UNVERIFIED", "mọi câu hỏi có gọi tên này đều có phần cố ý khác bản gốc; lý do ghi sau dấu ~ trong tệp kiểm"
            elif c and int(c[0]): test, res = c[4].replace("~", ""), "PC đạt (%s bài)" % c[3]; st = "TEST-PASS" if any("observed" in x and x[0] != "~" for x in c[4].split("; ")) or note(k, "REFERENCE") else "UNVERIFIED"; lack = "" if st == "TEST-PASS" else "cần mốc đối chiếu: bài kiểm so với tài liệu Node.js/WHATWG, chưa so với bản gốc"
            elif c: test, res, st = "chỉ gọi sai đối số", "PC: " + (c[5] or "chỉ kiểm lỗi"), "SOURCE-READY"
            elif f: test, res, st = f, "đọc mã bài kiểm", "SOURCE-ONLY"
            else: st = "TEST-SKIP"
        elif k[0] == "web" and c:
            has = k in ours or bool(web_src.get(k[2], ("", ""))[0]); src = web_src.get(k[2], ("", ""))[0]
            if int(c[0]): test, res, st = c[4], "PC đạt (%s bài)" % c[3], "TEST-PASS"      # the reference is the public OpenAPI documentation: the names come from there
            else: test, res, st = web_src[k[2]][1], "PC: từ chối: " + c[5], "SOURCE-READY"
        elif k[0] == "web": has = k in ours or bool(web_src.get(k[2], ("", ""))[0]); src, test = web_src.get(k[2], ("", "")); st = "SOURCE-ONLY" if test else "TEST-SKIP"; res = "đọc mã bài kiểm" if test else ""
        else:
            ph = onphone.get(k); good = bool(c and int(c[0])); only = note(k, "ERROR-ONLY") if c and not good else None      # the original only ever refuses, or the call does not come back: being called is all there is to see
            if only: good = True; c = c[:4] + [c[4] or only[5], c[5]]
            if c: test = c[4] or "chỉ gọi sai đối số hoặc bị từ chối"; res = "PC đạt: " + only[4] if only else "PC đạt (%s bài)" % c[3] if good else "PC: " + ("từ chối: " + c[5] if c[5] else "chỉ kiểm lỗi")
            wait = bool(ph) and not ph[1][0].isdigit()      # a suite written but not run yet ("chờ"): shown, never counted as passed
            if wait: test = (test + "; " if test else "") + ph[0]; res = (res + "; " if res else "") + "iPhone: chưa chạy"; ph = None
            if ph: test = (test + "; " if test else "") + ph[0]; res = (res + "; " if res else "") + "bộ kiểm iPhone %s" % ("đạt" if ph[1][1] == "0" else "bộ này có %s lỗi" % ph[1][1])
            mod = any(re.match(r"third_party/|Lua/l\w+\.c|Lua/lpeg", x) for x in i[1:3])
            full = show(k)
            name = k[1] + "." + k[2] if k[0] == "module" else full
            compared = name in asked
            if k[0] == "object":
                compared = k in methods.get(k[2], ()) and ":" + k[2] in asked
            ref = full in public or name in words or compared or mod or bool(note(k, "REFERENCE"))
            # Phone results cover a suite. Source matches cannot identify skipped calls.
            if good: st = "TEST-PASS" if ref else "UNVERIFIED"
            elif ph: st = "SOURCE-ONLY"
            elif wait: st = "DEVICE-TEST-PENDING"
            elif c and re.search(r"trên iOS|hệ thống|reboot3|PhotoKit|ONNX Runtime|không tự nâng|từ chối$|entitlement|the system|XtouchPR (?:không|has)|Wi-Fi:", c[5]): st = "DEVICE-TEST-PENDING"
            elif c: st = "SOURCE-READY"
            else: st = "DEVICE-TEST-PENDING" if ap else "TEST-SKIP"
        if k in new or k in old:
            for w in ("PLATFORM-UNSUPPORTED", "ENTITLEMENT-PENDING", "MISMATCH", "INCOMPLETE", "UNVERIFIED"):
                a = note(k, w)
                if a: lack = a[4] + (" (" + a[5] + ")" if a[5] else ""); st = w if w in ("MISMATCH", "INCOMPLETE") or st not in ("TEST-SKIP",) else st; break
        if not has:
            if k not in new: continue
            a = note(k, "MISSING"); st, lack, src = "MISSING", (a[4] + (" (" + a[5] + ")" if a[5] else "")) if a else "chưa có", ""
        elif st == "SOURCE-ONLY": lack = lack or "cần kết quả riêng cho lệnh"
        elif st == "UNVERIFIED": lack = lack or "cần mốc đối chiếu"
        elif st == "TEST-SKIP": lack = lack or "chưa có bài kiểm gọi tới"
        elif st in ("DEVICE-TEST-PENDING", "SOURCE-READY"): lack = lack or ("cần bài kiểm trên máy" if st[0] == "D" else "cần bài kiểm gọi đúng")
        table[k] = [("có" if k in old else "chưa ghi" if k[0] in ("js", "web") else "—"), ("có" if k in new else "—") + (" " + tag if tag else ""), "có" if has else "—", src, test, res, right or "không", st, lack, i[3]]
    return table, names, old, new, impl, const, results, phone
def replays():
    """names whose answers a replay test compares: whole dotted names, and :methods, of the lines "expression => answer" of the files that name the build that answered. The recorder cannot tell which file such a line
    is of, the lines are loaded from texts. "=> ?" is run but not compared"""
    out = set()
    for t in glob.glob(path("tests", "**", "*.lua"), recursive=True):
        s = text(t)
        if re.search(r"1\.3\.8-\d+ answered", s[:600]):
            for l in s.split("\n"):
                e, m, want = l.partition(" => ")
                if not m or want.strip() in ("", "?"): continue
                code = re.sub(r'"[^"]*"', '""', lua_code(e)).strip()
                if re.search(r"\b(if|and|or|function|while|for)\b", code): continue
                out.update(re.findall(r"(?<![\w.:])[A-Za-z_]\w*(?:\.\w+)*(?=\s*\()", code))
                out.update(re.findall(r"(?<=[\w)\]]):[A-Za-z_]\w*(?=\s*\()", code))
                out.update(re.findall(r"\bpcall\(\s*([A-Za-z_][\w.]*)\s*[,)]", code))
    return out


def js_index():
    out = {}
    for p in sorted(glob.glob(path("tests", "compat", "js*.lua")) + glob.glob(path("tests", "compat", "observed_js*.lua")) + glob.glob(path("tests", "compat", "matrix_js*.lua")) + glob.glob(path("tests", "ffi", "*js*.lua"))):
        for n, l in enumerate(text(p).split("\n"), 1):
            for w in re.findall(r"(?:\.|\b)([A-Za-z_]\w*)\s*\(", l) + (re.findall(r"\['(\w+)',", l) if "var steps" in l else []): out.setdefault(w, os.path.relpath(p, ROOT) + ":%d" % n)
    return out
def web_index():
    out = {}; impl = collections.OrderedDict(); tests = {}
    for p in sorted(glob.glob(path("iOS", "*.swift"))):
        for n, l in enumerate(text(p).split("\n"), 1):
            for w in re.findall(r'"(/[\w\-/]+)"', l):
                if "case " in l or os.path.basename(p).startswith("Web") or "==" in l: impl.setdefault(w, os.path.relpath(p, ROOT) + ":%d" % n)
    for p in sorted(glob.glob(path("tests", "webserver", "*.py")) + glob.glob(path("tests", "webapi", "*"))):
        for n, l in enumerate(text(p).split("\n"), 1):
            for w in re.findall(r'["\'](/[\w\-/]+)', l): tests.setdefault(w, os.path.relpath(p, ROOT) + ":%d" % n)
    for a in rows("original-20261225.tsv", 4):
        if a[0] == "web": w = a[2].split(" ")[-1]; out[a[2]] = (impl.get(w, ""), tests.get(w, "")) if "/" in w else ("iOS/NetCore.swift:%d" % (text(path("iOS", "NetCore.swift"))[:text(path("iOS", "NetCore.swift")).index("UDP 46953")].count("\n") + 1), "tests/netcore/main.swift")
    return out
def write(name, s, check, bad):
    p = os.path.join(ROOT, name)
    if check: bad += [name] if not os.path.exists(p) or text(p) != s else []; return
    with open(p, "w", encoding="utf-8") as f: f.write(s)
def main():
    check = "check" in sys.argv[1:]; bad = []; table, names, old, new, impl, const, results, phone = generate(); cell = lambda s: str(s).replace("|", "\\|").replace("\n", " ")
    target = {k: v for k, v in table.items() if k in new}; mine = {k: v for k, v in table.items() if k not in new and k not in old}; gone = {k: v for k, v in table.items() if k in old and k not in new}
    counts = {g: collections.Counter(v[7] for k, v in target.items() if k[0] == g) for g in GROUPS}; every = collections.Counter(v[7] for v in target.values()); T = len(target)
    head = "<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->\n"; o = [head + "# Bảng đối chiếu từng lệnh — bản gốc 1.3.8-20261225 và XtouchPR", ""]
    o += ["Sinh bằng `scripts/api_matrix.py` từ dữ liệu trong `docs/api/`: danh sách tên lấy từ chính hai bản gốc và từ engine của ta, bằng chứng kiểm là **lượt gọi thật** ghi trong lúc chạy bài kiểm trên PC (engine gắn bộ ghi, `tests/apitrace/`), không phải tìm chữ. Riêng nhóm JavaScript và web, cột bài kiểm lấy từ mã của bài kiểm.",
          "“iPhone đạt” là bộ kiểm `tests/device/*` của bản 0.49 (53) ngày 2026-12-28; những gì sửa sau bản đó mới chạy trên PC.", "", "## Số đếm", "", "Mẫu số: **%d lệnh gọi được của bản gốc mới** (hàm, phương thức, điểm gọi web). Tên cũ và tên riêng của XtouchPR đếm riêng bên dưới." % T, "",
          "| Trạng thái | " + " | ".join(GROUPS.values()) + " | Tổng / %d | Nghĩa |" % T, "|---|" + "---:|" * (len(GROUPS) + 1) + "---|"]
    for s, why in STATUS: o.append("| %s | " % s + " | ".join(str(counts[g][s]) for g in GROUPS) + " | %d | %s |" % (every[s], why))
    o.append("| **Tổng** | " + " | ".join(str(sum(counts[g].values())) for g in GROUPS) + " | %d | |" % T)
    asked = [k for k in target if k[0] in ("global", "module", "object")]; tr = lambda f: sum(1 for k in asked if f(target[k]))
    distinct = len({target[k][9] or show(k) for k in asked}); cf = [k for k in names if k in new and k not in table]
    o += ["", "| Số | Đếm được | Mẫu số |", "|---|---:|---:|", "| Tên gọi được trong script (toàn cục, mô-đun, đối tượng) | %d | %d |" % (len(asked), T), "| — trong đó số hàm khác nhau (một hàm có thể mang nhiều tên) | %d | %d |" % (distinct, len(asked)),
          "| — có trong XtouchPR | %d | %d |" % (tr(lambda v: v[2] == "có"), len(asked)), "| SOURCE-ONLY của nhóm JavaScript và web: đọc mã bài kiểm, không ghi lượt gọi | %d | %d |" % (sum(1 for k, v in target.items() if k[0] in ("js", "web") and v[7] == "SOURCE-ONLY"), every["SOURCE-ONLY"]), "| — được bài kiểm trên PC gọi và trả kết quả | %d | %d |" % (tr(lambda v: "PC đạt" in v[5]), len(asked)), "| — có trong mã bài kiểm iPhone | %d | %d |" % (tr(lambda v: "iPhone" in v[5]), len(asked)),
          "| Mới so với bản gốc cũ (NEW) | %d | %d |" % (tr(lambda v: "NEW" in v[1]), len(asked)), "| Đổi hành vi so với bản gốc cũ, có ghi trong tài liệu (CHANGED) | %d | %d |" % (tr(lambda v: "CHANGED" in v[1]), len(asked)),
          "| Bản gốc mới đã bỏ (REMOVED) | %d | %d |" % (len(gone), len([k for k in old if k in table])), "| Cần quyền Apple | %d | %d |" % (tr(lambda v: v[6] != "không"), len(asked)), "| Tên riêng của XtouchPR (bản gốc không có) | %d | %d |" % (len(mine), len(mine)),
          "| Hằng số, bảng và biến của bản gốc mới | %d | %d |" % (len(cf), len(cf)), "| — có trong XtouchPR | %d | %d |" % (sum(1 for k in cf if k in impl or k in phone), len(cf)), "| — số có giá trị trùng bản gốc, đọc trên cùng một máy | %d | %d |" % (sum(1 for v in const.values() if v == "same"), len(const)), ""]
    o += ["Bộ kiểm trên iPhone:", "", "| Bộ | Đạt | Lỗi | Bỏ qua | Bản | Máy |", "|---|---:|---:|---:|---|---|"] + ["| %s | %s |" % (k, " | ".join(v[:5])) for k, v in sorted(results.items())] + [""]
    for s, title in (("MISSING", "Còn thiếu"), ("INCOMPLETE", "Chưa đủ"), ("MISMATCH", "Khác bản gốc"), ("TEST-FAIL", "Bài kiểm thất bại"), ("ENTITLEMENT-PENDING", "Chờ quyền Apple"), ("PLATFORM-UNSUPPORTED", "iOS không cho làm"), ("DEVICE-TEST-PENDING", "Chỉ thử được trên máy, chưa có bài kiểm trên máy"), ("SOURCE-READY", "Mới kiểm câu lỗi"), ("UNVERIFIED", "Chưa có mốc đối chiếu"), ("TEST-SKIP", "Chưa có bài kiểm nào gọi")):
        ks = sorted(k for k in target if target[k][7] == s); o += ["## %s: %s (%d / %d)" % (s, title, len(ks), T), ""]
        if s in ("UNVERIFIED", "TEST-SKIP", "DEVICE-TEST-PENDING", "SOURCE-READY"):
            by = collections.OrderedDict()
            for k in ks: by.setdefault((k[0], ns(k)), []).append(show(k))
            o += ["- **%s** (%d): %s" % (n if g != "object" else "đối tượng " + n, len(v), ", ".join("`%s`" % x for x in v)) for (g, n), v in by.items()] + [""]
        else: o += ["| Lệnh | Còn thiếu gì | Mã nguồn |", "|---|---|---|"] + ["| `%s` | %s | %s |" % (cell(show(k)), cell(target[k][8]), cell(target[k][3])) for k in ks] + [""] if ks else ["Không có.", ""]
    files = collections.OrderedDict((g, sorted(k for k in table if k[0] == g)) for g in GROUPS); o += ["## Bảng đầy đủ", ""]
    for g, ks in files.items():
        name = "docs/api/matrix-%s.md" % g; o.append("- [%s](api/matrix-%s.md): %d dòng" % (GROUPS[g], g, len(ks))); t = [head + "# " + GROUPS[g], "", "Giải thích cột và số đếm: [../API-MATRIX-20261225.md](../API-MATRIX-20261225.md). “= x”: cùng một hàm với x.", ""]; last = None
        for k in sorted(ks, key=lambda k: (ns(k), show(k))):
            if ns(k) != last: last = ns(k); t += ["", "## " + last, "", "| API | Gốc cũ | Gốc mới | XtouchPR | Mã nguồn | Bài kiểm | Kết quả | Quyền Apple | Trạng thái | Còn thiếu |", "|---|---|---|---|---|---|---|---|---|---|"]
            v = table[k]; t.append("| `%s`%s | %s |" % (cell(show(k)), " = `%s`" % cell(v[9]) if v[9] else "", " | ".join(cell(x) for x in v[:7] + [v[7] if k in new else v[7] + (" (chỉ gốc cũ)" if k in old else " (riêng XtouchPR)"), v[8]])))
        write(name, "\n".join(t) + "\n", check, bad)
    t = [head + "# Hằng số, bảng, biến của bản gốc mới", "", "| Nhóm | Số tên | Có trong XtouchPR | Số đã so giá trị | Trùng |", "|---|---:|---:|---:|---:|"]; by = collections.defaultdict(list)
    for k in cf: by[(k[0], ns(k))].append(k)
    for n, ks in sorted(by.items()): t.append("| %s %s | %d | %d | %d | %d |" % (GROUPS[n[0]], n[1], len(ks), sum(1 for k in ks if k in impl or k in phone or (k[0] == "js" and k[2] not in jsm())), sum(1 for k in ks if k in const), sum(1 for k in ks if const.get(k) == "same")))
    miss = sorted(k for k in cf if not (k in impl or k in phone or (k[0] == "js" and k[2] not in jsm()))); t += ["", "Không có trong XtouchPR (%d): %s" % (len(miss), ", ".join("`%s`" % show(k) for k in miss)), "", "Khác giá trị: " + (", ".join("`%s`" % show(k) for k, v in sorted(const.items()) if v != "same") or "không có")]
    write("docs/api/matrix-constants.md", "\n".join(t) + "\n", check, bad); o.append("- [Hằng số, bảng, biến](api/matrix-constants.md): %d tên" % len(cf))
    write("docs/API-MATRIX-20261225.md", "\n".join(o) + "\n", check, bad); un = sorted(show(k) for k in table if table[k][7] == "TEST-SKIP" and k in new)
    write("docs/api/untested.txt", "# Commands of the newest original that no test calls. GENERATED by scripts/api_matrix.py\n" + "\n".join(un) + "\n", check, bad)
    done = ("TEST-PASS", "FULL-VERIFIED"); write("docs/api/open.tsv", "# Commands of the newest original that are not TEST-PASS or FULL-VERIFIED: status, name, source, what is missing. GENERATED by scripts/api_matrix.py\n" + "".join("\t".join((v[7], show(k), v[3], v[8])) + "\n" for k, v in sorted(target.items(), key=lambda x: (x[1][7], x[0])) if v[7] not in done), check, bad)
    if check: print("DIFFERENT: " + ", ".join(bad) if bad else "API MATRIX OK"); sys.exit(bool(bad))
    print(T, dict(every)); print({g: dict(c) for g, c in counts.items()})
_jsm = None
def jsm():
    global _jsm
    if _jsm is None: _jsm = {a[1] for a in rows("js-missing.txt", 2) if a[0] == "MISSING"}
    return _jsm
if __name__ == "__main__":
    if sys.argv[1:2] == ["collect"]: collect(sys.argv[2], sys.argv[3:])
    else: main()
