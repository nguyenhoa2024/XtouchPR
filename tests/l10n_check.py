#!/usr/bin/env python3
"""l10n_check.py [root] - every target that has an en.lproj: each other .lproj holds the same tables with exactly the keys of
the English table, no duplicate keys, the same format specifiers (same order, or positional ones) as the English value, and each
file parses as a UTF-8 strings file. The set of .lproj folders must be the same for all targets and equal to what project.yml
(knownRegions, resource includes, CFBundleLocalizations) and AppLanguage (iOS/Localization.swift) list.
Prints every deviation and exits 1 if there is one. Reads only."""
import os
import re
import sys

root = sys.argv[1] if len(sys.argv) > 1 else "."
SKIP = {".ai", ".git", "output", "license-server", "third_party", "Frameworks", "node_modules"}
SPEC = re.compile(r"%(?:(\d+)\$)?[-+ 0#']*(?:\d+|\*)?(?:\.\d+)?((?:hh|h|ll|l|q|L|z|t|j)?[diouxXeEfgGaAcCsSp@]|%)")
ESCAPES = set('"\\ntr\'0Uu')
bad = []


def formats(text):
    """Argument types by position; %% is no argument. None when positional and plain specifiers are mixed."""
    out, n, numbered, plain = {}, 0, 0, 0
    for m in SPEC.finditer(text):
        if m.group(2) == "%":
            continue
        n += 1
        if m.group(1):
            numbered += 1
        else:
            plain += 1
        out[int(m.group(1) or n)] = m.group(2)
    return None if numbered and plain else out


def parse(path):
    """[(key, value)] of a strings file in escaped form, or None (the reason is recorded)."""
    try:
        with open(path, "rb") as f:
            text = f.read().decode("utf-8")
    except (OSError, UnicodeDecodeError) as e:
        bad.append(f"{path}: not readable as UTF-8: {e}")
        return None
    out, i, n = [], 0, len(text)

    def fail(what):
        bad.append(f"{path}:{text.count(chr(10), 0, i) + 1}: {what}")

    def quoted():
        nonlocal i
        if i >= n or text[i] != '"':
            return None
        j = i + 1
        while j < n and text[j] != '"':
            if text[j] == "\\":
                if j + 1 >= n or text[j + 1] not in ESCAPES:
                    return None
                j += 1
            j += 1
        if j >= n:
            return None
        s = text[i + 1:j]
        i = j + 1
        return s

    def space():
        nonlocal i
        while i < n:
            if text[i].isspace():
                i += 1
            elif text.startswith("/*", i):
                end = text.find("*/", i + 2)
                if end < 0:
                    return False
                i = end + 2
            elif text.startswith("//", i):
                end = text.find("\n", i)
                i = n if end < 0 else end
            else:
                break
        return True

    while True:
        if not space():
            fail("comment without end")
            return None
        if i >= n:
            return out
        key = quoted()
        if key is None:
            fail("a quoted key is expected")
            return None
        space()
        if i >= n or text[i] != "=":
            fail("= is expected")
            return None
        i += 1
        space()
        value = quoted()
        if value is None:
            fail("a quoted value is expected (unescaped quote or unknown escape?)")
            return None
        space()
        if i >= n or text[i] != ";":
            fail("; is expected")
            return None
        i += 1
        out.append((key, value))


def lprojs(folder):
    return sorted(d[:-6] for d in os.listdir(folder) if d.endswith(".lproj") and os.path.isdir(os.path.join(folder, d)))


targets = []
for here, dirs, files in os.walk(root):
    dirs[:] = sorted(d for d in dirs if d not in SKIP and not d.endswith(".lproj"))
    if os.path.isdir(os.path.join(here, "en.lproj")):
        targets.append(here)
if not targets:
    bad.append("no en.lproj found")
sets = {}
for folder in sorted(targets):
    name = os.path.relpath(folder, root)
    langs = lprojs(folder)
    sets[name] = langs
    english = os.path.join(folder, "en.lproj")
    for table in sorted(f for f in os.listdir(english) if f.endswith(".strings")):
        base = parse(os.path.join(english, table))
        if base is None:
            continue
        en = dict(base)
        counts = {}
        for lang in langs:
            path = os.path.join(folder, lang + ".lproj", table)
            if not os.path.isfile(path):
                bad.append(f"{name}/{lang}: {table} is missing")
                continue
            rows = parse(path)
            if rows is None:
                continue
            seen = set()
            for key, value in rows:
                if key in seen:
                    bad.append(f'{name}/{lang}/{table}: duplicate key "{key}"')
                seen.add(key)
                if key not in en:
                    bad.append(f'{name}/{lang}/{table}: key not in English "{key}"')
                    continue
                want, got = formats(en[key]), formats(value)
                if got is None or got != want:
                    bad.append(f'{name}/{lang}/{table}: format specifiers differ from English for "{key}": "{value}"')
                if en[key].strip() and not value.strip():
                    bad.append(f'{name}/{lang}/{table}: empty value for "{key}"')
            for key in en:
                if key not in seen:
                    bad.append(f'{name}/{lang}/{table}: key is missing "{key}"')
            counts[lang] = len(seen)
        print(f"{name}/{table}: {len(en)} keys · " + " ".join(f"{l}={c}" for l, c in counts.items()))
    for lang in langs:
        for extra in sorted(os.listdir(os.path.join(folder, lang + ".lproj"))):
            if not os.path.isfile(os.path.join(english, extra)):
                bad.append(f"{name}/{lang}: {extra} has no English table")
first = next(iter(sets.values()), [])
for name, langs in sets.items():
    if langs != first:
        bad.append(f"{name}: languages {langs} differ from {first}")

# What the project registers must be the folders that exist.
yml = os.path.join(root, "project.yml")
if os.path.isfile(yml) and first:
    with open(yml, encoding="utf-8") as f:
        text = f.read()
    listed = lambda s: sorted(x.strip().strip('"') for x in s.split(",") if x.strip())
    for m in re.finditer(r"knownRegions: \[([^\]]*)\]", text):
        if sorted(x for x in listed(m.group(1)) if x != "base") != first:
            bad.append(f"project.yml: knownRegions {m.group(1)} is not {first}")
    found = re.findall(r"CFBundleLocalizations: \[([^\]]*)\]", text)
    if len(found) != len(sets):
        bad.append(f"project.yml: {len(found)} CFBundleLocalizations for {len(sets)} targets")
    for one in found:
        if listed(one) != first:
            bad.append(f"project.yml: CFBundleLocalizations {one} is not {first}")
    found = [m for m in re.findall(r"includes: \[([^\]]*)\]", text) if ".lproj/**" in m]
    if len(found) != len(sets):
        bad.append(f"project.yml: {len(found)} .lproj resource lists for {len(sets)} targets")
    for one in found:
        if sorted(x[:-len(".lproj/**")] for x in listed(one)) != first:
            bad.append(f"project.yml: resources {one} are not {first}")
swift = os.path.join(root, "iOS", "Localization.swift")
if os.path.isfile(swift) and first:
    with open(swift, encoding="utf-8") as f:
        m = re.search(r"enum AppLanguage[^\n]*\n\s*case ([^\n]*)", f.read())
    cases = []
    for part in (m.group(1).split(",") if m else []):
        raw = re.search(r'=\s*"([^"]+)"', part)
        cases.append(raw.group(1) if raw else part.strip())
    if sorted(c for c in cases if c != "system") != first or "system" not in cases:
        bad.append(f"iOS/Localization.swift: AppLanguage {cases} is not system + {first}")

if bad:
    print("\n".join(bad))
    print(f"L10N CHECK FAIL: {len(bad)}")
    sys.exit(1)
print(f"L10N CHECK OK: {len(first)} languages ({' '.join(first)})")
