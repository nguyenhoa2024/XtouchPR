#!/usr/bin/env python3
"""web_l10n_check.py <repo>: the languages of the web pages (iOS/WebLang.swift). Every language of the app is offered; every table has exactly the texts the pages ask for
(console: the English of each L(vi, en); pages of WebTheme: the Vietnamese keys of its English table), none empty, with the white space at both ends, the $names and the
code words of the English text; the console carries the same language script as WebTheme. Prints WEB L10N OK."""
import glob, json, os, re, sys
root = sys.argv[1] if len(sys.argv) > 1 else "."
read = lambda f: open(os.path.join(root, f), encoding="utf-8").read()
fails = []
def check(ok, msg):
    if not ok: fails.append(msg); print("FAIL:", msg)
S = r'"((?:[^"\\]|\\.)*)"'
console, theme, lang = read("iOS/WebConsolePage.swift"), read("iOS/WebTheme.swift"), read("iOS/WebLang.swift")
pairs = [(json.loads('"%s"' % a), json.loads('"%s"' % b)) for a, b in re.findall(r"\bL\(" + S + "," + S + r"\)", console)]
check(len(pairs) + 1 == len(re.findall(r"\bL\(", console)), "an L( of the console is not L(\"text\",\"text\"): %d of %d read" % (len(pairs), len(re.findall(r"\bL\(", console)) - 1))
check(all(vi.strip() and en.strip() for vi, en in pairs), "an empty text in the console")
en_c = {en for _, en in pairs}
en_p = json.loads(re.search(r"(?m)^    var T = (\{.*\});$", theme).group(1))
tables = {c: json.loads(t) for c, t in re.findall(r'(?ms)^"([\w-]+)": #"""\n(.*?)\n"""#', lang)}
boot = re.search(r'(?s)static let langBoot = #"""\n(.*?)\n"""#', theme).group(1)
check("<script>\n" + boot + "\n</script>" in console, "the console does not carry WebTheme.langBoot")
offered = [c for c, _ in json.loads(re.search(r"var S=(\[\[.*?\]\])", boot).group(1))]
listed = re.findall(r'\("([\w-]+)", "[^"]+"\)', re.search(r"static let languages.*?\n.*?\n", theme).group(0))
app = sorted(os.path.basename(d)[:-6] for d in glob.glob(os.path.join(root, "iOS", "*.lproj")) if os.path.basename(d) != "Base.lproj")
check(sorted(offered) == app, "offered %s, the app has %s" % (sorted(offered), app)); check(listed == offered, "WebTheme.languages %s, its script %s" % (listed, offered))
check(sorted(tables) == sorted(set(offered) - {"vi", "en"}), "tables %s" % sorted(tables))
edge = lambda s: (s[:len(s) - len(s.lstrip())], s[len(s.rstrip()):])
CODE = re.compile(r"\$[A-Za-z_][\w.\[\]/]*|[a-z_]+\.[a-z_]+\(|(?<![A-Za-z])/[a-z_]{4,}\b|\.(?:lua|xpp|xxt|tipa|ipa|png)\b|XtouchPR|XXTouch|SpringBoard|TrollStore|\d+")
def same(code, part, key, english, mine):
    where = "%s %s %r" % (code, part, key[:50])
    if not isinstance(mine, str) or not mine.strip(): check(False, where + ": empty"); return
    check(edge(mine) == edge(english), where + ": white space at the ends differs from the English")
    check(mine.count("\n") == english.count("\n"), where + ": line breaks")
    for w in set(CODE.findall(english)):
        if w.isdigit() and len(w) < 2: continue                                   # "1 file" may be worded without the digit
        check(w in mine, where + ": lost %r" % w)
# Text of the markup without a Vietnamese mark is only translated when the table has it whole ("Khe \u2265" stayed Vietnamese on every page).
SAME, squeeze = re.compile(r"XtouchPR( \u2022 Web Control)?|.* \u2014 (MIT|OpenSSL|Apache-2\.0|BSD-\d-Clause)"), lambda t: re.sub(r"\s+", " ", t).strip()
whole = {squeeze(k) for k in en_p}
for page in ("Control", "MatrixDict", "Central", "Upgrade"):
    markup = re.sub(r"(?s)<script.*?</script>|<style.*?</style>|<!--.*?-->|<(pre|code|textarea)\b.*?</\1>", " ", re.search(r'(?s)#"""(.*)"""#', read("iOS/Web%sPage.swift" % page)).group(1))
    for t in map(squeeze, re.findall(r">([^<>]+)<", markup)):
        if re.match(r"[A-Z][a-z]+", t) and not re.search("[\u00c0-\u024f\u1e00-\u1eff]", t): check(t in whole or SAME.fullmatch(t), "%s: not in the English table: %r" % (page, t[:60]))
for code, t in sorted(tables.items()):
    c, p = t.get("c", {}), t.get("p", {})
    check(set(c) == en_c, "%s console: missing %s, unknown %s" % (code, sorted(en_c - set(c))[:5], sorted(set(c) - en_c)[:5]))
    check(set(p) == set(en_p), "%s pages: missing %s, unknown %s" % (code, sorted(set(en_p) - set(p))[:5], sorted(set(p) - set(en_p))[:5]))
    for k in en_c & set(c): same(code, "console", k, k, c[k])
    for k in set(en_p) & set(p): same(code, "pages", k, en_p[k], p[k])
print("FAILED %d" % len(fails) if fails else "WEB L10N OK (%d languages, %d console texts, %d page texts)" % (len(tables), len(en_c), len(en_p))); sys.exit(1 if fails else 0)
