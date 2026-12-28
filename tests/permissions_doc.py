"""docs/PERMISSIONS-0.50.md against the files: every right it names is really signed in, every right the code names is in the table, every text for a question of iOS is there."""
import glob, plistlib, re, sys
doc = open("docs/PERMISSIONS-0.50.md", encoding="utf-8").read(); rights = plistlib.load(open("Entitlements.plist", "rb")); widget = plistlib.load(open("MocWidget.entitlements", "rb"))
rows = [l for l in doc.split("\n") if l.startswith("| ")]; named = set(re.findall(r"`((?:com\.apple|application-)[\w.\-]+)`", "\n".join(rows))); spec = open("project.yml", encoding="utf-8").read(); bad = []
bad += ["not in Entitlements.plist: " + k for k in sorted(named - set(rights))]
if "com.apple.security.application-groups" not in widget: bad.append("no app group in MocWidget.entitlements")
if "(%d khoá)" % len(rights) not in doc: bad.append("Entitlements.plist has %d rights now" % len(rights))
code = "\n".join(open(f, encoding="utf-8", errors="replace").read() for p in ("iOS/*.swift", "iOS/*.[chm]*", "Shared/*", "MocWidget/*.swift", "Lua/compat/*.[ch]") for f in glob.glob(p))
used = {k for k in rights if k.startswith("com.apple") and re.search(re.escape(k) + r"(?![\w\-]|\.\w)", code)}
bad += ["used in the code, not in the table: " + k for k in sorted(used - named - {"com.apple.bulletinboard"})]                  # a service of that name, too
for k in re.findall(r"^        (NS\w+UsageDescription|UIBackgroundModes|BGTask\w+|UIFileSharingEnabled):", spec, re.M):
    if "`%s`" % k not in doc: bad.append("Info.plist key not in the table: " + k)
for k in re.findall(r"`(NS\w+UsageDescription)`", doc):
    if k + ":" not in spec: bad.append("not in project.yml: " + k)
print(*bad, sep="\n") if bad else print("PERMISSIONS-DOC OK (%d rights named, %d in the code)" % (len(named), len(used))); sys.exit(bool(bad))
