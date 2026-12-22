# Chép nguồn Swift sang thư mục tạm, đổi những thứ trình biên dịch Linux không có: nhánh `#if os(iOS)`/`canImport(<framework Apple>)` luôn bật, bỏ @objc, #selector -> Selector("").
import os, re, sys
out, ios, shared, widget, broadcast = sys.argv[1:6]
APPLE = "UIKit SwiftUI Combine Security ImageIO CoreGraphics Photos Vision PhotosUI CryptoKit AVFoundation WebKit UniformTypeIdentifiers Network Contacts WidgetKit CommonCrypto BackgroundTasks".split()
def convert(s):
    s = re.sub(r"\bos\(iOS\)", "true", s)
    s = re.sub(r"(?m)^(\s*)import Darwin$", r"\1import Glibc", s)
    s = re.sub(r"(?m)^import Foundation$", "import Foundation; import FoundationNetworking", s, count=1)
    s = re.sub(r"\b\w+\.waitsForConnectivity = \w+", "_ = 0", s)      # corelibs khai chỉ đọc
    s = re.sub(r"(?<!Int32\()\b(IFF_[A-Z]+)\b", r"Int32(\1)", s)               # Glibc: Int; Darwin: Int32
    s = re.sub(r"\bDarwin\.(\w+)\(", r"Glibc.\1(", s)
    s = s.replace("current.__sigaction_u.__sa_handler", "current.__sigaction_handler.sa_handler")
    if "UncaughtExceptionHandler" in s or "NSFileCoordinator" in s: s = "import UIKit\n" + s
    for a in APPLE: s = s.replace("canImport(%s)" % a, "true")
    s = re.sub(r"#selector\((?:[^()]|\((?:[^()]|\([^()]*\))*\))*\)", 'Selector("")', s)
    return re.sub(r"@objc(\([^)]*\))?(Members)?\s*", "", s)
def put(src, dst):
    with open(src, encoding="utf-8") as f: s = f.read()
    with open(dst, "w", encoding="utf-8") as f: f.write(convert(s))
SKIP = set()                                    # tệp loại khỏi target trong project.yml
for n in sorted(os.listdir(ios)):
    if n.endswith(".swift") and n not in SKIP: put(os.path.join(ios, n), os.path.join(out, "app", n))
for n in sorted(os.listdir(shared)):
    if n.endswith(".swift"):
        for t in ("app", "widget", "broadcast"): put(os.path.join(shared, n), os.path.join(out, t, n))
for d, t in ((widget, "widget"), (broadcast, "broadcast")):
    for n in sorted(os.listdir(d)):
        if n.endswith(".swift"): put(os.path.join(d, n), os.path.join(out, t, n))
