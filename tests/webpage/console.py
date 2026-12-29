# console.py <iOS/WebConsolePage.swift> [folder for pictures]: the web console in WebKitGTK against a pretended device. Checks every page for script errors and overflow,
# and that buttons, rows and touches send the commands of the original (path + JSON body). Needs DISPLAY.
import base64, http.server, json, os, re, struct, sys, threading, time, zlib
import gi
gi.require_version("Gtk", "3.0"); gi.require_version("WebKit2", "4.0")
from gi.repository import GLib, Gtk, WebKit2

src_file = sys.argv[1]; src = open(src_file, encoding="utf-8").read(); shots = sys.argv[2] if len(sys.argv) > 2 else ""
html = src[src.index('#"""') + 4:src.rindex('"""#')].lstrip("\n").replace("<script>", "<script>window.__err=[];addEventListener('error',function(e){__err.push(String(e.message))});addEventListener('unhandledrejection',function(e){__err.push('promise '+e.reason)});"
    "window.__say='';window.confirm=function(t){__say=t;return true};window.prompt=function(t){__say=t;return window.__answer||null};</script>\n<script>", 1)
def png(w, h):
    raw = b"".join(b"\0" + bytes((20, 60, 120)) * w for _ in range(h)); c = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return b"\x89PNG\r\n\x1a\n" + c(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + c(b"IDAT", zlib.compress(raw)) + c(b"IEND", b"")
FULL, SMALL, WIDE, TALL = png(750, 1334), png(300, 534), png(450, 800), png(600, 1300)
f = lambda n, m="file", s=2048, t=1766450000: dict(name=n, mode=m, size=s, modification=t, change=1798128952)      # change: when the rights were set, the same for all
DATA = {"/file_list": {"list": [f(".", "directory"), f("..", "directory"), f("main.lua"), f("new.lua", s=9, t=1766460000), f("lib", "directory"), f("demo.xpp", "directory"), f("a b.txt"), f("pic.png"), f("old.db")]}, "/get_selected_script_file": {"filename": "main.lua"},
    "/applist": [dict(name="Demo", bid="com.demo", type="User", version="1", bundle_path="/b", data_path="/d"), dict(name="Settings", bid="com.apple.Preferences", type="System", version="1", bundle_path="/s", data_path=""), dict(name="Troll", bid="org.troll", type="System", version="", bundle_path="/t", data_path="")],
    "/device_auth_info": dict(name="<b>x</b>", system="15.8", model="iPhone8,1", version="0.7", active=True, expires=0, serial="SERIAL1", udid="f" * 40), "/get_volume_action_conf": dict(enabled=True, click_volume_up="0", click_volume_down="1", hold_volume_up="2", hold_volume_down="2"),
    "/bind_code": dict(active=True, expires=0, key="\u2022" * 12 + "5555"), "/get_startup_conf": dict(startup_run=False, startup_script=""), "/get_user_conf": dict(no_idle=True, unsupported=["launch_daemons"])}
LANGS = dict(re.findall(r'(?ms)^"([\w-]+)": #"""\n(.*?)\n"""#', open(os.path.join(os.path.dirname(src_file), "WebLang.swift"), encoding="utf-8").read()))      # GET /moc_lang/<code>.js, as iOS/WebLang.swift
FLOW = {"on": True, "asked": 0, "shots": 0, "send": []}                       # /api/screen/stream: there or not, how often it and /snapshot were asked, pieces to send next (None ends the stream)
frame = lambda b: struct.pack(">I", len(b)) + b
NEAR = [dict(id="B", ip="192.168.1.6", port=46980, name="<i>Second</i>", login=True, tls=False), dict(id="C", ip="192.168.1.7", port=46980, name="Locked away", login=True, tls=True)]
CODES = {}                                                              # path -> the code of its answer, when not 0
puts, STREAMS = [], []                                                  # what the next log streams bring, one after the other
seen, state, gate, last = [], {"running": False}, {"open": True}, [0]
class Device(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, b, t="application/json", c=200):
        last[0] = time.monotonic()
        try: self.send_response(c); self.send_header("Content-Type", t); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
        except OSError: pass                                # the page was left
    def do_GET(self):
        p = self.path.split("?")[0]
        if p.endswith(".html"): return self.out(html.encode(), "text/html; charset=utf-8")
        if p.startswith("/moc_lang/"): return self.out(("window.MOC_T=" + LANGS[p[10:-3]] + ";").encode(), "application/javascript; charset=utf-8") if p[10:-3] in LANGS else self.out(b"", c=404)
        if self.headers.get("Authorization") != "Bearer T": return self.out(b"{}", c=401)
        if p == "/api/screen/stream":
            if not FLOW["on"]: return self.out(b"{}", c=404)
            FLOW["asked"] += 1; mine = FLOW["asked"]; self.send_response(200); self.send_header("Content-Type", "application/octet-stream"); self.end_headers(); quiet = time.monotonic()
            try:
                self.wfile.write(frame(WIDE))
                while mine == FLOW["asked"]:                                # the stream of a page that is gone takes nothing meant for the newest
                    if FLOW["send"]:
                        piece = FLOW["send"].pop(0)
                        if piece is None: return
                        self.wfile.write(piece)
                    elif time.monotonic() - quiet > 1: self.wfile.write(frame(b"")); quiet = time.monotonic()
                    time.sleep(0.02)
            except OSError: pass
            return
        if p == "/api/cc/devices": return self.out(json.dumps(dict(code=0, data=NEAR)).encode())
        if p == "/snapshot": FLOW["shots"] += 1
        if p == "/snapshot": return self.out(FULL if "png" in self.path else WIDE if "0.6&t" in self.path.split("zoom=")[-1] else SMALL, "image/png")
        if p == "/app_icon": return self.out(SMALL, "image/png")
        if p == "/api/pasteboard/read": return self.out(b"from the phone", "text/plain; charset=utf-8")
        if p == "/api/status": return self.out(json.dumps(dict(running=state["running"], paused=False)).encode())
        if p == "/api/log/stream" and "LogTest" in self.headers.get("User-Agent", ""): return self.out((STREAMS.pop(0) if STREAMS else ": ping\n\n").encode(), "text/event-stream")
        if p == "/api/log/stream": return self.out("data: <i>one</i>\n\ndata: ⛔︎ two\n\ndata: got {\"m\":\"a\\nb\\/c \\u1ea1\"} C:\\new\n\ndata: plain C:\\new\n\n".encode(), "text/event-stream")
        if p == "/read_file": return self.out(b"-- \xb0\xa1\n" if "gbk" in self.path else b"print(1)\nprint(2)\n", "text/plain")
        if p == "/download_file": return self.out(SMALL, "image/png")
        self.out(b"{}", c=404)
    def do_POST(self):
        b = self.rfile.read(int(self.headers.get("Content-Length") or 0)).decode("utf-8", "replace"); p = self.path.split("?")[0]
        if p == "/api/login": return self.out(b'{"token":"T","role":"admin"}') if gate["open"] or json.loads(b)["password"] == "pw" else self.out(b"{}", c=401)
        if self.headers.get("Authorization") != "Bearer T": return self.out(b"{}", c=401)
        seen.append((self.path, b))
        if p == "/api/cc/picture":
            q = json.loads(b); return self.out(TALL, "image/png") if q["password"] == "theirs" else self.out(json.dumps(dict(code=1, message="wants a password", data=dict(password=True))).encode())
        if p == "/launch_script_file": state["running"] = True
        if p == "/stop_script": state["running"] = False
        self.out(json.dumps(dict(code=CODES.get(p, 0), message="ok" if not CODES.get(p) else "said by the phone", data=DATA.get(p))).encode())
    def do_PUT(self):
        self.rfile.read(int(self.headers.get("Content-Length") or 0)); puts.append(self.path.rsplit("%2F", 1)[-1]); self.out(b'{"code":0}')
srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Device); threading.Thread(target=srv.serve_forever, daemon=True).start()
BASE = "http://127.0.0.1:%d" % srv.server_port; bad = 0
def check(ok, what):
    global bad
    if not ok: bad += 1; print("FAIL:", what)
Gtk.init(None); loop = GLib.MainLoop()
crashes = []                                                            # WebKitGTK itself broke (its heap: "corrupted size vs. prev_size"); shown at the end, more than two fail the test
class View:
    def __init__(self, w, h):
        self.v = WebKit2.WebView.new_with_context(WebKit2.WebContext.new_ephemeral()); self.win = Gtk.OffscreenWindow(); self.win.set_default_size(w, h); self.win.add(self.v); self.win.show_all()
        self.dead = False; self.v.connect("web-process-terminated", self.died)
    def died(self, view, why): self.dead = True; crashes.append("%s %s" % (view.get_uri().split("/", 3)[-1], why.value_nick))
    # both ask the document itself where it is: WebKit names the new address while the old page still stands
    def load(self, path, rest=0.35):                       # until the page stands and the device has been quiet for `rest` seconds (at most 10 s): a busy machine must not decide the result
        self.v.load_uri(BASE + path); start = time.monotonic(); last[0] = start; self.wait(0.15)
        while time.monotonic() - start < 10:
            up = self.v.get_uri() == BASE + path and self.js("return location.pathname+location.search===%s&&document.readyState==='complete'&&(document.getElementById('main')||{childNodes:[]}).childNodes.length>0&&(!document.querySelector('.files')||!!document.querySelector('.files .row'));" % json.dumps(path))
            if (up or not gate["open"]) and not self.v.is_loading() and time.monotonic() - last[0] > rest: break
            self.wait(0.08)
    def go(self, path):                                    # short: until the page stands, however busy the device is kept by it (live screen, log)
        self.v.load_uri(BASE + path); start = time.monotonic(); self.wait(0.15)
        while time.monotonic() - start < 15 and not (self.v.get_uri() == BASE + path and not self.v.is_loading() and self.js("return location.pathname+location.search===%s&&document.readyState==='complete'&&!!document.getElementById('main')&&document.getElementById('main').childNodes.length>0;" % json.dumps(path)) is True): self.wait(0.08)
        self.wait(0.25)
    def wait(self, s): GLib.timeout_add(int(s * 1000), loop.quit); loop.run()
    def js(self, code):
        out = {}
        def done(v, r):
            try: out["v"] = v.run_javascript_finish(r).get_js_value().to_string()
            except Exception as e: out["v"] = json.dumps({"__error": str(e)})
            loop.quit()
        self.v.run_javascript("(function(){try{return JSON.stringify((function(){%s})())}catch(e){return JSON.stringify({__error:String(e)})}})()" % code, None, done); loop.run()
        return json.loads(out["v"]) if out["v"] not in ("undefined", "null") else None
    def shot(self, name):
        if not shots: return
        def done(v, r): v.get_snapshot_finish(r).write_to_png(os.path.join(shots, name + ".png")); loop.quit()
        self.v.get_snapshot(WebKit2.SnapshotRegion.VISIBLE, WebKit2.SnapshotOptions.NONE, None, done); loop.run()
CLICK = "var t=%s;[].slice.call(document.querySelectorAll('button')).filter(function(b){return b.offsetWidth&&(b.textContent===t||b.getAttribute('aria-label')===t)})[0].click();return 1;"
def sent(path): return [json.loads(b) if b.startswith("{") else b for p, b in seen if p.split("?")[0] == path]
def came(path, n, s=5):                                                    # what the page sent there, once it is n or the time is over: a loaded computer takes longer than a fixed wait
    end = time.time() + s
    while len(sent(path)) < n and time.time() < end: v.wait(0.05)
    v.wait(0.1); return sent(path)
MENU = re.findall(r'Link\(href: "/([a-z_]+)(?:\.html)?"', open(os.path.join(os.path.dirname(src_file), "WebTheme.swift"), encoding="utf-8").read())
PAGES = ["encript", "script_choose", "script_edit", "screen", "log", "applist", "xxtouch_service", "xxtouch_auth", "picker", "action_conf", "startup_conf", "user_conf", "about"]
# ---- the other languages (iOS/WebLang.swift): every page on a phone and on a PC, nothing wider than the window, no Vietnamese left in what the page itself says
def languages():
    global v
    gate["open"] = True
    # every language on a phone; the three with the longest or widest words also on a PC
    for code in sorted(LANGS):
        for w in [390] + ([1280] if code in ("de", "ru", "ja") else []):
            v = VIEWS[w]; v.go("/about.html"); v.js("localStorage.moc_lang='%s';return 1;" % code)
            for p in PAGES:
                for again in (True, False):                             # opened once more when the browser broke
                    v.dead = False
                    v.go("/%s.html%s" % (p, "?file=/lua/scripts/main.lua" if p == "script_edit" else ""))
                    r = v.js("var o=[],vi=/[ăđơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]/i,left=[];document.querySelectorAll('header *,main *,nav *').forEach(function(e){if(e.closest('.ed')||e.closest('pre'))return;var q=e.getBoundingClientRect(),n=e.closest('nav');if(q.width&&q.right>(n?n.getBoundingClientRect().right:innerWidth)+1)o.push(e.tagName+'.'+e.className);"
                             "if(e.closest('[translate=no],textarea,.logs,.row .n,#state,#sub'))return;[].forEach.call(e.childNodes,function(c){if(c.nodeType===3&&vi.test(c.nodeValue))left.push(c.nodeValue)});['placeholder','title','aria-label'].forEach(function(a){var t=e.getAttribute(a);if(t&&vi.test(t))left.push(t)})});"
                             "return {err:__err,over:o.slice(0,4),left:left.slice(0,4),sw:document.documentElement.scrollWidth,lang:document.documentElement.lang,pick:(document.querySelector('select.lang')||{}).value,main:document.getElementById('main').children.length,at:[location.pathname,document.readyState,document.querySelectorAll('nav *').length,document.scripts.length,Math.round(performance.now())]};")
                    if not v.dead: break
                check(r.get("err") == [] and not r.get("over") and not r.get("left") and r.get("sw", 9e9) <= w and r.get("lang") == code and r.get("pick") == code and r.get("main"), "%s in %s @ %d: %s" % (p, code, w, r)); v.shot("lang_%s_%s_%d" % (code, p, w))
def finish():
    global bad
    if crashes: print("the browser of the test broke %d times: %s" % (len(crashes), crashes))
    bad += len(crashes) > 2
    print("CONSOLE OK" if not bad else "CONSOLE FAIL (%d)" % bad); sys.stdout.flush(); os._exit(bad != 0)            # not sys.exit: WebKitGTK may break while many windows are taken down, after the result is known
PART = os.environ.get("MOC_CONSOLE_PART", "")                         # "pages" and "languages" can be run beside each other; without it both, one after the other
if PART == "languages": VIEWS = {390: View(390, 800), 1280: View(1280, 800)}; languages(); finish()
for name, w, h in [("phone", 390, 800), ("small", 320, 560), ("pc", 1280, 800)]:
    v = View(w, h)
    for p in PAGES:
        v.load("/%s.html%s" % (p, "?file=/lua/scripts/main.lua" if p == "script_edit" else ""))
        r = v.js("var o=[];document.querySelectorAll('header *,main *').forEach(function(e){if(e.closest('.ed')||e.closest('pre'))return;var q=e.getBoundingClientRect();if(q.width&&q.right>innerWidth+1)o.push(e.tagName+'.'+e.className)});"
                 "return {err:__err,over:o.slice(0,4),sw:document.documentElement.scrollWidth,on:document.querySelectorAll('nav a.on').length,main:document.getElementById('main').children.length,menu:[].map.call(document.querySelectorAll('nav a'),function(a){return a.pathname.slice(1).replace('.html','')})};")
        check(r.get("err") == [] and not r.get("over") and r.get("sw", 9e9) <= w and r.get("on") == 1 and r.get("main"), "%s @ %s: %s" % (p, name, r)); check(r.get("menu") == MENU, "the menu is that of WebTheme: %s" % r.get("menu")); v.shot(p + "_" + name)
name_ = DATA["/get_selected_script_file"]; DATA["/get_selected_script_file"] = {"filename": "một script có cái tên rất là dài để thử bề ngang 😀.lua"}
for w in (390, 320):                                         # a long name must not push the Stop button off a phone
    v = View(w, 700); v.load("/script_edit.html?file=/lua/scripts/main.lua"); r = v.js("return [].map.call(document.querySelectorAll('header button'),function(b){return Math.round(b.getBoundingClientRect().right)});"); check(r and max(r) <= w and len(r) == 4, "buttons in the head at %d: %s" % (w, r)); v.shot("long_name_%d" % w)
DATA["/get_selected_script_file"] = name_
v = View(1280, 800); v.load("/script_choose.html"); lang = v.js("localStorage.moc_lang='en';return 1;"); seen.clear()
v.load("/script_choose.html"); check([b for b in sent("/file_list")] == [{"directory": "/lua/scripts"}], "list request %s" % sent("/file_list"))
check(v.js("return [].map.call(document.querySelectorAll('.row .n'),function(e){return e.textContent});")== ["demo.xpp", "lib", "new.lua", "main.lua"], "folders first, then the script written last; other files wait")
check(v.js("return [].map.call(document.querySelectorAll('.s-date'),function(e){return e.textContent}).slice(-1)[0];") != v.js("return new Date(1798128952000).toLocaleString();") and "2025" in v.js("return document.querySelector('.row .s-date').title;"), "the date is when the file was written")
v.js("document.querySelector('.rest').click();return 1;"); check(v.js("return [].map.call(document.querySelectorAll('.row .n'),function(e){return e.textContent});") == ["demo.xpp", "lib", "new.lua", "a b.txt", "main.lua", "old.db", "pic.png"], "all files")
v.js("document.querySelector('.labels .s-size').click();return 1;"); check(v.js("return document.querySelectorAll('.row .n')[6].textContent;") == "new.lua", "sorted by size")
v.js("document.querySelector('.labels .s-name').click();return 1;"); check(v.js("return document.querySelectorAll('.row .n')[2].textContent;") == "a b.txt" and v.js("return localStorage.moc_sort;") == "name+", "sorted by name, and it is kept")
check(v.js("return document.querySelectorAll('.row.sel').length;") == 1, "chosen script is marked")
v.js(CLICK % "'Run'"); v.wait(0.6); check(len(sent("/launch_script_file")) == 1, "run"); check(v.js("return document.getElementById('state').className;") == "chip on" and v.js("return document.getElementById('run').disabled;"), "running is shown")
v.js(CLICK % "'Stop'"); v.wait(0.5); check(len(sent("/stop_script")) == 1, "stop")
v.js("var r=[].filter.call(document.querySelectorAll('.row'),function(e){return /demo\\.xpp/.test(e.textContent)})[0].querySelector('input');r.checked=true;r.dispatchEvent(new Event('change'));return 1;"); v.wait(0.3); check(sent("/select_script_file") == [{"filename": "demo.xpp"}], "select %s" % sent("/select_script_file"))
v.js("window.__answer='b.txt';" + CLICK % "'Actions a b.txt'"); v.js(CLICK % "'Rename'"); v.wait(0.3); check(sent("/rename_file") == [{"filename": "/lua/scripts/a b.txt", "newfilename": "/lua/scripts/b.txt"}], "rename %s" % sent("/rename_file"))
v.js(CLICK % "'Actions lib'"); v.js(CLICK % "'Delete'"); v.wait(0.3); check(sent("/rmdir") == [{"directory": "/lua/scripts/lib"}], "delete folder")
# a menu that is open gives way to that of the next row at one click; it closes at a click elsewhere
D = "function M(n){return [].filter.call(document.querySelectorAll('.row'),function(e){return e.querySelector('.n').textContent===n})[0].querySelector('.icon:not(.q)')}function H(e){e.dispatchEvent(new MouseEvent('click',{bubbles:true,cancelable:true}))}function T(){var p=document.getElementById('pop');return p?p.textContent:''}"
r = v.js(D + "var o=[];H(M('main.lua'));o.push(T());H(M('pic.png'));o.push(T());H(M('pic.png'));o.push(T());H(M('lib'));H(document.body);o.push(T());return o;"); check(r and "Run now" in r[0] and "View" in r[1] and "Edit" not in r[1] and r[2] == r[3] == "", "menus of rows %s" % r)
# names that are taken: nothing is written before the question, and nothing at all when the answer is no
taken = "window.__answer='main';window.confirm=function(t){__say=t;return false};"
seen.clear(); v.js(taken + CLICK % "'+ File'"); v.wait(0.4); check(sent("/write_file") == [] and "main.lua" in v.js("return document.getElementById('toast').textContent;"), "a new file does not wipe out one of the same name")
v.js("window.__answer='fresh';" + CLICK % "'+ File'"); v.wait(0.6); check([x["filename"] for x in sent("/write_file")] == ["/lua/scripts/fresh.lua"] and (v.v.get_uri() or "").endswith("script_edit.html?file=%2Flua%2Fscripts%2Ffresh.lua"), "a new file opens in the editor %s %s" % (sent("/write_file"), v.v.get_uri()))
v.load("/script_choose.html"); puts.clear(); DROP = "var d=new DataTransfer();['main.lua','other.lua'].forEach(function(n){d.items.add(new File(['x'],n))});var e=new Event('drop',{bubbles:true,cancelable:true});e.dataTransfer=d;document.dispatchEvent(e);return 1;"
v.js("window.confirm=function(t){__say=t;return false};" + DROP); v.wait(0.5); check(puts == ["other.lua"] and "main.lua" in v.js("return __say;"), "uploading asks before it overwrites, and still sends the others %s" % puts)
puts.clear(); v.js("window.confirm=function(t){return true};" + DROP); v.wait(0.5); check(puts == ["main.lua", "other.lua"], "overwritten when wanted %s" % puts)
v.js(D + "[].filter.call(document.querySelectorAll('.row .n'),function(e){return e.textContent==='pic.png'})[0].click();return 1;"); v.wait(0.4); check(v.js("return !!document.querySelector('dialog.look[open] img')&&location.pathname;") == "/script_choose.html", "a picture is shown, not opened as text")
v.load("/encript.html"); check("XXTouch" in v.js("return document.getElementById('main').textContent;") and v.js("return __err;") == [] and v.js("return document.documentElement.scrollWidth;") <= 1280, "the address of the encryption page says why there is none")
# a dropped folder: its files go under their paths, the folders are made first, once
v.load("/script_choose.html"); puts.clear(); seen.clear()
v.js("function F(n){return {isFile:true,isDirectory:false,name:n,file:function(ok){ok(new File(['x'],n))}}}function Dir(n,l){return {isFile:false,isDirectory:true,name:n,createReader:function(){var d=0;return {readEntries:function(ok){ok(d++?[]:l)}}}}}"
     "var es=[Dir('pack',[F('a.lua'),Dir('img',[F('b.png'),F('c.png')])]),F('top.lua')],e=new Event('drop',{bubbles:true,cancelable:true});e.dataTransfer={files:[1,2],items:es.map(function(x){return {webkitGetAsEntry:function(){return x}}})};document.dispatchEvent(e);return 1;"); v.wait(0.9)
check(sorted(puts) == ["a.lua", "b.png", "c.png", "top.lua"] and [x["directory"] for x in sent("/mkdir")] == ["/lua/scripts/pack", "/lua/scripts/pack/img"], "a dropped folder is uploaded with what is in it %s %s" % (puts, sent("/mkdir")))
FLOW["shots"] = 0; v.load("/screen.html")
for _ in range(100):                                                     # the first picture
    if v.js("return document.querySelector('.phone').naturalWidth>0;"): break
    v.wait(0.05)
v.wait(0.1)
v.js("var i=document.querySelector('.phone'),r=i.getBoundingClientRect(),p=function(n,x,y){i.setPointerCapture=function(){};i.dispatchEvent(new PointerEvent(n,{clientX:r.left+r.width*x,clientY:r.top+r.height*y,pointerId:1,bubbles:true}))};p('pointerdown',.5,.5);p('pointerup',.5,.25);return 1;"); t = came("/touch", 2); check([x["phase"] for x in t] == ["down", "up"] and abs(t[0]["x"] - 375) < 2 and abs(t[0]["y"] - 667) < 2 and abs(t[1]["y"] - 333) < 2, "touch in device pixels %s" % t)
# pictures come in one answer without end: whole, in pieces, several at once (the newest is shown); a stream that ends is opened again, a phone that has none is asked for picture after picture
def wide(n, s=8):
    end = time.monotonic() + s                                          # read once: the browser gives 0 while the next picture is taken in
    while (w := v.js("return document.querySelector('.phone').naturalWidth;")) != n and time.monotonic() < end: v.wait(0.05)
    return w
def until(f, s=12):
    end = time.monotonic() + s
    while not f() and time.monotonic() < end: v.wait(0.05)
    return f()
check(FLOW["asked"] >= 1 and FLOW["shots"] == 0 and wide(450) == 450, "the live screen uses the stream: %s" % FLOW); b = frame(SMALL); FLOW["send"] += [b[:2], b[2:9], b[9:]]; check(wide(300) == 300, "a picture that comes in pieces")
FLOW["send"].append(frame(SMALL) + frame(b"") + frame(FULL) + frame(WIDE)[:7]); check(wide(750) == 750, "several at once: the newest"); FLOW["send"].append(frame(WIDE)[7:]); check(wide(450) == 450, "and the rest of the next one")
n = FLOW["asked"]; FLOW["send"].append(None); again, w = until(lambda: FLOW["asked"] == n + 1), wide(450); check(again and w == 450 and FLOW["shots"] == 0, "a stream that ended is opened again: %s, asked %d before, %s wide" % (FLOW, n, w))
FLOW["on"] = False; FLOW["send"].append(None); check(until(lambda: FLOW["shots"] > 3), "without a stream one picture after the other: %s" % FLOW); FLOW["on"] = True; n = FLOW["shots"]; v.load("/screen.html"); check(wide(450) == 450 and FLOW["shots"] <= n + 1, "the stream again on a new page: %s" % FLOW)
seen.clear(); v.js(CLICK % "'Home'"); v.wait(0.2); check(sent("/press") == [{"key": "HOMEBUTTON"}], "home key")
# the wheel over the picture is one swipe; the keys of the computer go to the phone in the order typed; the clipboard card uses the clipboard commands
seen.clear(); v.js("var i=document.querySelector('.phone'),r=i.getBoundingClientRect();[1,2].forEach(function(){i.dispatchEvent(new WheelEvent('wheel',{deltaY:60,clientX:r.left+r.width/2,clientY:r.top+r.height/2,bubbles:true,cancelable:true}))});return 1;"); t = came("/touch", 6); check([x["phase"] for x in t] == ["down"] + ["move"] * 4 + ["up"] and abs(t[0]["x"] - 375) < 2 and abs(t[0]["y"] - 667) < 2 and 100 < t[0]["y"] - t[-1]["y"] < 540, "the wheel scrolls with one swipe upwards %s" % [(x["phase"], round(x["y"])) for x in t])
seen.clear(); v.js("localStorage.moc_wheel='0';var i=document.querySelector('.phone');i.dispatchEvent(new WheelEvent('wheel',{deltaY:60,bubbles:true,cancelable:true}));return 1;"); v.wait(0.4); check(sent("/touch") == [], "the wheel can be turned off"); v.js("localStorage.removeItem('moc_wheel');return 1;")
# settings of the wheel: way of a step, more for quick turns, a rest before the finger leaves; what is stored wrongly counts as not chosen
ROLL = "var i=document.querySelector('.phone'),r=i.getBoundingClientRect();[1,2].forEach(function(){i.dispatchEvent(new WheelEvent('wheel',{deltaY:%d,clientX:r.left+r.width/2,clientY:r.top+r.height/2,bubbles:true,cancelable:true}))});return 1;"
def roll(chosen, by=40, n=6): seen.clear(); v.js("localStorage.moc_wheel_set=%s;" % json.dumps(chosen) + ROLL % by); t = came("/touch", n); return len(t), t[0]["y"] - t[-1]["y"], [x["phase"] for x in t]
plain, half, twice, quick, odd = roll(""), roll('{"step":50}'), roll('{"step":200}'), roll('{"more":200}'), roll('{"step":"x","brake":null,"more":-5,"wait":1e999}')
check(plain[1] > 20 and abs(half[1] * 2 - plain[1]) < 3 and abs(twice[1] - plain[1] * 2) < 3 and abs(quick[1] - plain[1] * 1.4) < 3 and abs(odd[1] - plain[1]) < 3, "way of the wheel: %s" % [plain, half, twice, quick, odd])
t = roll('{"brake":100}', n=7); check(t[0] == 7 and t[2] == ["down"] + ["move"] * 5 + ["up"] and abs(t[1] - plain[1]) < 2, "the finger rests before it leaves: %s" % (t,))
# a swipe that lasts: its steps are spread over that time; a pull back of so many pixels of the phone, rest and end are at the place pulled back to
t0 = time.monotonic(); t = roll('{"time":300}', n=12); check(t[2] == ["down"] + ["move"] * 10 + ["up"] and abs(t[1] - plain[1]) < 2 and time.monotonic() - t0 > .35, "a swipe of 300 ms: %s" % (t,))
seen.clear(); v.js("localStorage.moc_wheel_set='{\"back\":20,\"brake\":50}';" + ROLL % 40); y = [x["y"] for x in came("/touch", 8)]; check(len(y) == 8 and abs(y[0] - y[4] - plain[1]) < 2 and all(abs(q - y[4] - 20) < 1 for q in y[5:]), "the finger goes back before it leaves: %s" % y)
seen.clear(); v.js("localStorage.moc_wheel_set='{\"back\":20}';" + ROLL % 2); y = [x["y"] for x in came("/touch", 7)]; check(len(y) == 7 and y[4] <= y[6] <= y[0], "never further back than half of the way: %s" % y); v.js("localStorage.removeItem('moc_wheel_set');return 1;")
r = v.js("document.querySelector('.tuned').open=true;var i=document.querySelectorAll('.tune input');i[0].value=175;i[0].dispatchEvent(new Event('input'));var a=[i.length,localStorage.moc_wheel_set,document.querySelector('.tune output').textContent];[].filter.call(document.querySelectorAll('.tune button'),function(b){return b.textContent==='Defaults'})[0].click();return a.concat([localStorage.moc_wheel_set||'',document.querySelector('.tune input').value,document.documentElement.scrollWidth<=innerWidth]);")
check(r[0] == 6 and json.loads(r[1])["step"] == 175 and r[2] == "175 %" and r[3:] == ["", "100", True], "settings of the wheel on the page: %s" % r)
# the picture turned by quarters: it lies in the page, and a touch on it is counted back to the screen of the phone
TAP = "var i=document.querySelector('.phone'),r=i.getBoundingClientRect();i.setPointerCapture=function(){};[['pointerdown',%s,%s],['pointerup',%s,%s]].forEach(function(a){i.dispatchEvent(new PointerEvent(a[0],{clientX:r.left+r.width*a[1],clientY:r.top+r.height*a[2],pointerId:1,bubbles:true}))});return 1;"
BOX = "var r=document.querySelector('.phone').getBoundingClientRect(),m=document.getElementById('main').getBoundingClientRect();return {w:Math.round(r.width),h:Math.round(r.height),inside:r.left>=m.left-1&&r.right<=m.right+1&&r.top>=0,sw:document.documentElement.scrollWidth,rot:localStorage.moc_rot||'',over:[].filter.call(document.querySelectorAll('.keys,.card'),function(e){var q=e.getBoundingClientRect();return q.width&&q.top<r.bottom-1&&q.bottom>r.top+1&&q.left<r.right-1&&q.right>r.left+1}).length};"
for turnto, tap, want in [(1, (.25, .5), (375, 1000)), (2, (.25, .25), (562, 1000)), (3, (.25, .5), (375, 333)), (0, (.25, .5), (187, 667))]:
    seen.clear(); v.js(CLICK % "'Rotate right 90°'"); v.wait(0.3); b = v.js(BOX); check(b["inside"] and b["sw"] <= 1280 and not b["over"] and b["rot"] == (str(turnto) if turnto else "") and (b["w"] > b["h"]) == (turnto % 2 == 1), "turned %d: %s" % (turnto, b))
    v.js(TAP % (tap[0], tap[1], tap[0], tap[1])); t = came("/touch", 2); check(len(t) == 2 and abs(t[0]["x"] - want[0]) < 6 and abs(t[0]["y"] - want[1]) < 6, "touch on the picture turned %d: %s, wanted %s" % (turnto, t, want)); v.shot("screen_turn%d" % turnto)
# the browser gives no size for the picture while the next one is taken in: a touch made then arrives all the same
seen.clear(); v.js("var i=document.querySelector('.phone');['naturalWidth','naturalHeight'].forEach(function(k){Object.defineProperty(i,k,{configurable:true,get:function(){return 0}})});return 1;"); v.wait(0.3); v.js(TAP % (.25, .5, .25, .5)); t = came("/touch", 2); check(len(t) == 2 and abs(t[0]["x"] - 187) < 6 and abs(t[0]["y"] - 667) < 6, "a touch between two pictures: %s" % t)
v.js("var i=document.querySelector('.phone');delete i.naturalWidth;delete i.naturalHeight;return 1;")
seen.clear(); v.js(CLICK % "'Rotate left 90°'"); v.wait(0.3); v.js("var i=document.querySelector('.phone'),r=i.getBoundingClientRect();i.dispatchEvent(new WheelEvent('wheel',{deltaY:60,clientX:r.left+r.width/2,clientY:r.top+r.height/2,bubbles:true,cancelable:true}));return 1;"); t = came("/touch", 6); check(len(t) == 6 and abs(t[0]["y"] - t[-1]["y"]) < 2 and abs(t[0]["x"] - t[-1]["x"]) > 50, "the wheel swipes along what is seen, also on a turned picture %s" % [(round(x["x"]), round(x["y"])) for x in t])
v.load("/screen.html"); b = v.js(BOX); check(b["rot"] == "3" and b["w"] > b["h"] and b["inside"], "the turn is kept: %s" % b)
VIEWS = {390: View(390, 800), 1280: View(1280, 800)}                    # two more windows for what follows; they never stay on a page that reads the log
n = VIEWS[390]; n.load("/screen.html"); n.js("localStorage.moc_rot='1';return 1;"); n.load("/screen.html"); n.wait(0.3); b = n.js(BOX); check(b["inside"] and b["sw"] <= 390 and b["w"] > b["h"] and not b["over"], "turned on a phone: %s" % b); n.shot("screen_turn_390"); n.js("localStorage.removeItem('moc_rot');return 1;"); n.load("/about.html")
# hardware mouse: the first click holds the pointer, then ways, buttons and the wheel are reports of a mouse, in the direction of the turned picture; no touch is sent
LOCK = "var i=document.querySelector('.phone');i.setPointerCapture=function(){};i.requestPointerLock=function(){Object.defineProperty(document,'pointerLockElement',{configurable:true,get:function(){return window.__free?null:i}});document.dispatchEvent(new Event('pointerlockchange'))};document.exitPointerLock=function(){window.__free=1;document.dispatchEvent(new Event('pointerlockchange'))};"
EV = "var i=document.querySelector('.phone');i.dispatchEvent(new PointerEvent('%s',{pointerType:'mouse',pointerId:1,buttons:%d,movementX:%d,movementY:%d,bubbles:true,cancelable:true}));return 1;"
seen.clear(); v.js(LOCK + CLICK % "'Hardware mouse'"); v.wait(0.2); check("Esc" in v.js("return document.getElementById('main').textContent;") and v.js("return document.querySelector('.phone').classList.contains('mouse');"), "the mouse switch says what it does")
v.js(EV % ("pointerdown", 1, 0, 0)); v.js(EV % ("pointerup", 0, 0, 0)); v.wait(0.2); check(sent("/api/mouse") == [] and v.js("return document.pointerLockElement===document.querySelector('.phone');"), "the first click only holds the pointer: %s" % sent("/api/mouse"))
for ev in [("pointermove", 0, 10, 0), ("pointerdown", 1, 0, 0), ("pointermove", 1, 0, 6), ("pointerup", 0, 0, 0), ("pointerdown", 2, 0, 0), ("pointerup", 0, 0, 0)]: v.js(EV % ev); v.wait(0.2)
v.js("var i=document.querySelector('.phone');i.dispatchEvent(new WheelEvent('wheel',{deltaY:80,bubbles:true,cancelable:true}));return 1;"); v.wait(0.2)
t = sent("/api/mouse"); check(t == [{"dy": 10}, {"buttons": 1}, {"dx": -6}, {"buttons": 0}, {"buttons": 2}, {"buttons": 0}, {"wheel": -2}] and sent("/touch") == [], "mouse reports, turned as the picture (3 = to the left): %s" % t)
seen.clear(); v.js(EV % ("pointerdown", 1, 0, 0)); v.wait(0.2); v.js("document.exitPointerLock();return 1;"); v.wait(0.2); check(sent("/api/mouse") == [{"buttons": 1}, {"buttons": 0}], "a pointer that is let go lifts its buttons: %s" % sent("/api/mouse"))
seen.clear(); v.js(CLICK % "'Hardware mouse'"); v.wait(0.2); check(sent("/api/mouse") == [{"off": True}] and not v.js("return document.querySelector('.phone').classList.contains('mouse');"), "switched off, the device is given back: %s" % sent("/api/mouse"))
seen.clear(); v.js(TAP % (.5, .5, .5, .5)); check(len(came("/touch", 2)) == 2 and sent("/api/mouse") == [], "touches again"); CODES["/api/mouse"] = 1
v.js(LOCK.replace("window.__free", "window.__free2") + CLICK % "'Hardware mouse'"); v.js(EV % ("pointerdown", 1, 0, 0)); v.js(EV % ("pointermove", 0, 5, 5)); v.wait(0.4); check(not v.js("return document.querySelector('.phone').classList.contains('mouse');") and "said by the phone" in v.js("return document.getElementById('toast').textContent;"), "a phone that gives no mouse: said, and the switch goes off")
del CODES["/api/mouse"]; v.js("localStorage.removeItem('moc_rot');return 1;"); check(v.js("return __err;") == [], "no script error with mouse and turns: %s" % v.js("return __err;"))
K = "function K(k){document.body.dispatchEvent(new KeyboardEvent('keydown',{key:k,bubbles:true,cancelable:true}))}"
seen.clear(); v.js(K + "K('a');return 1;"); v.wait(0.4); check(sent("/spawn") == [] and sent("/press") == [], "keys stay here while the switch is off")
v.js(CLICK % "'Computer keyboard'"); v.js(K + "K('h');K('i');K('Enter');K('x');K('ArrowLeft');K('Tab');return 1;"); v.wait(0.8)
check(sent("/spawn") == ["sys.input_text([[hi]])", "sys.input_text([[x]])"] and sent("/press") == [{"key": "RETURN"}, {"key": "LEFTARROW"}] and [p.split("?")[0] for p, b in seen if p.split("?")[0] in ("/spawn", "/press")] == ["/spawn", "/press", "/spawn", "/press"], "typed keys reach the phone in order %s" % seen)
# typing takes the phone most of a second: what follows waits for its end, and the letters typed meanwhile are one text
CODES["/is_running"] = 3; seen.clear(); v.js(K + "K('a');return 1;"); v.wait(0.4)
for k in "bc": v.js(K + "K('%s');return 1;" % k); v.wait(0.25)
v.js(K + "K('Enter');K('d');return 1;"); v.wait(0.4); check(sent("/spawn") == ["sys.input_text([[a]])"] and sent("/press") == [], "nothing is sent while the phone still types: %s" % [p for p, b in seen])
del CODES["/is_running"]; v.wait(1.0); check(sent("/spawn")[1:] == ["sys.input_text([[bc]])", "sys.input_text([[d]])"] and sent("/press") == [{"key": "RETURN"}] and [p.split("?")[0] for p, b in seen if p.split("?")[0] in ("/spawn", "/press")] == ["/spawn", "/spawn", "/press", "/spawn"], "then everything in its order: %s" % seen)
seen.clear(); v.js(K + "K('Escape');K('z');return 1;"); v.wait(0.4); check(sent("/spawn") == [] and v.js("return [].filter.call(document.querySelectorAll('button'),function(b){return b.textContent==='Computer keyboard'})[0].getAttribute('aria-pressed');") == "false", "Escape gives the keyboard back")
# hardware keyboard: which keys are down, by their place on the board, in the order it happened
KEY = "function E(n,c,k,o){var e=new KeyboardEvent(n,Object.assign({code:c,key:k||c,bubbles:true,cancelable:true},o||{}));(o&&o.at||document.body).dispatchEvent(e);return e.defaultPrevented}"
down = lambda: [s for b in sent("/api/keyboard") for s in b.get("keys", ["off"])]
def pressed(want):                                                        # signs of life repeat the last state: those are left out
    short = lambda: [s for i, s in enumerate(down()) if not i or s != down()[i - 1]]
    until(lambda: short() == want, 6); return short()
seen.clear(); r = v.js(KEY + "return E('keydown','KeyA','a');"); v.wait(0.2); check(r is False and down() == [], "off: keys stay here"); v.js(CLICK % "'Computer keyboard'"); v.js(CLICK % "'Hardware keyboard'")
r = v.js("return [].filter.call(document.querySelectorAll('.tog'),function(b){return /keyboard/.test(b.textContent)}).map(function(b){return b.getAttribute('aria-pressed')});"); check(r == ["false", "true"], "one of the two keyboards at a time: %s" % r)
r = v.js(KEY + "return [E('keydown','ShiftLeft','Shift'),E('keydown','KeyA','A'),E('keydown','KeyA','A',{repeat:true}),E('keyup','KeyA','A'),E('keyup','ShiftLeft','Shift'),E('keydown','Escape'),E('keyup','Escape'),E('keydown','Tab'),E('keyup','Tab'),E('keydown','Unknown')];")
check(r == [True] * 9 + [False], "the keys do nothing on the page: %s" % r); r = pressed([[], [225], [4, 225], [225], [], [41], [], [43], []]); check(r == [[], [225], [4, 225], [225], [], [41], [], [43], []] and sent("/spawn") == [] and sent("/press") == [], "states of the keys: %s" % r)
seen.clear(); v.js(KEY + "E('keydown','MetaLeft','Meta');E('keydown','KeyC','c');E('keyup','MetaLeft','Meta');E('keydown','CapsLock');E('keyup','CapsLock');return 1;"); r = pressed([[227], [6, 227], [], [57], []]); check(r == [[227], [6, 227], [], [57], []], "Command lets go of all, Caps Lock is one stroke: %s" % r)
seen.clear(); v.js(KEY + "E('keydown','ArrowLeft');return 1;"); check(until(lambda: len(down()) >= 3 and all(s == [80] for s in down()), 6), "a key that stays down is said again: %s" % down()); v.js("dispatchEvent(new Event('blur'));return 1;"); r = pressed([[80], []]); check(r == [[80], []], "the window is left: keys go up: %s" % r)
seen.clear(); r = v.js(KEY + "var t=document.querySelector('.act textarea');return E('keydown','KeyA','a',{at:t});"); v.wait(0.2); check(r is False and not any(down()), "a field of the page keeps its keys"); v.js(CLICK % "'Hardware keyboard'"); check(until(lambda: {"off": True} in sent("/api/keyboard")), "switched off, the device is given back: %s" % sent("/api/keyboard"))
CODES["/api/keyboard"] = 1; v.js(CLICK % "'Hardware keyboard'"); check(until(lambda: v.js("return [].filter.call(document.querySelectorAll('.tog'),function(b){return b.textContent==='Hardware keyboard'})[0].getAttribute('aria-pressed');") == "false") and "said by the phone" in v.js("return document.getElementById('toast').textContent;"), "a phone that gives no keyboard: said, and the switch goes off"); del CODES["/api/keyboard"]
v.js("var a=document.querySelector('textarea[aria-label=\"Clipboard of the phone\"]');a.value='chép ạ';" + CLICK % "'Send to phone'"); v.wait(0.4); check(sent("/api/pasteboard/write") == [{"uti": "public.plain-text", "data": "chép ạ"}], "text for the clipboard of the phone %s" % sent("/api/pasteboard/write"))
v.js(CLICK % "'Get from phone'"); v.wait(0.4); check(v.js("return document.querySelector('textarea[aria-label=\"Clipboard of the phone\"]').value;") == "from the phone", "text of the clipboard of the phone is shown")
v.load("/script_edit.html?file=/lua/scripts/main.lua"); check(until(lambda: v.js("return document.querySelector('textarea').value;") == "print(1)\nprint(2)\n"), "file is shown"); check(v.js("var a=document.querySelector('textarea');return a.spellcheck===false&&a.getAttribute('translate')==='no';"), "no spelling marks in the code")
v.js("var a=document.querySelector('textarea');a.value='print(\"ă\")';a.dispatchEvent(new Event('input'));" + CLICK % "'Save'"); v.wait(0.3); import base64
check(sent("/write_file") and base64.b64decode(sent("/write_file")[-1]["data"]).decode() == 'print("ă")', "save as UTF-8 %s" % sent("/write_file"))
# written elsewhere meanwhile: asked, and not written when the answer is no
main_ = [x for x in DATA["/file_list"]["list"] if x["name"] == "main.lua"][0]; main_["modification"] += 60; n = len(sent("/write_file"))
v.js("window.confirm=function(t){__say=t;return false};" + CLICK % "'Save'"); v.wait(0.4); check(len(sent("/write_file")) == n and "changed elsewhere" in v.js("return __say;"), "a file that was changed elsewhere is not overwritten unasked")
v.js("window.confirm=function(t){return true};" + CLICK % "'Save'"); v.wait(0.4); v.js("window.confirm=function(t){__say='again';return true};" + CLICK % "'Save'"); v.wait(0.4); check(len(sent("/write_file")) == n + 2 and v.js("return __say;") != "again", "asked once")
lit = lambda: v.js("return [].map.call(document.querySelectorAll('.back span'),function(e){return e.className.slice(2)+':'+e.textContent});")
check(lit() == ["b:print", 's:"ă"'], "code is coloured %s" % lit())
v.js("var a=document.querySelector('textarea');a.value=new Array(9001).join('local x = 1\\n');a.scrollTop=22*8000;a.dispatchEvent(new Event('scroll'));return 1;"); v.wait(0.3)
r = v.js("return {n:document.querySelectorAll('.back span').length,g:parseInt(document.querySelector('.h-nums').textContent),top:document.querySelector('.h-lines').getBoundingClientRect().top};"); check(r["n"] < 400 and 7900 < r["g"] <= 8001 and r["top"] < 200, "only the lines on screen are drawn %s" % r)
v.js("var a=document.querySelector('textarea');a.value='if a then';a.setSelectionRange(9,9);a.focus();a.dispatchEvent(new KeyboardEvent('keydown',{key:'Enter',cancelable:true}));return 1;"); check(v.js("return document.querySelector('textarea').value;") == "if a then\n    ", "a new line is indented")
v.js("var a=document.querySelector('textarea');a.dispatchEvent(new KeyboardEvent('keydown',{key:'/',ctrlKey:true,cancelable:true}));a.setSelectionRange(0,9);a.dispatchEvent(new KeyboardEvent('keydown',{key:'/',ctrlKey:true,cancelable:true}));return 1;"); check(v.js("return document.querySelector('textarea').value.split('\\n')[0];") == "-- if a then", "comment on")
v.js(CLICK % "'Save'"); v.wait(0.4)                          # nothing unsaved: leaving the page asks no question
v.load("/script_edit.html?file=/lua/scripts/gbk.lua"); n = len(sent("/write_file")); v.js("window.confirm=function(t){__say=t;return false};" + CLICK % "'Save'"); v.wait(0.4); check(len(sent("/write_file")) == n and "UTF-8" in v.js("return __say;"), "text in another encoding is not saved unasked")
v.load("/script_edit.html"); v.js("var a=document.querySelector('textarea');a.value='print(5)';a.dispatchEvent(new Event('input'));return 1;"); v.js("[].filter.call(document.querySelectorAll('main button'),function(b){return b.textContent==='Run'})[0].click();return 1;"); v.wait(0.3)
check(sent("/spawn") == ["print(5)"], "a draft runs without being saved %s" % sent("/spawn")); v.load("/script_edit.html"); check(v.js("return document.querySelector('textarea').value;") == "print(5)", "and is still there after leaving the page")
# --- the tokenizer by itself: kinds, states between lines, no character lost, speed
src_ = html[html.index("// --- Lua colours"):html.index("function colourEditor")]
r = v.js("var LUA=new Function(" + json.dumps(src_) + "+';return LUA')();function k(l,s){return LUA.line(l,s||'',true)[0].replace(/<span class=\"h-(\\w)\">([^<]*)<\\/span>/g,'<$1:$2>')}function st(l,s){return LUA.line(l,s||'',true)[1]}"
         "var P=['\"',\"'\",'[[',']]','--','[=[',']=]','\\\\','<b>','&','function ','a.b','f(','1.5e3','0x','é','..',' ','end','\\t'],lost='';for(var n=0;n<8000&&!lost;n++){var s='';for(var i=n%23;i>0;i--)s+=P[Math.floor(Math.random()*20)];var o=['','s0','s1','c0','c1','q','a'][n%7],d=document.createElement('i'),a=LUA.line(s,o,true),b=LUA.line(s,o,false);d.innerHTML=a[0];if(d.textContent!==s||a[1]!==b[1])lost=s}"
         "var t=performance.now(),e='';for(var i=0;i<8000;i++)e=LUA.line('local v'+i+' = screen.get_color('+i+', 20) if v == 0x1f then touch.tap(1, 2) end -- line',e,false)[1];"
         "return {a:k('local x = screen.find_color(0xff) -- c'),b:k('function M.go(a) return a.n end'),c:[st('a = [==[ x'),st(' ]] ]==] b','s2'),st('--[[ c'),st('x = \"a\\\\'),st('x = \"open')],lost:lost,ms:performance.now()-t};")
check(r.get("a") == "<k:local> x <o:=> <l:screen>.<f:find_color>(<n:0xff>) <c:-- c>" and r.get("b") == "<k:function> <d:M>.<d:go>(a) <k:return> a.<p:n> <k:end>" and r.get("c") == ["s2", "", "c0", "q", ""] and r.get("lost") == "" and r.get("ms", 9e9) < 1500, "Lua colours %s" % r)
# --- picker: clicks give points in picture pixels, templates give the code, regions, records, turning
v.load("/picker.html")
for _ in range(200):                                                     # the picture of the phone, before anything is clicked in it
    if v.js("var b=document.querySelector('.mi b'),i=document.querySelector('.pv');return !!b&&b.textContent!==''&&i.width>0;"): break
    v.js("document.querySelector('.pv').dispatchEvent(new PointerEvent('pointermove',{clientX:innerWidth/2,clientY:innerHeight/2,pointerId:1,pointerType:'mouse',bubbles:true}));return 1;"); v.wait(0.05)
MOUSE = "var i=document.querySelector('.pv'),r=i.getBoundingClientRect(),z=Math.min(r.width/750,r.height/1334)*.97,X=r.left+(r.width-750*z)/2,Y=r.top+(r.height-1334*z)/2;i.setPointerCapture=function(){};function p(n,x,y,o){i.dispatchEvent(new PointerEvent(n,Object.assign({clientX:X+(x+.5)*z,clientY:Y+(y+.5)*z,pointerId:1,pointerType:'mouse',bubbles:true},o||{})))}"
v.js("window.__copied=[];navigator.clipboard.writeText=function(t){__copied.push(t);return Promise.resolve()};return 1;")
v.js(MOUSE + "p('pointermove',100,200);p('pointerdown',100,200);p('pointerup',100,200);p('pointerdown',300,400);p('pointerup',300,400);return 1;"); v.wait(0.2)
got = lambda: v.js("return __copied[__copied.length-1];")
v.js(CLICK % "'tap'"); m = got(); import re; n = [int(x) for x in re.findall(r"\d+", m or "")]; check(len(n) == 2 and abs(n[0] - 300) < 3 and abs(n[1] - 400) < 3 and m.startswith("touch.tap("), "tap code %s" % m)
v.js(CLICK % "'is_colors'"); m = got() or ""; check(m.startswith("if screen.is_colors({\n    {") and m.endswith("}, 90) then\n    \nend") and m.count("0x143c78") == 2, "is_colors code %s" % m)
v.js(MOUSE + "p('pointerdown',50,60,{shiftKey:true});p('pointermove',150,260,{shiftKey:true});p('pointerup',150,260,{shiftKey:true});p('pointerdown',10,20,{ctrlKey:true});p('pointermove',700,1300,{ctrlKey:true});p('pointerup',700,1300,{ctrlKey:true});return 1;"); v.wait(0.2)
v.js(CLICK % "'left, top, right, bottom'"); n = [int(x) for x in (got() or "").split(",")]; check(len(n) == 4 and all(abs(a - b) < 3 for a, b in zip(n, (50, 60, 150, 260))), "region 1 %s" % n)
v.js(CLICK % "'find_color'"); m = got() or ""; n = [int(x) for x in re.findall(r"\d+", m.split("}, 90")[-1].split(")")[0])]; check(len(n) == 4 and abs(n[2] - 700) < 3 and abs(n[3] - 1300) < 3, "region 2 is where find_color looks %s" % m)
v.js(CLICK % "'load_data'"); m = got() or ""; check(m.startswith('local img = image.load_data("\\x89\\x50\\x4e\\x47') and m.endswith('")'), "picture as Lua text %s" % m[:60])
v.js("document.dispatchEvent(new KeyboardEvent('keydown',{key:'2',bubbles:true}));return 1;"); check(v.js("return document.querySelectorAll('.pdata .plist')[2].children[1].querySelector('.xy').textContent;") != "–", "key 2 stores a record")
v.js("var a=document.querySelectorAll('.tpl textarea')[0];a.value='$point[1].c $xMax $shiftRect.left $record[2].c $nothing';a.dispatchEvent(new Event('input'));return 1;"); m = v.js("return document.querySelector('.tpl .out').textContent;"); m = (m or "").split(); check(len(m) == 5 and m[0] == m[3] == "0x143c78" and abs(int(m[1]) - 300) < 3 and abs(int(m[2]) - 50) < 3 and m[4] == "$nothing", "own template %s" % m)
v.js(CLICK % "'Test'"); v.wait(0.2); check("Found at" in (v.js("return document.getElementById('toast').textContent;") or ""), "search in the picture")
v.js(CLICK % "'Turn left 90°'"); v.wait(0.3); m = v.js("return [].map.call(document.querySelectorAll('.pdata .plist')[0].querySelectorAll('.xy'),function(e){return e.textContent});"); n = [int(x) for x in m[0].split(",")]; check(abs(n[0] - 200) < 3 and abs(n[1] - 649) < 3 and v.js("return document.querySelector('.warn').textContent;") == "screen.init(1)", "turned picture %s" % m)
seen.clear(); v.js(CLICK % "'Touch the phone'"); v.js("var i=document.querySelector('.pv'),r=i.getBoundingClientRect();i.setPointerCapture=function(){};['pointerdown','pointerup'].forEach(function(n){i.dispatchEvent(new PointerEvent(n,{clientX:r.left+r.width/2,clientY:r.top+r.height/2,pointerId:1,pointerType:'mouse',bubbles:true}))});return 1;"); t = came("/touch", 2); check([x["phase"] for x in t] == ["down", "up"] and abs(t[0]["x"] - 375) < 4 and abs(t[0]["y"] - 667) < 4, "touch through the turned picture %s" % t); check(v.js("return __err;") == [], "no script error in the picker"); v.shot("picker_used")
# the picture of another device, through this phone; its password is asked for once
v.load("/picker.html"); W_ = "return document.querySelector('.mi b').textContent!==''&&document.querySelector('select[aria-label=\"Picture of\"]').hidden===false;"; check(until(lambda: v.js(W_) is True), "the devices are offered")
r = v.js("return [].map.call(document.querySelector('select[aria-label=\"Picture of\"]').options,function(o){return o.value+'|'+o.textContent});"); check(r == ["|This phone", "B|<i>Second</i> · 192.168.1.6", "?|Scan the network…"], "devices whose picture can be had: %s" % r)
FROM = "window.__answer=%s;__say='';var s=document.querySelector('select[aria-label=\"Picture of\"]');s.value='%s';s.dispatchEvent(new Event('change'));return 1;"; SIZE = "var d=document.createElement('a'),n;URL.createObjectURL=function(b){window.__size=b.size;return 'data:,'};HTMLAnchorElement.prototype.click=function(){};return 1;"
seen.clear(); v.js(FROM % ("'theirs'", "B")); check([x["password"] for x in came("/api/cc/picture", 2)] == ["", "theirs"] and "Admin password of <i>Second</i>" in v.js("return __say;"), "asked for its password: %s %s" % (sent("/api/cc/picture"), v.js("return __say;")))
v.js("__say='';" + CLICK % "'Take picture'"); check([x["password"] for x in came("/api/cc/picture", 3)] == ["", "theirs", "theirs"] and v.js("return __say;") == "", "and not again"); corner = "document.dispatchEvent(new KeyboardEvent('keydown',{key:'%s',bubbles:true,shiftKey:true}));"
r = v.js("for(var i=0;i<200;i++){" + corner % "ArrowRight" + corner % "ArrowDown" + "}return document.querySelector('.mi b').textContent;"); check(r == "599, 1299", "it is the picture of the other device: %s" % r)
seen.clear(); v.js(CLICK % "'Touch the phone'"); v.js("var i=document.querySelector('.pv'),r=i.getBoundingClientRect();i.setPointerCapture=function(){};['pointerdown','pointerup'].forEach(function(n){i.dispatchEvent(new PointerEvent(n,{clientX:r.left+r.width/2,clientY:r.top+r.height/2,pointerId:1,pointerType:'mouse',bubbles:true}))});return 1;"); v.wait(0.4); check(sent("/touch") == [] and "only this phone" in v.js("return document.getElementById('toast').textContent;"), "a touch on it does not go to this phone")
DATA["/api/cc/scan"] = NEAR[1:]; v.js(FROM % ("null", "?")); check(until(lambda: "No other device" in v.js("return document.getElementById('toast').textContent;")) and v.js("return document.querySelector('select[aria-label=\"Picture of\"]').options.length;") == 2, "scan without a find"); v.js(FROM % ("null", "")); check(until(lambda: v.js("for(var i=0;i<200;i++){" + corner % "ArrowRight" + corner % "ArrowDown" + "}return document.querySelector('.mi b').textContent;") == "749, 1333"), "back to this phone"); check(v.js("return __err;") == [], "no script error with other devices: %s" % v.js("return __err;"))
v.load("/log.html"); check(v.js("return document.querySelector('.logs').firstChild.textContent;") == "<i>one</i>", "log lines are text")
rows = v.js("return [].map.call(document.querySelectorAll('.logs div'),function(e){return e.textContent}).slice(0,4);"); check(rows[2] == 'got {"m":"a\n    b/c ạ"} C:\n    ew' and rows[3] == "plain C:\\new", "line breaks of JSON in the log %s" % rows)
line = lambda *l: "".join("data: %s\n\n" % x for x in l); LINES = [line(*"abcdefghij"), ": ping\n\n" + line(*"efghijkl") + "event: dropped\ndata: 17\n\n" + line("m"), "event: clear\ndata: \n\n" + line("new"), line("new", "x")]
v.load("/about.html"); v.v.get_settings().set_user_agent("LogTest"); v.load("/log.html"); shown = lambda: v.js("return [].map.call(document.querySelectorAll('.logs div'),function(e){return e.textContent}).join(' ');"); start = time.monotonic()
for want, what in [("a b c d e f g h i j", "first stream"), ("a b c d e f g h i j … (17 lines skipped) k l m", "the next stream adds only what is new"), ("new", "cleared on the device"), ("new x", "and goes on")]:
    STREAMS.append(LINES.pop(0)); start = time.monotonic()                # the next one only after the last one was seen
    while shown() != want and time.monotonic() - start < 25: v.wait(0.05)
    check(shown() == want, "%s: %s" % (what, shown()))
v.v.get_settings().set_user_agent("")
v.load("/xxtouch_auth.html"); check(v.js("return document.querySelectorAll('main b').length;") == 0 and "SERIAL1" in v.js("return document.getElementById('main').textContent;"), "device name is text")
v.load("/startup_conf.html"); seen.clear(); v.js("var s=document.querySelectorAll('main select')[4];s.value='main.lua';s.dispatchEvent(new Event('change'));return 1;"); v.wait(0.2); check(sent("/set_startup_conf") == [{"startup_script": "lua/scripts/main.lua"}], "start-up script %s" % sent("/set_startup_conf")); check("1 entries need" in v.js("return document.querySelector('details summary').textContent;"), "what does not work here is folded away")
v.load("/action_conf.html"); v.js("var s=document.querySelectorAll('main select')[1];s.value='2';s.dispatchEvent(new Event('change'));return 1;"); v.wait(0.2); check(sent("/set_volume_action_conf") == [{"click_volume_down": 2}], "volume action %s" % sent("/set_volume_action_conf"))
v.load("/applist.html"); check(v.js("return document.querySelectorAll('.app').length;") == 2, "applications of Apple are hidden first, those of TrollStore are not"); v.js(CLICK % "'Demo'"); v.js(CLICK % "'Open'"); v.wait(0.2); check(sent("/app_run") == [{"bid": "com.demo"}], "open application")
# a licence key from the browser: sent once to the phone, forgotten by the page, shown masked
KEY = "XTPR-2222-3333-4444-5555"; TYPE = "var c=document.querySelector('.lic input');c.value='%s';" + CLICK % "'Activate'"
v.load("/xxtouch_auth.html"); seen.clear(); v.js(TYPE % KEY); LIC = "return [document.getElementById('main').textContent, document.querySelector('.lic input').value, document.querySelector('.lic input').disabled];"; until(lambda: v.js(LIC)[2] is False and "5555" in v.js(LIC)[0] and sent("/device_auth_info")); v.wait(0.3); m = v.js(LIC)
check(sent("/bind_code") == [{"code": KEY}] and "Activated: " + "\u2022" * 12 + "5555" in m[0] and KEY not in m[0] and m[1] == "" and m[2] is False and len(sent("/device_auth_info")) == 1, "licence key: %s %s" % (sent("/bind_code"), m))
seen.clear(); v.js(TYPE % "  "); v.wait(0.3); check(sent("/bind_code") == [] and v.js("return document.getElementById('toast').textContent;") == "Enter a license key", "no key, no request")
for code, word in [(1, "said by the phone"), (2, "Too many tries"), (3, "Open XtouchPR on the phone"), (8, "Enter a license key")]:
    CODES["/bind_code"] = code; v.js(TYPE % KEY); v.wait(0.5); m = v.js("var p=document.querySelector('.lic+p');return [p.textContent,p.className,document.getElementById('main').textContent.indexOf('%s')];" % KEY); check(word in m[0] and "bad" in m[1] and m[2] < 0, "refused with code %d: %s" % (code, m))
del CODES["/bind_code"]; check(v.js("return __err;") == [], "no script error with the licence: %s" % v.js("return __err;"))
v.load("/xxtouch_service.html"); v.js(CLICK % "'Restart SpringBoard'"); v.wait(0.2); check(len(sent("/respring")) == 1 and v.js("return __say;") == "Restart SpringBoard?", "asks before a respring")
gate["open"] = False; w = View(1280, 800); w.load("/about.html"); check(until(lambda: w.js("return __say;") != ""), "password is asked for when the device wants one"); w.js("window.__asks=0;var p=window.prompt;window.prompt=function(t){__asks++;return p(t)};return 1;"); w.wait(5.5); check(w.js("return __asks;") == 0 and "Sign in needed" in w.js("return document.getElementById('signin').textContent;"), "closed without a password: the page asks no second time by itself")
w.js("window.__answer='pw';document.querySelector('#signin button').click();return 1;"); check(until(lambda: w.js("return !document.getElementById('signin');")), "and the note goes away"); check(until(lambda: w.js("return sessionStorage.moc_token;") == "T"), "signed in with the password")
if PART != "pages": languages()
finish()
