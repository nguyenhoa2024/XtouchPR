"""Finds functions the iOS app calls but nobody defines, before Xcode's linker does ("Undefined symbols for architecture arm64").

Every C file is compiled to an arm64 iOS object with real Darwin headers; names a C file needs must come from another C file, a Swift @_cdecl function, or an Apple library.
Weak functions count as needed: Apple's linker rejects them when nobody defines them, while Linux silently links NULL. C functions called from Swift are checked too.
Usage: MOC_DARWIN_INCLUDE=<headers> MOC_DARWIN_TBD=<libSystem.tbd> python3 -I tests/darwin_link.py      (both from the PyPI package ziglang; not in this repository)
Not a real link: libSystem comes from its export list, other Apple libraries from the name prefixes below."""
import glob, os, re, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

inc, tbd = os.environ.get("MOC_DARWIN_INCLUDE", ""), os.environ.get("MOC_DARWIN_TBD", "")
nm = shutil.which("llvm-nm") or shutil.which("nm")
if not (os.path.isfile(inc + "/TargetConditionals.h") and os.path.isfile(tbd) and shutil.which("clang") and nm):
    print("DARWIN LINK SKIPPED (MOC_DARWIN_INCLUDE, MOC_DARWIN_TBD or clang missing)"); sys.exit(0)
res = subprocess.run(["clang", "-print-resource-dir"], capture_output=True, text=True).stdout.strip()
files = [f for p in ("iOS/*.c", "Lua/*.c", "Lua/*/*.c", "Shared/*.c", "third_party/luasocket/src/*.c", "third_party/lsqlite3/*.c", "third_party/lua-iconv/*.c", "third_party/minizip-ng/*.c", "third_party/libffi/src/*.c", "third_party/alien/*.c", "third_party/lua-spawn/*.c", "Lua/compat/*.m",
         *("third_party/%s/*.c" % d for d in ("luasec", "libyaml", "lyaml", "libzip", "lua-zip", "lua-archive", "mbedtls/library")))
         for f in sorted(glob.glob(p)) if not f.endswith(("mz_crypt_openssl.c",))]
CURL = ["-DHAVE_CONFIG_H=1", "-DBUILDING_LIBCURL=1", "-Ithird_party/curl/port", "-Ithird_party/curl/include", "-Ithird_party/curl/lib", "-Ithird_party/libssh2/include", "-idirafter", "tests/curl/apple"]      # the static library MocCurl
files += sorted(glob.glob("third_party/curl/**/*.c", recursive=True)) + sorted(glob.glob("third_party/lua-curl/src/*.c"))
ssl = os.environ.get("MOC_OPENSSL_IOS", ""); ssl = os.path.isfile(ssl + "/lib/libcrypto.a") and ssl                      # the static library MocOpenSSL and OpenSSL itself: scripts/build-openssl.sh ios <folder>
LSSL = [f"-I{ssl}/include", "-Ithird_party/lua-openssl/deps", "-Ithird_party/libssh2/include"]
if ssl: files += [f for f in sorted(glob.glob("third_party/lua-openssl/src/*.c")) + sorted(glob.glob("third_party/lua-openssl/deps/*.c")) + sorted(glob.glob("third_party/libssh2/src/*.c")) if os.path.basename(f) not in ("ec_util.c", "group.c", "point.c", "blowfish.c")]
out = tempfile.mkdtemp()
flags = ["-target", "arm64-apple-ios15.0", "-nostdinc", "-isystem", res + "/include", "-isystem", inc, "-std=gnu11", "-Os", "-w", "-DNDEBUG", "-DZLIB_COMPAT=1", "-DHAVE_ZLIB=1", "-DHAVE_WZAES=1",
         "-DHAVE_PKCRYPT=1", "-ILua", "-IiOS", "-IShared", "-Ithird_party/minizip-ng", "-Ithird_party/libffi/include", "-Ithird_party/mbedtls/include", "-Itests/sqlite"]
def build(i):
    o = f"{out}/{i}.o"; extra = ["-Itests/fakeios"] if files[i] == "iOS/HID.c" else ["-fobjc-arc", "-fobjc-exceptions"] if files[i].endswith(".m") else CURL if files[i].startswith(("third_party/curl/", "third_party/lua-curl/")) else LSSL if files[i].startswith(("third_party/lua-openssl/", "third_party/libssh2/")) else []
    r = subprocess.run(["clang", *flags, *extra, "-c", files[i], "-o", o], capture_output=True, text=True)
    return files[i], o if r.returncode == 0 else None, r.stderr
defined, needed, skipped, twice = {}, {}, [], []
def read(path, name, strip):
    for l in subprocess.run([nm, path], capture_output=True, text=True).stdout.splitlines():
        p = l.split()
        if len(p) < 2: continue
        kind, sym = p[-2], p[-1]
        if strip and sym.startswith("_"): sym = sym[1:]
        if kind in "Uwv": needed.setdefault(sym, set()).add(name)
        elif kind.isupper():
            if sym in defined and kind in "TDSBRC": twice.append((sym, defined[sym], name))
            defined[sym] = name
with ThreadPoolExecutor() as pool:
    for f, o, err in pool.map(build, range(len(files))):
        if o: read(o, f, True)
        elif "/CoreFoundation.h' file not found" in err:                 # needs an Apple framework: take the function names from the source
            defined.update((n, f) for n in re.findall(r"^[A-Za-z_][\w \t*]*?\b(\w+)\([^;{]*\)\s*\{", open(f, encoding="utf-8").read(), flags=re.M)); print("names read from source only:", f)
        else: skipped.append(f); print("not compiled:", f, (re.findall(r"error: .*", err) or [""])[0][:120])
if ssl: read(ssl + "/lib/libcrypto.a", "libcrypto.a", True); read(ssl + "/lib/libssl.a", "libssl.a", True)
else: defined.update({"luaopen_openssl": "lua-openssl", "moc_lossl_set_host": "lua-openssl"}); print("not looked at: lua-openssl (MOC_OPENSSL_IOS)")
# CvBridge.mm (built without OpenCV here): only the names it offers and needs, from a host object.
o = out + "/cv.o"
if subprocess.run([os.environ.get("CXX", "g++"), "-std=c++14", "-w", "-x", "c++", "-IiOS", "-c", "iOS/CvBridge.mm", "-o", o]).returncode == 0:
    before = set(needed); read(o, "iOS/CvBridge.mm", False)
    for k in set(needed) - before:
        if not k.startswith("moc_"): del needed[k]
for f in glob.glob("third_party/cffi-lua/*.cc") + ["third_party/tesseract/port/bridge.cpp", "iOS/PaddleBridge.cpp", "third_party/ncnn/moc/NcnnBridge.cpp"]: defined.update((n, f) for n in re.findall(r'extern "C"[^;{]*?\b(\w+)\(', open(f, encoding="utf-8").read()))      # C++: compiled by tests/ffi-darwin.sh, tests/paddle/run.sh and tests/tess/darwin.sh
swift = {f: open(f, encoding="utf-8").read() for f in glob.glob("iOS/*.swift") + glob.glob("Shared/*.swift")}
twice += [(n, defined[n], "Swift") for t in swift.values() for n in re.findall(r'@_cdecl\("(\w+)"\)', t) if n in defined]
cdecl = {n for t in swift.values() for n in re.findall(r'@_cdecl\("(\w+)"\)', t)}
heads = "\n".join(open(f, encoding="utf-8").read() for f in glob.glob("iOS/*.h") + glob.glob("Shared/*.h"))
declared = set(re.findall(r"\b((?:moc|md|luaL?|sqlite3)_\w+)\s*\(", re.sub(r"/\*.*?\*/|//[^\n]*", "", heads, flags=re.S)))
for f, t in swift.items():
    code = re.sub(r"//[^\n]*", "", t)
    for n in set(re.findall(r"(?<![\w.\"])((?:moc|md)_\w+)\s*\(", code)) | set(re.findall(r'@_silgen_name\("(\w+)"\)', code)):
        if n in declared or n in needed: needed.setdefault(n, set()).add(f)
system = {s[1:] if s.startswith("_") else s for s in re.findall(r"[\w$]+", open(tbd, encoding="utf-8").read())}
apple = re.compile(r"^(CF|kCF|Sec|kSec|IO[A-Z]|sqlite3_|(lib)?iconv|(deflate|inflate|crc32|adler32|compress|uncompress|zlib|zError)|__objc|objc_|class_|object_|method_|sel_|OBJC_|NSLog$|___?CFConstant)")
missing = {k: v for k, v in needed.items() if k not in defined and k not in cdecl and k not in system and not apple.match(k)}
shutil.rmtree(out)
for k in sorted(missing): print("UNDEFINED", k, "<-", ", ".join(sorted(missing[k])))
print(f"{len(files) - len(skipped)} C files, {len(defined)} definitions, {len(cdecl)} Swift functions, {len(needed)} names needed")
for n, a, b in twice: print("DUPLICATE", n, "in", a, "and", b)
if missing or skipped or twice: print("DARWIN LINK FAILED"); sys.exit(1)
print("DARWIN LINK OK")
