# Embeds the JavaScript of the jscore runtime (Lua/compat/jsnode/*.js) into Lua/compat/jsnode_embed.c: moc_jsnode_source(name) gives the text of name.js.
#   python3 -I tests/gen_js_embed.py Lua/compat/jsnode [name=path ...] > Lua/compat/jsnode_embed.c
import os, re, sys
d = sys.argv[1]
names = sorted(f[:-3] for f in os.listdir(d) if f.endswith(".js"))
paths = dict((n, os.path.join(d, n + ".js")) for n in names)
for extra in sys.argv[2:]:                                               # name=path: a vendored file under a module name of its own
    n, path = extra.split("=", 1); paths[n] = path
names = sorted(paths)
out = ["/* AUTO-GENERATED from the .js files of %s by tests/gen_js_embed.py (run tests/compat_embed.sh). Do not edit. */" % d, "#include <stddef.h>", "#include <string.h>",
       "const char *moc_jsnode_source(const char *name, size_t *size);"]
for i, n in enumerate(names):
    data = open(paths[n], "rb").read()
    # JavaScriptCore of iOS 15 must read every file; the one of a PC is newer and says nothing. Look-behind in an expression and static blocks came with iOS 16.4.
    for new, what in ((rb"\(\?<[=!]", "look-behind"), (rb"\bstatic\s*\{", "a static block")):
        if re.search(new, data): sys.exit("%s: %s is not known to iOS 15" % (paths[n], what))
    out.append("static const unsigned char js_%d[] = {" % i)
    out += ["  " + ",".join(str(b) for b in data[k:k + 40]) + "," for k in range(0, len(data), 40)]
    out.append("  0};")
out.append("const char *moc_jsnode_source(const char *name, size_t *size) {")
for i, n in enumerate(names):
    out.append('  if (!strcmp(name, "%s")) { *size = sizeof js_%d - 1; return (const char *)js_%d; }' % (n, i, i))
out += ["  *size = 0;", "  return NULL;", "}", ""]
sys.stdout.write("\n".join(out))
