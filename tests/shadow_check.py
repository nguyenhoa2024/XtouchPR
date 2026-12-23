# A local variable with the name of a method that the same function calls earlier without `self.`: the Swift compiler of Xcode takes the variable even before its declaration
# ("cannot call value of non-function type"), the newer one on Linux does not.
import glob, re, sys
root = sys.argv[1] if len(sys.argv) > 1 else "."; bad = 0
for f in sorted(glob.glob(root + "/iOS/*.swift") + glob.glob(root + "/Shared/*.swift") + glob.glob(root + "/MocWidget/*.swift")):
    t = open(f, encoding="utf-8").read(); methods = set(re.findall(r"\bfunc (\w+)\s*[(<]", t))
    for m in re.finditer(r"\n( +)(?:(?:private|fileprivate|public|static|override|mutating|@\w+(?:\([^)]*\))?) )*func \w+[^\n]*\{\n(.*?)\n\1\}", t, re.S):
        inner = m[1] + "    "
        for v in re.finditer(r"(?:^|\n)" + inner + r"(?:guard |if )?(?:var|let) (\w+)\s*(?::|=|,)", m[2]):      # declared in the outer scope of the function
            if v[1] in methods and re.search(r"(?<![\w.])" + v[1] + r"\(", m[2][:v.start()]):
                bad += 1; print("%s:%d: %s() is called before the variable of the same name; write self.%s()" % (f, t[:m.start(2)].count("\n") + 1, v[1], v[1]))
print("SHADOW OK" if not bad else "SHADOW: %d" % bad); sys.exit(bad != 0)
