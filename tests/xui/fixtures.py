# Tạo .xpa cho tests/xui: python3 -I tests/xui/fixtures.py <thư mục>
import os, sys, zipfile
d = sys.argv[1]
def z(name, items):
    with zipfile.ZipFile(os.path.join(d, name), "w", zipfile.ZIP_DEFLATED) as f:
        for n, b in items: f.writestr(n, b)
INFO = "return { BundleIdentifier = 'com.a', BundleVersion = '%s', BundleName = 'A', Executable = 'main.lua' }"
z("ok.xpa", [("Payload/", ""), ("Payload/Gói A.xpp/", ""), ("Payload/Gói A.xpp/Info.lua", INFO % "2"), ("Payload/Gói A.xpp/main.lua", "return 2"),
             ("Payload/Gói A.xpp/res/x.bin", bytes(range(256)) * 300), ("Payload/Gói A.xpp/.DS_Store", "x"), ("__MACOSX/Payload/._Gói A.xpp", "x"), ("README.txt", "x")])
z("two.xpa", [("Payload/A.xpp/Info.lua", INFO % "1"), ("Payload/B.xpp/Info.lua", INFO % "1")])
z("clash.xpa", [("Payload/M1.xpp/Info.lua", INFO % "1"), ("Payload/B.xpp/Info.lua", INFO % "1"), ("Payload/new-M1.xpp/Info.lua", INFO % "1"), ("Payload/old-B.xpp/Info.lua", INFO % "1"), ("Payload/in.xpp/Info.lua", INFO % "1")])
z("noinfo.xpa", [("Payload/N.xpp/main.lua", "return 1")])
z("badinfo.xpa", [("Payload/Gói A.xpp/Info.lua", "return 1")])
z("none.xpa", [("A.xpp/Info.lua", INFO % "1")])
z("evil.xpa", [("Payload/E.xpp/Info.lua", INFO % "1"), ("Payload/E.xpp/../../thoat.txt", "x")])
z("case.xpa", [("Payload/C.xpp/Info.lua", INFO % "1"), ("Payload/C.xpp/a.txt", "x"), ("Payload/C.xpp/A.txt", "y")])
z("overlap.xpa", [("Payload/O.xpp/Info.lua", INFO % "1"), ("Payload/O.xpp/a", "x"), ("Payload/O.xpp/a/b", "y")])
