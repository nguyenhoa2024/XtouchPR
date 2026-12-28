#!/usr/bin/env python3
"""ui_matrix.py [root] [--write FILE | --check FILE | --list] - every control of the app's own screens (SwiftUI and UIKit), read from the source.
For each: the screen (type) it stands in, its label, what it does, file and line. Fails when
  - an action is empty (a cancel button may be: the dialog closes by itself), or a control is bound to a constant;
  - a label is a plain text that is not translated (names and code that are the same in every language: SAME);
  - a setting is stored but nothing outside the settings screen reads it;
  - the search of the settings screen does not know a label of a control of it.
--write puts the table between the two markers of FILE, --check says whether it is still that of the source. Reads the source only: it proves that a control leads
to code, not that the code does the right thing on a device."""
import os
import re
import sys

args = [a for a in sys.argv[1:] if not a.startswith("--")]
mode = next((a for a in sys.argv[1:] if a.startswith("--")), "")
root = args[0] if args and os.path.isdir(args[0]) else "."
doc = args[-1] if mode in ("--write", "--check") else ""
KINDS = ("Button|Toggle|Picker|DatePicker|Stepper|Slider|NavigationLink|Menu|TextField|SecureField|TextEditor|MenuEntry|RowAction|PhotoButton|pasteTextButton|ShareTextButton|"
         "UIAlertAction|UIAction|UIKeyCommand|addTarget|EditButton|ColorPicker|CodeEditor|DisclosureGroup")
MODIFIERS = r"\.(onTapGesture|onLongPressGesture|onDrag|onDrop|onMove|onDelete|refreshable|searchable|fileImporter|onOpenURL|gesture)(?=\s*[({])"
SAME = re.compile(r"^(XtouchPR|XTPR-.*|UTF-8|ID|Menlo|Courier New|Snippet|WebDAV|TouchElf|PackageControl|Executable|MainInterfaceFile|com\.example\.app|https://|mobile|root|Tab|English|"
                  r"PRIMARY KEY|NOT NULL|GENERATED|rect|[XY]|\W*|[\d–]+|[a-z_]+\.[a-z_]+\(.*|.*screen\.\w+.*|find_color \+ .*)$", re.S)
problems, rows = [], []


def blank(s):
    """The source with comments and the inside of texts as blanks (same length), so that brackets can be counted."""
    out, i, n = list(s), 0, len(s)

    def wipe(a, b):
        for k in range(a, b):
            if out[k] != "\n":
                out[k] = " "

    def text(i):
        """i: at the opening quote. Position after the closing one; code inside \\( ) is left out too."""
        hashes = 0
        while i > hashes and s[i - 1 - hashes] == "#":
            hashes += 1
        long = s.startswith('"""', i)
        end, a = ('"""' if long else '"') + "#" * hashes, i + (3 if long else 1)
        j = a
        while j < n and not s.startswith(end, j):
            if s.startswith("\\" + "#" * hashes, j):
                j += 1 + hashes
                if j < n and s[j] == "(":
                    depth = 0
                    while j < n:
                        if s[j] == '"':
                            j = text(j)
                            continue
                        depth += (s[j] == "(") - (s[j] == ")")
                        j += 1
                        if depth == 0:
                            break
                    continue
            j += 1
        wipe(a, min(j, n))
        return j + len(end)

    while i < n:
        if s.startswith("//", i):
            j = s.find("\n", i)
            j = n if j < 0 else j
            wipe(i, j)
            i = j
        elif s.startswith("/*", i):
            j = s.find("*/", i + 2)
            j = n if j < 0 else j + 2
            wipe(i, j)
            i = j
        elif s[i] == '"':
            i = text(i)
        else:
            i += 1
    return "".join(out)


def close(b, i):
    """b[i] opens a bracket: position after its partner."""
    pairs, depth = {"(": ")", "{": "}", "[": "]"}, 0
    for j in range(i, len(b)):
        if b[j] in "([{":
            depth += 1
        elif b[j] in ")]}":
            depth -= 1
            if depth == 0:
                return j + 1
    return len(b)


def skip(b, i):
    while i < len(b) and b[i] in " \t\n":
        i += 1
    return i


def parts(b, a, z):
    """Commas on the first level inside a pair of brackets: [(start, end)]."""
    out, depth, at = [], 0, a
    for j in range(a, z):
        if b[j] in "([{":
            depth += 1
        elif b[j] in ")]}":
            depth -= 1
        elif b[j] == "," and depth == 0:
            out.append((at, j))
            at = j + 1
    return out + [(at, z)] if b[at:z].strip() else out


def short(t, n=96):
    t = re.sub(r"\s+", " ", re.sub(r"(?m)//[^\"\n]*$", "", t)).strip()
    return t if len(t) <= n else t[:n - 1] + "…"


def label(t):
    m = re.search(r'\btr\(\s*"((?:[^"\\]|\\.)*)"', t)
    if m:
        return m.group(1).replace('\\"', '"')
    m = re.search(r'systemName: "([^"]*)"|systemImage: "([^"]*)"|"((?:[^"\\]|\\.)+)"', t)
    return next((g for g in m.groups() if g), "") if m else ""


stored = {}          # key text -> [(file, type, name)]
sources = {}
for top in ("iOS", "Shared", "MocWidget", "MocBroadcast"):
    d = os.path.join(root, top)
    for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
        if f.endswith(".swift") and not re.match(r"Web(Lang|.*Page)\.swift|LibraryCredits", f):
            sources[f"{top}/{f}"] = open(os.path.join(d, f), encoding="utf-8").read()

settings, known = [], set()
for path, s in sources.items():
    b = blank(s)
    lines = [0] + [m.end() for m in re.finditer("\n", s)]
    types = [(m.start(), m.group(2)) for m in re.finditer(r"(?m)^(?:@\w+ )*(?:private |fileprivate |final |public )*(struct|class|enum|extension|func|@ViewBuilder func) (\w+)", b)]

    def line(p):
        lo, hi = 0, len(lines)
        while lo < hi:
            m = (lo + hi) // 2
            lo, hi = (m + 1, hi) if lines[m] <= p else (lo, m)
        return lo

    def owner(p):
        return next((n for a, n in reversed(types) if a <= p), os.path.basename(path)[:-6])

    for m in re.finditer(r"@AppStorage\((\"[^\"]*\"|[\w.]+)\)[^\n]*?\bvar (\w+)", s):
        stored.setdefault(m.group(1), []).append((path, owner(m.start()), m.group(2)))
    for m in re.finditer(r"(?<![\w.])(?:SwiftUI\.)?(%s)(?=\s*[({])" % KINDS, b):
        p, kind = m.start(), m.group(1)
        if re.search(r"(struct|class|func|extension|:|case|->)\s*$", b[max(0, p - 12):p]):
            continue
        i, inner = skip(b, m.end()), []
        a0 = i
        if b[i] == "(":
            z = close(b, i)
            inner = parts(b, i + 1, z - 1)
            i = z
        closures = []            # (name, start, end)
        while True:
            j = skip(b, i)
            t = re.match(r"(\w+): ?(?=\{)", b[j:j + 40])
            if t and closures:
                j += t.end()
            elif not (j < len(b) and b[j] == "{") or (closures and not t):
                break
            z = close(b, j)
            closures.append((t.group(1) if t and closures else "", j, z))
            i = z
        named = {}
        for x, y in inner:
            t = re.match(r"\s*(\w+):(?!:)", b[x:y])
            if t:
                named[t.group(1)] = s[x + t.end():y].strip()
        whole, given = s[a0:i], s[a0:inner[-1][1]] if inner else ""
        name = label(given) or label(whole)
        act = next((named[k] for k in ("action", "handler", "onIncrement", "onPick", "destination", "isOn", "selection", "value", "text", "for", "isPresented") if k in named), "")
        body = act or ("children" in named and "mở menu con") or ("sửa thứ tự và xoá" if kind == "EditButton" else "")
        if not body and closures:
            body = s[closures[0][1] + 1:closures[0][2] - 1]
            if kind in ("NavigationLink",) and re.search(r"\blabel\b", "".join(c[0] for c in closures)) is None and not name:
                name = label(body)
        if kind in ("Menu", "Picker", "PhotoButton", "ShareTextButton", "DisclosureGroup") and not act:
            body = "mở menu" if kind == "Menu" else body
        bare = re.sub(r"\s", "", blank(body))
        cancel = "role: .cancel" in given or "style: .cancel" in given
        bare = re.sub(r"^\{?(\[[\w,]*\])?(\w+in|_in)?\}?$", "", bare)
        if kind in ("Button", "MenuEntry", "RowAction", "UIAction", "UIAlertAction") and not bare and not cancel and not (kind == "MenuEntry" and "children" in named):
            problems.append(f"{path}:{line(p)}: {kind} “{name}” does nothing")
        if kind in ("Toggle", "Picker", "TextField", "Stepper", "Slider") and body.startswith(".constant"):
            problems.append(f"{path}:{line(p)}: {kind} “{name}” is bound to a constant")
        first = s[inner[0][0]:inner[0][1]].strip() if inner else ""
        plain = re.match(r'"((?:[^"\\]|\\.)*)"$', first)
        if plain and kind not in ("addTarget", "UIKeyCommand", "PhotoButton") and not SAME.match(re.sub(r"\\\(.*?\)", "", plain.group(1))):
            problems.append(f"{path}:{line(p)}: {kind} label is not translated: {first}")
        who = owner(p)
        rows.append((path, line(p), who, kind, name, "đóng hộp hỏi" if cancel and not bare else short(body) or "—"))
        if who in ("Preferences", "CodeSettings", "DaemonsOption") and name and not cancel and kind != "TextField":
            settings.append((f"{path}:{line(p)}", name))
    for m in re.finditer(MODIFIERS, b):
        i = skip(b, m.end())
        given = ""
        if i < len(b) and b[i] == "(":
            z = close(b, i)
            given = s[i + 1:z - 1]
            i = skip(b, z)
        body = s[i + 1:close(b, i) - 1] if i < len(b) and b[i] == "{" else given
        if m.group(1) in ("onTapGesture", "onLongPressGesture") and not blank(body).strip():
            problems.append(f"{path}:{line(m.start())}: {m.group(1)} does nothing")
        rows.append((path, line(m.start()), owner(m.start()), "." + m.group(1), label(given), short(body) or "—"))
    for m in re.finditer(r"(?m)^    (?:private |static |nonisolated )*var (\w*[lL]abels): \[String\]", b):
        z = close(b, b.index("{", m.end()))
        known |= {k.replace('\\"', '"') for k in re.findall(r'\btr\(\s*"((?:[^"\\]|\\.)*)"', s[m.start():z])}

for at, name in settings:
    if name not in known and name != "Thử lại":                     # appears only beside an error, it is no option
        problems.append(f"{at}: the search of the settings does not find “{name}”")
everything = "\n".join(sources.values()) + "".join(
    open(os.path.join(root, d, f), encoding="utf-8", errors="replace").read() for d in ("iOS", "Lua") for f in os.listdir(os.path.join(root, d)) if f.endswith((".c", ".h", ".m")))
for key, places in sorted(stored.items()):
    outside = [p for p in places if p[1] not in ("Preferences", "CodeSettings")]
    if outside:
        continue
    name = key.split(".")[-1]
    uses = len(re.findall(re.escape(key) if key[0] == '"' else r"\b%s\b" % name, everything)) - len(places)
    lists = sum(len(re.findall(re.escape(key), sources[p[0]][sources[p[0]].find("static let keys"):][:600])) for p in places) if key[0] == '"' else 1
    if uses - min(lists, 1) < 1:
        problems.append(f"setting {key}: stored, but nothing reads it")

rows.sort(key=lambda r: (r[0], r[1]))
counts = {}
for r in rows:
    counts[r[3]] = counts.get(r[3], 0) + 1
cell = lambda t: t.replace("|", "\\|").replace("`", "'").replace("\n", " ")
table = [f"Tổng: **{len(rows)}** điều khiển trong {len({r[2] for r in rows})} kiểu, {len({r[0] for r in rows})} tệp. Theo loại: " + ", ".join(f"{k} {v}" for k, v in sorted(counts.items(), key=lambda x: -x[1])) + ".", "",
         "| Màn (kiểu trong mã) | Loại | Nhãn | Tác động | Tệp:dòng |", "|---|---|---|---|---|"]
table += [f"| {w} | {k} | {cell(n) or '—'} | `{cell(a)}` | `{p}:{l}` |" for p, l, w, k, n, a in rows]
A, Z = "<!-- tests/ui_matrix.py: bắt đầu -->", "<!-- tests/ui_matrix.py: kết thúc -->"
if doc:
    text = open(doc, encoding="utf-8").read()
    a, z = text.index(A) + len(A), text.index(Z)
    new = text[:a] + "\n" + "\n".join(table) + "\n" + text[z:]
    if mode == "--write":
        open(doc, "w", encoding="utf-8").write(new)
    elif new != text:
        problems.append(f"{doc}: the table is not that of the source: python3 -I tests/ui_matrix.py --write {doc}")
elif mode == "--list":
    print("\n".join(table))
print("\n".join(problems))
print(f"{len(rows)} controls, {sum(n != 'Thử lại' for _, n in settings)} of them settings, {len(problems)} problems")
print("UIMATRIX OK" if not problems else "UIMATRIX FAIL")
sys.exit(bool(problems))
