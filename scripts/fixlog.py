#!/usr/bin/env python3
"""fixlog.py            writes the history part of docs/NHAT-KY-FIX.md again, from CHANGELOG.md and git
   fixlog.py word ...   every fix that has all these words, newest first, with its version"""
import pathlib, re, subprocess, sys, unicodedata
root = pathlib.Path(__file__).resolve().parent.parent
def entries():
    version = day = group = ""
    for l in (root / "CHANGELOG.md").read_text(encoding="utf-8").split("\n"):
        if m := re.match(r"## (\S+) \(build \d+\) — ([\d-]+)", l): version, day, group = m[1], m[2], ""
        elif l.startswith("## "): version = ""
        elif l.startswith("### "): group = l[4:]
        elif l.startswith("- ") and version: yield version, day, group, l[2:].strip()
def plain(s): return "".join(c for c in unicodedata.normalize("NFD", s.lower().replace("đ", "d")) if not unicodedata.combining(c))
if len(sys.argv) > 1:
    words = [plain(w) for w in sys.argv[1:]]; n = 0
    for v, d, g, t in entries():
        if all(w in plain(g + " " + t) for w in words): n += 1; print(f"{v} ({d}) [{g}]\n    {t}")
    print(f"{n} mục"); sys.exit()
commit = {}
for l in subprocess.run(["git", "log", "--format=%h %s"], cwd=root, capture_output=True, text=True).stdout.split("\n"):
    if m := re.match(r"(\w+) Release (\S+) ", l): commit.setdefault(m[2], m[1])
rows, seen = ["| Bản | Ngày | Số mục | Nội dung chính | Commit |", "|---|---|---:|---|---|"], {}
for v, d, g, t in entries(): seen.setdefault(v, [d, 0, []]); seen[v][1] += 1; g and g not in seen[v][2] and seen[v][2].append(g)
for v, (d, n, g) in seen.items(): rows.append(f"| {v} | {d} | {n} | {'; '.join(g).replace('|', '/')} | {commit.get(v, '')} |")
p = root / "docs/NHAT-KY-FIX.md"; s = p.read_text(encoding="utf-8"); a, b = "<!-- lich su: bat dau -->\n", "<!-- lich su: het -->"
p.write_text(s[:s.index(a) + len(a)] + "\n".join(rows) + "\n" + s[s.index(b):], encoding="utf-8"); print(len(seen), "bản")
