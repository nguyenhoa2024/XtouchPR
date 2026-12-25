#!/usr/bin/env python3
"""l10n_keys.py — mỗi gói có chuỗi (ứng dụng iOS/, phần mở rộng MocWidget/): mọi khoá tr("...") literal phải có trong CẢ 3 Localizable.strings
(vi/en/zh-Hans); ba bảng cùng tập khoá, không khoá trùng, cùng dấu định dạng (%@, %ld, %1$@…).
Bỏ qua tr(...) không phải literal thuần (nội suy \\( ), biến). In khoá thiếu/lệch; thoát 1 nếu có. Chỉ đọc tệp."""
import collections
import glob
import os
import re
import sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
# Every language the application has a table for (vi, en, zh-Hans and the ones added like the original).
langs = sorted(d[:-6] for d in os.listdir(os.path.join(root, "iOS")) if d.endswith(".lproj"))
pair = re.compile(r'^\s*"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)"\s*;', re.M)
call = re.compile(r'\btr\(\s*"((?:[^"\\]|\\.)*)"\s*[,)]')
spec = re.compile(r'%(?:(\d+)\$)?[-+ 0#]*\d*(?:\.\d+)?(l{0,2}[diufxX@sc]|%)')


def formats(text):
    """Kiểu đối số theo VỊ TRÍ; %% không phải đối số."""
    out, n = {}, 0
    for m in spec.finditer(text):
        if m.group(2) == "%":
            continue
        n += 1
        out[int(m.group(1) or n)] = m.group(2)
    return out


bad = 0
for name, sources, tables_dir in (("ứng dụng", "iOS", "iOS"), ("MocWidget", "MocWidget", "MocWidget")):
    tables = {}
    for lang in langs:
        path = os.path.join(root, tables_dir, lang + ".lproj", "Localizable.strings")
        with open(path, encoding="utf-8") as f:
            entries = [(m.group(1), m.group(2)) for m in pair.finditer(f.read())]
        for key, count in collections.Counter(k for k, _ in entries).items():
            if count > 1:
                print(f"TRÙNG {name}/{lang}: \"{key}\"")
                bad += 1
        tables[lang] = dict(entries)
    every = set().union(*tables.values())
    for key in sorted(every):
        without = [l for l in langs if key not in tables[l]]
        if without:
            print(f"LỆCH {name}: \"{key}\" không có trong {','.join(without)}")
            bad += 1
        for lang in langs:
            if key in tables[lang] and formats(tables[lang][key]) != formats(key):
                print(f"DẤU ĐỊNH DẠNG {name}/{lang}: \"{key}\" -> \"{tables[lang][key]}\"")
                bad += 1

    keys = {}
    for path in sorted(glob.glob(os.path.join(root, sources, "*.swift"))):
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
    bad += len(missing)
    print(f"{name}: khoá tr() literal: {len(keys)} · thiếu: {len(missing)}")
if bad:
    print("L10N FAIL")
    sys.exit(1)
print("L10N OK")
