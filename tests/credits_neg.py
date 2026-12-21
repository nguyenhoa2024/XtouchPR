# tests/credits_neg.py — fixture âm cho tests/credits_sync.py (R24-02/R24-03): chép 3 nguồn ghi công vào thư mục tạm,
# làm hỏng từng kiểu một, chạy credits_sync và đòi FAIL (exit 1) kèm đúng thông báo. Bản chép nguyên vẹn phải PASS.
# Dùng: python3 -I tests/credits_neg.py <root>   -> in "CREDITS-NEG OK (N ca)" hoặc FAIL + exit 1.
import os, shutil, subprocess, sys, tempfile

root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else ".")
checker = os.path.join(root, "tests/credits_sync.py")
SB, LC, WP = "sbom/app-sbom.cdx.json", "iOS/LibraryCredits.swift", "iOS/WebControlPage.swift"
LUA_LI = "<li>Lua 5.4.7 — MIT</li>"
LUA_SEC = 'Section("Lua 5.4.7")'

def sub(path, old, new):
    def f(d):
        p = os.path.join(d, path)
        s = open(p, encoding="utf-8").read()
        assert s.count(old) == 1, (path, old)
        open(p, "w", encoding="utf-8").write(s.replace(old, new))
    return f

def sbom_dup(d):
    import json
    p = os.path.join(d, SB)
    j = json.load(open(p, encoding="utf-8"))
    lua = [c for c in j["components"] if c["name"].lower() == "lua"]
    assert len(lua) == 1
    j["components"].append(dict(lua[0], version="5.3.0"))
    json.dump(j, open(p, "w", encoding="utf-8"))

CASES = [
    # (tên, sửa, chuỗi phải có trong đầu ra)
    ("li có thuộc tính, thư viện lạ", sub(WP, LUA_LI, LUA_LI + '\n    <li class="credit">ExtraLibrary 1.0 — MIT</li>'),
     "KHÔNG có trong SBOM: extralibrary"),
    ("li sai khuôn", sub(WP, LUA_LI, LUA_LI + "\n    <li>ExtraLibrary</li>"), "mục Giới thiệu sai khuôn: ExtraLibrary"),
    ("LI chữ hoa", sub(WP, LUA_LI, LUA_LI + "\n    <LI>ExtraLibrary 1.0 — MIT</LI>"), "KHÔNG có trong SBOM: extralibrary"),
    ("li lồng thẻ", sub(WP, LUA_LI, LUA_LI + "\n    <li><b>ExtraLibrary</b> 1.0 — MIT</li>"), "KHÔNG có trong SBOM: extralibrary"),
    ("li trùng tên trước mục đúng", sub(WP, LUA_LI, "<li>Lua 5.3.0 — Apache-2.0</li>\n    " + LUA_LI), "trang Web Control: trùng tên Lua"),
    ("li sai phiên bản", sub(WP, LUA_LI, "<li>Lua 5.4.6 — MIT</li>"), "trang Web Control sai lua"),
    ("li sai giấy phép", sub(WP, LUA_LI, "<li>Lua 5.4.7 — BSD</li>"), "trang Web Control sai lua"),
    ("thiếu li", sub(WP, LUA_LI, ""), "trang Web Control thiếu lua"),
    ("hai ul aboutLibs", sub(WP, '<ul id="aboutLibs">', '<ul id="aboutLibs"></ul>\n  <ul id="aboutLibs">'), "cần đúng một"),
    # R25-12: <li> không đóng bị <li> sau thay thế -> mục dở dang vẫn phải được kiểm
    ("li không đóng, li sau", sub(WP, LUA_LI, "<li>ExtraLibrary\n    " + LUA_LI), "mục Giới thiệu sai khuôn: ExtraLibrary"),
    ("li không đóng, cuối danh sách", sub(WP, "<li>OpenCV 4.10.0", "<li>ExtraLibrary 1.0 — MIT\n    <li>OpenCV 4.10.0"), "KHÔNG có trong SBOM: extralibrary"),
    ("li cuối không đóng trước </ul>", sub(WP, "chỉ trong bản dựng có nhúng OpenCV)</li>", "chỉ trong bản dựng có nhúng OpenCV)</li>\n    <li>ExtraLibrary 1.0 — MIT"),
     "KHÔNG có trong SBOM: extralibrary"),
    ("danh sách lồng trong li", sub(WP, LUA_LI, "<li>Lua 5.4.7 — MIT<ul><li>ExtraLibrary 1.0 — MIT</li></ul></li>"),
     "danh sách lồng <ul> trong aboutLibs"),
    ("ul aboutLibs lồng", sub(WP, LUA_LI, LUA_LI + '\n    <li><ul id="aboutLibs"><li>ExtraLibrary 1.0 — MIT</li></ul></li>'),
     "cần đúng một"),
    ("id aboutLibs trên thẻ khác", sub(WP, '<p class="muted">Toàn văn giấy phép', '<div id="aboutLibs"></div><p class="muted">Toàn văn giấy phép'),
     "cần đúng một"),
    ("aboutLibs không đóng", sub(WP, "  </ul>\n  <p class=\"muted\">Toàn văn giấy phép", "  <p class=\"muted\">Toàn văn giấy phép"),
     "chưa đóng tới cuối tệp"),
    ("chữ ngoài li", sub(WP, LUA_LI, LUA_LI + "\n    ExtraLibrary 1.0 — MIT"), "chữ ngoài <li> trong aboutLibs"),
    ("Section( có khoảng trắng", sub(LC, LUA_SEC, 'Section( "ExtraLibrary 1.0" ) { Text("") }\n            ' + LUA_SEC),
     "có Section không đọc được"),
    ("Section header:", sub(LC, LUA_SEC, 'Section { Text("") } header: { Text("ExtraLibrary 1.0") }\n            ' + LUA_SEC),
     "có Section không đọc được"),
    ("Section trùng tên", sub(LC, LUA_SEC, 'Section("Lua 5.3.0") { Text("") }\n            ' + LUA_SEC), "LibraryCredits: trùng tên Lua"),
    ("Section thiếu phiên bản", sub(LC, LUA_SEC, 'Section("Lua")'), "Section thiếu tên/phiên bản: Lua"),
    ("Section sai phiên bản", sub(LC, LUA_SEC, 'Section("Lua 5.4.6")'), "LibraryCredits sai phiên bản lua"),
    ("Section thiếu", sub(LC, 'Section("LPeg 1.1.0")', 'Group("LPeg 1.1.0")'), "LibraryCredits thiếu lpeg"),
    ("SBOM trùng tên", sbom_dup, "SBOM: trùng tên lua"),
]

def run(mut):
    d = tempfile.mkdtemp(prefix="credneg")
    try:
        for f in (SB, LC, WP):
            os.makedirs(os.path.join(d, os.path.dirname(f)), exist_ok=True)
            shutil.copy(os.path.join(root, f), os.path.join(d, f))
        if mut:
            mut(d)
        r = subprocess.run([sys.executable, "-I", checker, d], capture_output=True, text=True)
        return r.returncode, r.stdout + r.stderr
    finally:
        shutil.rmtree(d)

bad = 0
rc, out = run(None)
if rc != 0 or "CREDITS OK" not in out:
    print("FAIL: bản chép nguyên vẹn không PASS:\n" + out); bad += 1
for name, mut, want in CASES:
    rc, out = run(mut)
    if rc != 1 or want not in out or "CREDITS OK" in out:
        print("FAIL: %s — rc=%d, cần '%s':\n%s" % (name, rc, want, out)); bad += 1
if bad:
    sys.exit(1)
print("CREDITS-NEG OK (%d ca)" % len(CASES))
