# tests/credits_sync.py — danh sách thư viện mã nguồn mở phải KHỚP ở 3 nơi: SBOM (sbom/app-sbom.cdx.json),
# màn "Giấy phép thư viện" của app (iOS/LibraryCredits.swift) và mục Giới thiệu của trang Web Control
# (iOS/WebControlPage.swift, <ul id="aboutLibs">). Thành phần có version "system" (thư viện của hệ điều hành) không ghi công.
# R24-02: mọi <li> trong danh sách (kể cả có thuộc tính) và mọi `Section` trong LibraryCredits phải đọc được — mục lạ là
# FAIL, không bị bỏ qua. R24-03: tên trùng (sau chuẩn hoá chữ thường) ở bất kỳ nguồn nào là FAIL.
# Dùng: python3 -I tests/credits_sync.py <root>   -> in "CREDITS OK" hoặc FAIL + exit 1.
import json, os, re, sys
from html.parser import HTMLParser

root = sys.argv[1] if len(sys.argv) > 1 else "."
fails = []

def put(table, src, name, value):
    key = name.lower()
    if key in table:
        fails.append("%s: trùng tên %s (%s và %s)" % (src, name, table[key], value))
    else:
        table[key] = value

sbom = json.load(open(os.path.join(root, "sbom/app-sbom.cdx.json"), encoding="utf-8"))
want = {}
for c in sbom.get("components", []):
    if c.get("version") == "system":
        continue
    lic = [(l.get("license") or {}).get("id") for l in c.get("licenses", [])]
    put(want, "SBOM", c["name"], (c["version"], lic[0] if lic else None))
if not want:
    fails.append("SBOM không có thành phần nào")

# LibraryCredits: Section("Tên phiên-bản") hoặc Section("Tên \(...)") (phiên bản lấy lúc chạy, vd. OpenCV).
credits = open(os.path.join(root, "iOS/LibraryCredits.swift"), encoding="utf-8").read()
have_c = {}
strict = re.findall(r'Section\("([^"]*)"\)', credits)
if len(re.findall(r"\bSection\b", credits)) != len(strict):
    fails.append("LibraryCredits: có Section không đọc được (phải đúng dạng Section(\"Tên phiên-bản\"))")
for title in strict:
    name, _, rest = title.partition(" ")
    if not name or not rest:
        fails.append("LibraryCredits: Section thiếu tên/phiên bản: " + title)
        continue
    put(have_c, "LibraryCredits", name, "dyn" if rest.startswith("\\(") else rest)
if not have_c:
    fails.append("LibraryCredits: không tìm thấy Section nào")

# Trang Web Control: mọi <li> trong <ul id="aboutLibs"> phải dạng "Tên phiên-bản — GIẤY-PHÉP[ ghi chú]".
page = open(os.path.join(root, "iOS/WebControlPage.swift"), encoding="utf-8").read()

# R25-12: đếm id="aboutLibs" ở MỌI thẻ (độc lập với lồng nhau); <li> mới / </ul> tự đóng <li> đang mở (như HTML) — mục
# dở dang vẫn được ghi nhận và kiểm; danh sách lồng (ul/ol) trong aboutLibs, </li> thừa, chữ ngoài <li> và trạng thái
# chưa đóng ở cuối tệp đều là lỗi (không bỏ qua âm thầm).
class Libs(HTMLParser):
    def __init__(self):
        super().__init__()
        self.inside = False; self.found = 0; self.items = []; self.cur = None; self.errs = []
    def flush(self):
        if self.cur is not None:
            self.items.append("".join(self.cur).strip()); self.cur = None
    def handle_starttag(self, tag, attrs):
        if dict(attrs).get("id") == "aboutLibs":
            self.found += 1
            if tag != "ul":
                self.errs.append('id="aboutLibs" phải nằm trên <ul> (thấy <%s>)' % tag)
        if self.inside:
            if tag in ("ul", "ol"):
                self.errs.append("danh sách lồng <%s> trong aboutLibs" % tag)
            elif tag == "li":
                self.flush(); self.cur = []
            elif self.cur is None:
                self.errs.append("thẻ <%s> ngoài <li> trong aboutLibs" % tag)
        elif tag == "ul" and dict(attrs).get("id") == "aboutLibs":
            self.inside = True
    def handle_startendtag(self, tag, attrs):
        self.handle_starttag(tag, attrs)
    def handle_endtag(self, tag):
        if not self.inside:
            return
        if tag == "li":
            if self.cur is None:
                self.errs.append("</li> thừa trong aboutLibs")
            self.flush()
        elif tag in ("ul", "ol"):
            self.flush(); self.inside = False
    def handle_data(self, data):
        if self.inside:
            if self.cur is not None:
                self.cur.append(data)
            elif data.strip():
                self.errs.append("chữ ngoài <li> trong aboutLibs: " + data.strip()[:40])
    def close(self):
        super().close()
        if self.inside:
            self.errs.append('<ul id="aboutLibs"> chưa đóng tới cuối tệp')
            self.flush()

lp = Libs(); lp.feed(page); lp.close()
have_p = {}
if lp.found != 1:
    fails.append('trang Web Control: cần đúng một <ul id="aboutLibs"> (thấy %d)' % lp.found)
fails.extend("trang Web Control: " + e for e in lp.errs)
for it in lp.items:
    mm = re.match(r"(\S+) (\S+) — (\S+)", it)
    if not mm:
        fails.append("mục Giới thiệu sai khuôn: " + it)
        continue
    put(have_p, "trang Web Control", mm.group(1), (mm.group(2), mm.group(3)))

for name, (ver, lic) in sorted(want.items()):
    if name not in have_c:
        fails.append("LibraryCredits thiếu " + name)
    elif have_c[name] not in (ver, "dyn"):
        fails.append("LibraryCredits sai phiên bản %s: %s != %s" % (name, have_c[name], ver))
    if name not in have_p:
        fails.append("trang Web Control thiếu " + name)
    elif have_p[name] != (ver, lic):
        fails.append("trang Web Control sai %s: %s != %s" % (name, have_p[name], (ver, lic)))
for extra in sorted((set(have_c) | set(have_p)) - set(want)):
    fails.append("có trên giao diện nhưng KHÔNG có trong SBOM: " + extra)

for f in fails:
    print("FAIL: " + f)
if fails:
    sys.exit(1)
print("CREDITS OK (%d thư viện)" % len(want))
