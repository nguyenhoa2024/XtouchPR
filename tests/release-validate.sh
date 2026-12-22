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
    check(t["platform"]=="iOS" and t["deploymentTarget"]=="15.0" and t["settings"]["PRODUCT_BUNDLE_IDENTIFIER"]==base+suffix,name+" id & iOS")
app=targets["Moc"]
members={
    "Moc": ("application", {"iOS","Lua","Shared","third_party/minizip-ng","third_party/luasocket/src"}),
    "MocWidget": ("app-extension", {"MocWidget","Shared"}),
    "XtouchPRTests": ("bundle.unit-test", {"tests/native/XtouchPRTests.swift","tests/device/CryptoHostTests.swift"}),
    "XtouchPRUITests": ("bundle.ui-testing", {"tests/native/XtouchPRUITests.swift"}),
}
for name,(kind,expected) in members.items():
    t=targets[name]
    entries=[dict(path=x) if isinstance(x,str) else x for x in t["sources"]]
    sources=[x for x in entries if x.get("buildPhase","sources")=="sources"]
    check(t["type"]==kind and len(sources)==len(expected)
          and {x["path"] for x in sources}==expected
          and all(P(x["path"]).exists() and not x.get("includes") and
                  (x["path"] in ("Lua","iOS","third_party/minizip-ng") or not x.get("excludes")) for x in sources),name+" source membership")
    if name.startswith("XtouchPR"):
        check({"target":"Moc"} in t["dependencies"],name+" app dependency")
    if name=="Moc":
        excludes={x["path"]:set(x.get("excludes",[])) for x in sources}
        check(excludes["iOS"]=={"Assets.xcassets","*.lproj/**"} and
              excludes["Lua"]=={"lpeg/*.lua","lpeg/HISTORY","lpeg/LICENSE","lpeg/*.md",
                                 "lpeglabel/*.lua","lpeglabel/HISTORY","lpeglabel/LICENSE","lpeglabel/*.md",
                                 "luapanda/*.lua","luapanda/LICENSE.txt","luapanda/*.md",
                                 "xui/*.lua"} and
              excludes["third_party/minizip-ng"]=={"mz_crypt_openssl.c","LICENSE","*.md"},"source exclusions")
        s=app["settings"]
        check("HAVE_WZAES" in s["GCC_PREPROCESSOR_DEFINITIONS"] and "ZLIB_COMPAT" in s["GCC_PREPROCESSOR_DEFINITIONS"]
              and "minizip-ng" in s["HEADER_SEARCH_PATHS"] and "-lz" in s["OTHER_LDFLAGS"],"minizip build flags")
check({p.stem for p in P("Lua/lpeg").glob("*.c")}==
      set("lpcap lpcode lpcset lpprint lptree lpvm re_embed".split()),"static LPeg and embedded re")
check({p.stem for p in P("Lua/lpeglabel").glob("*.c")}==
      set("lplcap lplcode lplprint lpltree lplvm relabel_embed".split())
      and '#include "lpl_rename.h"' in P("Lua/lpeglabel/lpltypes.h").read_text(),"static LPegLabel (lpl_* symbols) and embedded relabel")
# Trình gỡ lỗi từ xa (FA25): LuaPanda nhúng (chỉ luapanda_embed.c được dịch) + LuaSocket lõi (đúng 13 tệp .c, không .lua),
# bản vá Dừng/SIGPIPE có mặt; AutoBridge chỉ gắn socket.core/LuaPanda trong phiên gỡ lỗi.
check({p.stem for p in P("Lua/luapanda").glob("*.c")}=={"luapanda_embed"}
      and P("Lua/luapanda/LuaPanda.lua").is_file() and P("Lua/luapanda/LICENSE.txt").is_file(),"embedded LuaPanda")
# Bộ dựng xpp.*/xui.* tự viết: chỉ xui_embed.c được dịch, xui.lua không vào gói; FrameShare dùng chung app <-> phần mở rộng ghi màn hình.
check({p.stem for p in P("Lua/xui").glob("*.c")}=={"xui_embed"} and P("Lua/xui/xui.lua").is_file()
      and {p.name for p in P("Shared").glob("*.[ch]")}=={"FrameShare.c","FrameShare.h"},"embedded XUI builder and FrameShare")
ls_src=P("third_party/luasocket/src")
check({p.stem for p in ls_src.glob("*.c")}==set("auxiliar buffer compat except inet io luasocket options select tcp timeout udp usocket".split())
      and not list(ls_src.glob("*.lua")) and P("third_party/luasocket/LICENSE").is_file()
      and "moc_luasocket_stopping" in (ls_src/"usocket.c").read_text() and "signal(SIGPIPE, SIG_IGN);" not in (ls_src/"usocket.c").read_text()
      and "moc_luasocket_stopping" in (ls_src/"timeout.c").read_text(),"vendored LuaSocket core (stop-aware, no global SIGPIPE)")
ab=P("iOS/AutoBridge.c").read_text()
check('if(dbg) dbg_session_setup(L);' in ab and 'static int g_engine_busy' in ab and 'lua_setfield(L, -2, "socket.core")' in ab
      and ab.count('"socket.core"')==1,"socket.core/LuaPanda only in debug sessions")
check("packages" not in spec and not any("package" in d for t in targets.values() for d in t.get("dependencies",[])) and
      not any(l.startswith("import ZIPFoundation") for p in P("iOS").glob("*.swift") for l in p.read_text().splitlines()) and
      all(P("iOS",f).is_file() for f in ("AutoBridge.c","CvBridge.mm","ZipFiles.swift")),"engine sources, no network package")
check(P("iOS/ZipBackend.c").is_file() and P("third_party/minizip-ng/LICENSE").is_file() and
      all(P("third_party/minizip-ng",f).is_file() for f in
          ("mz_zip.c","mz_zip_rw.c","mz_strm_wzaes.c","mz_crypt.c","mz_crypt_apple.c")),"minizip-ng zip backend")
for sdk,file in [("Vision","Automation"),("CryptoKit","CryptoHost")]:
    check({"sdk":sdk+".framework"} in app["dependencies"] and
          "import "+sdk in P("iOS",file+".swift").read_text(),sdk+" source and framework")
check(app["settings"]["CODE_SIGN_ENTITLEMENTS"]=="Entitlements.plist" and P("Entitlements.plist").is_file(),"entitlements path")
info=app["info"]["properties"]
for key in ["Camera","PhotoLibrary","PhotoLibraryAdd","LocalNetwork"]:
    k="NS"+key+"UsageDescription"
    check(info.get(k,"").strip(),k)
import re as _re
for lang in ("vi","en","zh-Hans"):
    have=dict(_re.findall(r'^"((?:[^"\\]|\\.)+)" = "((?:[^"\\]|\\.)*)";$',P("iOS/"+lang+".lproj/InfoPlist.strings").read_text(encoding="utf-8"),_re.M))
    need=[k for k in info if k.endswith("UsageDescription")]
    check(all(have.get(k,"").strip() for k in need) and (lang!="vi" or all(have[k]==info[k].replace('"','\\"') for k in need)),lang+" permission texts")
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
images=json.loads((icons/"Contents.json").read_text())["images"]
check(len(images)==18,"icon count")
for row in images:
    size=float(row["size"].split("x")[0])
    scale=int(row["scale"][0])
    slots.add((row["idiom"],size,scale))
    data=(icons/row["filename"]).read_bytes()
    check(data[:8]==b"\x89PNG\r\n\x1a\n" and struct.unpack(">II",data[16:24])==(size*scale,)*2,row["filename"])
check(slots=={(i,n,s) for i,ns,ss in [("iphone",[20,29,40,60],[2,3]),("ipad",[20,29,40,76],[1,2]),("ipad",[83.5],[2]),("ios-marketing",[1024],[1])] for n in ns for s in ss},"18 icon slots")
check(not subprocess.check_output(["git","status","--porcelain","--untracked-files=all","--",":(glob)**/Entitlements.plist"]),"Entitlements unchanged")
check(app["info"]["path"]=="Generated/Info.plist" and app["settings"]["ASSETCATALOG_COMPILER_APPICON_NAME"]=="AppIcon","Info source and catalog")
check(app["settings"]["SWIFT_OBJC_BRIDGING_HEADER"]=="iOS/Bridge.h" and P("iOS/Bridge.h").is_file() and app["settings"]["CLANG_ENABLE_MODULES"],"Swift bridge")
overlay=yaml.safe_load(P("project.native.yml").read_text())
check(overlay["include"]==["project.yml"] and dict(framework="Frameworks/opencv2.xcframework",link=True,embed=True,codeSign=True) in overlay["targets"]["Moc"]["dependencies"],"dynamic overlay spec")
# project.broadcast.yml là lớp phủ TUỲ CHỌN (cần App Group trong hồ sơ ký): bản dựng mặc định không được kéo theo nó.
bc=yaml.safe_load(P("project.broadcast.yml").read_text())
check(bc["include"]==["project.yml"] and "MocBroadcast" not in targets and
      bc["targets"]["MocBroadcast"]["type"]=="app-extension" and P("MocBroadcast/SampleHandler.swift").is_file(),"optional broadcast overlay spec")
check(set(spec["schemes"]["NativeTests"]["test"]["targets"])=={"XtouchPRTests","XtouchPRUITests"},"NativeTests")
PY
