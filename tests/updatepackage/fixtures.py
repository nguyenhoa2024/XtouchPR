#!/usr/bin/env python3
"""Tạo gói mẫu cho tests/updatepackage: fixtures.py <thư mục>."""
import io, os, plistlib, sys, zipfile
d = sys.argv[1]; os.makedirs(d, exist_ok=True)
def ipa(name, ver="0.4", build="2", ident="com.xtouchpr.XXTExplorer", exe=True, fmt=plistlib.FMT_BINARY, apps=1, plist=None, comp=zipfile.ZIP_DEFLATED):
    with zipfile.ZipFile(os.path.join(d, name), "w", comp) as z:
        for i in range(apps):
            app = "Payload/Xtouch%s.app/" % (i or "PR")
            info = {"CFBundleIdentifier": ident, "CFBundleDisplayName": "XtouchPR", "CFBundleShortVersionString": ver, "CFBundleVersion": build, "CFBundleExecutable": "XtouchPR", "MinimumOSVersion": "15.0"}
            z.writestr(app + "Info.plist", plist if plist is not None else plistlib.dumps(info, fmt=fmt))
            z.writestr(app + "PlugIns/W.appex/Info.plist", b"khac")
            if exe: z.writestr(app + "XtouchPR", os.urandom(5000))
ipa("moi.tipa"); ipa("cu.ipa", ver="0.2", fmt=plistlib.FMT_XML); ipa("cung.ipa", ver="0.3", build="1", comp=zipfile.ZIP_STORED); ipa("build.ipa", ver="0.3", build="10")
ipa("khac.ipa", ident="com.khac.app"); ipa("thieu.ipa", exe=False); ipa("hai.ipa", apps=2); ipa("hong.ipa", plist=b"\x00rac")
with zipfile.ZipFile(d + "/goi.xpa", "w") as z: z.writestr("Payload/A.xpp/Info.lua", "return {}")
with zipfile.ZipFile(d + "/trong.ipa", "w") as z: z.writestr("a.txt", "x")
open(d + "/a.deb", "wb").write(b"!<arch>\ndebian-binary   ")
raw = open(d + "/moi.tipa", "rb").read(); open(d + "/cut.ipa", "wb").write(raw[:len(raw) // 2]); open(d + "/rac.ipa", "wb").write(b"PK\x03\x04rac"); open(d + "/rong.ipa", "wb").close()
