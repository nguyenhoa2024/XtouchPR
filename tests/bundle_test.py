"""tests/bundle.py against a pretended package made from this checkout: it passes whole, and every single thing taken away or changed is a FAIL that names it. No build needed."""
import glob, os, plistlib, re, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bundle as B

W = B.WIDGET


def image(kind=2, minimum=0xF0000, platform=2, libraries=(), rpath=None, body=b"", signed=None, cpu=0x0100000C, crypt=0):
    commands = [struct.pack("<6I", 0x32, 24, platform, minimum, 0x120500, 0), struct.pack("<6I", 0x2C, 24, 0, 0, crypt, 0)]
    def path(cmd, text, head):
        t = text.encode() + b"\0"; t += b"\0" * (-(head + len(t)) % 8); fields = (24, 0, 0, 0) if head == 24 else (12,)
        return struct.pack("<2I", cmd, head + len(t)) + struct.pack("<%dI" % len(fields), *fields) + t
    for name, weak in libraries: commands.append(path(0x80000018 if weak else 0xC, name, 24))
    if rpath: commands.append(path(0x8000001C, rpath, 12))
    size = sum(map(len, commands)) + (16 if signed is not None else 0); tail = body
    if signed is not None:
        xml = plistlib.dumps(signed); blob = struct.pack(">2I", 0xFADE7171, 8 + len(xml)) + xml; sig = struct.pack(">5I", 0xFADE0CC0, 20 + len(blob), 1, 5, 20) + blob
        commands.append(struct.pack("<4I", 0x1D, 16, 32 + size + len(body), len(sig))); tail += sig
    return struct.pack("<8I", 0xFEEDFACF, cpu, 0, kind, len(commands), size, 0, 0) + b"".join(commands) + tail


class Pretended(B.Package):
    def __init__(self, files): self.zip, self.path, self.kept, self.files = None, "", files, {k: len(v) for k, v in files.items()}
    def executable(self, name): return not name.endswith("not-executable")


def info(widget=False):
    spec = B.source("project.yml").decode(); version, build = (re.search(r'^  %s: "([^"]*)"' % k, spec, re.M)[1] for k in ("APP_VERSION", "APP_BUILD"))
    common = {"CFBundleShortVersionString": version, "CFBundleVersion": build, "MinimumOSVersion": "15.0", "CFBundleLocalizations": B.languages(), "UIDeviceFamily": [1, 2]}
    if widget: return dict(common, CFBundleIdentifier=B.APP_ID + ".widget", CFBundleExecutable="MocWidget", NSExtension={"NSExtensionPointIdentifier": "com.apple.widgetkit-extension"})
    block = spec[spec.index("Generated/Info.plist"):spec.index("ASSETCATALOG_COMPILER_APPICON_NAME")]
    out = {k: "text" for k in re.findall(r"^        ([A-Z][\w~]*):", block, re.M)}
    icon = lambda *n: {"CFBundlePrimaryIcon": {"CFBundleIconName": "AppIcon", "CFBundleIconFiles": list(n)}}
    out.update(common, CFBundleIdentifier=B.APP_ID, CFBundleExecutable="XtouchPR", MocServerURL="https://example.org", UILaunchStoryboardName="LaunchScreen",
               UIBackgroundModes=["audio", "fetch", "processing"], BGTaskSchedulerPermittedIdentifiers=[B.APP_ID + ".refresh"])
    out["CFBundleIcons"], out["CFBundleIcons~ipad"] = icon("AppIcon60x60"), icon("AppIcon60x60", "AppIcon76x76")
    return out


body = b"\0".join([d for _, _, d in B.embedded()] + [d for _, d in B.pages()] + [d for _, d in B.licences()] + list(B.LINKED.values()) + [b"_OBJC_CLASS_$_CNContactStore\0"])
libraries = [("/usr/lib/libSystem.B.dylib", False), ("/System/Library/Frameworks/New.framework/New", True)]
rights = plistlib.loads(B.source("Entitlements.plist"))


def package(**app):
    files = {"AppIcon60x60@2x.png": b"x", "AppIcon76x76@2x~ipad.png": b"x", "Assets.car": b"AppIcon LaunchLogo LaunchBackground AccentColor", "LaunchScreen.storyboardc/Info.plist": plistlib.dumps({}), "Info.plist": plistlib.dumps(info()), W + "Info.plist": plistlib.dumps(info(True)),
             "XtouchPR": image(**{**dict(libraries=libraries, body=body, signed=rights), **app}), W + "MocWidget": image(libraries=libraries[:1], signed=plistlib.loads(B.source("MocWidget.entitlements"))),
             "PrivacyInfo.xcprivacy": B.source("Resources/PrivacyInfo.xcprivacy"), W + "PrivacyInfo.xcprivacy": B.source("Resources/Widget/PrivacyInfo.xcprivacy"), "onnxruntime-notices.txt": B.source("Resources/onnxruntime-notices.txt")}
    for folder in ("models", "tessdata"):
        for f in glob.glob(os.path.join(B.ROOT, "Resources", folder, "**"), recursive=True):
            if os.path.isfile(f): r = os.path.relpath(f, os.path.join(B.ROOT, "Resources")); files[r] = B.source("Resources/" + r)
    for lang in B.languages():
        for base, own, tables in (("", "iOS", ("Localizable", "InfoPlist")), (W, "MocWidget", ("Localizable",))):
            for t in tables: n = "%s.lproj/%s.strings" % (lang, t); files[base + n] = plistlib.dumps({k: "x" for k in B.strings_table(B.source(own + "/" + n))}, fmt=plistlib.FMT_BINARY)
    return files


bad = 0
def expect(files, word, states=("FAIL",), **more):
    """`word`: in the only lines that are not OK; None: all OK."""
    global bad
    got = [(s, w + ": " + d) for s, w, d in B.checks(Pretended(files), **more) if s != "OK"]
    if (word is None and got) or (word is not None and not any(s in states and word in t for s, t in got)): bad += 1; print("FAIL", word, got[:5])


whole = package(); expect(whole, None)
def without(name): f = dict(whole); del f[name]; return f
for name in sorted(whole):                                          # every file of the package is needed
    word = "launch screen" if "storyboardc" in name else "Info.plist" if name.endswith("Info.plist") else name.split("/")[-1].split("@")[0].replace("AppIcon60x60", "home screen").replace("AppIcon76x76", "home screen").replace(".car", "")
    expect(without(name), word)
for name in ("models/ppocr_ch/dict.txt", "tessdata/eng.traineddata"): expect(dict(whole, **{name: b"other"}), name)
def plist(change, name="Info.plist"): d = plistlib.loads(whole[name]); change(d); return dict(whole, **{name: plistlib.dumps(d)})
expect(plist(lambda d: d.pop("NSContactsUsageDescription")), "CNContactStore"); expect(plist(lambda d: d.update(CFBundleVersion="1")), "version"); expect(plist(lambda d: d.update(CFBundleIdentifier="x")), "bundle ids")
expect(plist(lambda d: d.update(MinimumOSVersion="16.0")), "oldest iOS"); expect(plist(lambda d: d.update(UIBackgroundModes=["fetch"])), "background"); expect(plist(lambda d: d.update(UILaunchScreen={})), "launch screen")
expect(plist(lambda d: d.update(MocServerURL="")), "licence server", ("SKIP",)); expect(plist(lambda d: d.update(CFBundleVersion="1"), W + "Info.plist"), "the widget has the version")
expect(dict(whole, **{"a.lua": b"x"}), "private files"); expect(dict(whole, **{"embedded.p12": b"x"}), "private files")
expect(dict(whole, **{"en.lproj/Localizable.strings": plistlib.dumps({"a": "b"})}), "en.lproj")
expect(package(cpu=7), "arm64"); expect(package(minimum=0x100000), "for iOS 15.0"); expect(package(crypt=1), "not encrypted"); expect(package(signed=None), "entitlements", ("SKIP",))
expect(package(signed=dict(rights, extra=True)), "entitlements"); expect(package(signed={}), "entitlements")
expect(package(libraries=[("/System/Library/Frameworks/New.framework/New", False)]), "not known to be in iOS 15.0"); expect(package(libraries=[("/opt/a.dylib", True)]), "no public library")
expect(package(libraries=[("@rpath/a.dylib", False)], rpath="@executable_path/Frameworks"), "a.dylib is not in the package")
expect(dict(package(libraries=[("@rpath/a.dylib", False)], rpath="@executable_path/Frameworks"), **{"Frameworks/a.dylib": image(6)}), None)
expect(dict(package(libraries=[("@rpath/a.dylib", False)], rpath="@executable_path/Frameworks"), **{"Frameworks/a.dylib": image(6, minimum=0x110000)}), "a.dylib: for iOS")
for name, mark in B.LINKED.items(): expect(package(body=body.replace(mark, b"")), name)
for what, items in (("Lua and JavaScript", [d for _, _, d in B.embedded()]), ("web pages", [d for _, d in B.pages()]), ("licence texts", [d for _, d in B.licences()])): expect(package(body=body.replace(items[-1], b"")), what)
broken = bytearray(whole["XtouchPR"]); struct.pack_into("<I", broken, 36, 0); expect(dict(whole, XtouchPR=bytes(broken)), "broken load command"); expect(dict(whole, XtouchPR=whole["XtouchPR"][:40]), "")
print("BUNDLE-TEST OK" if not bad else "BUNDLE-TEST: %d wrong" % bad); sys.exit(bad != 0)
