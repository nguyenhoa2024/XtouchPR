#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
trap 'echo "FAIL release validation" >&2' ERR
python3 - <<'PY'
import hashlib, json, plistlib, struct, subprocess, yaml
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
own=spec["settings"]      # project level: every target takes them over, so its own flags must start with $(inherited)
check(own["MOC_PATHS_Release"]=='"-ffile-prefix-map=$(SRCROOT)=."' and own["MOC_LINK_Release"]=="-Wl,-S" and own["OTHER_CFLAGS"]=="$(inherited) $(MOC_PATHS_$(CONFIGURATION))" and own["OTHER_LDFLAGS"]=="$(inherited) $(MOC_LINK_$(CONFIGURATION))"
      and all(str(t["settings"].get(k,"$(inherited)")).startswith("$(inherited)") for t in targets.values() for k in ("OTHER_CFLAGS","OTHER_CPLUSPLUSFLAGS","OTHER_LDFLAGS")),"no build folder in the application")
members={
    "Moc": ("application", {"iOS","Lua","Shared","third_party/minizip-ng","third_party/luasocket/src","third_party/lsqlite3","third_party/lua-iconv","third_party/libffi","third_party/cffi-lua","third_party/alien","third_party/lua-spawn",
        "third_party/mbedtls/library","third_party/luasec","third_party/libyaml","third_party/lyaml","third_party/libzip","third_party/lua-zip","third_party/lua-archive"}),
    "MocCurl": ("library.static", {"third_party/curl","third_party/lua-curl"}),
    "MocOpenSSL": ("library.static", {"third_party/lua-openssl","third_party/libssh2"}),
    "MocTesseract": ("library.static", {"third_party/tesseract","third_party/leptonica"}),
    "MocNcnn": ("library.static", {"third_party/ncnn"}),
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
                  (x["path"] in ("Lua","iOS","third_party/minizip-ng","third_party/lsqlite3","third_party/lua-iconv","third_party/libffi","third_party/cffi-lua","third_party/alien","third_party/lua-spawn","MocWidget","third_party/luasec","third_party/libyaml","third_party/lyaml","third_party/libzip","third_party/lua-zip","third_party/lua-archive","third_party/tesseract","third_party/leptonica","third_party/curl","third_party/lua-curl","third_party/lua-openssl","third_party/libssh2","third_party/ncnn") or not x.get("excludes")) for x in sources),name+" source membership")
    if name=="MocWidget":
        check([x.get("excludes") for x in sources if x["path"]=="MocWidget"]==[["*.lproj/**"]] and
              t["info"]["properties"]["CFBundleLocalizations"]==app["info"]["properties"]["CFBundleLocalizations"]==["vi","en","zh-Hans","zh-Hant","ja","ko","es","pt-BR","ru","fr","de"],"Widget localizations")
    if name=="MocTesseract":
        s=t["settings"]; folders=[x.strip('"').replace("$(SRCROOT)/","") for x in s["HEADER_SEARCH_PATHS"].split()]
        check(all(P(x).is_dir() for x in folders) and {str(h.parent) for d in ("third_party/tesseract","third_party/leptonica") for h in P(d).rglob("*.h")}<=set(folders)
              and P(s["GCC_PREFIX_HEADER"]).is_file() and s["CLANG_CXX_LANGUAGE_STANDARD"]=="gnu++98" and s["USE_HEADERMAP"] is False and s["GCC_ENABLE_CPP_EXCEPTIONS"] is True
              and all(x.get("headerVisibility")=="project" for x in sources) and dict(target="MocTesseract",link=True,embed=False) in app["dependencies"],"Tesseract library")
        names=[p.stem for d in ("third_party/tesseract","third_party/leptonica") for p in P(d).rglob("*.c*")]; check(len(names)==len(set(names)),"Tesseract library: file names")
        check(not [p for d in ("third_party/tesseract","third_party/leptonica") for p in P(d).rglob("*") if p.is_file() and p.suffix not in (".c",".cpp",".h",".md",".patch",".py",".txt") and p.name not in ("LICENSE","AUTHORS")],"Tesseract library: file kinds")
        data=P("Resources/tessdata/eng.traineddata").read_bytes(); check([p.name for p in P("Resources/tessdata").iterdir()]==["eng.traineddata"] and 1000000<len(data)<3000000 and struct.unpack("<i",data[:4])[0]==10,"English data")
    if name=="MocNcnn":
        s=t["settings"]; folders=[x.strip('"').replace("$(SRCROOT)/","") for x in s["HEADER_SEARCH_PATHS"].split()]; port=P("third_party/ncnn/port/platform.h").read_text()
        check(all(P(x).is_dir() for x in folders) and s["USE_HEADERMAP"] is False and s["GCC_ENABLE_CPP_EXCEPTIONS"] is False and "NCNN_STATIC_DEFINE=1" in s["GCC_PREPROCESSOR_DEFINITIONS"].split()
              and all("**/*.h" in x["excludes"] for x in sources) and dict(target="MocNcnn",link=True,embed=False) in app["dependencies"]
              and all("#define %s 0"%m in port for m in ("NCNN_VULKAN","NCNN_SIMPLEOMP","NCNN_ARM82","NCNN_RUNTIME_CPU")) and '"1.0.20260526"' in port and P("third_party/ncnn/LICENSE.txt").is_file(),"ncnn library")
        c=list(P("third_party/ncnn").rglob("*.cpp")); check(len({p.stem for p in c})==len(c),"ncnn library: file names")
    if name=="MocCurl":
        s=t["settings"]; folders=[x.strip('"').replace("$(SRCROOT)/","") for x in s["HEADER_SEARCH_PATHS"].split()]
        check(all(P(x).is_dir() for x in folders) and s["USE_HEADERMAP"] is False and all(m+"=1" in s["GCC_PREPROCESSOR_DEFINITIONS"].split() for m in ("HAVE_CONFIG_H","BUILDING_LIBCURL","NDEBUG"))
              and all("**/*.h" in x["excludes"] for x in sources) and dict(target="MocCurl",link=True,embed=False) in app["dependencies"],"curl library")
        c=[p for d in ("third_party/curl","third_party/lua-curl") for p in P(d).rglob("*.c")]; check(len({p.stem for p in c})==len(c),"curl library: file names")
        check(not [p for d in ("third_party/curl","third_party/lua-curl") for p in P(d).rglob("*") if p.is_file() and p.suffix not in (".c",".h",".md",".patch",".lua") and p.name not in ("LICENSE","COPYING")],"curl library: file kinds")
        code="".join(p.read_text(encoding="utf-8",errors="replace") for p in c); check("Curl_moc" not in code and all(w in code for w in ("moc_curl_poll(","moc_curl_wait(","MOC_CURL_STOPPING()","moc_curl_trust(","lcurl_moc_check(")) and "HAVE_SIGACTION 1" not in P("third_party/curl/port/curl_config.h").read_text(),"curl library: Stop, trust store of iOS, no signals")
    if name=="MocOpenSSL":
        s=t["settings"]; folders=[x.strip('"').replace("$(SRCROOT)/","") for x in s["HEADER_SEARCH_PATHS"].split()]; script=P("scripts/build-openssl.sh").read_text(); libs=app["settings"]["OTHER_LDFLAGS"]
        check(folders[0]=="build/openssl/include" and all(P(x).is_dir() for x in folders[1:]) and s["USE_HEADERMAP"] is False and s["ENABLE_USER_SCRIPT_SANDBOXING"] is False and "NDEBUG=1" in s["GCC_PREPROCESSOR_DEFINITIONS"]
              and [(x["script"],x["basedOnDependencyAnalysis"]) for x in t["preBuildScripts"]]==[('bash "$SRCROOT/scripts/build-openssl.sh" ios "$SRCROOT/build/openssl"',False)] and dict(target="MocOpenSSL",link=True,embed=False) in app["dependencies"]
              and all('"$(SRCROOT)/build/openssl/lib/lib%s.a"'%x in libs for x in ("ssl","crypto")),"OpenSSL library")
        c={p.name for p in P("third_party/lua-openssl").rglob("*.c")}; inside={p.name for p in P("third_party/lua-openssl/src").glob("*.c") if '#include "%s"'%p.name in P("third_party/lua-openssl/src/ec.c").read_text()}
        check({x for x in sources[0]["excludes"] if x.endswith(".c")}=={"src/"+x for x in inside} and not {p.suffix or p.name for p in P("third_party/lua-openssl").rglob("*") if p.is_file()}-{".c",".h",".md",".patch","LICENSE"},"OpenSSL library: files")
        c=[p for x in sources for p in P(x["path"]).rglob("*.c") if not any(p.match(e) for e in x["excludes"])]; check(sources[1]["path"]=="third_party/libssh2" and "src/blowfish.c" in sources[1]["excludes"] and len({p.stem for p in c})==len(c) and "OPENSSL_INIT_NO_ATEXIT" in P("third_party/libssh2/src/ssh2_openssl.c").read_text() and "mp_fopen" in P("third_party/libssh2/src/misc.h").read_text(),"libssh2: file names, no clean-up at exit, files of scripts")
        sbom={x["name"]:x for x in json.loads(P("sbom/app-sbom.cdx.json").read_text())["components"]}; o=sbom["OpenSSL"]
        check("version=%s sum=%s"%(o["version"],o["hashes"][0]["content"]) in script and "https://" in script and "http://" not in script and "no-engine" in script and "OPENSSL_INIT_NO_ATEXIT" in P("third_party/lua-openssl/src/openssl.c").read_text(),"OpenSSL library: pinned download, no clean-up at exit")
    if name.startswith("XtouchPR"):
        check({"target":"Moc"} in t["dependencies"],name+" app dependency")
    if name=="Moc":
        excludes={x["path"]:set(x.get("excludes",[])) for x in sources}
        check(excludes["iOS"]=={"Assets.xcassets","*.lproj/**"} and
              excludes["Lua"]=={"lpeg/*.lua","lpeg/HISTORY","lpeg/LICENSE","lpeg/*.md",
                                 "lpeglabel/*.lua","lpeglabel/HISTORY","lpeglabel/LICENSE","lpeglabel/*.md",
                                 "luapanda/*.lua","luapanda/LICENSE.txt","luapanda/*.md",
                                 "xui/*.lua","handbook/*.lua","compat/*.lua","compat/jsnode/*.js","extlibs/*.lua"} and
              excludes["third_party/libffi"]=={"LICENSE","*.md","*.patch","*.py","src/*.S"} and all(excludes["third_party/"+n]=={"LICENSE","*.md"} for n in ("cffi-lua","alien","lua-spawn")) and
              excludes["third_party/lsqlite3"]=={"LICENSE","*.md","*.patch"} and excludes["third_party/lua-iconv"]=={"LICENSE","*.md"} and
              excludes["third_party/minizip-ng"]=={"mz_crypt_openssl.c","LICENSE","*.md"},"source exclusions")
        s=app["settings"]
        check("HAVE_WZAES" in s["GCC_PREPROCESSOR_DEFINITIONS"] and "ZLIB_COMPAT" in s["GCC_PREPROCESSOR_DEFINITIONS"]
              and "minizip-ng" in s["HEADER_SEARCH_PATHS"] and "libffi/include" in s["HEADER_SEARCH_PATHS"] and "-lz" in s["OTHER_LDFLAGS"],"minizip build flags")
check({p.stem for p in P("Lua/lpeg").glob("*.c")}==
      set("lpcap lpcode lpcset lpprint lptree lpvm re_embed".split()),"static LPeg and embedded re")
check({p.stem for p in P("Lua/lpeglabel").glob("*.c")}==
      set("lplcap lplcode lplprint lpltree lplvm relabel_embed".split())
      and '#include "lpl_rename.h"' in P("Lua/lpeglabel/lpltypes.h").read_text(),"static LPegLabel (lpl_* symbols) and embedded relabel")
# Trình gỡ lỗi từ xa (FA25): LuaPanda nhúng (chỉ luapanda_embed.c được dịch) + LuaSocket (lõi + mime + moc_resolve; không .lua trong src),
# bản vá Dừng/SIGPIPE/phân giải tên có mặt; LuaPanda chỉ trong phiên gỡ lỗi; script thường chỉ có socket khi công tắc bật.
check({p.stem for p in P("Lua/luapanda").glob("*.c")}=={"luapanda_embed"}
      and P("Lua/luapanda/LuaPanda.lua").is_file() and P("Lua/luapanda/LICENSE.txt").is_file(),"embedded LuaPanda")
# Bộ dựng xpp.*/xui.* tự viết: chỉ xui_embed.c được dịch, xui.lua không vào gói; FrameShare dùng chung app <-> phần mở rộng ghi màn hình.
check({p.stem for p in P("Lua/xui").glob("*.c")}=={"xui_embed"} and P("Lua/xui/xui.lua").is_file()
      and {p.stem for p in P("Lua/handbook").glob("*.c")}=={"handbook_embed","coreml_embed"} and P("Lua/handbook/handbook.lua").is_file() and P("Lua/handbook/coreml.lua").is_file()
      and {p.name for p in P("Shared").glob("*.[ch]")}=={"FrameShare.c","FrameShare.h"},"embedded XUI builder and FrameShare")
ls_src=P("third_party/luasocket/src")
check({p.stem for p in ls_src.glob("*.c")}==set("auxiliar buffer compat except inet io luasocket mime moc_resolve options select serial tcp timeout udp unix unixdgram unixstream usocket".split())
      and not list(ls_src.glob("*.lua")) and P("third_party/luasocket/LICENSE").is_file()
      and "moc_luasocket_stopping" in (ls_src/"usocket.c").read_text() and "signal(SIGPIPE, SIG_IGN);" not in (ls_src/"usocket.c").read_text()
      and "moc_luasocket_stopping" in (ls_src/"timeout.c").read_text() and "#define getaddrinfo moc_getaddrinfo" in (ls_src/"inet.c").read_text(),"vendored LuaSocket core (stop-aware, no global SIGPIPE)")
check({p.name for p in P("third_party/luasocket/lua").iterdir()}==set("socket.lua ltn12.lua mime.lua url.lua headers.lua tp.lua http.lua smtp.lua ftp.lua mbox.lua".split())
      and {p.name for p in P("Lua/extlibs").iterdir()}==set("ciphers.c ciphers.h extlibs.c extlibs.h extlibs_embed.c lunix.c luasocket_embed.c openssl.lua openssl_pk.c sqlite_root.c unix.lua".split())
      and {p.name for p in P("third_party/lsqlite3").iterdir()}==set("lsqlite3.c moc.patch LICENSE README.provenance.md".split())
      and {p.name for p in P("third_party/lunix").rglob("*") if p.is_file()}==set("unix.c unix-getopt.c moc.patch LICENSE README.provenance.md".split())
      and {p.name for p in P("third_party/lua-iconv").iterdir()}==set("luaiconv.c LICENSE README.provenance.md".split())
      and all({"sdk":s} in app["dependencies"] for s in ("libsqlite3.tbd","libiconv.tbd")),"handbook libraries (sqlite3, iconv, lunix, openssl subset, LuaSocket Lua files)")
ab=P("iOS/AutoBridge.c").read_text()
check('if(dbg) dbg_session_setup(L);' in ab and 'static int g_engine_busy' in ab and 'lua_setfield(L, -2, "socket.core")' in ab
      and ab.count('"socket.core"')==1 and ab.count(', "LuaPanda");')==1,"ungated socket.core/LuaPanda only in debug sessions")
# Cổng socket cho script thường: khoá host đọc UserDefaults "scriptSockets" (mặc định tắt, không bật được từ web), engine kiểm trước khi mở socket.core và nạp module Lua.
ex=P("Lua/extlibs/extlibs.c").read_text()
gate=ex[ex.index("static int ext_socket_core("):]
check('case "script_sockets": return UserDefaults.standard.object(forKey: "scriptSockets") as? Bool ?? true ? "1" : "0"' in P("iOS/AppInfo.swift").read_text()
      and 'moc_host_app_str("script_sockets"' in ab and gate.index("if(!H->sockets_on()) return luaL_error")<gate.index("H->open_socket(L)")
      and "if(!pure && !url && !H->sockets_on()) return luaL_error" in ex and ex.count("luaopen_socket_core(")==1
      and '@AppStorage("scriptSockets") private var scriptSockets = true' in P("iOS/Explorer.swift").read_text()
      and not any("scriptSockets" in p.read_text() for p in P("iOS").glob("Web*.swift")),"script sockets follow one setting, on by default as the original, never changed over the network")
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
for lang in ("vi","en","zh-Hans","zh-Hant","ja","ko","es","pt-BR","ru","fr","de"):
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
        expected|={"iOS/Assets.xcassets","Resources/tessdata","Resources/models","Resources/onnxruntime-notices.txt"}
        for lang in ("vi","en","zh-Hans","zh-Hant","ja","ko","es","pt-BR","ru","fr","de"):
            d="iOS/"+lang+".lproj"
            expected.add(d)
            for table in ("InfoPlist","Localizable"):
                check((P(d)/(table+".strings")).stat().st_size,d+"/"+table)
    if name=="MocWidget":
        for lang in ("vi","en","zh-Hans","zh-Hant","ja","ko","es","pt-BR","ru","fr","de"):
            d="MocWidget/"+lang+".lproj"
            expected.add(d)
            check((P(d)/"Localizable.strings").stat().st_size,d+"/Localizable")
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
info=app["info"]["properties"]; board=P("iOS",info["UILaunchStoryboardName"]+".storyboard").read_text()
import xml.etree.ElementTree as ET
view=ET.fromstring(board); logo=view.find(".//imageView"); check(view.get("launchScreen")=="YES" and "UILaunchScreen" not in info and {c.get("firstAttribute"):c.get("constant") for c in logo.iter("constraint")}=={"width":"160","height":"160"},"launch screen with a fixed size")
for kind,name in (("colorset",view.find(".//view/color").get("name")),("imageset",logo.get("image"))):
    folder=P("iOS/Assets.xcassets",name+"."+kind); rows=json.loads((folder/"Contents.json").read_text())["images" if kind=="imageset" else "colors"]
    check(rows and all((folder/r["filename"]).read_bytes()[:8]==b"\x89PNG\r\n\x1a\n" for r in rows if kind=="imageset"),"launch screen "+name)
check(len(info["UISupportedInterfaceOrientations"])==3 and len(info["UISupportedInterfaceOrientations~ipad"])==4 and app["settings"]["TARGETED_DEVICE_FAMILY"]=="1,2","iPhone and iPad orientations")
check(app["settings"]["SWIFT_OBJC_BRIDGING_HEADER"]=="iOS/Bridge.h" and P("iOS/Bridge.h").is_file() and app["settings"]["CLANG_ENABLE_MODULES"],"Swift bridge")
overlay=yaml.safe_load(P("project.native.yml").read_text())
check(overlay["include"]==["project.yml"] and dict(framework="Frameworks/opencv2.xcframework",link=True,embed=True,codeSign=True) in overlay["targets"]["Moc"]["dependencies"],"dynamic overlay spec")
lib=P("Frameworks/onnxruntime.xcframework/ios-arm64/onnxruntime.framework/onnxruntime")
check(dict(framework="Frameworks/onnxruntime.xcframework",link=True,embed=False) in app["dependencies"] and hashlib.sha256(lib.read_bytes()).hexdigest() in P("Frameworks/README.provenance.md").read_text(),"ONNX Runtime is linked and is the official file")
notes=P("Frameworks/README.provenance.md").read_text(); models=P("Resources/models/ppocr_ch"); pad=P("Frameworks/paddlelite.xcframework/ios-arm64/libpaddle_api_light_bundled.a")
check(dict(framework="Frameworks/paddlelite.xcframework",link=True,embed=False) in app["dependencies"] and hashlib.sha256(pad.read_bytes()).hexdigest() in notes,"Paddle Lite is linked and is the official file")
check(sorted(p.name for p in models.iterdir())==["cls_opt.nb","config.txt","det_opt.nb","dict.txt","rec_opt.nb"] and all(hashlib.sha256(p.read_bytes()).hexdigest() in notes for p in models.iterdir() if p.name!="config.txt"),"models of PaddleOCR")
# project.broadcast.yml là lớp phủ TUỲ CHỌN (cần App Group trong hồ sơ ký): bản dựng mặc định không được kéo theo nó.
bc=yaml.safe_load(P("project.broadcast.yml").read_text())
check(bc["include"]==["project.yml"] and "MocBroadcast" not in targets and
      bc["targets"]["MocBroadcast"]["type"]=="app-extension" and P("MocBroadcast/SampleHandler.swift").is_file(),"optional broadcast overlay spec")
check(subprocess.run(["python3","-I","tests/l10n_keys.py","."],stdout=subprocess.DEVNULL).returncode==0,"localized keys (app and widget)")
check(set(spec["schemes"]["NativeTests"]["test"]["targets"])=={"XtouchPRTests","XtouchPRUITests"},"NativeTests")
PY
