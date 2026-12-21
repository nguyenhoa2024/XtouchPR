# Trích <script> của trang Web Control từ raw string Swift (iOS/WebControlPage.swift) ra tệp JS.
import re, sys
src = open(sys.argv[1], encoding="utf-8").read()
m = re.search(r'static let html = #"""\n(.*?)\n"""#', src, re.S)
if not m:
    sys.exit("không tìm thấy html")
js = re.search(r"<script>\n(.*?)</script>", m.group(1), re.S)
if not js:
    sys.exit("không tìm thấy <script>")
open(sys.argv[2], "w", encoding="utf-8").write(js.group(1))
