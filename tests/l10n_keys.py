#!/usr/bin/env python3
"""l10n_keys.py — mọi khoá tr("...") literal trong iOS/*.swift phải có trong CẢ 3 Localizable.strings (vi/en/zh-Hans).
Bỏ qua tr(...) không phải literal thuần (nội suy \\( ), biến). In khoá thiếu; thoát 1 nếu thiếu. Chỉ đọc tệp."""
import glob
import os
import re
import sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
langs = ["vi", "en", "zh-Hans"]
pair = re.compile(r'^\s*"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;', re.M)
call = re.compile(r'\btr\(\s*"((?:[^"\\]|\\.)*)"\s*[,)]')

tables = {}
for lang in langs:
    path = os.path.join(root, "iOS", lang + ".lproj", "Localizable.strings")
    with open(path, encoding="utf-8") as f:
        tables[lang] = {m.group(1) for m in pair.finditer(f.read())}

keys = {}
for path in sorted(glob.glob(os.path.join(root, "iOS", "*.swift"))):
    with open(path, encoding="utf-8") as f:
        text = f.read()
    for m in call.finditer(text):
        key = m.group(1)
        if "\\(" in key:
            continue
        line = text.count("\n", 0, m.start()) + 1
        keys.setdefault(key, f"{os.path.basename(path)}:{line}")

missing = [(k, where, [l for l in langs if k not in tables[l]]) for k, where in sorted(keys.items())]
missing = [m for m in missing if m[2]]
for key, where, langs_missing in missing:
    print(f"THIẾU {','.join(langs_missing)}: \"{key}\" ({where})")
print(f"khoá tr() literal: {len(keys)} · thiếu: {len(missing)}")
if missing:
    print("L10N FAIL")
    sys.exit(1)
print("L10N OK")
