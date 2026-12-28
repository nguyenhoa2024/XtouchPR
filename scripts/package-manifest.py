"""Writes docs/PACKAGE-CONTENT-MANIFEST.md from a finished .tipa (or XtouchPR.app): what is inside, compared with this checkout (tests/bundle.py). Data only, nothing of the package is run.

package-manifest.py <file.tipa | XtouchPR.app> [--stdout]"""
import collections, hashlib, os, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0, os.path.join(ROOT, "tests"))
import bundle as B

names = [a for a in sys.argv[1:] if not a.startswith("--")]
if len(names) != 1: sys.exit(__doc__)
p = B.Package(names[0]); info, widget = p.plist("Info.plist"), p.plist(B.WIDGET + "Info.plist"); images = B.images(p); out = []
say = lambda *l: out.extend(l)
size = lambda n: ("%.1f MB" % (n / 1048576)) if n >= 1048576 else ("%.0f KB" % (n / 1024)) if n >= 10240 else "%d byte" % n
def table(head, rows): say("| " + " | ".join(head) + " |", "|" + "---|" * len(head), *("| " + " | ".join(str(c).replace("|", "\\|") for c in r) + " |" for r in rows), "")

got = list(B.checks(p, other_version=True)); count = collections.Counter(s for s, _, _ in got)
say("# Nội dung gói XtouchPR.tipa", "", "Tệp này do `scripts/package-manifest.py` tạo từ gói đã đóng, không sửa tay. Tạo lại: `python3 -I scripts/package-manifest.py <tệp .tipa>`.", "")
digest = "" if p.zip is None else hashlib.sha256(open(names[0], "rb").read()).hexdigest()
table(["Mục", "Giá trị"], [["Phiên bản", "%s (build %s)" % (info["CFBundleShortVersionString"], info["CFBundleVersion"])], ["Bundle ID", "`%s`, widget `%s`" % (info["CFBundleIdentifier"], widget["CFBundleIdentifier"])],
    ["iOS thấp nhất", info["MinimumOSVersion"]], ["Đóng bằng", "Xcode %s, SDK %s" % (info.get("DTXcode"), info.get("DTSDKName"))], ["Số tệp", len(p.files)], ["Tổng dung lượng khi giải nén", size(sum(p.files.values()))]]
    + ([["SHA-256", "`%s`" % digest]] if digest else []))
say("## Kết quả đối chiếu với mã nguồn", "", "`bash tests/check-app-bundle.sh <gói>`: %d mục đúng, %d sai, %d bỏ qua (bỏ qua không tính là đúng). Đây là kiểm cấu trúc trên máy tính, không thay cho thử trên điện thoại." % (count["OK"], count["FAIL"], count["SKIP"]), "")
if count["FAIL"] + count["SKIP"]: table(["Kết quả", "Mục", "Chi tiết"], [[s, w, d] for s, w, d in got if s != "OK"])

say("## Tệp trong gói", "")
uses = {"XtouchPR": "mã của ứng dụng và mọi thư viện (liên kết tĩnh)", "Info.plist": "khai báo của ứng dụng", "Assets.car": "biểu tượng, ảnh và màu màn hình khởi động", "PkgInfo": "Xcode tạo", "PrivacyInfo.xcprivacy": "khai báo quyền riêng tư",
        "onnxruntime-notices.txt": "giấy phép trong Cài đặt > Giấy phép thư viện", "tessdata/eng.traineddata": "dữ liệu tiếng Anh của Tesseract: `ocr_text`, `tess_ocr`"}
rows, langs = [], collections.Counter()
for n in sorted(p.files):
    if ".lproj/" in n: langs[(n.startswith(B.WIDGET), n.rsplit("/", 1)[1])] += 1; continue
    rows.append(["`%s`" % n, size(p.files[n]), uses.get(n) or ("biểu tượng" if n.startswith("AppIcon") else "mô hình PaddleOCR: `paddle_ocr`, `ocr_text{engine = \"paddle\"}`" if n.startswith("models/") else "phần mở rộng widget" if n.startswith(B.WIDGET) else "")])
table(["Tệp", "Dung lượng", "Dùng cho"], rows)
say("Bản dịch (%d ngôn ngữ: %s): " % (len(B.languages()), ", ".join(B.languages())) + "; ".join("`%s%s` × %d" % (B.WIDGET if w else "", t, c) for (w, t), c in sorted(langs.items())) + ".", "")

say("## Tệp chạy", "")
table(["Tệp", "Bộ xử lý", "iOS thấp nhất", "SDK", "Thư viện bắt buộc", "Thư viện có thì dùng", "Quyền đã ký"], [["`%s`" % n, "arm64" if m.cpu == 0x0100000C else hex(m.cpu), B.MachO.version(m.minimum), B.MachO.version(m.sdk),
    sum(k != "weak" for _, k in m.libraries), sum(k == "weak" for _, k in m.libraries), len(m.entitlements() or {})] for n, m in sorted(images.items())])
main = images["XtouchPR"]; inside = [l for l, _ in main.libraries if l.startswith("@")]
say("Thư viện động đi kèm: %s. Mọi thư viện còn lại là của iOS:" % (", ".join("`%s`" % l for l in inside) or "không có, nên gói không có thư mục `Frameworks`"), "")
short = lambda l: os.path.basename(l)
say("- Bắt buộc: " + ", ".join(sorted(short(l) for l, k in main.libraries if k != "weak" and l not in inside)) + ".", "- Có thì dùng: " + ", ".join(sorted(short(l) for l, k in main.libraries if k == "weak")) + ".", "")

say("## Nằm trong tệp chạy, không phải tệp rời", "")
parts = collections.OrderedDict()
for f, n, d in B.embedded(): c = parts.setdefault(f, [0, 0]); c[0] += 1; c[1] += len(d)
say("### Lua và JavaScript", "", "%d phần, %s, trong %d tệp nguồn. Engine nạp từ bộ nhớ, không đọc tệp." % (sum(c for c, _ in parts.values()), size(sum(s for _, s in parts.values())), len(parts)), "")
table(["Tệp nguồn", "Số phần", "Dung lượng", "Có trong gói"], [["`%s`" % f, c, size(s), "có" if all(d in main.data for g, _, d in B.embedded() if g == f) else "KHÔNG đúng bản này"] for f, (c, s) in parts.items()])
say("### Trang web", ""); table(["Tệp nguồn", "Có trong gói"], [["`%s`" % f, "có" if d in main.data else "KHÔNG đúng bản này"] for f, d in B.pages()])
say("### Thư viện C và C++ liên kết tĩnh", "", "Nhận ra bằng một câu chỉ có trong mã của thư viện đó.", ""); table(["Thư viện", "Có trong gói"], [[n, "có" if m in main.data else "KHÔNG"] for n, m in B.LINKED.items()])
say("`project.native.yml` (bản thử với `opencv2.xcframework`) và `project.broadcast.yml` (phần mở rộng ghi màn hình) là cấu hình khác, không nằm trong gói này. Các hàm `image.cv` của gói là mã trong `Lua/compat/image_cv*.c`.", "")
say("## Khoá Info.plist", ""); table(["Khoá", "Giá trị"], [["`%s`" % k, "`%s`" % v if len(str(v)) < 140 else str(v) if isinstance(v, str) else "%d mục" % len(v)] for k, v in sorted(info.items())])
text = "\n".join(out).rstrip() + "\n"
if "--stdout" in sys.argv: sys.stdout.write(text)
else:
    with open(os.path.join(ROOT, "docs/PACKAGE-CONTENT-MANIFEST.md"), "w", encoding="utf-8") as f: f.write(text)
sys.exit(1 if count["FAIL"] else 0)
