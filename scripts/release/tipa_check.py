"""Checks a finished .tipa before it is published, or prints its version.

tipa_check.py <file.tipa> --version                     version and build, for example "0.4 2"
tipa_check.py <file.tipa> <version> <build> <reader>    bundle id, versions of app and widget, license server, and the entitlements signed into the executable
                                                        (<reader>: a small program built from iOS/EntitlementReader.c, see release-tipa.sh)"""
import os, plistlib, subprocess, sys, tempfile, zipfile

z = zipfile.ZipFile(sys.argv[1]); app = "Payload/XtouchPR.app/"
info = plistlib.loads(z.read(app + "Info.plist"))
if sys.argv[2] == "--version": print(info["CFBundleShortVersionString"], info["CFBundleVersion"]); sys.exit()
version, build, reader = sys.argv[2:5]
widget = plistlib.loads(z.read(app + "PlugIns/MocWidget.appex/Info.plist"))
want = plistlib.load(open("Entitlements.plist", "rb"))
with tempfile.TemporaryDirectory() as d:
    exe = os.path.join(d, "exe"); open(exe, "wb").write(z.read(app + "XtouchPR"))
    got = plistlib.loads(subprocess.run([reader, exe], capture_output=True, check=True).stdout)
checks = {
    "archive": z.testzip() is None,
    "bundle id": info["CFBundleIdentifier"] == "com.xtouchpr.XXTExplorer",
    "version": (info["CFBundleShortVersionString"], info["CFBundleVersion"]) == (version, build),
    "widget version": (widget["CFBundleShortVersionString"], widget["CFBundleVersion"]) == (version, build),
    "license server": info["MocServerURL"] == "https://xtouchpr.purysever.com/api/v1/license",
    "entitlements": got == want,
    "language data of ocr_text": app + "tessdata/eng.traineddata" in z.namelist() and z.read(app + "tessdata/eng.traineddata") == open("Resources/tessdata/eng.traineddata", "rb").read(),
}
for k, ok in checks.items(): print("OK  " if ok else "FAIL", k)
print(len(got), "entitlements")
sys.exit(0 if all(checks.values()) else 1)
