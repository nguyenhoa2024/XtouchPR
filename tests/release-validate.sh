#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
trap 'echo "FAIL release validation" >&2' ERR
python3 - <<'PY'
import json, plistlib, struct, subprocess, yaml
from pathlib import Path as P
def check(value, name):
    if not value: raise SystemExit("FAIL "+name)
    print("PASS",name)
spec=yaml.safe_load(P("project.yml").read_text())
targets=spec["targets"]
base="com.xtouchpr.XXTExplorer"
for name,suffix in zip(["Moc","MocWidget","XtouchPRTests","XtouchPRUITests"],["",".widget",".XtouchPRTests",".XtouchPRUITests"]):
    t=targets[name]
    check(t["deploymentTarget"]=="15.0" and t["settings"]["PRODUCT_BUNDLE_IDENTIFIER"]==base+suffix,name+" id & iOS")
app=targets["Moc"]
info=app["info"]["properties"]
for key in ["Camera","PhotoLibrary","PhotoLibraryAdd","LocalNetwork"]:
    k="NS"+key+"UsageDescription"
    check(info.get(k,"").strip(),k)
check(targets["MocWidget"]["info"]["properties"]["NSExtension"]["NSExtensionPointIdentifier"]=="com.apple.widgetkit-extension" and {"target":"MocWidget"} in app["dependencies"],"Widget")
for name,privacy in [("Moc","Resources/PrivacyInfo.xcprivacy"),("MocWidget","Resources/Widget/PrivacyInfo.xcprivacy")]:
    paths=set()
    for s in targets[name]["sources"]:
        if s.get("buildPhase")!="resources": continue
        if "includes" in s:
            for pattern in s["includes"]:
                check(pattern.endswith(".lproj/**"),"localized resource pattern")
                paths.add(s["path"]+"/"+pattern[:-3])
        else: paths.add(s["path"])
    expected={privacy}
    if name=="Moc":
        expected.add("iOS/Assets.xcassets")
        for lang in ("vi","en","zh-Hans"):
            d="iOS/"+lang+".lproj"
            expected.add(d)
            for table in ("InfoPlist","Localizable"):
                check((P(d)/(table+".strings")).stat().st_size,d+"/"+table)
    check(paths==expected and plistlib.loads(P(privacy).read_bytes()),name+" resources")
icons=P("iOS/Assets.xcassets/AppIcon.appiconset")
slots=set()
for row in json.loads((icons/"Contents.json").read_text())["images"]:
    size=float(row["size"].split("x")[0])
    scale=int(row["scale"][0])
    slots.add((row["idiom"],size,scale))
    data=(icons/row["filename"]).read_bytes()
    check(data[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(size*scale,)*2,row["filename"])
check(slots=={(i,n,s) for i,ns,ss in [("iphone",[20,29,40,60],[2,3]),("ipad",[20,29,40,76],[1,2]),("ipad",[83.5],[2]),("ios-marketing",[1024],[1])] for n in ns for s in ss},"18 icon slots")
check(not subprocess.check_output(["git","status","--porcelain","--untracked-files=all","--",":(glob)**/Entitlements.plist"]),"Entitlements unchanged")
check(spec["packages"]["ZIPFoundation"]==dict(url="https://github.com/weichsel/ZIPFoundation.git",revision="e7048f0569f0ba37df26f8357f560b9d25e9a284"),"ZIPFoundation 0.9.21")
check(app["info"]["path"]=="Generated/Info.plist" and app["settings"]["ASSETCATALOG_COMPILER_APPICON_NAME"]=="AppIcon","Info source and catalog")
check(app["settings"]["SWIFT_OBJC_BRIDGING_HEADER"]=="iOS/Bridge.h" and P("iOS/Bridge.h").is_file() and app["settings"]["CLANG_ENABLE_MODULES"],"Swift bridge")
overlay=yaml.safe_load(P("project.native.yml").read_text())
check(overlay["include"]==["project.yml"] and dict(framework="Frameworks/opencv2.xcframework",link=True,embed=True,codeSign=True) in overlay["targets"]["Moc"]["dependencies"],"dynamic overlay spec")
check(set(spec["schemes"]["NativeTests"]["test"]["targets"])=={"XtouchPRTests","XtouchPRUITests"},"NativeTests")
PY
