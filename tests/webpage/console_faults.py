# console_faults.py <iOS/WebConsolePage.swift> <folder of the pages written by dump> [case ...]: the web pages against a pretended device whose answers come late, in the wrong order, refused or not at all.
# The device keeps files, a selection, settings and a recorder, so a case looks at what is left on it in the end, not only at what the page has sent. Each case stands by itself. Needs DISPLAY (run through vpage.sh).
import base64, http.server, json, os, re, socket, struct, sys, threading, time, traceback, urllib.parse, unicodedata, zlib
import gi
gi.require_version("Gtk", "3.0"); gi.require_version("WebKit2", "4.0")
from gi.repository import GLib, Gtk, WebKit2

src = open(sys.argv[1], encoding="utf-8").read(); pages = sys.argv[2]; only = sys.argv[3:]
CONSOLE = src[src.index('#"""') + 4:src.rindex('"""#')].lstrip("\n")
def png(w, h):
    raw = b"".join(b"\0" + bytes((20, 60, 120)) * w for _ in range(h)); c = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    return b"\x89PNG\r\n\x1a\n" + c(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + c(b"IDAT", zlib.compress(raw)) + c(b"IEND", b"")
SHOT = png(75, 133); S = "/lua/scripts"
class Held(threading.Event): pass                                        # an answer that waits until the case lets it go
DROP = "drop"                                                            # the line breaks instead of an answer
class Phone:
    def __init__(p):
        p.files, p.dirs, p.selected, p.ran, p.running, p.paused = {}, {S}, "main.lua", [], False, False
        p.conf, p.boot, p.recording, p.token, p.logins, p.lock = {}, "", False, 1, 0, threading.RLock()
        p.plan, p.calls, p.streams, p.packages = [], [], [], {}
        for n in ("main.lua", "other.lua", "third.lua"): p.put(S + "/" + n, b"print('" + n.encode() + b"')\n")
    def put(p, path, data, at=[1766450000]): at[0] += 1; p.files[path] = (data, at[0])
    def when(p, key, *acts, has=""):
        """The next requests of `key` (METHOD /path) whose address or body holds `has`: each act is a Held, a status, DROP or (status, body), or a list of them in that order."""
        for a in acts: p.plan.append([key, has, a if isinstance(a, list) else [a]])
    def whole(p): return p.selected if p.selected[:1] in ("/", "") else "/var/mobile/Media/1ferver" + S + "/" + p.selected
    def said(p, path): return [b for m, q, b in p.calls if q.split("?")[0] == path]
phone = Phone()
class Device(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def out(self, b, t="application/json", c=200):
        if not isinstance(b, bytes): b = json.dumps(b).encode()
        try:
            self.send_response(c); self.send_header("Content-Type", t)
            if c != 204: self.send_header("Content-Length", str(len(b)))
            self.end_headers()
            if c != 204: self.wfile.write(b)
        except OSError: pass
    def ok(self, d=None): self.out(dict(code=0, message="ok", data=d))
    def no(self, m, code=1): self.out(dict(code=code, message=m))
    def handle_one(self):
        me = phone; body = self.rfile.read(int(self.headers.get("Content-Length") or 0)); p, _, q = self.path.partition("?"); q = {k: v[0] for k, v in urllib.parse.parse_qs(q, keep_blank_values=True).items()}
        if self.command == "GET":
            if p.endswith(".html") and p != "/panel.html": return self.out(CONSOLE.encode(), "text/html; charset=utf-8")
            n = {"/panel.html": "control", "/matrix_dict": "matrix_dict", "/cc": "cc", "/upgrade": "upgrade"}.get(p)
            if n: return self.out(open(os.path.join(pages, n + ".html"), "rb").read(), "text/html; charset=utf-8")
        text = body.decode("utf-8", "replace"); me.calls.append((self.command, self.path, text)); after = None
        with me.lock:
            hit = next((x for x in me.plan if x[0] == self.command + " " + p and x[1] in urllib.parse.unquote(self.path) + text), None)
            if hit: me.plan.remove(hit)
        for a in hit[2] if hit else []:
            if isinstance(a, Held): a.wait(60)
            elif a == DROP: self.close_connection = True; self.connection.shutdown(socket.SHUT_RDWR); return
            elif isinstance(a, tuple): return self.out(a[1], c=a[0])
            elif a == "after": after = DROP                               # done, but the answer is lost
            else: return self.out(dict(code=a, message="refused %s" % a), c=a)
        if after: self.out = lambda *x, **k: self.connection.shutdown(socket.SHUT_RDWR)
        if p == "/api/login": me.logins += 1; return self.out(dict(token="T%d" % me.token, role="admin"))
        if p == "/api/logout": return self.out(dict(ok=True))
        if self.headers.get("Authorization") != "Bearer T%d" % me.token: return self.out(dict(error="no session"), c=401)
        j = {}
        if self.command == "POST" and text.startswith("{"): j = json.loads(text)
        with me.lock: self.answer(me, p, q, j, body)
    do_GET = do_POST = do_PUT = do_DELETE = handle_one
    def answer(self, me, p, q, j, body):
        if p == "/api/status": return self.out(dict(running=me.running, paused=me.paused, engineRunning=me.running, enginePaused=me.paused, scheduledEnabled=False, nextRunName="", nextRunAt="", lastRunName="", lastRunOK=True, lastRunAt=""))
        if p == "/file_list":
            d = j["directory"].rstrip("/") or "/"
            if d != "/" and d not in me.dirs: return self.no("cannot list", 7)
            l = [dict(name=x.rsplit("/", 1)[1], mode="directory", size=0, modification=1) for x in me.dirs if x.rsplit("/", 1)[0] == d.rstrip("/")] + [dict(name=x.rsplit("/", 1)[1], mode="file", size=len(v[0]), modification=v[1]) for x, v in me.files.items() if x.rsplit("/", 1)[0] == d.rstrip("/")]
            me.lock.release()
            try: return self.ok(dict(list=l))
            finally: me.lock.acquire()
        if p == "/get_selected_script_file": return self.ok(dict(filename=me.selected, **(dict(path=me.whole()) if j.get("path") else {})))
        if p == "/select_script_file": me.selected = j["filename"]; return self.ok()
        if p == "/launch_script_file" and j.get("reported") and j["filename"] != me.whole(): return self.out(dict(code=1, message="failed", detail="selection changed"))
        if p == "/launch_script_file" and j.get("reported"): j = {}
        if p == "/launch_script_file": me.ran.append((j.get("filename", me.selected), me.files.get(S + "/" + j.get("filename", me.selected), (b"", 0))[0].decode())); return self.ok()
        if p == "/read_file": f = me.files.get(q["filename"]); return self.out(f[0], "text/plain") if f else self.out({}, c=404)
        if p == "/write_file" and self.command == "POST": me.put(j["filename"], base64.b64decode(j["data"])); return self.ok()
        if p == "/remove_file": me.files.pop(j["filename"], None); return self.ok()
        if p == "/mkdir":
            if j["directory"] in me.dirs: return self.no("File exists")
            me.dirs.add(j["directory"]); return self.ok()
        if p == "/api/file" and self.command == "PUT":
            if "directory" in q: me.dirs.add("/" + q["path"]); return self.out(b"", c=204)
            f = q["path"]
            if self.headers.get("If-None-Match") == "*" and any(unicodedata.normalize("NFC", x) == unicodedata.normalize("NFC", f) for x in me.files): return self.out(dict(code=412, message="there"), c=412)
            while f.rsplit("/", 1)[0] not in me.dirs and f.count("/") > 1: f = f.rsplit("/", 1)[0]; me.dirs.add(f)
            me.put(q["path"], body); return self.out(b"", c=204)
        if p == "/get_user_conf": return self.ok(dict({k: False for k in ("no_idle", "script_end_hint", "show_user_touch_pose", "launch_daemons", "touchelf_httpd", "allow_cors")}, unsupported=[], **me.conf))
        if p == "/set_user_conf": me.conf.update(j); return self.ok(0)
        if p == "/get_volume_action_conf": return self.ok(dict(enabled=True, click_volume_up="0", click_volume_down="0", hold_volume_up="0", hold_volume_down="0"))
        if p == "/get_startup_conf": return self.ok(dict(startup_run=False, startup_script=me.boot))
        if p == "/set_startup_conf": me.boot = j.get("startup_script", me.boot); return self.ok()
        if p == "/record_state": return self.ok(dict(recording=me.recording, last=""))
        if p == "/start_record": me.recording = True; return self.ok()
        if p == "/stop_record": me.recording = False; return self.ok(dict(path=S + "/rec.lua", filename="rec.lua"))
        if p == "/applist": return self.ok([dict(name="App %d" % i, bid="com.demo.a%d" % i, type="User", version="1", bundle_path="/b", data_path="/d") for i in range(12)])
        if p in ("/app_icon", "/snapshot"): return self.out(SHOT, "image/png")
        if p in ("/pause_script", "/api/script/pause"): me.paused = True; return self.ok()
        if p in ("/resume_script", "/api/script/resume"): me.paused = False; return self.ok()
        if p == "/api/log/stream":
            me.lock.release(); me.streams.append(self); mine = len(me.streams); self.dead = False
            try:
                self.send_response(200); self.send_header("Content-Type", "text/event-stream"); self.end_headers(); self.wfile.write(b"data: line one\n\ndata: an error here\n\ndata: line three\n\n"); self.wfile.flush(); self.connection.settimeout(0.05)
                while not self.dead and phone is me:
                    try:
                        if self.connection.recv(1) == b"": break
                    except (TimeoutError, socket.timeout): pass
            except OSError: pass
            finally: self.dead = True; self.close_connection = True; me.lock.acquire()
            return
        if p == "/api/cc/devices": return self.ok([dict(id="A", ip="192.168.1.5", port=46980, name="One", model="iPhone", version="1", system="15", login=True, state="", ok=True)])
        if p == "/api/cc/run": return self.ok(dict(results=dict(A=dict(ok=True, text="fine")), devices=[dict(id="A", ip="192.168.1.5", port=46980, name="One", model="iPhone", version="1", system="15", login=True, state="fine", ok=True)]))
        if p == "/api/update": return self.ok(dict(name="X", identifier="com.x", version="0.3", build="1", guide="", packages=list(me.packages.values())))
        if p == "/api/update/package":
            if self.command == "DELETE": me.packages.pop(q["name"], None); return self.out(b"", c=204)
            me.packages[q["name"]] = dict(file=q["name"], kind="tipa", name="X", identifier="com.x", minimumOS="15.0", version="0.4", build="2", size=len(body), problem="", order=1); return self.ok(dict(package=me.packages[q["name"]], guide=""))
        if p == "/api/system/log": return self.out(b"", "text/plain")
        if p == "/api/file": return self.out(b"[]") if self.command == "GET" else self.out(b"", c=204)
        if p in ("/write_file",): return self.ok()
        self.out(dict(code=404, message="none"), c=404)
class Server(http.server.ThreadingHTTPServer): daemon_threads = True; request_queue_size = 128
srv = Server(("127.0.0.1", 0), Device); threading.Thread(target=srv.serve_forever, daemon=True).start(); BASE = "http://127.0.0.1:%d" % srv.server_port
Gtk.init(None); turn = GLib.MainContext.default()
def spin(done, limit):
    end = time.monotonic() + limit; tick = GLib.timeout_add(15, lambda: True)
    try:
        while not done() and time.monotonic() < end: turn.iteration(True)
    finally: GLib.source_remove(tick)
    return done()
INIT = """window.__err=[];addEventListener('error',function(e){__err.push(String(e.message))});addEventListener('unhandledrejection',function(e){__err.push('promise '+(e.reason&&e.reason.stack||e.reason))});try{if(!localStorage.moc_lang)localStorage.moc_lang='en'}catch(e){}
window.__asks=[];window.__yes=true;window.confirm=function(t){__asks.push(t);return __yes};window.prompt=function(t){__asks.push(t);return window.__answer||null};window.alert=function(t){__asks.push(t)};
if(window.__SPEED)window.setTimeout=(function(f){return function(g,ms){return f(g,ms>=20000?ms/25:ms)}})(window.setTimeout);
window.BT=function(t,at){return [].filter.call((at||document).querySelectorAll('button'),function(b){return b.offsetWidth&&(b.textContent===t||b.getAttribute('aria-label')===t)})[0]};
window.ROW=function(n){return [].filter.call(document.querySelectorAll('.row'),function(e){var q=e.querySelector('.n');return q&&q.textContent===n})[0]};
window.NAMES=function(){return [].map.call(document.querySelectorAll('.files .row .n'),function(e){return e.textContent}).sort()};
window.HIDE=function(h){Object.defineProperty(document,'hidden',{configurable:true,get:function(){return h}});document.dispatchEvent(new Event('visibilitychange'))};
window.F=function(n,t){return {isFile:true,isDirectory:false,name:n,file:function(ok,no){t===null?no(new Error('unreadable')):ok(new File([t||'new'],n))}}};
window.D=function(n,l,bad){return {isFile:false,isDirectory:true,name:n,createReader:function(){var d=0;return {readEntries:function(ok,no){d++?(bad?no(new Error('unreadable')):ok([])):ok(l)}}}}};
window.DROPIT=function(es,at){var e=new Event('drop',{bubbles:true,cancelable:true}),fs=es.filter(function(x){return x instanceof File});e.dataTransfer=fs.length?{files:fs,items:[]}:{files:es,items:es.map(function(x){return {webkitGetAsEntry:function(){return x}}})};(at||document).dispatchEvent(e)};
window.TYPE=function(t){var a=document.querySelector('.ed textarea');a.focus();a.select();document.execCommand('insertText',false,t)};window.LEAVE=function(){var e=new Event('beforeunload',{cancelable:true});window.dispatchEvent(e);return e.defaultPrevented};
"""
shared = WebKit2.WebContext.new_ephemeral()
class View:
    all = []
    def __init__(self, path, w=1280, h=800, before="", up=True):
        m = WebKit2.UserContentManager(); m.add_script(WebKit2.UserScript.new(before + INIT, WebKit2.UserContentInjectedFrames.TOP_FRAME, WebKit2.UserScriptInjectionTime.START, None, None))
        self.v = WebKit2.WebView(web_context=shared, user_content_manager=m); self.win = Gtk.OffscreenWindow(); self.win.set_default_size(w, h); self.win.add(self.v); self.win.show_all(); self.dead = False
        self.v.connect("web-process-terminated", lambda *a: setattr(self, "dead", True)); self.v.connect("script-dialog", lambda v, d: (d.confirm_set_confirmed(True), True)[1] if d.get_dialog_type() != WebKit2.ScriptDialogType.ALERT else True)
        View.all.append(self); self.path = path; self.v.load_uri(BASE + path)
        if up: self.until("return document.readyState==='complete'&&!!(document.querySelector('main')||document.querySelector('section'))&&(!document.querySelector('.files')||!!document.querySelector('.files .row,.trouble:not([hidden])'))")
    def js(self, code, limit=30):
        out = {}
        def done(v, r):
            try: out["v"] = v.run_javascript_finish(r).get_js_value().to_string()
            except Exception as e: out["v"] = json.dumps({"__error": str(e)})
        self.v.run_javascript("(function(){try{return JSON.stringify((function(){%s})())}catch(e){return JSON.stringify({__error:String(e)})}})()" % code, None, done)
        if not spin(lambda: "v" in out or self.dead, limit) or self.dead: return {"__error": "no answer"}
        return json.loads(out["v"]) if out["v"] not in ("undefined", "null") else None
    def until(self, code, want=True, s=12):
        end = time.monotonic() + s
        while True:
            r = self.js(code)
            if (want(r) if callable(want) else r == want) or time.monotonic() > end: return r
            spin(lambda: False, 0.04)
    def wait(self, s): spin(lambda: False, s)
    def click(self, t): return self.js("var b=BT(%s);if(!b)throw new Error('no button');b.click();return 1;" % json.dumps(t))
    def close(self): self.win.destroy(); View.all.remove(self)
def came(f, s=8): return bool(spin(f, s))
fails, CASES = [], []
def case(f): CASES.append(f); return f
def check(ok, what):
    if not ok: fails.append(what); print("FAIL: %s: %s" % (NOW, what))
ED = "/script_edit.html?file=" + S + "/main.lua"; AREA = "return document.querySelector('.ed textarea').value;"; TOAST = "return document.getElementById('toast').textContent;"
TROUBLE = "return [].filter.call(document.querySelectorAll('.trouble'),function(e){return e.offsetHeight>0}).map(function(e){return e.textContent}).join('|');"
content = lambda n="main.lua": phone.files.get(S + "/" + n, (None,))[0]

@case
def H1_editor_waits_for_the_file():
    late = Held(); phone.when("GET /read_file", late); v = View(ED); came(lambda: phone.said("/read_file")); v.js("TYPE('mine');return 1;"); v.click("Save"); v.click("Save and run"); v.js("var a=document.querySelector('.ed textarea');a.dispatchEvent(new KeyboardEvent('keydown',{key:'Tab',cancelable:true}));a.dispatchEvent(new KeyboardEvent('keydown',{key:'s',ctrlKey:true,cancelable:true}));return 1;"); v.wait(0.5)
    check(content() == b"print('main.lua')\n" and not phone.said("/write_file") and not phone.ran, "nothing is written or run before the file is read: %s %s" % (content(), phone.ran)); check(v.js(AREA) == "", "nothing can be typed that the late answer would replace: %r" % v.js(AREA)); late.set()
    check(v.until(AREA, "print('main.lua')\n") == "print('main.lua')\n", "then the file is shown"); v.js("TYPE('mine');return 1;"); v.click("Save"); check(came(lambda: content() == b"mine"), "and can be changed and saved")
@case
def H1_failed_read_and_retry():
    phone.when("GET /read_file", 500, DROP); v = View(ED); v.until(TROUBLE, lambda t: "main.lua" in t, 4); v.js("TYPE('mine');return 1;"); v.click("Save"); v.wait(0.4); check(content() == b"print('main.lua')\n", "a file that could not be read is not overwritten: %s" % content())
    check("main.lua" in v.js(TROUBLE), "the page says so: %r" % v.js(TROUBLE)); v.click("Retry"); v.wait(0.4); check("main.lua" in v.js(TROUBLE), "still"); v.click("Retry"); check(v.until(AREA, "print('main.lua')\n") == "print('main.lua')\n" and v.js(TROUBLE) == "", "Retry reads it")
@case
def H2_nested_file_is_asked_for():
    phone.dirs.add(S + "/pack"); phone.put(S + "/pack/a.lua", b"old"); v = View("/script_choose.html"); go = "DROPIT([D('pack',[F('a.lua'),F('b.lua')])]);return 1;"
    v.js("__yes=false;" + go); came(lambda: content("pack/b.lua")); v.wait(0.4); check(content("pack/a.lua") == b"old" and content("pack/b.lua") == b"new", "kept when the answer is no: %s" % phone.files); check(any("pack/a.lua" in a for a in v.js("return __asks;")), "the question names it: %s" % v.js("return __asks;"))
    v.js("__yes=true;" + go); check(came(lambda: content("pack/a.lua") == b"new"), "replaced when it is yes")
@case
def H2_file_made_meanwhile():
    late = Held(); phone.when("PUT /api/file", late); v = View("/script_choose.html"); v.js("__yes=false;DROPIT([new File(['x'],'a1.lua'),new File(['x'],'a2.lua')]);return 1;"); came(lambda: any(m == "PUT" for m, q, _ in list(phone.calls))); phone.put(S + "/a2.lua", b"theirs"); late.set(); came(lambda: content("a1.lua")); v.wait(0.4)
    check(content("a2.lua") == b"theirs", "a file that came between is not replaced unasked: %s" % content("a2.lua"))
@case
def H3_upload_keeps_its_folder():
    phone.dirs.add(S + "/B"); late = Held(); phone.when("PUT /api/file", late); v = View("/script_choose.html"); v.js("DROPIT([new File(['x'],'u1.lua'),new File(['x'],'u2.lua')]);return 1;"); came(lambda: phone.said("/api/file")); v.js("ROW('B').querySelector('.n').click();return 1;"); v.wait(0.3); check(v.js("return LEAVE();"), "leaving while files are sent asks")
    late.set(); came(lambda: any("u2.lua" in f for f in phone.files)); v.wait(0.3); check(content("u1.lua") == b"x" and content("u2.lua") == b"x" and not any("/B/" in f for f in phone.files), "both in the folder they were dropped on: %s" % sorted(phone.files)); check(v.js("return LEAVE();") is False, "and not afterwards")
@case
def H3_dropped_folder_keeps_its_folder():
    phone.dirs.add(S + "/B"); v = View("/script_choose.html"); v.js("window.__go=null;var f=F('s.lua'),was=f.file;f.file=function(ok){__go=function(){was(ok)}};DROPIT([D('d',[f])]);return 1;"); v.wait(0.2); v.js("ROW('B').querySelector('.n').click();return 1;"); v.wait(0.4); v.js("__go();return 1;"); came(lambda: any("s.lua" in f for f in phone.files)); check(content("d/s.lua") == b"new", "captured before the folder is read: %s" % sorted(phone.files))
@case
def H4_rows_belong_to_their_folder():
    phone.dirs.add(S + "/B"); phone.put(S + "/B/main.lua", b"b"); phone.put(S + "/B/only.lua", b"b"); v = View("/script_choose.html"); late = Held(); phone.when("POST /file_list", late, has=S + "/B"); v.js("ROW('B').querySelector('.n').click();return 1;"); v.wait(0.4)
    check(v.js("return NAMES();") == [], "no row of the old folder under the new path: %s" % v.js("return NAMES();")); v.js("var s=document.querySelector('.labels .s-name');s.click();document.querySelector('.files input[type=search]').dispatchEvent(new Event('input'));return 1;"); check(v.js("return NAMES();") == [], "sorting and searching bring none back")
    v.js("[].filter.call(document.querySelectorAll('.crumb button'),function(b){return b.textContent==='scripts'})[0].click();return 1;"); v.until("return NAMES().length;", lambda n: n > 3); late.set(); v.wait(0.5); check("only.lua" not in v.js("return NAMES();") and "third.lua" in v.js("return NAMES();"), "the late answer is not shown: %s" % v.js("return NAMES();"))
@case
def H4_list_failure_and_retry():
    phone.dirs.add(S + "/B"); phone.put(S + "/B/only.lua", b"b"); v = View("/script_choose.html"); phone.when("POST /file_list", DROP, has=S + "/B"); v.js("ROW('B').querySelector('.n').click();return 1;"); v.wait(0.6); check(v.js("return NAMES();") == [] and "Cannot read the list" in v.js(TROUBLE), "%s %s" % (v.js("return NAMES();"), v.js(TROUBLE))); v.click("Retry"); check(v.until("return NAMES();", ["only.lua"]) == ["only.lua"] and v.js(TROUBLE) == "", "Retry")
@case
def H5_saves_stay_in_order():
    v = View(ED); v.until(AREA, lambda t: t); late = Held(); phone.when("POST /file_list", late); v.js("TYPE('one');return 1;"); v.click("Save"); came(lambda: not phone.plan); v.js("TYPE('two');return 1;"); v.click("Save"); v.wait(0.5); late.set(); v.wait(0.8)
    check(content() == b"two", "the later text stays: %s" % content()); check("●" not in v.js("return document.querySelector('.bar .n').textContent;") and v.js("return LEAVE();") is False, "and counts as saved"); check(v.js("return __asks;") == [], "no question about our own write: %s" % v.js("return __asks;"))
@case
def H5_run_is_the_text_that_was_asked():
    v = View(ED); v.until(AREA, lambda t: t); late = Held(); phone.when("POST /select_script_file", late); v.js("TYPE('one');return 1;"); v.click("Save and run"); came(lambda: not phone.plan); v.js("TYPE('two');return 1;"); v.click("Save"); v.wait(0.5); late.set(); came(lambda: content() == b"two" and phone.ran); check(phone.ran == [("main.lua", "one")] and content() == b"two", "ran %s, left %s" % (phone.ran, content()))
@case
def H5_failed_save_and_retry():
    v = View(ED); v.until(AREA, lambda t: t); phone.when("POST /write_file", DROP); v.js("TYPE('one');return 1;"); v.click("Save"); v.wait(0.5); check("Not saved" in v.js(TROUBLE) and content() != b"one" and v.js("return LEAVE();"), "said, and kept: %s" % v.js(TROUBLE)); v.click("Retry"); check(came(lambda: content() == b"one") and v.until(TROUBLE, "") == "", "Retry")
@case
def H6_draft_that_is_not_kept():
    v = View("/script_edit.html"); v.js("TYPE('a');return 1;"); check(v.js("return LEAVE();") is False and v.js("return sessionStorage.moc_draft;") == "a", "a draft that is kept needs no question"); v.js("Storage.prototype.setItem=function(){throw new Error('QuotaExceededError')};TYPE('abc');return 1;")
    check(v.js("return LEAVE();") is True, "leaving asks when the browser keeps nothing"); check("draft" in v.js(TROUBLE), "and the page says so: %r" % v.js(TROUBLE)); v.js("TYPE(' ');document.execCommand('delete');return 1;"); check(v.js("return LEAVE();") is False, "an empty one needs none")
@case
def H7_run_now_is_bound():
    v = View("/script_choose.html"); late = Held(); phone.when("POST /select_script_file", [late], has="other.lua"); v.js("BT('Run now',ROW('other.lua')).click();return 1;"); came(lambda: not phone.plan); v.js("ROW('third.lua').querySelector('.n').click();return 1;"); v.wait(0.4); late.set(); came(lambda: phone.ran); v.wait(0.6)
    check([x[0] for x in phone.ran] == ["other.lua"], "ran %s" % phone.ran); check(phone.selected == "third.lua" and v.js("return document.querySelector('.row.sel .n').textContent;") == "third.lua", "chosen last: %s" % phone.selected)
@case
def H7_selection_changed_before_launch():
    v = View("/script_choose.html"); late = Held(); v.js("BT('Run now',ROW('other.lua')).click();return 1;"); phone.when("POST /launch_script_file", late); came(lambda: phone.said("/launch_script_file")); phone.selected = "third.lua"; late.set(); came(lambda: phone.ran); check([x[0] for x in phone.ran] == ["other.lua"], "ran %s" % phone.ran)
@case
def H7_header_runs_what_it_shows():
    v = View("/script_choose.html"); phone.selected = "third.lua"; v.click("Run"); t = v.until(TOAST, lambda t: "has changed" in t, 3); check(phone.ran == [] and "Press Run again" in t, "the head shows main.lua, ran %s, said %r" % (phone.ran, t)); check(v.until("return document.getElementById('state').title;", lambda t: "third" in t, 2).endswith("third.lua"), "and shows the new choice at once"); v.until("return document.getElementById('run').disabled;", False, 3); v.click("Run"); came(lambda: phone.ran); check([x[0] for x in phone.ran] == ["third.lua"], "then that one runs: %s" % phone.ran)
    phone.selected = "main.lua"; phone.ran[:] = []; w = View("/panel.html"); w.until("return document.querySelector('.chip').title;", "main.lua", 4); phone.selected = "third.lua"; w.js("document.getElementById('mocRun').click();return 1;"); t = w.until("return document.querySelector('.chip').textContent;", lambda t: "has changed" in t, 3); check(phone.ran == [] and "has changed" in t, "the other pages: ran %s, said %r" % (phone.ran, t)); check(w.until("return document.querySelector('.chip').title;", "third.lua", 3) == "third.lua", "and they show the new choice")
@case
def H7_same_name_at_two_places():
    at = "/var/mobile/Media/1ferver/main.lua"; phone.put("/main.lua", b"home"); v = View("/script_choose.html"); phone.selected = at; v.click("Run"); t = v.until(TOAST, lambda t: "has changed" in t, 3); check(phone.ran == [] and "has changed" in t, "the same name elsewhere is another script: ran %s, said %r" % (phone.ran, t)); v.until("return document.getElementById('run').disabled;", False, 3); v.wait(0.3); v.click("Run"); came(lambda: phone.ran); check([x[0] for x in phone.ran] == [at], "then that one: %s" % phone.ran)
@case
def H7_files_elsewhere_have_their_whole_name():
    phone.put("/main.lua", b"x"); v = View("/script_choose.html?path=/"); v.js("ROW('main.lua').querySelector('.n').click();return 1;"); came(lambda: phone.said("/select_script_file")); check(json.loads(phone.said("/select_script_file")[0])["filename"] == "/var/mobile/Media/1ferver/main.lua", "%s" % phone.said("/select_script_file"))
@case
def H8_picker_inserts_once():                                               # a caret, no selected text: X11 has one selection for all programs, WebKitGTK gives its own up when another one takes it
    ONE = "printCODE\n('other.lua')\n"; a, b = View("/script_edit.html?file=" + S + "/main.lua"), View("/script_edit.html?file=" + S + "/other.lua"); [x.until(AREA, lambda t: t) for x in (a, b)]; b.js("document.querySelector('.ed textarea').setSelectionRange(5,5);return 1;"); p = View("/picker.html"); p.js("document.querySelector('.out').dataset.code='CODE';return 1;"); p.click("Insert into the open editor")
    p.until("var m=document.getElementById('pop');return !!m;", True, 3); check(p.js("return [].map.call(document.querySelectorAll('#pop button'),function(b){return b.textContent}).sort();") == ["main.lua", "other.lua"], "both are offered"); p.js("BT('other.lua',document.getElementById('pop')).click();return 1;"); b.until(AREA, ONE, 3); a.wait(0.3)
    check(a.js(AREA) == "print('main.lua')\n" and b.js(AREA) == ONE, "only the chosen one: %r %r" % (a.js(AREA), b.js(AREA))); t = p.until(TOAST, lambda t: "other.lua" in t, 4); check("other.lua" in t, "its name is said: %s" % t); a.close(); p.wait(0.2); p.click("Insert into the open editor"); check(b.until(AREA, ONE.replace("CODE\n","CODE\nCODE\n"), 4) == ONE.replace("CODE\n","CODE\nCODE\n"), "one editor needs no question")
    late = Held(); phone.when("GET /read_file", late); b.close(); c = View("/script_edit.html?file=" + S + "/third.lua"); came(lambda: not phone.plan); p.click("Insert into the open editor"); p.until(TOAST, lambda t: "No editor" in t, 3); check(c.js(AREA) == "", "an editor that still reads takes nothing"); late.set()
@case
def M8_switches_do_not_undo_each_other():
    v = View("/user_conf.html"); v.until("return document.querySelectorAll('.set input').length>5;"); late = Held(); phone.when("POST /set_user_conf", late); v.js("var i=document.querySelectorAll('.set input');i[0].click();i[1].click();return 1;"); v.wait(0.4); late.set(); v.wait(0.5); check(phone.conf.get("no_idle") is True and phone.conf.get("script_end_hint") is True, "both on: %s" % phone.conf)
    late = Held(); phone.when("POST /set_user_conf", late); v.js("var i=document.querySelectorAll('.set input');i[0].click();i[0].click();return 1;"); v.wait(0.4); late.set(); v.wait(0.5); check(phone.conf.get("no_idle") is True and v.js("return document.querySelectorAll('.set input')[0].checked;"), "off and on again: the last one stays: %s" % phone.conf)
    phone.when("POST /set_user_conf", 500); v.js("document.querySelectorAll('.set input')[0].click();return 1;"); v.wait(0.4); check(v.js("return document.querySelectorAll('.set input')[0].checked;") is True, "a refused one goes back")
@case
def M9_recorder_waits_for_the_phone():
    late = Held(); phone.when("POST /record_state", late); v = View("/screen.html"); came(lambda: not phone.plan); v.click("Record"); v.wait(0.4); late.set(); v.wait(0.5); word = "return (BT('Record')||BT('Stop and save')).textContent;"
    check((v.js(word) == "Stop and save") == phone.recording, "the button says what the phone does: %s, %s" % (v.js(word), phone.recording));
    if not phone.recording: v.click("Record"); came(lambda: phone.recording)
    v.until(word, "Stop and save"); phone.when("POST /stop_record", 500); v.click("Stop and save"); v.wait(0.5); check(phone.recording and v.js(word) == "Stop and save", "a Stop that failed leaves it recording: %s" % v.js(word)); v.click("Stop and save"); check(came(lambda: not phone.recording) and v.until(word, "Record") == "Record", "and can be tried again")
@case
def M9_recorder_state_fails():
    phone.recording = True; phone.when("POST /record_state", DROP); v = View("/screen.html"); v.wait(0.6); check(v.js("return !!(BT('Record')||{disabled:true}).disabled;") and v.js(TROUBLE) != "", "not known: said, no button: %r" % v.js(TROUBLE)); v.click("Retry"); check(v.until("return !!BT('Stop and save');"), "Retry")
@case
def M10_what_cannot_be_read_is_said():
    v = View("/script_choose.html"); v.js("DROPIT([D('p',[F('ok.lua'),F('bad.lua',null),D('q',[F('in.lua')],true)])]);return 1;"); check(came(lambda: content("p/q/in.lua")), "the readable ones arrive"); t = v.until(TROUBLE, lambda t: "bad" in t, 4); check("p/bad.lua" in t and "p/q/" in t, "the others are named: %r" % t)
@case
def M10_failed_upload_and_retry():
    v = View("/script_choose.html"); phone.when("POST /mkdir", 500); phone.when("PUT /api/file", 500, has="n1.lua"); v.js("DROPIT([D('p',[F('n1.lua'),F('n2.lua')])]);return 1;"); came(lambda: content("p/n2.lua")); t = v.until(TROUBLE, lambda t: "n1.lua" in t, 4); check(content("p/n2.lua") == b"new" and "n1.lua" in t and "1 files not uploaded" in t, "the rest goes on, the failure stays: %r" % t); v.click("Retry"); check(came(lambda: content("p/n1.lua")) and v.until(TROUBLE, "") == "", "Retry sends only that")
    phone.when("PUT /api/file", DROP, has="m2.lua"); v.js("DROPIT([1,2,3,4].map(function(i){return new File(['x'],'m'+i+'.lua')}));return 1;"); t = v.until(TROUBLE, lambda t: "m2.lua" in t, 6); check("3 files not uploaded" in t and not content("m3.lua"), "a broken line stops it: %r" % t); v.click("Retry"); check(came(lambda: all(content("m%d.lua" % i) for i in (1, 2, 3, 4))), "and Retry goes on: %s" % sorted(phone.files))
@case
def M10_two_lots_keep_their_own_retry():
    phone.dirs.add(S + "/B"); late = Held(); phone.when("PUT /api/file", [late, 500], has="a1.lua"); v = View("/script_choose.html"); v.js("DROPIT([new File(['x'],'a1.lua')]);return 1;"); came(lambda: any(m == "PUT" for m, q, _ in list(phone.calls))); v.js("ROW('B').querySelector('.n').click();return 1;"); v.wait(0.3); v.js("DROPIT([new File(['y'],'b1.lua')]);return 1;"); v.wait(0.2); late.set(); check(came(lambda: content("B/b1.lua") == b"y"), "the second lot"); v.wait(0.5)
    t = v.js(TROUBLE); check("a1.lua" in t and "1 files not uploaded" in t, "the failure of the first is still said: %r" % t); phone.when("PUT /api/file", 500, has="c1.lua"); v.js("DROPIT([new File(['z'],'c1.lua')]);return 1;"); t = v.until(TROUBLE, lambda t: "c1.lua" in t, 4); check("a1.lua" in t and "c1.lua" in t, "both are said: %r" % t)
    v.click("Retry"); check(came(lambda: content("a1.lua") == b"x") and not content("B/a1.lua"), "Retry of the first, in its own folder: %s" % sorted(phone.files)); t = v.until(TROUBLE, lambda t: "a1.lua" not in t, 3); check("c1.lua" in t and "a1.lua" not in t, "the other stays: %r" % t); v.click("Retry"); check(came(lambda: content("B/c1.lua") == b"z") and v.until(TROUBLE, "", 3) == "", "and has its own")
@case
def M11_hidden_log_is_quiet():
    v = View("/log.html"); came(lambda: phone.streams); v.wait(0.3); v.js("HIDE(true);return 1;"); check(came(lambda: phone.streams[-1].dead, 3), "the stream is given back"); phone.streams[-1].dead = True; n = len(phone.streams); v.wait(4.5); check(len(phone.streams) == n, "none is opened in a hidden tab: %d" % (len(phone.streams) - n)); v.js("HIDE(false);HIDE(false);return 1;"); v.wait(1.2); check(sum(not s.dead for s in phone.streams) == 1, "one when it is seen: %s" % [s.dead for s in phone.streams])
    check(v.js("return document.querySelectorAll('.logs div').length;") == 3, "no line twice: %s" % v.js("return document.querySelector('.logs').textContent;"))
@case
def M11_hidden_panel_is_quiet():
    v = View("/panel.html"); v.until("return !document.getElementById('logBox').classList.contains('hidden');"); v.js("var c=document.getElementById('logAuto');c.checked=true;c.dispatchEvent(new Event('change'));return 1;"); came(lambda: phone.streams); v.wait(0.3); v.js("HIDE(true);return 1;"); check(came(lambda: phone.streams[-1].dead, 3), "the stream is given back"); n = len(phone.streams); v.js("HIDE(false);return 1;"); check(came(lambda: len(phone.streams) > n), "and opened again"); v.wait(0.5); check(sum(not s.dead for s in phone.streams) == 1, "one stream at a time: %s" % [s.dead for s in phone.streams])
@case
def M11_hidden_screen_is_quiet():
    v = View("/screen.html"); v.wait(0.5); v.js("HIDE(true);return 1;"); v.wait(1.5); n = len(phone.said("/snapshot")) + len(phone.said("/api/screen/stream")); v.wait(2); check(len(phone.said("/snapshot")) + len(phone.said("/api/screen/stream")) == n, "no picture for a hidden tab"); v.js("HIDE(false);return 1;"); check(came(lambda: len(phone.said("/snapshot")) + len(phone.said("/api/screen/stream")) > n, 4), "again when it is seen")
@case
def M12_icons_are_not_left_behind():
    v = View("/applist.html", before="window.__urls=0;var c=URL.createObjectURL.bind(URL),r=URL.revokeObjectURL.bind(URL);URL.createObjectURL=function(b){__urls++;return c(b)};URL.revokeObjectURL=function(u){__urls--;r(u)};"); v.until("return document.querySelectorAll('.app').length;", 12); v.wait(0.4)
    for i in range(8): v.js("var q=document.querySelector('input[type=search]');q.value=%s;q.dispatchEvent(new Event('input'));return 1;" % json.dumps("app" if i % 2 else "")); v.wait(0.15)
    v.wait(0.3); check(v.js("return __urls;") <= 12, "one picture for each application: %s" % v.js("return __urls;")); check(v.js("return [].every.call(document.querySelectorAll('.app img'),function(i){return !i.src||i.naturalWidth>0});"), "and they are shown")
@case
def M13_sign_in_does_not_hold_the_page():
    for path, sign in (("/cc", "return document.querySelectorAll('#list tr').length;"), ("/upgrade", "return document.getElementById('appVer').textContent==='0.3 (1)'?1:0;"), ("/matrix_dict", "return sessionStorage.moc_token?1:0;")):
        shared.clear_cache(); late = Held(); phone.when("POST /api/login", late); v = View(path, up=False); came(lambda: not phone.plan); v.wait(0.6); r = v.js("return document.querySelectorAll('section').length;", 2); late.set(); check(isinstance(r, int) and r > 0, "%s stands while the phone thinks: %s" % (path, r)); check(v.until(sign, 1) == 1, "%s works once signed in: %s" % (path, v.js(sign))); check(v.js("return __err;") == [], "%s" % v.js("return __err;")); v.close()
@case
def M13_no_answer_and_retry():
    phone.when("POST /api/login", DROP, 500); v = View("/cc"); t = "var n=document.getElementById('noAnswer');return n?n.textContent:'';"; check("Cannot reach" in v.until(t, lambda x: x, 4), "said: %r" % v.js(t)); v.click("Retry"); v.wait(0.4); check("Cannot reach" in v.until(t, lambda x: x, 4), "again: %r" % v.js(t)); v.click("Retry"); check(v.until("return document.querySelectorAll('#list tr').length;", 1) == 1 and v.js(t) == "", "Retry signs in")
@case
def M14_old_status_does_not_count():
    phone.running = True; v = View("/panel.html"); P = "return document.getElementById('pauseBtn').textContent;"; v.until("return !document.getElementById('pauseBtn').disabled;"); late = Held(); old = dict(running=True, paused=False, engineRunning=True, enginePaused=False, scheduledEnabled=False); v.js("HIDE(true);return 1;"); v.wait(0.4); phone.when("GET /api/status", [late, (200, old)]); v.js("document.getElementById('refreshBtn').click();return 1;"); came(lambda: not phone.plan)
    v.js("document.getElementById('pauseBtn').click();return 1;"); came(lambda: phone.paused); v.until(P, "Continue", 4); late.set(); v.wait(0.5); check(v.js(P) == "Continue", "the older answer comes last: %s" % v.js(P)); hold = Held(); phone.when("POST /api/script/resume", hold); v.js("var b=document.getElementById('pauseBtn');b.click();b.click();b.click();return 1;"); v.wait(0.4); check(v.js("return document.getElementById('pauseBtn').disabled;") and len(phone.said("/api/script/resume")) == 1, "one order at a time: %d" % len(phone.said("/api/script/resume"))); hold.set(); check(v.until(P, "Pause", 4) == "Pause", "then Pause")
@case
def M14_heads_of_all_pages():
    phone.running = True
    for path, but, name in (("/log.html", "pause", "return BT('Resume')?1:0;"), ("/cc", "mocPause", "return document.getElementById('mocPause').textContent==='Continue'?1:0;")):
        phone.paused = False; v = View(path); v.until("return !document.getElementById('%s').disabled;" % but); late = Held(); phone.when("GET /api/status", [late, (200, dict(running=True, paused=False))]); came(lambda: not phone.plan, 6); v.js("var b=document.getElementById('%s');b.click();b.click();return 1;" % but); v.until(name, 1, 4); late.set(); v.wait(0.4); check(v.js(name) == 1, "%s: an older answer that comes last" % path); check(phone.paused and len(phone.said("/pause_script")) == 1, "%s: two clicks are one order: %s" % (path, len(phone.said("/pause_script")))); phone.calls.clear(); v.close()
@case
def M15_settings_failures():
    phone.boot = "lua/scripts/other.lua"; phone.when("POST /file_list", DROP); v = View("/startup_conf.html"); P = "var s=document.querySelectorAll('main select');return s[s.length-1].value;"; SET = "var s=document.querySelectorAll('main select');s=s[%s];s.value='%s';s.dispatchEvent(new Event('change'));return 1;"; v.until("return document.querySelectorAll('main select').length;", 5)
    check("Cannot read the list" in v.until(TROUBLE, lambda t: t, 3) and v.js(P) == "other.lua", "the list failed, the choice stands: %r %s" % (v.js(TROUBLE), v.js(P))); v.click("Retry"); v.until("var s=document.querySelectorAll('main select');return s[s.length-1].options.length;", 4); check(v.js(TROUBLE) == "" and v.js(P) == "other.lua", "Retry")
    phone.when("POST /set_startup_conf", 500); v.js(SET % ("4", "third.lua")); v.wait(0.4); check(v.js(P) == "other.lua" and phone.boot.endswith("other.lua"), "refused: back to what the phone has: %s" % v.js(P)); v.js(SET % ("4", "third.lua")); check(came(lambda: phone.boot.endswith("third.lua")), "accepted")
    phone.when("POST /set_volume_action_conf", 500); v.js(SET % ("0", "2")); v.wait(0.4); check(v.js("return document.querySelectorAll('main select')[0].value;") == "0", "volume key refused")
@case
def M15_settings_do_not_open():
    phone.when("POST /get_user_conf", DROP); v = View("/user_conf.html"); check(v.until(TROUBLE, lambda t: t, 3) != "", "said"); v.click("Retry"); check(v.until("return document.querySelectorAll('.set input').length>5;"), "Retry")
@case
def M16_sign_out_is_confirmed():
    v = View("/panel.html"); v.until("return !document.getElementById('panel').classList.contains('hidden');"); phone.when("POST /api/logout", DROP, 500); v.js("document.getElementById('logoutBtn').click();return 1;"); LOG = "var b=document.getElementById('loginBox');return b.offsetHeight?b.textContent:'';"
    check("has not confirmed" in v.until("var n=document.getElementById('logoutNote');return n&&n.offsetHeight?n.textContent:'';", lambda t: t, 4) and v.js("return sessionStorage.moc_token||'';") == "", "said, and signed out here: %r" % v.js(LOG)); v.click("Retry"); v.wait(0.5); v.click("Retry"); v.wait(0.5); check(v.js("var n=document.getElementById('logoutNote');return !!n&&n.offsetHeight===0;") and len(phone.said("/api/logout")) == 3, "until the phone says yes: %d" % len(phone.said("/api/logout")))
@case
def M16_console_sign_out():
    v = View("/about.html", before="try{sessionStorage.setItem('moc_asked','1')}catch(e){}"); v.wait(0.4); phone.when("POST /api/logout", DROP); v.click("Sign out"); v.wait(0.6); check(len(phone.said("/api/logout")) == 1, "the phone is told: %d" % len(phone.said("/api/logout"))); check("has not confirmed" in v.js(TROUBLE), "said: %r" % v.js(TROUBLE)); v.click("Retry"); check(came(lambda: len(phone.said("/api/logout")) == 2), "Retry")
@case
def M17_one_thing_at_a_time_with_packages():
    phone.packages["a.tipa"] = dict(file="a.tipa", kind="tipa", name="X", identifier="com.x", minimumOS="15.0", version="0.3", build="1", size=5, problem="", order=0); v = View("/upgrade"); v.until("return document.querySelectorAll('#list li').length;", 1); DO = "__yes=%s;DROPIT([new File(['PK'],'%s')],document.getElementById('drop'));return 1;"
    v.js(DO % ("false", "a.tipa")); v.wait(0.4); check(not [c for c in phone.calls if c[0] == "PUT"] and any("a.tipa" in a for a in v.js("return __asks;")), "a package of that name is asked for: %s" % v.js("return __asks;")); late = Held(); phone.when("PUT /api/update/package", late); v.js(DO % ("true", "a.tipa")); came(lambda: not phone.plan)
    v.js("document.querySelector('#list button').click();return 1;"); v.wait(0.4); check(not [c for c in phone.calls if c[0] == "DELETE"], "not deleted while it is replaced"); v.js(DO % ("true", "b.tipa")); v.wait(0.2); check("Another package" in v.js("return document.body.textContent;"), "the second drop is refused with a word"); late.set(); v.wait(0.6); check(phone.packages["a.tipa"]["version"] == "0.4" and v.js("return document.querySelector('#list button').disabled;") is False and "Another package" not in v.js("return document.body.innerText;"), "afterwards it is free again")
    phone.when("PUT /api/update/package", DROP); v.js(DO % ("true", "b.tipa")); v.wait(0.5); v.click("Retry"); check(came(lambda: "b.tipa" in phone.packages), "a broken line: Retry")
@case
def L1_blank_script():
    v = View("/panel.html"); v.until("return !document.getElementById('runBox').classList.contains('hidden');"); v.js("document.getElementById('script').value='  \\n';document.getElementById('runBtn').click();return 1;"); check("no code" in v.js("return document.getElementById('runMsg').textContent;").lower() and v.js("return document.activeElement.id;") == "script", "said, and the field has the cursor: %r" % v.js("return document.getElementById('runMsg').textContent;"))
@case
def L6_copy_left_behind():
    v = View("/cc"); v.until("return document.querySelectorAll('#list tr').length;", 1); phone.when("DELETE /api/file", 500); v.js("document.querySelector('#list input').click();DROPIT([new File(['x'],'f.lua')],document.getElementById('drop'));document.getElementById('send').click();return 1;"); came(lambda: [c for c in phone.calls if c[0] == "DELETE"]); v.wait(0.4)
    T = "var n=document.getElementById('tmpMsg');return n?n.textContent:'';"; check("temporary copy" in v.js(T) and "Done on 1" in v.js("return document.getElementById('fileMsg').textContent;"), "beside the result: %r %r" % (v.js(T), v.js("return document.getElementById('fileMsg').textContent;"))); v.click("Retry"); check(came(lambda: len([c for c in phone.calls if c[0] == "DELETE"]) == 2) and v.until(T, "") == "", "Retry")
@case
def L7_copy_what_is_seen():
    v = View("/log.html"); v.until("return document.querySelectorAll('.logs div').length;", 3); v.js("navigator.clipboard.writeText=function(t){window.__c=t;return Promise.resolve()};return 1;"); v.click("Errors only"); v.click("Copy"); check(v.js("return __c;") == "an error here", "only the errors: %r" % v.js("return __c;")); v.click("Errors only"); v.click("Copy"); check(v.js("return __c.split('\\n').length;") == 3, "all")
# ---- what the review did not ask for
@case
def X_a_sleeping_phone():
    v = View("/log.html", before="window.__SPEED=1;"); came(lambda: phone.streams); v.wait(0.3); check(came(lambda: len(phone.streams) >= 2, 5), "a stream without a word for 50 seconds is opened again"); holds = [Held() for _ in range(6)]; phone.when("GET /api/status", *holds); v.wait(7); n = 6 - len([x for x in phone.plan if x[0] == "GET /api/status"]); check(n <= 1, "no row of questions while it sleeps: %d" % n)
    v.js("HIDE(true);HIDE(false);return 1;"); m = len(phone.said("/api/status")); v.wait(0.4); [h.set() for h in holds]; phone.plan.clear(); check(v.until("return document.getElementById('state').textContent;", lambda t: "main.lua" in t, 6), "and it is found again"); check(v.js("return __err;") == [], "%s" % v.js("return __err;"))
@case
def X_session_ends_in_the_middle():
    v = View(ED); v.until(AREA, lambda t: t); v.js("TYPE('kept');return 1;"); late = Held(); phone.when("POST /write_file", late); v.click("Save"); came(lambda: not phone.plan); phone.token = 2; late.set(); check(came(lambda: content() == b"kept"), "saved with the new session"); v.wait(0.3); check(v.js(AREA) == "kept" and "●" not in v.js("return document.querySelector('.bar .n').textContent;"), "and marked so")
    phone.logins = 0; phone.token = 3; v.js("HIDE(false);BT('Save').click();return 1;"); v.wait(0.8); check(phone.logins <= 1, "several requests, one sign-in: %d" % phone.logins); w = View("/script_choose.html"); w.wait(0.3); phone.when("PUT /api/file", [(401, {})], has="s2.lua"); w.js("DROPIT([1,2,3].map(function(i){return new File(['x'],'s'+i+'.lua')}));return 1;"); check(came(lambda: all(content("s%d.lua" % i) == b"x" for i in (1, 2, 3))), "an upload goes on: %s" % sorted(phone.files))
@case
def X_session_ends_on_other_pages():
    v = View("/upgrade"); v.until("return document.getElementById('appVer').textContent;", "0.3 (1)"); phone.token = 5; v.js("DROPIT([new File(['PK'],'a.tipa')],document.getElementById('drop'));return 1;"); v.wait(0.6); check("sign in" in v.js("return document.getElementById('msg').textContent;").lower() and not v.js("return document.getElementById('needLogin').classList.contains('hidden');"), "upgrade says it: %r" % v.js("return document.getElementById('msg').textContent;"))
@case
def X_names():
    nfc, nfd, long = "Thử đường 😀.lua", unicodedata.normalize("NFD", "Thử đường 😀.lua"), "rất dài " * 24 + "%25 #?&'\"<b>.lua"; phone.put(S + "/" + nfd, b"old"); phone.put(S + "/" + long, b"long")
    for w in (1280, 390, 320):
        v = View("/script_choose.html", w); r = v.js("return {sw:document.documentElement.scrollWidth,n:NAMES().length,b:document.querySelectorAll('.row b').length};"); check(r["sw"] <= w and r["n"] == 5 and r["b"] == 0, "list at %d: %s" % (w, r)); v.js("var r=ROW(%s);r.querySelector('.icon:not(.q)').click();return 1;" % json.dumps(long)); r = v.js("var q=document.getElementById('pop').getBoundingClientRect();return [q.left>=0,q.right<=innerWidth,q.top>=0,q.bottom<=innerHeight];"); check(r == [True] * 4, "menu at %d: %s" % (w, r))
        phone.when("PUT /api/file", 500, has="long"); v.js("DROPIT([new File(['x'],'long'+%s)]);return 1;" % json.dumps("w" * 190 + ".lua")); v.until(TROUBLE, lambda t: "www" in t, 4); r = v.js("return [document.documentElement.scrollWidth,document.querySelector('.trouble:not([hidden])').getBoundingClientRect().right,document.getElementById('toast').getBoundingClientRect().right];"); check(max(r) <= w, "failure and note at %d: %s" % (w, r)); v.close()
    v = View("/script_choose.html"); v.js("__yes=false;DROPIT([new File(['x'],%s)]);return 1;" % json.dumps(nfc)); v.wait(0.5); check(len(v.js("return __asks;")) == 1 and phone.files[S + "/" + nfd][0] == b"old" and S + "/" + nfc not in phone.files, "the same name written otherwise is the same file: %s" % v.js("return __asks;"))
    v.js("ROW(%s).querySelector('.n').click();return 1;" % json.dumps(long)); check(came(lambda: phone.selected == long), "chosen: %s" % phone.selected); phone.ran.clear(); v.js("BT('Run now',ROW(%s)).click();return 1;" % json.dumps(long)); check(came(lambda: phone.ran) and phone.ran == [(long, "long")], "run %s" % phone.ran); e = View("/script_edit.html?file=" + urllib.parse.quote(S + "/" + long), 390); check(e.until(AREA, "long") == "long" and e.js("return document.documentElement.scrollWidth;") <= 390, "opened in the editor: %s" % e.js("return document.documentElement.scrollWidth;"))
@case
def X_five_thousand_files():
    for i in range(5000): phone.put(S + "/f%04d.lua" % i, b"x")
    v = View("/script_choose.html"); v.until("return document.querySelectorAll('.files .row').length>0;"); SEARCH = ("var q=document.querySelector('.files input[type=search]'),t=performance.now(),o=[];['f1','f12',''].forEach(function(s){q.value=s;q.dispatchEvent(new Event('input'));document.body.offsetHeight;o.push(Math.round(performance.now()-t));t=performance.now()});return o;"); t = min((v.js(SEARCH) for _ in range(3)), key=max); print("5000 files, search f1 / f12 / none, ms: %s" % t); check(max(t) < 400, "typing in the search field with 5000 files: %s ms" % t)
    check(v.js("var l=document.querySelector('.files .list');return l.textContent.indexOf('f4999.lua')>=0;") or v.js("var q=document.querySelector('.files input[type=search]');q.value='f0003';q.dispatchEvent(new Event('input'));return NAMES();") == ["f0003.lua"], "every file can be found")
    v.js("var q=document.querySelector('.files input[type=search]');q.value='';q.dispatchEvent(new Event('input'));document.querySelector('.labels .s-name').click();return 1;"); n = 0
    for _ in range(60):
        m = v.js("scrollTo(0,document.documentElement.scrollHeight);return document.querySelectorAll('.files .row').length;"); v.wait(0.05)
        if m == n and m >= 5003: break
        n = m
    check(n == 5003, "scrolling reaches the last one: %s" % n)
@case
def X_two_tabs():
    a, b = View(ED), View(ED); [x.until(AREA, lambda t: t) for x in (a, b)]; a.js("TYPE('A');return 1;"); a.click("Save"); came(lambda: content() == b"A"); a.wait(0.3); b.js("__yes=false;TYPE('B');return 1;"); b.click("Save"); b.wait(0.5); check(content() == b"A" and any("changed elsewhere" in t for t in b.js("return __asks;")), "the second tab asks: %s" % b.js("return __asks;")); check(b.js(AREA) == "B" and b.js("return LEAVE();"), "and keeps its text"); a.click("Save"); a.wait(0.4); check(a.js("return __asks;") == [], "the first does not ask about itself")
@case
def X_changed_between_date_and_text():
    late = Held(); phone.when("POST /file_list", late); v = View(ED); came(lambda: not phone.plan); v.wait(0.4); phone.put(S + "/main.lua", b"theirs"); late.set(); v.until(AREA, lambda t: t); v.wait(0.3); seen = v.js(AREA); v.js("__yes=false;TYPE('mine');return 1;"); v.click("Save"); v.wait(0.5)
    check(seen == "theirs" or content() == b"theirs", "a text that was never shown is not replaced unasked: shown %r, left %s" % (seen, content()))
@case
def X_touch():
    v = View("/script_choose.html", 390); r = v.js("var o=[];[].forEach.call(document.querySelectorAll('.row .icon'),function(b){if(b.offsetWidth&&getComputedStyle(b).opacity==='0')o.push(b.title)});return o;"); check(r == [], "nothing that a finger cannot see: %s" % r); v.js("ROW('third.lua').querySelector('.icon:not(.q)').click();return 1;"); check(v.js("return !!document.getElementById('pop');"), "the menu opens at a touch"); r = v.js("return [].map.call(document.querySelectorAll('#pop button'),function(b){return Math.round(b.getBoundingClientRect().height)});"); check(min(r) >= 34, "large enough: %s" % r); phone.running = True
@case
def X_apps_and_device_fail():
    phone.when("POST /applist", DROP); v = View("/applist.html"); check("Cannot read the list" in v.until(TROUBLE, lambda t: t, 4), "applications"); v.click("Retry"); check(v.until("return document.querySelectorAll('.app').length;", 12) == 12, "Retry"); phone.when("GET /api/cc/devices", DROP); w = View("/cc"); w.until("return document.getElementById('scanMsg').textContent;", lambda t: t, 4); w.click("Retry"); check(w.until("return document.querySelectorAll('#list tr').length;", 1) == 1, "devices: Retry"); phone.when("GET /api/update", DROP); u = View("/upgrade"); u.wait(0.5); u.click("Retry"); check(u.until("return document.getElementById('appVer').textContent;", "0.3 (1)") == "0.3 (1)", "packages: Retry")

broke = 0; passed = []
for f in CASES:
    NOW = f.__name__
    if only and not any(NOW.startswith(o) for o in only): continue
    while True:
        phone = Phone(); shared = WebKit2.WebContext.new_ephemeral(); before = len(fails); start = time.monotonic()
        try:
            f()
            for v in View.all:
                e = v.js("return window.__err;")
                if e != [] and not v.dead: check(False, "script errors %s" % e)
        except Exception: check(False, "stopped: " + traceback.format_exc()[-400:])
        died = any(v.dead for v in View.all)
        for x in phone.plan:
            for h in x[2]:
                if isinstance(h, Held): h.set()
        for v in list(View.all): v.close()
        if died and broke < 3: broke += 1; del fails[before:]; print("the browser of the test broke at %s, once more" % NOW); continue
        break
    if len(fails) == before: passed.append(NOW)
    print("%s %s (%.1f s)" % ("ok  " if len(fails) == before else "BAD ", NOW, time.monotonic() - start)); sys.stdout.flush()
print("CONSOLE FAULTS OK (%d cases)" % len(passed) if not fails else "CONSOLE FAULTS FAIL (%d, %d cases passed)" % (len(fails), len(passed))); sys.stdout.flush(); os._exit(bool(fails))
