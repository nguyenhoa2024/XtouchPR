"""Reads a built XtouchPR.app (or .tipa) and compares it with this checkout. Data only: nothing of the package is run. Any system with Python 3.8.

bundle.py <XtouchPR.app | file.tipa> [--allow-other-version]     every check with OK, FAIL or SKIP; exit code 1 with a FAIL. A SKIP is a check that could not be made, never a pass.
scripts/package-manifest.py uses the same reader for docs/PACKAGE-CONTENT-MANIFEST.md."""
import functools, glob, os, plistlib, re, struct, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WIDGET = "PlugIns/MocWidget.appex/"
APP_ID = "com.xtouchpr.XXTExplorer"

# Libraries of iOS that the application cannot start without, all seen to load on iOS 15.8 (build 53). Another one is a FAIL until somebody has made sure that iOS 15.0 has it:
# a library that is not there ends the application before its first line.
STRONG = set("""/usr/lib/libc++.1.dylib /usr/lib/libz.1.dylib /usr/lib/libsqlite3.dylib /usr/lib/libiconv.2.dylib /usr/lib/libobjc.A.dylib /usr/lib/libSystem.B.dylib
/usr/lib/swift/libswiftCore.dylib /usr/lib/swift/libswiftCoreFoundation.dylib /usr/lib/swift/libswiftCoreMedia.dylib /usr/lib/swift/libswiftDarwin.dylib /usr/lib/swift/libswiftDispatch.dylib
/usr/lib/swift/libswiftObjectiveC.dylib /usr/lib/swift/libswiftUniformTypeIdentifiers.dylib /usr/lib/swift/libswift_Concurrency.dylib /usr/lib/swift/libswiftos.dylib
/usr/lib/swift/libswiftFoundation.dylib /usr/lib/swift/libswiftUIKit.dylib /usr/lib/swift/libswiftCoreGraphics.dylib /usr/lib/swift/libswiftNetwork.dylib /usr/lib/swift/libswiftPhotosUI.dylib""".split()) | {
    "/System/Library/Frameworks/%s.framework/%s" % (n, n) for n in """CoreML Vision CryptoKit NaturalLanguage Security Foundation AVFAudio AVFoundation AudioToolbox BackgroundTasks CallKit Combine Contacts
CoreFoundation CoreGraphics CoreImage CoreLocation CoreMedia CoreVideo ImageIO MapKit MediaPlayer MessageUI NetworkExtension Photos PhotosUI QuartzCore QuickLook ReplayKit SafariServices SwiftUI UIKit
UserNotifications WebKit WidgetKit""".split()}

# iOS ends the application when it uses one of these without the text for the question.
USAGE = {"AVCaptureDevice": ["NSCameraUsageDescription"], "PHPhotoLibrary": ["NSPhotoLibraryUsageDescription", "NSPhotoLibraryAddUsageDescription"], "CNContactStore": ["NSContactsUsageDescription"],
         "CLLocationManager": ["NSLocationWhenInUseUsageDescription"], "EKEventStore": ["NSCalendarsUsageDescription"], "CMMotionManager": ["NSMotionUsageDescription"],
         "CMMotionActivityManager": ["NSMotionUsageDescription"], "CBCentralManager": ["NSBluetoothAlwaysUsageDescription"], "CBPeripheralManager": ["NSBluetoothAlwaysUsageDescription"],
         "SFSpeechRecognizer": ["NSSpeechRecognitionUsageDescription"], "LAContext": ["NSFaceIDUsageDescription"], "ATTrackingManager": ["NSUserTrackingUsageDescription"],
         "MPMediaQuery": ["NSAppleMusicUsageDescription"], "MPMediaLibrary": ["NSAppleMusicUsageDescription"], "HMHomeManager": ["NSHomeKitUsageDescription"], "HKHealthStore": ["NSHealthShareUsageDescription"],
         "AVAudioRecorder": ["NSMicrophoneUsageDescription"]}

# Libraries compiled into the executable: a text of their C or C++ code that no embedded Lua text has.
LINKED = {"LPeg": b"LPeg 1.1.0", "LuaSocket": b"LuaSocket 3.1.0", "LuaSQLite3": b"attempt to use closed sqlite virtual machine", "cffi-lua": b"variadic callbacks are not supported",
          "libyaml": b"found character that cannot start any token", "Mbed TLS": b"mbedtls_ssl_derive_keys", "libcurl": b"added HAPROXY filter", "Lua-cURLv3": b"write method not found in object",
          "libssh2": b"libssh2/%s", "OpenSSL": b"OpenSSL 1.1.1w  11 Sep 2023", "libzip": b"Zip archive inconsistent", "Tesseract": b"Not enough full lines to know which lines start paras.",
          "ncnn": b"ModelBin read flag_struct failed", "ONNX Runtime": b"onnxruntime::", "Paddle Lite": b"2.14-rc", "OpenCV functions (Lua/compat/image_cv*.c)": b"the cv.mat has been destroyed"}


class Package:
    """Files of the application: a folder or a .tipa."""
    def __init__(self, path):
        self.path = path
        if os.path.isdir(path):
            self.zip, self.files = None, {}
            for d, _, names in os.walk(path):
                for n in names:
                    full = os.path.join(d, n); self.files[os.path.relpath(full, path)] = os.lstat(full).st_size
        else:
            self.zip = zipfile.ZipFile(path); self.root = "Payload/XtouchPR.app/"
            self.files = {i.filename[len(self.root):]: i.file_size for i in self.zip.infolist() if i.filename.startswith(self.root) and not i.is_dir()}
        self.kept = {}

    def read(self, name):
        if name not in self.kept:
            if name not in self.files: return None
            if self.zip: self.kept[name] = self.zip.read(self.root + name)
            else:
                with open(os.path.join(self.path, name), "rb") as f: self.kept[name] = f.read()
        return self.kept[name]

    def plist(self, name):
        try: return plistlib.loads(self.read(name))
        except Exception: return None

    def executable(self, name):
        if self.zip: return (self.zip.getinfo(self.root + name).external_attr >> 16) & 0o111 != 0
        return os.access(os.path.join(self.path, name), os.X_OK)


class MachO:
    """A thin arm64 image: header, libraries, folders for @rpath, oldest iOS, signed entitlements."""
    KINDS = {0xC: "needed", 0x80000018: "weak", 0x8000001F: "needed", 0x20: "needed"}

    def __init__(self, data):
        if len(data) < 32 or struct.unpack_from("<I", data)[0] != 0xFEEDFACF: raise ValueError("not a thin 64-bit Mach-O")
        _, self.cpu, _, self.type, count, _, _, _ = struct.unpack_from("<8I", data)
        self.libraries, self.rpaths, self.minimum, self.platform, self.sdk, self.encrypted, self.signature, self.name = [], [], None, None, None, 0, None, None
        at = 32
        for _ in range(count):
            if at + 8 > len(data): raise ValueError("load commands end early")
            cmd, size = struct.unpack_from("<2I", data, at)
            if size < 8 or at + size > len(data): raise ValueError("broken load command")
            def text(field):
                start = at + struct.unpack_from("<I", data, at + field)[0]
                return data[start:at + size].split(b"\0")[0].decode("utf-8", "replace")
            if cmd in self.KINDS: self.libraries.append((text(8), self.KINDS[cmd]))
            elif cmd == 0xD: self.name = text(8)
            elif cmd == 0x8000001C: self.rpaths.append(text(8))
            elif cmd == 0x32: self.platform, self.minimum, self.sdk = struct.unpack_from("<3I", data, at + 8)
            elif cmd == 0x2C: self.encrypted = struct.unpack_from("<I", data, at + 16)[0]
            elif cmd == 0x1D: self.signature = struct.unpack_from("<2I", data, at + 8)
            at += size
        self.data = data

    @staticmethod
    def version(n): return "%d.%d" % (n >> 16, n >> 8 & 255) + (".%d" % (n & 255) if n & 255 else "") if n is not None else "?"

    def entitlements(self):
        """None: not signed, or signed without entitlements."""
        if not self.signature: return None
        at, size = self.signature; blob = self.data[at:at + size]
        if len(blob) < 12 or struct.unpack_from(">I", blob)[0] != 0xFADE0CC0: return None
        for i in range(struct.unpack_from(">I", blob, 8)[0]):
            slot, start = struct.unpack_from(">2I", blob, 12 + 8 * i)
            if slot == 5 and struct.unpack_from(">I", blob, start)[0] == 0xFADE7171:
                return plistlib.loads(blob[start + 8:start + struct.unpack_from(">I", blob, start + 4)[0]])
        return None


@functools.lru_cache(maxsize=None)
def source(name):
    with open(os.path.join(ROOT, name), "rb") as f: return f.read()


@functools.lru_cache(maxsize=None)
def strings_table(data):
    """Keys of a .strings file: a property list in the package, the text form in the checkout."""
    if data[:6] == b"bplist" or data.lstrip()[:5] == b"<?xml": return set(plistlib.loads(data))
    text = re.sub(r"/\*.*?\*/", "", data.decode("utf-8-sig"), flags=re.S)
    return {re.sub(r'\\(["\\n])', lambda m: "\n" if m[1] == "n" else m[1], k) for k in re.findall(r'^\s*(?:"((?:[^"\\]|\\.)*)"|\w+)\s*=', text, re.M) if k} | set(re.findall(r'^\s*(\w+)\s*=', text, re.M))


def listed(f):
    """The checkout does not change while this runs: read once."""
    return functools.lru_cache(maxsize=None)(functools.wraps(f)(lambda: list(f())))


@listed
def embedded():
    """(file, array, bytes) of every Lua or JavaScript text that is compiled in."""
    for path in sorted(glob.glob(os.path.join(ROOT, "Lua/**/*_embed.c"), recursive=True)):
        with open(path, encoding="utf-8") as f: text = f.read()
        for name, body in re.findall(r"static const (?:unsigned char|uint8_t) (\w+)\[\w*\]\s*=\s*\{([\d,\s]*)\}", text):
            yield os.path.relpath(path, ROOT), name, bytes(int(x) for x in body.replace("\n", "").replace(" ", "").split(",") if x)


@listed
def pages():
    """(file, longest part between two inserted values) of every web page."""
    for path in sorted(glob.glob(os.path.join(ROOT, "iOS/Web*Page.swift"))):
        with open(path, encoding="utf-8") as f: m = re.search(r'static let html = #"""\n(.*?)\n"""#', f.read(), re.S)
        if m: yield os.path.relpath(path, ROOT), max(re.split(r"\\#\([^)\n]*\)", m[1]), key=len).encode()


@listed
def licences():
    """(name, first line) of every licence text of Settings > Licences."""
    for name in ("iOS/LibraryCredits.swift", "iOS/LibraryCreditsStd.swift"):
        for key, body in re.findall(r'static let (\w+) = #?"""\n(.*?)"""', source(name).decode(), re.S):
            lines = [l.strip() for l in body.split("\n") if len(l.strip()) > 12 and "\\" not in l]
            if lines: yield key, lines[0].encode()


def languages():
    return sorted(os.path.basename(d)[:-6] for d in glob.glob(os.path.join(ROOT, "iOS/*.lproj")))


def images(p):
    """name -> MachO of every image in the package."""
    out = {}
    for name in p.files:
        data = p.read(name)
        if data[:4] in (b"\xcf\xfa\xed\xfe", b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf", b"\xce\xfa\xed\xfe"): out[name] = MachO(data) if data[:4] == b"\xcf\xfa\xed\xfe" else None
    return out


def resolve(p, image, library, m, main):
    """Where the package has the library of a load command, or None."""
    here = os.path.dirname(image)
    def expand(t):
        t = t.replace("@executable_path", os.path.dirname(main) or ".").replace("@loader_path", here or ".")
        return os.path.normpath(t)
    if library.startswith("@rpath/"): tries = [expand(r + library[6:]) for r in m.rpaths]
    else: tries = [expand(library)]
    return next((t for t in tries if t in p.files), None)


def checks(p, other_version=False):
    """Yields (state, what, detail)."""
    def test(ok, what, detail=""): return ("OK" if ok else "FAIL", what, "" if ok else detail)
    spec = source("project.yml").decode()
    want = [re.search(r'^  %s: "([^"]*)"' % k, spec, re.M)[1] for k in ("APP_VERSION", "APP_BUILD")]
    if p.zip: yield test(p.zip.testzip() is None, "archive is whole")
    info, widget = p.plist("Info.plist"), p.plist(WIDGET + "Info.plist")
    yield test(info is not None, "Info.plist"); yield test(widget is not None, "Info.plist of the widget", "the widget is missing")
    if info is None or widget is None: return

    # files
    need = {}                                                       # path in the package -> file of the checkout, the same bytes
    for folder in ("models", "tessdata"):
        for d, _, names in os.walk(os.path.join(ROOT, "Resources", folder)):
            for n in names:
                full = os.path.join(d, n)
                if not n.startswith("."): need[os.path.relpath(full, os.path.join(ROOT, "Resources"))] = os.path.relpath(full, ROOT)
    need["onnxruntime-notices.txt"] = "Resources/onnxruntime-notices.txt"
    for name, own in sorted(need.items()):
        data = p.read(name); yield test(data == source(own), name, "missing" if data is None else "not the file of this checkout")
    for name, own in (("PrivacyInfo.xcprivacy", "Resources/PrivacyInfo.xcprivacy"), (WIDGET + "PrivacyInfo.xcprivacy", "Resources/Widget/PrivacyInfo.xcprivacy")):
        yield test(p.plist(name) == plistlib.loads(source(own)), name, "missing or another content")
    for lang in languages():
        for base, own, tables in (("", "iOS", ("Localizable", "InfoPlist")), (WIDGET, "MocWidget", ("Localizable",))):
            for table in tables:
                name = "%s.lproj/%s.strings" % (lang, table); data = p.read(base + name)
                if data is None: yield "FAIL", base + name, "missing"; continue
                gone = strings_table(source(own + "/" + name)) - strings_table(data)
                yield test(not gone, base + name, "%d texts missing, for example %r" % (len(gone), sorted(gone)[:1]))
    yield test(sorted(info.get("CFBundleLocalizations", [])) == languages() == sorted(widget.get("CFBundleLocalizations", [])), "languages of Info.plist", str(info.get("CFBundleLocalizations")))
    car = p.read("Assets.car") or b""
    names = [os.path.basename(d).rsplit(".", 1)[0] for d in glob.glob(os.path.join(ROOT, "iOS/Assets.xcassets/*set"))]
    for n in sorted(names): yield test(n.encode() in car, "Assets.car: " + n, "missing")
    for key, tail in (("CFBundleIcons", "@2x.png"), ("CFBundleIcons~ipad", "@2x~ipad.png")):
        icon = info.get(key, {}).get("CFBundlePrimaryIcon", {}); files = icon.get("CFBundleIconFiles", [])
        yield test(icon.get("CFBundleIconName") == "AppIcon" and files and (files[-1] + tail) in p.files, "icon of the home screen, " + key, str(icon))
    launch = str(info.get("UILaunchStoryboardName", ""))
    yield test(launch and "UILaunchScreen" not in info and (launch + ".storyboardc/Info.plist") in p.files, "launch screen", launch or "no storyboard")
    odd = [f for f in p.files if re.search(r"\.(lua|py|sh|c|h|m|mm|cpp|swift|md|env|p12|pem|key|mobileprovision|yml|a|o|so|map)$|(^|/)(\.git|\.env|node_modules)", f) and not f.endswith("embedded.mobileprovision")]
    yield test(not odd, "no sources, keys or private files", ", ".join(odd[:5]))

    # Info.plist
    yield test((info.get("CFBundleIdentifier"), widget.get("CFBundleIdentifier")) == (APP_ID, APP_ID + ".widget"), "bundle ids", str((info.get("CFBundleIdentifier"), widget.get("CFBundleIdentifier"))))
    got = [info.get("CFBundleShortVersionString"), info.get("CFBundleVersion")]
    yield test([widget.get("CFBundleShortVersionString"), widget.get("CFBundleVersion")] == got, "the widget has the version of the application", str(got))
    if got == want or not other_version: yield test(got == want, "version %s, build %s" % tuple(want), "it is " + " ".join(map(str, got)))
    else: yield "SKIP", "version", "package %s (%s), checkout %s (%s)" % (*got, *want)
    yield test(info.get("MinimumOSVersion") == widget.get("MinimumOSVersion") == "15.0", "oldest iOS 15.0", str(info.get("MinimumOSVersion")))
    yield test(info.get("UIDeviceFamily") == [1, 2], "iPhone and iPad", str(info.get("UIDeviceFamily")))
    yield test(widget.get("NSExtension", {}).get("NSExtensionPointIdentifier") == "com.apple.widgetkit-extension", "extension point of the widget")
    block = spec[spec.index("Generated/Info.plist"):spec.index("ASSETCATALOG_COMPILER_APPICON_NAME")]
    keys = re.findall(r"^        ([A-Z][\w~]*):", block, re.M); gone = [k for k in keys if k not in info]
    yield test(len(keys) > 20 and not gone, "all %d keys of project.yml are in Info.plist" % len(keys), ", ".join(gone))
    yield test(info.get("UIBackgroundModes") == ["audio", "fetch", "processing"] and info.get("BGTaskSchedulerPermittedIdentifiers") == [APP_ID + ".refresh"], "background modes and task")
    server = str(info.get("MocServerURL", ""))
    if server: yield test(server.startswith("https://"), "address of the licence server", server)
    else: yield "SKIP", "address of the licence server", "empty: MOC_SERVER_URL was not given to this build"

    # executables
    try: all_images = images(p)
    except ValueError as e: yield "FAIL", "images", str(e); return
    for name, m in sorted(all_images.items()): yield test(m is not None and m.cpu == 0x0100000C, name + ": arm64 only", "another processor")
    if None in all_images.values(): return
    code = {}
    for title, base, plist in (("application", "", info), ("widget", WIDGET, widget)):
        exe = base + str(plist.get("CFBundleExecutable")); m = all_images.get(exe)
        yield test(m is not None and m.type == 2 and p.executable(exe), title + ": executable " + os.path.basename(exe), "missing, or not executable")
        if m is None: return
        code[title], queue, seen = b"", [exe], set()
        while queue:                                                # the executable and what it loads from the package
            image = queue.pop()
            if image in seen: continue
            seen.add(image); m = all_images.get(image)
            if m is None: continue
            code[title] += m.data
            short = os.path.basename(image)
            yield test(m.platform == 2 and MachO.version(m.minimum) == "15.0", short + ": for iOS 15.0", "platform %s, iOS %s" % (m.platform, MachO.version(m.minimum)))
            yield test(m.encrypted == 0, short + ": not encrypted")
            bad = []
            for library, kind in m.libraries:
                if library.startswith("@"):
                    at = resolve(p, image, library, m, exe)
                    if at: queue.append(at)
                    elif kind != "weak": bad.append(library + " is not in the package")
                elif not library.startswith(("/usr/lib/", "/System/Library/Frameworks/")): bad.append(library + " is no public library of iOS")
                elif kind != "weak" and library not in STRONG: bad.append(library + " is not known to be in iOS 15.0")
            yield test(not bad, "%s: all %d libraries can be loaded" % (short, len(m.libraries)), "; ".join(bad))
        signed = all_images[exe].entitlements(); own = plistlib.loads(source("Entitlements.plist" if title == "application" else "MocWidget.entitlements"))
        if all_images[exe].signature is None: yield "SKIP", title + ": entitlements", "this build is not signed"
        else: yield test(signed == own, "%s: the %d entitlements of the checkout are signed in" % (title, len(own)),
                         "signed %d; differs: %s" % (len(signed or {}), ", ".join(sorted(k for k in set(own) | set(signed or {}) if own.get(k) != (signed or {}).get(k))[:5])))

    main = code["application"]
    for cls, texts in USAGE.items():
        if b"_OBJC_CLASS_$_" + cls.encode() + b"\0" in main:
            gone = [t for t in texts if not str(info.get(t, "")).strip()]
            yield test(not gone, cls + ": text for the question of iOS", ", ".join(gone) + " missing: iOS would end the application")
    yield test(bool(str(info.get("NSLocalNetworkUsageDescription", "")).strip()), "local network: text for the question of iOS")
    for what, items in (("Lua and JavaScript parts", [(f + " " + n, d) for f, n, d in embedded()]), ("web pages", list(pages())), ("licence texts", list(licences()))):
        gone = [n for n, d in items if d not in main]
        if gone and other_version and got != want: yield "SKIP", what, "%d of %d are of another version" % (len(gone), len(items))
        else: yield test(items and not gone, "%s: all %d in the executable" % (what, len(items)), "missing or of another version: " + ", ".join(gone[:8]))
    for name, mark in LINKED.items(): yield test(mark in main, "library in the executable: " + name, "not found")


def main(argv):
    names = [a for a in argv if not a.startswith("--")]
    if len(names) != 1: print(__doc__, file=sys.stderr); return 2
    count = {"OK": 0, "FAIL": 0, "SKIP": 0}
    for state, what, detail in checks(Package(names[0]), "--allow-other-version" in argv):
        count[state] += 1; print("%-4s %s%s" % (state, what, ": " + detail if detail else ""))
    print("BUNDLE %s: %d checked, %d failed, %d skipped" % ("FAIL" if count["FAIL"] else "OK", count["OK"], count["FAIL"], count["SKIP"]))
    return 1 if count["FAIL"] else 0


if __name__ == "__main__": sys.exit(main(sys.argv[1:]))
