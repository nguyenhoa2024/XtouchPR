#!/usr/bin/env python3
"""webkit.py <thư mục HTML do dump ghi> [<thư mục ảnh chụp>] — dựng các trang THẬT bằng WebKitGTK (cùng họ engine với Safari), ở bốn khổ
màn hình (iPhone, iPad dọc, iPad ngang, PC), với máy chủ API giả trên loopback. Kiểm: không tràn ngang, thanh điều hướng đúng kiểu theo khổ,
không lỗi JS, menu chuột phải / chạm giữ / bàn phím, kéo sắp xếp, luồng trang cc và upgrade. Không có WebKit/màn hình -> in SKIP.
KHÔNG thay cho Safari trên iPhone/iPad thật (con trỏ thô, safe area, bàn phím ảo không mô phỏng được).
Nothing here waits a fixed time for something to be ready: a step waits until the page has what it wants or its requests are answered (`until`, `idle`), an answer that has to be late is held back until the
page did what must come before it (`Held`), and times that the page itself measures (a finger that rests) are taken with the clock of the page. MOC_WEBKIT_PART=<name of PARTS> runs one part, so that several
can run beside each other on a display that bears it; without it all, one after the other, with one window at a time. MOC_WEBKIT_LATE=<seconds> makes every answer that late, as on a busy computer."""
import http.server, json, os, sys, threading, time, traceback
try:
    import gi
    gi.require_version("Gtk", "3.0"); gi.require_version("WebKit2", "4.0")
    from gi.repository import GLib, Gtk, WebKit2
    if not Gtk.init_check(None)[0]: raise RuntimeError("không có màn hình")
except Exception as e:
    print("SKIP webkit: %s" % e); sys.exit(0)

pages, shots = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None
if shots: os.makedirs(shots, exist_ok=True)
fails, calls, uploads = [], [], {}
LATE = float(os.environ.get("MOC_WEBKIT_LATE") or 0)
def check(ok, msg):
    if not ok: fails.append(msg); print("FAIL:", msg)

import re
LANGS = dict(re.findall(r'(?ms)^"([\w-]+)": #"""\n(.*?)\n"""#', open(os.path.join(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "iOS"), "WebLang.swift"), encoding="utf-8").read()))      # GET /moc_lang/<code>.js, as iOS/WebLang.swift
DEV = [{"id": "A", "ip": "192.168.1.5", "port": 46980, "name": "iPhone phòng khách", "model": "iPhone", "version": "0.3", "system": "15.8", "login": True, "state": "", "ok": True},
       {"id": "B", "ip": "192.168.1.6", "port": 46952, "name": "Máy gốc", "model": "iPhone8,1", "version": "1.3.8", "system": "13.5", "login": False, "state": "", "ok": True}]
# Kịch bản mạng cho một đường dẫn: danh sách (trễ giây, mã HTTP, thân | None = trả lời thường), dùng lần lượt.
STATE = {"running": False}; plan, trace = {}, []                         # trace: [khoá, mã, lúc nhận, lúc trả lời]
class Held(threading.Event): pass                                        # instead of a delay: the answer waits until the test lets it go
def scripted(h, key):
    q = plan.get(key)
    if not q: return False
    delay, code, data = q.pop(0); row = [key, code, time.monotonic(), None]; trace.append(row); delay.wait(60) if isinstance(delay, Held) else time.sleep(delay); row[3] = time.monotonic()
    if code is None: return False
    h.send(code, data)
    return True
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def body(self): return self.rfile.read(int(self.headers.get("Content-Length") or 0))
    def send(self, code, data=b"", ctype="application/json"):
        if not isinstance(data, bytes): data = json.dumps(data).encode()
        if LATE: time.sleep(LATE)
        self.send_response(code); self.send_header("Content-Type", ctype)
        if code != 204: self.send_header("Content-Length", str(len(data)))
        try:
            self.end_headers()
            if code != 204: self.wfile.write(data)
        except OSError: pass                                             # the page gave the request up
    def ok(self, d): self.send(200, {"code": 0, "message": "ok", "data": d})
    def do_GET(self):
        p = self.path.split("?")[0]
        name = {"/": "control", "/matrix_dict": "matrix_dict", "/cc": "cc", "/upgrade": "upgrade"}.get(p)
        if name: return self.send(200, open(os.path.join(pages, name + ".html"), "rb").read(), "text/html; charset=utf-8")
        if p.startswith("/moc_lang/"): return self.send(200, ("window.MOC_T=" + LANGS[p[10:-3]] + ";").encode(), "application/javascript; charset=utf-8") if p[10:-3] in LANGS else self.send(404, b"")
        if p != "/api/status": calls.append(("GET", self.path, b"", dict(self.headers)))
        if self.headers.get("Authorization") != "Bearer T": return self.send(401, {"error": "Cần đăng nhập"})
        if scripted(self, "GET " + p): return
        if p == "/api/cc/devices": return self.ok(DEV)
        if p == "/api/update": return self.ok({"name": "XtouchPR", "identifier": "com.x", "version": "0.3", "build": "1", "guide": "Hướng dẫn cài tay", "packages": list(uploads.values())})
        if p == "/api/status": return self.send(200, {"running": STATE["running"], "paused": False, "engineRunning": False, "scheduledEnabled": False, "nextRunName": "", "nextRunAt": "", "lastRunName": "", "lastRunOK": True, "lastRunAt": ""})
        if p == "/api/file": return self.send(200, [{"name": "main.lua", "mode": "file", "size": 5}])
        self.send(404, {"code": 404, "message": "không có"})
    def do_POST(self):
        b = self.body(); p = self.path.split("?")[0]
        if p != "/get_selected_script_file": calls.append(("POST", self.path, b, dict(self.headers)))
        if self.headers.get("Authorization") != "Bearer T": return self.send(401, {"error": "Cần đăng nhập"})
        if scripted(self, "POST " + p): return
        if p in ("/launch_script_file", "/stop_script"): STATE["running"] = p == "/launch_script_file"
        if p == "/api/cc/devices": return self.ok(DEV + [dict(DEV[0], id="C", name="Mới", ip="192.168.1.9")])
        if p == "/api/cc/scan": return self.ok(DEV)
        if p == "/api/cc/run":
            r = json.loads(b); out = {d: {"ok": d == "A", "text": "Đã chạy" if d == "A" else "Thiết bị không trả lời"} for d in r["devices"]}
            if r["action"] == "facts" and "A" in out: out["A"] = {"ok": True, "text": "U1 · S1", "udid": "U1", "serial": "S1"}
            return self.ok({"results": out, "devices": [dict(d, state=out.get(d["id"], {}).get("text", ""), ok=out.get(d["id"], {}).get("ok", True)) for d in DEV]})
        self.ok({})
    def do_PUT(self):
        b = self.body(); calls.append(("PUT", self.path, b[:64], dict(self.headers)))
        if scripted(self, "PUT " + self.path.split("?")[0]): return
        if self.path.startswith("/api/update/package"):
            uploads["a"] = {"file": "moi.tipa", "kind": "tipa", "name": "X", "identifier": "com.x", "minimumOS": "15.0", "version": "0.4", "build": "2", "size": len(b), "problem": "", "order": 1}
            return self.ok({"package": uploads["a"], "guide": "Hướng dẫn cài tay"})
        self.send(204)
    def do_DELETE(self):
        calls.append(("DELETE", self.path, b"", {}))
        if scripted(self, "DELETE " + self.path.split("?")[0]): return
        if self.path.startswith("/api/cc/devices"): return self.ok(DEV[:1])
        uploads.clear(); self.send(204)
srv = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H); threading.Thread(target=srv.serve_forever, daemon=True).start()
BASE = "http://127.0.0.1:%d" % srv.server_port

INIT = """try { Object.defineProperty(navigator, 'languages', { configurable: true, get: function () { var l = ''; try { l = localStorage.getItem('test_langs') || ''; } catch (e) {} return l ? l.split(',') : ['vi-VN']; } }); } catch (e) {}
window.__err = []; window.addEventListener('error', function (e) { window.__err.push(String(e.message)); });
window.addEventListener('unhandledrejection', function (e) { window.__err.push('promise: ' + e.reason); });
try { sessionStorage.setItem('moc_token', 'T'); sessionStorage.setItem('moc_role', 'admin'); } catch (e) {}
window.__net = 0;
(function () {                                                                          // requests on their way, until what the page does with the answer is done
  function off() { setTimeout(function () { window.__net--; }, 60); }
  var f = window.fetch, send = XMLHttpRequest.prototype.send;
  window.fetch = function () { window.__net++; var p = f.apply(this, arguments); p.then(function (r) { r.clone().arrayBuffer().then(off, off); }, off); return p; };
  XMLHttpRequest.prototype.send = function () { window.__net++; this.addEventListener("loadend", off); return send.apply(this, arguments); };
})();
window.confirm = function () { return true; }; window.prompt = function (m, v) { window.__prompt = v; return window.__answer === undefined ? v : window.__answer; };
window.P = function (el, type, x, y, o) { o = o || {}; var e = new PointerEvent(type, { bubbles: true, cancelable: true, composed: true, pointerId: o.id || 1, pointerType: o.t || 'mouse', isPrimary: true,
  button: o.b === undefined ? (type === 'pointermove' ? -1 : 0) : o.b, buttons: type === 'pointerup' ? 0 : 1, clientX: x, clientY: y }); el.dispatchEvent(e); return e.defaultPrevented; };
window.C = function (el) { var r = el.getBoundingClientRect(); return { x: r.left + r.width / 2, y: r.top + r.height / 2, t: r.top, b: r.bottom, l: r.left, w: r.width, h: r.height }; };
window.CTX = function (el, x, y) { var c = window.C(el); el.dispatchEvent(new MouseEvent('contextmenu', { bubbles: true, cancelable: true, clientX: x === undefined ? c.x : x, clientY: y === undefined ? c.y : y })); };
window.M = function () { return Array.prototype.map.call(document.querySelectorAll('.mocmenu button'), function (b) { return (b.disabled ? '!' : '') + b.textContent; }); };
window.K = function (label) { var b = Array.prototype.filter.call(document.querySelectorAll('.mocmenu button'), function (b) { return b.textContent === label; })[0]; if (!b) { throw new Error('không có mục ' + label); } b.click(); };
"""
class Broke(Exception): pass                                             # WebKitGTK itself went down (it does now and then, see console.py)
turn = GLib.MainContext.default()
def spin(done, limit):
    """Runs the browser until done() or for `limit` seconds."""
    end = time.monotonic() + limit; tick = GLib.timeout_add(15, lambda: True)
    try:
        while not done() and time.monotonic() < end: turn.iteration(True)
    finally: GLib.source_remove(tick)
    return done()
class View:
    now = None                                                           # the window that is open: one at a time
    def __init__(self, w, h):
        View.now = self; self.dead = ""
        m = WebKit2.UserContentManager()
        m.add_script(WebKit2.UserScript.new(INIT, WebKit2.UserContentInjectedFrames.TOP_FRAME, WebKit2.UserScriptInjectionTime.START, None, None))
        self.v = WebKit2.WebView(web_context=WebKit2.WebContext.new_ephemeral(), user_content_manager=m); self.win = Gtk.OffscreenWindow(); self.win.set_default_size(w, h); self.win.add(self.v); self.win.show_all()
        self.v.set_size_request(w, h); self.w, self.h = w, h
        self.v.connect("web-process-terminated", self.died)
    def died(self, v, why): self.dead = "%s at %s" % (why.value_nick, v.get_uri())
    def spin(self, done, limit):
        spin(lambda: self.dead or done(), limit)
        if self.dead: raise Broke(self.dead)
        return done()
    def load(self, path, idle=True):
        """Until the new page stands and, with `idle`, its first requests are answered."""
        if self.v.get_uri(): self.js("window.__old=1;return 1;")
        self.v.load_uri(BASE + path); self.stands(path)
        if idle: self.idle()
    def stands(self, path):
        ok = self.until("return !window.__old&&location.pathname+location.search===%s&&document.readyState==='complete'&&window.__net!==undefined;" % json.dumps(path), True, 40)
        check(ok is True, "%s did not open" % path)
    def wait(self, ms):
        """That long on the clock of the page: its own timers of up to `ms` that ran before have fired."""
        self.js("window.__rest=0;setTimeout(function(){window.__rest=1},%d);return 1;" % ms); check(self.until("return window.__rest;", 1, 30) == 1, "the clock of the page stands still")
    def idle(self):
        """Until every request of the page is answered and the answer has been used. Say Held.set() first for those that are held back."""
        n = self.until("return window.__net;", 0, 30); check(n == 0, "%s requests without an answer at %s" % (n, self.v.get_uri()))
    def until(self, code, want, s=20):
        """What `code` gives once it is `want` (a value, or a function that says so); after `s` seconds what it gives then, for the check."""
        end = time.monotonic() + s
        while True:
            r = self.js(code)
            if (want(r) if callable(want) else r == want) or time.monotonic() > end: return r
            self.spin(lambda: False, 0.03)
    def js(self, code):
        out = {}
        def done(v, r):
            try: out["v"] = v.run_javascript_finish(r).get_js_value().to_string()
            except Exception as e: out["v"] = json.dumps({"__loi": str(e)})
        self.v.run_javascript("(function(){try{return JSON.stringify((function(){%s})())}catch(e){return JSON.stringify({__loi:String(e)})}})()" % code, None, done)
        if not self.spin(lambda: "v" in out, 60): raise Broke("no answer from the page at %s" % self.v.get_uri())
        return json.loads(out["v"]) if out["v"] not in ("undefined", "null") else None
    def shot(self, name):
        if not shots: return
        out = []
        def done(v, r):
            try: v.get_snapshot_finish(r).write_to_png(os.path.join(shots, name + ".png"))
            except Exception as e: print("no picture %s: %s" % (name, e))
            out.append(1)
        self.v.get_snapshot(WebKit2.SnapshotRegion.FULL_DOCUMENT, WebKit2.SnapshotOptions.NONE, None, done); self.spin(lambda: out, 60)
    def clean(self, what):
        e = self.js("return window.__err;"); check(e == [], "%s: lỗi JS %s" % (what, e))
    def close(self): self.win.destroy(); View.now = None
def came(f, what, s=20): check(View.now.spin(f, s), "the server waits for: " + what)      # something the server has to see first
posts = lambda: [c[1] for c in calls if c[0] == "POST"]

# ---- English (chosen in the console): nothing Vietnamese is left on the four pages, neither at the start nor in what they say later
LEFT = """var o=[],w=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT),n,vi=/[ăâđêôơưàáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ]/i;
  while(n=w.nextNode()){if(vi.test(n.nodeValue)&&!n.parentElement.closest('pre,textarea,code,script,style,[translate=no]'))o.push(n.nodeValue.trim())}
  document.querySelectorAll('body *').forEach(function(e){['placeholder','title','aria-label'].forEach(function(a){var v=e.getAttribute(a);if(v&&vi.test(v))o.push(a+': '+v)})});if(vi.test(document.title))o.push(document.title);
  return o.filter(function(t){return !/iPhone phòng khách|Máy gốc|Hướng dẫn cài tay|^(aria-label: )?Mới$/.test(t)});"""
# ---- the other languages (iOS/WebLang.swift): chosen, or the one of the browser; nothing Vietnamese left, nothing wider than the window on a phone and on a PC
ONLY_VI = "/[ăđơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹ]/i"                                # letters of Vietnamese that French, Spanish and Portuguese do not have
LEFT2 = LEFT.replace(LEFT[LEFT.index("vi=/") + 3:LEFT.index("/i;") + 2], ONLY_VI)
OVER = """var over=[]; document.querySelectorAll('body *').forEach(function(e){ if(e.closest('.wrap')||e.closest('.code')||e.closest('#view')) return; var q=e.getBoundingClientRect(), n=e.closest('nav.moc');
  if(q.width&&(n?q.right>n.getBoundingClientRect().right+1:q.right>innerWidth+1)) over.push(e.tagName+'#'+e.id+' '+Math.round(q.right)); });
  return {sw:document.documentElement.scrollWidth, over:over.slice(0,5), lang:document.documentElement.lang, pick:(document.querySelector('nav.moc select.lang')||{}).value, n:(document.querySelector('nav.moc select.lang')||{options:[]}).options.length};"""

def sizes():
    SIZES = [("iphone", 390, 844), ("iphone_nho", 320, 568), ("ipad_doc", 820, 1180), ("ipad_ngang", 1180, 820), ("pc", 1440, 900)]
    for name, w, h in SIZES:
        v = View(w, h)
        for path, title in [("/", "control"), ("/matrix_dict", "matrix_dict"), ("/cc", "cc"), ("/upgrade", "upgrade")]:
            v.load(path)
            r = v.js("""var n=document.querySelector('nav.moc'), s=getComputedStyle(n), b=n.getBoundingClientRect(), a=n.querySelector('[aria-current]');
              var over=[]; document.querySelectorAll('body *').forEach(function(e){ if(e.closest('nav.moc')||e.closest('.wrap')||e.closest('.code')||e.closest('#view')) return; var q=e.getBoundingClientRect(); if(q.width&&q.right>innerWidth+1) over.push(e.tagName+'#'+e.id+' '+Math.round(q.right)); });
              return {iw:innerWidth, sw:document.documentElement.scrollWidth, pos:s.position, w:b.width, h:b.height, left:b.left, cur:a&&a.textContent, over:over.slice(0,5),
                      sec:Array.prototype.filter.call(document.querySelectorAll('section'),function(e){return e.offsetWidth>0}).map(function(e){var q=e.getBoundingClientRect();return [Math.round(q.left),Math.round(q.top+scrollY),Math.round(q.width)]})};""")
            at = "%s @ %s" % (title, name)
            check(r["iw"] == w, "%s bề rộng thật %s" % (at, r["iw"]))
            check(r["sw"] <= w and not r["over"], "%s tràn ngang: %s %s" % (at, r["sw"], r["over"]))
            check(bool(r["cur"]) == (title != "control"), at + " đánh dấu trang hiện tại")                      # the old panel is no longer in the menu
            # the frame of the console: head with state and run/pause/stop, menu at the left, on a narrow screen behind the button
            b = v.js("return [].map.call(document.querySelectorAll('header.moc button'),function(e){var q=e.getBoundingClientRect();return [e.id,Math.round(q.width&&q.right)]});"); seen_ = [x[0] for x in b if x[1]]
            check(seen_ == (["mocMenu"] if w <= 960 else []) + ["mocRun", "mocPause", "mocStop"] and max(x[1] for x in b) <= w, at + " nút trên đầu trang: %s" % b)
            if w > 960: check(r["pos"] == "fixed" and r["w"] == 200 and r["left"] == 0 and all(s[0] >= 200 for s in r["sec"]), at + " cột trái: %s" % r)
            else:
                check(r["left"] + r["w"] <= 0, at + " menu đóng: %s" % r); v.js("document.getElementById('mocMenu').click();return 1;")
                check(v.until("var q=document.querySelector('nav.moc').getBoundingClientRect();return [q.left,q.right<=innerWidth];", [0, True]) == [0, True], at + " menu mở"); v.js("document.body.click();return 1;")
                check(v.until("return document.querySelector('nav.moc').getBoundingClientRect().right<=0;", True) is True, at + " menu đóng khi bấm ra ngoài")
            check(all(s[1] >= 54 for s in r["sec"]), at + " thanh trên không che nội dung")
            if title == "control" and w >= 1280: check(r["sec"][0][1] == r["sec"][1][1] and r["sec"][0][0] < r["sec"][1][0], at + " hai cột: %s" % r["sec"])
            if title == "cc" and w >= 1280: check(len({x[0] for x in r["sec"]}) == 2, at + " hai cột: %s" % r["sec"])
            v.clean(at); v.shot(title + "_" + name)
        v.close()

    # ---- the head: runs and stops the chosen script from every page, and shows what the device says
    v = View(1180, 820); STATE["running"] = False; v.load("/cc"); HEAD = "return [document.querySelector('.chip').textContent,document.getElementById('mocRun').disabled,document.getElementById('mocStop').disabled];"; head = lambda want: v.until(HEAD, want)
    r = head(["Sẵn sàng", False, True]); calls.clear(); check(r == ["Sẵn sàng", False, True], "đầu trang lúc rảnh: %s" % r); v.js("document.getElementById('mocRun').click();return 1;"); r = head(["Đang chạy", True, False])
    check(posts() == ["/launch_script_file"] and r == ["Đang chạy", True, False], "chạy: %s %s" % (r, posts()))
    v.js("document.getElementById('mocStop').click();return 1;"); r = head(["Sẵn sàng", False, True]); check(posts() == ["/launch_script_file", "/stop_script"] and r == ["Sẵn sàng", False, True], "dừng: %s %s" % (r, posts())); v.clean("đầu trang"); v.close()

def glyphs():
    # ---- matrix_dict: menu + sắp xếp, sự kiện con trỏ thật trong engine
    v = View(1180, 1000); v.load("/matrix_dict")
    V = "document.getElementById('ranges').value"
    v.js("var r=document.getElementById('ranges'); r.value='AA0000-101010\\n00BB00-101010\\n#0000CC-101010\\nsai'; r.dispatchEvent(new Event('input')); return 1;")
    ROWS = [["", "AA0000-101010", "rgb(170, 0, 0)"], ["", "00BB00-101010", "rgb(0, 187, 0)"], ["off", "#0000CC-101010", "rgb(0, 0, 204)"], ["bad", "sai", ""]]
    rows = v.until("return Array.prototype.map.call(document.querySelectorAll('#rangeList li'),function(l){return [l.className.trim(),l.querySelector('.mono').textContent,l.querySelector('.sw').style.background]});", ROWS)
    check(rows == ROWS, "hàng dải màu: %s" % rows)
    v.js("CTX(document.querySelectorAll('#rangeList li')[0]); return 1;")
    m = v.js("return M();"); check(m == ["✓Đang dùng", "Sửa…", "Nhân đôi", "Sao chép", "!Lên đầu", "!Lên", "Xuống", "Xuống cuối", "Xoá"], "menu dải: %s" % m)
    g = v.js("var b=document.querySelector('.mocmenu').getBoundingClientRect(); return [b.left>=8,b.top>=8,b.right<=innerWidth-8,b.bottom<=innerHeight-8,document.activeElement.textContent];"); check(g == [True] * 4 + ["✓Đang dùng"], "menu trong màn hình + tiêu điểm: %s" % g); v.shot("menu_pc")
    check(v.js("K('Xuống cuối'); return [%s, document.querySelector('.mocmenu')===null];" % V) == ["00BB00-101010\n#0000CC-101010\nsai\nAA0000-101010", True], "xuống cuối")
    check(v.js("document.getElementById('undo').click(); return %s;" % V) == "AA0000-101010\n00BB00-101010\n#0000CC-101010\nsai", "hoàn tác sắp xếp")
    check(v.js("CTX(document.querySelectorAll('#rangeList li')[2]); K('Đang dùng'); return %s.split('\\n')[2];" % V) == "0000CC-101010", "bật dải")
    check(v.js("CTX(document.querySelectorAll('#rangeList li')[0]); K('✓Đang dùng'); return %s.split('\\n')[0];" % V) == "#AA0000-101010", "tạm tắt dải")
    check(v.js("window.__answer='123456-000000'; CTX(document.querySelectorAll('#rangeList li')[3]); K('Sửa…'); return [window.__prompt, %s.split('\\n')[3]];" % V) == ["sai", "123456-000000"], "sửa dải")
    check(v.js("window.__answer='xyz'; CTX(document.querySelectorAll('#rangeList li')[3]); K('Sửa…'); return [%s.split('\\n')[3], document.getElementById('rangeMsg').className];" % V) == ["123456-000000", "err"], "sửa sai định dạng bị từ chối")
    check(v.js("CTX(document.querySelectorAll('#rangeList li')[1]); K('Nhân đôi'); CTX(document.querySelectorAll('#rangeList li')[1]); K('Xoá'); return %s;" % V) == "#AA0000-101010\n00BB00-101010\n0000CC-101010\n123456-000000", "nhân đôi rồi xoá")
    drag = """var g=document.querySelectorAll('%s .grip')[%d], a=C(g), t=C(document.querySelectorAll('%s')[%d]); P(g,'pointerdown',a.x,a.y,{t:'%s'}); P(window,'pointermove',a.x,a.y+(t.y>a.y?6:-6),{t:'%s'}); P(window,'pointermove',a.x,%s,{t:'%s'});
      var mark=document.querySelectorAll('.dropBefore,.dropAfter').length, dim=document.querySelectorAll('.dragging').length; P(window,'%s',a.x,%s,{t:'%s'}); return [mark,dim,document.querySelectorAll('.dropBefore,.dropAfter,.dragging').length];"""
    def dodrag(box, row, i, j, where, kind="mouse", end="pointerup"): y = "t.%s" % ("b-3" if where == "after" else "t+3"); return v.js(drag % (box, i, row, j, kind, kind, y, kind, end, y, kind))
    check(dodrag("#rangeList", "#rangeList li", 0, 2, "after") == [1, 1, 0] and v.js("return %s;" % V) == "00BB00-101010\n0000CC-101010\n#AA0000-101010\n123456-000000", "kéo chuột xuống: %s" % v.js("return %s;" % V))
    check(dodrag("#rangeList", "#rangeList li", 3, 0, "before", "touch") == [1, 1, 0] and v.js("return %s;" % V) == "123456-000000\n00BB00-101010\n0000CC-101010\n#AA0000-101010", "kéo ngón tay lên đầu: %s" % v.js("return %s;" % V))
    before = v.js("return %s;" % V); dodrag("#rangeList", "#rangeList li", 0, 2, "after", "mouse", "pointercancel"); check(v.js("return %s;" % V) == before, "huỷ kéo giữ nguyên")
    check(v.js("var g=document.querySelectorAll('#rangeList .grip')[0]; g.focus(); g.dispatchEvent(new KeyboardEvent('keydown',{key:'ArrowDown',bubbles:true,cancelable:true})); return [%s.split('\\n')[1], document.activeElement===document.querySelectorAll('#rangeList .grip')[1]];" % V) == ["123456-000000", True], "sắp xếp bằng bàn phím")
    # chạm giữ: the time from the finger to the menu, by the clock of the page
    SEEN = "var seen=function(){window.__at=0;var t=performance.now(),o=new MutationObserver(function(){if(document.querySelector('.mocmenu')){window.__at=performance.now()-t;o.disconnect()}});o.observe(document.body,{childList:true})};"
    v.js(SEEN + "var l=document.querySelectorAll('#rangeList li')[2].querySelector('.mono'),c=C(l); seen(); P(l,'pointerdown',c.x,c.y,{t:'touch'}); return MocUI.isOpen();"); at = v.until("return window.__at;", lambda t: t); check(v.js("return MocUI.isOpen();") is True, "chạm giữ mở menu"); check(at >= 490, "chưa đủ 0,5 s: %s ms" % at)
    check(v.js("var l=document.querySelectorAll('#rangeList li')[2].querySelector('.mono'),c=C(l); P(l,'pointerup',c.x,c.y,{t:'touch'}); l.click(); return MocUI.isOpen();") is True, "nhấc ngón không đóng menu")
    check(v.js("P(document.body,'pointerdown',5,5); return MocUI.isOpen();") is False, "bấm ra ngoài đóng menu")
    v.js("var l=document.querySelectorAll('#rangeList li')[2].querySelector('.mono'),c=C(l); P(l,'pointerdown',c.x,c.y,{t:'touch'}); P(l,'pointermove',c.x,c.y+30,{t:'touch'}); return 1;"); v.wait(650); check(v.js("return MocUI.isOpen();") is False, "cuộn không mở menu")
    check(v.js("CTX(document.querySelectorAll('#rangeList li')[0]); var k=function(n){document.activeElement.dispatchEvent(new KeyboardEvent('keydown',{key:n,bubbles:true,cancelable:true}))}; k('ArrowDown'); var a=document.activeElement.textContent; k('End'); var b=document.activeElement.textContent; k('Escape'); return [a,b,MocUI.isOpen()];") == ["Sửa…", "Xoá", False], "bàn phím trong menu")
    # danh sách mẫu
    v.js("P(document.body,'pointerdown',5,5); return 1;")
    v.js("var t='F$a$0.0.4$2.2\\nF8$b$0.0.5$2.3\\nFC$c$0.0.6$2.3\\nFE$d$0.0.7$2.4'; document.getElementById('imp').value=t; document.getElementById('impBtn').click(); return 1;")
    L = "MocMD.state().list.map(function(i){return i.word}).join('')"
    check(v.js("return %s;" % L) == "abcd", "nhập 4 mẫu: %s" % v.js("return document.getElementById('impMsg').textContent;"))
    v.js("document.querySelectorAll('#list tr')[1].click(); document.getElementById('listBox').scrollIntoView(); return 1;"); v.wait(100)
    check(dodrag("#list", "#list tr", 1, 3, "after") == [1, 1, 0] and v.js("var s=MocMD.state(); return [%s,s.cur,s.list[s.cur].word];" % L) == ["acdb", 3, "b"], "kéo mẫu, mục đang sửa đi theo: %s" % v.js("return %s;" % L))
    v.js("CTX(document.querySelectorAll('#list tr')[3].children[2]); return 1;"); m = v.js("return M();"); check(m == ["Sửa mục 4", "Sao chép dòng", "Tải PNG", "Lên đầu", "Lên", "!Xuống", "!Xuống cuối", "Xoá"], "menu mẫu: %s" % m)
    check(v.js("K('Lên đầu'); return %s;" % L) == "bacd" and v.js("CTX(document.querySelectorAll('#list tr')[1]); K('Xoá'); return %s;" % L) == "bcd", "lên đầu / xoá")
    kept = v.js("return JSON.parse(localStorage.getItem('moc_md_list'));"); check([k.split("$")[1] if isinstance(k, str) else k for k in kept] == ["b", "c", "d"], "lưu thứ tự mới: %s" % kept)
    # tiêu điểm đi theo hàng sau khi thao tác dựng lại danh sách
    f = "var a=document.activeElement, r=a.closest('tr'); return [a.getAttribute('aria-haspopup'), r?Array.prototype.indexOf.call(r.parentNode.children,r):-1];"
    check(v.js("document.querySelectorAll('#list tr')[0].querySelector('[aria-haspopup]').click(); K('Xuống'); " + f) == ["menu", 1], "tiêu điểm theo mục vừa chuyển: %s" % v.js(f))
    v.js("document.querySelectorAll('#list tr')[1].querySelector('[aria-haspopup]').click(); K('Lên'); return 1;")
    check(v.js("document.querySelectorAll('#list tr')[2].querySelector('[aria-haspopup]').click(); K('Tải PNG'); document.querySelectorAll('#list tr')[2].querySelector('[aria-haspopup]').click(); K('Sao chép dòng'); " + f) == ["menu", 2], "tiêu điểm ở lại nút mở menu")
    # chạm giữ rồi nhấc trên HÀNG bấm được: không chọn hàng, kể cả giữ lâu hơn 0,7 s; lần chạm sau vẫn chọn được
    v.js("document.querySelectorAll('#list tr')[0].click(); document.getElementById('listBox').scrollIntoView(); return 1;")
    v.js("var l=document.querySelectorAll('#list tr')[2].children[2],c=C(l); P(l,'pointerdown',c.x,c.y,{t:'touch'}); return 1;"); v.wait(1500)
    check(v.js("var l=document.querySelectorAll('#list tr')[2].children[2],c=C(l); P(l,'pointerup',c.x,c.y,{t:'touch'}); l.click(); return [MocUI.isOpen(), MocMD.state().cur];") == [True, 0], "nhấc ngón sau khi giữ lâu không bấm hàng phía dưới")
    check(v.js("P(document.body,'pointerdown',5,5); P(document.body,'pointerup',5,5); document.body.click(); var l=document.querySelectorAll('#list tr')[2].children[2],c=C(l); P(l,'pointerdown',c.x,c.y,{t:'touch'}); P(l,'pointerup',c.x,c.y,{t:'touch'}); l.click(); return MocMD.state().cur;") == 2, "lần chạm kế tiếp vẫn chọn")
    # tay nắm giữ yên không mở menu; mất con trỏ / rời cửa sổ thì dừng kéo và lần sau kéo được
    v.js("var g=document.querySelectorAll('#list .grip')[0],c=C(g); P(g,'pointerdown',c.x,c.y,{t:'touch'}); return 1;"); v.wait(700)
    check(v.js("return MocUI.isOpen();") is False, "giữ tay nắm không mở menu")
    check(v.js("var e=new MouseEvent('contextmenu',{bubbles:true,cancelable:true,clientX:9,clientY:9}); document.querySelectorAll('#list .grip')[0].dispatchEvent(e); return [e.defaultPrevented, MocUI.isOpen()];") == [True, False], "contextmenu trình duyệt tự phát khi đang giữ tay nắm bị bỏ")
    check(v.js("var g=document.querySelectorAll('#list .grip')[0],c=C(g); P(window,'pointermove',c.x,c.y+9,{t:'touch'}); var a=document.querySelectorAll('.dragging').length; window.dispatchEvent(new Event('blur')); return [a, document.querySelectorAll('.dragging,.dropBefore,.dropAfter').length];") == [1, 0], "rời cửa sổ thì dừng kéo")
    check(v.js("var g=document.querySelectorAll('#list .grip')[0],c=C(g); P(g,'pointerdown',c.x,c.y,{t:'touch'}); P(window,'pointermove',c.x,c.y+9,{t:'touch'}); var a=document.querySelectorAll('.dragging').length; P(g,'lostpointercapture',c.x,c.y,{t:'touch'}); return [a, document.querySelectorAll('.dragging').length, %s];" % L) == [1, 0, "bcd"], "mất con trỏ thì dừng kéo, không đổi thứ tự")
    check(dodrag("#list", "#list tr", 0, 2, "after", "touch") == [1, 1, 0] and v.js("return %s;" % L) == "cdb", "kéo lại được sau khi mất con trỏ")
    # lật ảnh: a picture of 3 x 2 points, each of its own colour
    v.js("var d=new Uint8ClampedArray(24); for(var i=0;i<6;i++){d[i*4]=i+1;d[i*4+3]=255;} MocMD.setImage(3,2,d); return 1;"); RED = "var c=document.getElementById('cv'),d=c.getContext('2d').getImageData(0,0,3,2).data,o=[];for(var i=0;i<24;i+=4)o.push(d[i]);return [c.width,c.height,o.join('')];"
    for id_, want in (("", "123456"), ("flipH", "321654"), ("flipV", "654321"), ("flipH", "456123"), ("flipV", "123456")):
        r = v.js(("document.getElementById('%s').click();" % id_ if id_ else "") + RED); check(r == [3, 2, want], "lật ảnh %s: %s" % (id_, r))
    # menu trên ảnh + nút ⋯
    v.js("var c=document.createElement('canvas'); c.width=20;c.height=10; var d=new Uint8ClampedArray(800); for(var i=0;i<200;i++){d[i*4]=(i%20)<5?200:255;d[i*4+1]=0;d[i*4+2]=0;d[i*4+3]=255;} MocMD.setImage(20,10,d); return 1;")
    v.js("var r=document.getElementById('cv').getBoundingClientRect(); CTX(document.getElementById('cv'), r.left+2, r.top+2); return 1;"); m = v.js("return M();")
    check(m == ["Lấy màu tại 0, 0", "!Sao chép toạ độ vùng chọn", "Chọn cả ảnh", "!Cắt sát", "!Tách ký tự vào danh sách", "!Dùng làm vùng tìm", "!Bỏ vùng chọn"], "menu ảnh: %s" % m)
    check(v.js("K('Lấy màu tại 0, 0'); return %s.indexOf('C80000-101010')>=0;" % V) is True, "lấy màu từ menu")
    check(v.js("document.getElementById('selMenu').click(); K('Chọn cả ảnh'); document.getElementById('selMenu').click(); K('Dùng làm vùng tìm'); var s=MocMD.state(); return [s.sel,s.meta];") == [{"x": 0, "y": 0, "w": 20, "h": 10}] * 2, "vùng chọn -> vùng tìm")
    check(v.js("document.getElementById('metaMenu').click(); K('Bỏ vùng tìm'); document.getElementById('selMenu').click(); K('Bỏ vùng chọn'); var s=MocMD.state(); return [s.sel,s.meta];") == [None, None], "bỏ vùng")
    v.js("var cv=document.getElementById('cv'), c=C(cv); P(cv,'pointerdown',c.x,c.y,{t:'touch'}); return 1;"); r = v.until("var s=MocMD.state(); return [MocUI.isOpen(), s.drag];", [True, None]); check(r == [True, None], "chạm giữ trên ảnh bỏ lần kéo: %s" % r)
    v.js("MocUI.close(); return 1;"); v.clean("matrix_dict tương tác"); v.close()

    # ---- menu dạng tấm dưới đáy trên điện thoại
    v = View(390, 844); v.load("/matrix_dict"); v.js("var r=document.getElementById('ranges'); r.value='AA0000-101010'; r.dispatchEvent(new Event('input')); return 1;"); v.until("return document.querySelectorAll('#rangeList .mono').length;", 1)
    v.js("var l=document.querySelector('#rangeList .mono'); l.scrollIntoView(); var c=C(l); P(l,'pointerdown',c.x,c.y,{t:'touch'}); return 1;"); v.until("return MocUI.isOpen();", True)
    r = v.js("var b=document.querySelector('.mocmenu'),q=b.getBoundingClientRect(); return [b.classList.contains('sheet'),q.left,Math.round(q.right),Math.round(innerHeight-q.bottom),b.querySelector('button').offsetHeight>=48];"); check(r == [True, 0, 390, 0, True], "tấm dưới đáy: %s" % r); v.clean("tấm dưới"); v.close()

def central():
    # ---- trang cc
    v = View(1180, 1000); calls.clear(); v.load("/cc"); check(v.js("return document.querySelectorAll('#list tr').length;") == 2, "cc: danh sách ban đầu")
    v.js("document.getElementById('scan').click(); return 1;"); v.idle(); check(v.js("return document.getElementById('scanMsg').textContent;") == "Tìm thấy 2 máy", "cc: quét")
    v.js("document.getElementById('run').click(); return 1;"); check(v.js("return document.getElementById('runMsg').textContent;") == "Chưa có mã để chạy", "cc: thiếu mã")
    v.js("document.getElementById('script').value='return 1'; document.getElementById('args').value='{x'; document.getElementById('all').click(); document.getElementById('run').click(); return 1;"); check("JSON" in v.js("return document.getElementById('runMsg').textContent;"), "cc: tham số sai")
    v.js("document.getElementById('args').value='{\"a\":1}'; document.getElementById('pw').value='mk'; document.getElementById('run').click(); return 1;"); v.idle()
    sent = [json.loads(c[2]) for c in calls if c[1] == "/api/cc/run"]; check(len(sent) == 1 and sent[0] == {"devices": ["A", "B"], "action": "spawn", "password": "mk", "script": "return 1", "args": {"a": 1}}, "cc: yêu cầu chạy %s" % sent)
    r = v.js("return [document.getElementById('runMsg').textContent, Array.prototype.map.call(document.querySelectorAll('td.state'),function(t){return t.className+':'+t.textContent})];"); check(r == ["1/2 máy thành công — xem cột Kết quả", ["state ok:Đã chạy", "state err:Thiết bị không trả lời"]], "cc: kết quả từng máy %s" % r); v.shot("cc_ketqua")
    v.js("CTX(document.querySelectorAll('#list tr')[1]); return 1;"); m = v.js("return M();"); check(m == ["Trạng thái", "Chạy script đang soạn", "Dừng", "Nhật ký", "!Mở Web Control của máy", "Bỏ khỏi danh sách"], "cc: menu %s" % m)
    v.js("K('Nhật ký'); return 1;"); v.idle(); check(v.js("return document.getElementById('logs').textContent;") == "── Máy gốc ──\nThiết bị không trả lời", "cc: nhật ký một máy")
    # UDID and serial numbers of the devices: shown and copied, with how many answered
    COPIED = "window.__copy='';document.execCommand=function(c){window.__copy=c+':'+document.activeElement.value.substring(document.activeElement.selectionStart,document.activeElement.selectionEnd);return %s};try{Object.defineProperty(navigator,'clipboard',{configurable:true,value:undefined})}catch(e){}"
    for id_, want, ok, said in (("udids", "U1", "true", "Đã chép: 1/2"), ("serials", "S1", "false", "Chép bằng tay danh sách bên dưới: 1/2")):
        v.js(COPIED % ok + "document.getElementById('%s').click(); return 1;" % id_); v.idle(); r = v.js("var f=document.getElementById('facts');return [f.value,f.className,window.__copy,document.getElementById('scanMsg').textContent];"); check(r == [want, "", "copy:" + want, said], "cc: %s: %s" % (id_, r))
    calls.clear(); v.js("var f=new File(['noi dung'],'a b.lua'), d=new DataTransfer(); d.items.add(f); var e=new DragEvent('drop',{bubbles:true,cancelable:true,dataTransfer:d}); if(!e.dataTransfer||!e.dataTransfer.files.length){Object.defineProperty(e,'dataTransfer',{value:{files:[f]}});} document.getElementById('drop').dispatchEvent(e); return 1;"); check(v.until("return document.getElementById('send').disabled;", False) is False, "cc: tệp thả vào được nhận")
    v.js("document.getElementById('send').click(); return 1;"); v.idle(); seq = [(c[0], c[1].split("?")[0]) for c in calls]
    check(seq == [("PUT", "/api/file"), ("PUT", "/write_file"), ("POST", "/api/cc/run"), ("DELETE", "/api/file")], "cc: gửi tệp %s" % seq)
    check("a%20b.lua" in calls[1][1] and calls[1][2] == b"noi dung" and json.loads(calls[2][2])["to"] == "lua/scripts", "cc: nội dung gửi tệp"); v.clean("cc tương tác"); v.close()

    # ---- cc: phản hồi về trễ, bấm đúp, tệp bị từ chối, phiên hết hạn, phản hồi sai khuôn
    N = "Array.prototype.map.call(document.querySelectorAll('#list tr'),function(t){return t.querySelector('.info div').textContent})"
    late = Held(); plan["GET /api/cc/devices"] = [(late, None, None)]; trace.clear(); v = View(1180, 1000); calls.clear(); v.load("/cc", idle=False); came(lambda: trace, "the list of the start")
    v.js("document.getElementById('addr').value='192.168.1.9'; document.getElementById('add').click(); document.getElementById('add').click(); return 1;"); v.until("return %s.length;" % N, 3)
    check(sum(1 for c in calls if c[0] == "POST" and c[1] == "/api/cc/devices") == 1 and v.js("return %s.length;" % N) == 3 and v.js("return document.getElementById('addr').value;") == "", "cc: bấm đúp Thêm chỉ gửi một lần")
    check(trace[0][3] is None, "the list of the start is still on its way"); late.set(); v.idle(); check(trace[0][3] and sum(1 for c in calls if c[0] == "POST" and c[1] == "/api/cc/devices") == 1 and v.js("return %s.length;" % N) == 3, "cc: danh sách lúc mở trang về trễ không đè máy vừa thêm")
    pickf = "var f=%s; var e=new DragEvent('drop',{bubbles:true,cancelable:true}); Object.defineProperty(e,'dataTransfer',{value:{files:[f]}}); document.getElementById('drop').dispatchEvent(e); return [document.getElementById('send').disabled, MocCC.state().file===null];"
    check(v.js(pickf % "new File(['x'],'a.lua')") == [False, False] and v.js(pickf % "{name:'to.bin',size:33*1024*1024}") == [True, True], "cc: tệp quá lớn bỏ luôn tệp chọn trước")
    v.js(pickf % "new File(['x'],'a.lua')"); calls.clear(); trace.clear(); late = Held(); plan["PUT /write_file"] = [(late, 204, b"")]
    v.js("document.getElementById('all').click(); document.getElementById('pw').value='cu'; document.getElementById('to').value='res'; document.getElementById('send').click(); return 1;"); came(lambda: trace, "the file")
    v.js("document.getElementById('pw').value='moi'; document.getElementById('to').value='log'; return 1;"); late.set(); v.idle()
    sent = [json.loads(c[2]) for c in calls if c[1] == "/api/cc/run"]; check(len(sent) == 1 and sent[0]["to"] == "res" and sent[0]["password"] == "cu", "cc: tham số chụp lúc bấm Gửi: %s" % sent)
    for bad in ({"code": 0}, {"code": 0, "data": {}}, {"code": 0, "data": {"results": 5, "devices": 1}}, {"code": 0, "data": {"results": {}, "devices": [None]}}, {"code": 0, "data": {"results": {}, "devices": [{"ip": "1.2.3.4"}]}}, {"code": 0, "data": {"results": {}, "devices": [dict(DEV[0], port="80")]}}, {"code": 0, "data": {"results": {}, "devices": [dict(DEV[0], login=1)]}},
                {"code": 0, "data": {"results": {}, "devices": [dict(DEV[0], name=None)]}}, {"code": 0, "data": {"results": {}, "devices": [dict(DEV[0], port=0)]}}, [], "x"):
        rows = v.js("return %s.length;" % N); check(rows >= 2, "cc: còn danh sách máy trước phản hồi lạ")
        plan["POST /api/cc/run"] = [(0, 200, bad)]; v.js("document.getElementById('stop').click(); return 1;"); v.idle()
        check(v.js("return [document.getElementById('stop').disabled, document.getElementById('runMsg').className, MocCC.state().busy, %s.length];" % N) == [False, "err", False, rows], "cc: phản hồi sai khuôn %s không làm kẹt trang" % bad)
    plan["POST /api/cc/scan"] = [(0, 200, {"code": 0, "data": None})]; v.js("document.getElementById('scan').click(); return 1;"); v.idle()
    check(v.js("return [MocCC.state().busy, document.getElementById('scanMsg').className];") == [False, "err"], "cc: quét trả rỗng"); v.clean("cc phản hồi lạ")
    plan["POST /api/cc/run"] = [(0, 401, {"error": "hết hạn"})]; v.js("CTX(document.querySelectorAll('#list tr')[0]); K('Trạng thái'); return 1;"); v.idle()
    check(v.js("return [document.querySelectorAll('#list tr').length, document.getElementById('run').disabled, document.getElementById('send').disabled, document.getElementById('needLogin').className.indexOf('hidden')<0];") == [0, True, True, True], "cc: hết phiên thì khoá hết")
    check(v.js("return Array.prototype.filter.call(document.querySelectorAll('section button'),function(b){return !b.disabled}).map(function(b){return b.id||b.textContent});") == [], "cc: hết phiên, mọi nút đều khoá")
    calls.clear(); check(v.js(pickf % "new File(['x'],'b.lua')") == [True, True] and v.js("var h=document.getElementById('all').textContent; document.getElementById('all').click(); return [MocUI.isOpen(), document.getElementById('all').textContent===h];") == [False, True] and not calls, "cc: hết phiên thì thả tệp không đổi gì"); v.clean("cc hết phiên"); v.close()

def upgrade():
    # ---- upgrade: danh sách về trễ, mất kết nối, phản hồi lỗi
    uploads.clear(); trace.clear(); late = Held(); plan["GET /api/update"] = [(late, 200, {"code": 0, "data": {"name": "X", "identifier": "c", "version": "0.3", "build": "1", "guide": "", "packages": []}})]
    v = View(820, 1180); v.load("/upgrade", idle=False); came(lambda: trace, "the list of the start")
    PKG = {"file": "moi.tipa", "kind": "tipa", "name": "X", "identifier": "com.x", "minimumOS": "15.0", "version": "0.4", "build": "2", "size": 6, "problem": "", "order": 1}
    dropu = "var f=new File(['PK..'],'%s'); var e=new DragEvent('drop',{bubbles:true,cancelable:true}); Object.defineProperty(e,'dataTransfer',{value:{files:[f]}}); document.getElementById('drop').dispatchEvent(e); return document.getElementById('msg').textContent;"
    v.js(dropu % "moi.tipa"); one = v.until("return document.querySelectorAll('#list li').length;", 1); held = trace[0][3] is None; late.set(); v.idle()
    check(held and one == 1 and v.js("return document.querySelectorAll('#list li').length;") == 1, "upgrade: danh sách cũ về trễ không xoá gói vừa nhận")
    for bad in ({"code": 0}, {"code": 0, "data": {}}, {"code": 0, "data": {"package": 5}}, {"code": 0, "data": {"package": {"file": "x"}}}, {"code": 0, "data": {"package": dict(PKG, size=-1)}}, {"code": 0, "data": {"package": dict(PKG, order=7)}}, {"code": 0, "data": {"package": dict(PKG, order=None)}}, {"code": 0, "data": {"package": dict(PKG, size=1.5)}}, {"code": 0, "data": {"package": dict(PKG, size=9007199254740992)}}, {"code": 0, "data": {"package": dict(PKG, problem="hỏng")}}, {"code": 0, "data": {"package": {k: v for k, v in PKG.items() if k != "minimumOS"}}},
                {"code": 0, "data": {"package": dict(PKG, problem=1)}}, "x"):
        plan["PUT /api/update/package"] = [(0, 200, bad)]; v.js(dropu % "moi.tipa"); v.idle()
        check(v.js("return [document.getElementById('msg').className, document.getElementById('choose').disabled, document.getElementById('progBox').className.indexOf('hidden')>=0];") == ["err", False, True], "upgrade: phản hồi sai khuôn %s" % bad)
    plan["PUT /api/update/package"] = [(0, 200, b"khong phai json")]; v.js(dropu % "moi.tipa"); v.idle(); check(v.js("return document.getElementById('msg').className;") == "err", "upgrade: không phải JSON")
    calls.clear(); trace.clear(); late = Held(); plan["PUT /api/update/package"] = [(late, None, None)]; v.js(dropu % "moi.tipa"); came(lambda: trace, "the package"); v.js("document.getElementById('cancel').click(); return 1;"); v.idle(); late.set()
    check("danh sách" in v.js("return document.getElementById('msg').textContent;") and any(c[1] == "/api/update" for c in calls), "upgrade: huỷ thì đọc lại danh sách thật")
    plan["GET /api/update"] = [(0, 500, {"code": 500, "message": "hỏng"})]; v.js("document.querySelector('#list button').click(); return 1;"); v.idle()
    check(v.js("return document.getElementById('listMsg').textContent;") == "hỏng", "upgrade: lỗi máy chủ hiện đúng thông báo"); v.clean("upgrade phản hồi lạ"); v.close()
    # mất quyền ở bất kỳ thao tác nào (xoá, gửi, đọc) đều khoá trang
    OFF = "return [document.getElementById('choose').disabled, document.querySelectorAll('#list li').length, document.getElementById('needLogin').className.indexOf('hidden')<0];"
    for how, code in (("DELETE", 401), ("DELETE", 403), ("PUT", 401), ("PUT", 403), ("GET", 403)):
        uploads.clear(); v = View(820, 1180); v.load("/upgrade"); v.js(dropu % "moi.tipa"); v.idle()
        check(v.js(OFF) == [False, 1, False], "upgrade: trước khi mất quyền (%s %d): %s" % (how, code, v.js(OFF)))
        if how == "DELETE": plan["DELETE /api/update/package"] = [(0, code, {"error": "x"})]; v.js("document.querySelector('#list button').click(); return 1;")
        elif how == "PUT": plan["PUT /api/update/package"] = [(0, code, {"error": "x"})]; v.js(dropu % "moi.tipa")
        else: plan["GET /api/update"] = [(0, code, {"error": "x"})]; v.js("document.querySelector('#list button').click(); return 1;")
        v.idle(); check(v.js(OFF) == [True, 0, True], "upgrade: mất quyền ở %s %d khoá trang: %s" % (how, code, v.js(OFF))); v.clean("upgrade mất quyền"); v.close()
    # lần đọc CŨ trả 401 sau khi lần đọc mới đã bắt đầu, lần mới trả 200 về sau cùng: vẫn phải khoá
    uploads.clear(); trace.clear(); late, later = Held(), Held(); plan["GET /api/update"] = [(late, 401, {"error": "x"}), (later, None, None)]; v = View(820, 1180); v.load("/upgrade", idle=False); came(lambda: trace, "the first list"); v.js(dropu % "moi.tipa")
    came(lambda: len(trace) == 2, "the second list"); late.set(); v.until(OFF, [True, 0, True]); later.set(); v.idle()
    check([t[1] for t in trace] == [401, None] and trace[1][2] < trace[0][3] < trace[1][3], "upgrade: lần đọc mới bắt đầu trước khi lần cũ trả 401 và xong sau nó: %s" % trace)
    check(v.js(OFF) == [True, 0, True], "upgrade: 401 của lần đọc cũ vẫn khoá trang: %s" % v.js(OFF)); v.clean("upgrade 401 trễ"); v.close()
    plan.clear(); uploads.clear()

    # ---- trang upgrade
    v = View(820, 1180); v.load("/upgrade"); check(v.js("return [document.getElementById('appVer').textContent, document.getElementById('listMsg').textContent];") == ["0.3 (1)", "Chưa có gói nào."], "upgrade: bản đang chạy")
    drop = "var f=new File(['PK..'],'%s'); var e=new DragEvent('drop',{bubbles:true,cancelable:true}); Object.defineProperty(e,'dataTransfer',{value:{files:[f]}}); document.getElementById('drop').dispatchEvent(e); return document.getElementById('msg').textContent;"
    check("jailbreak" in v.js(drop % "a.deb") and "tipa" in v.js(drop % "a.txt"), "upgrade: từ chối .deb/.txt"); v.js(drop % "moi.tipa"); v.idle()
    r = v.js("return [document.getElementById('msg').textContent, document.querySelectorAll('#list li').length, document.getElementById('progBox').className];"); check(r[0] == "Đã nhận moi.tipa. Mới hơn bản đang chạy — sẵn sàng cài bằng tay. Trang này không tự cài." and r[1] == 1 and "hidden" in r[2], "upgrade: nhận gói %s" % r)
    v.js("document.querySelector('#list button').click(); return 1;"); v.idle(); check(v.js("return document.querySelectorAll('#list li').length;") == 0, "upgrade: xoá gói"); v.clean("upgrade"); v.close()

def english():
    v = View(1180, 900); v.load("/cc"); v.js("localStorage.moc_lang='en'; return 1;")
    for path, title, act in [("/", "Web Control", "document.getElementById('runBtn').click();document.getElementById('stop')&&document.getElementById('stop').click();"), ("/cc", "Devices", "document.querySelectorAll('section button').forEach(function(b){b.click()});"),
                             ("/matrix_dict", "Picture", "document.querySelectorAll('section button').forEach(function(b){if(!/restore|default/i.test(b.textContent))b.click()});"), ("/upgrade", "Update", "")]:
        v.load(path); left = v.js(LEFT); check(left == [] and title in (v.js("return document.body.textContent;") or ""), "English %s: %s" % (path, left))
        if act: v.js("window.confirm=function(t){window.__asked=(window.__asked||'')+t;return true};window.prompt=function(){return null};" + act + "return 1;"); v.wait(300); v.idle(); left = v.js(LEFT); check(left == [], "English %s, after its buttons: %s" % (path, left))
        v.clean("English " + path); v.shot("english" + path.replace("/", "_"))
    check("192.168.1.5" in (v.load("/cc") or v.js("return document.body.textContent;")) and "iPhone phòng khách" in v.js("return document.body.textContent;"), "names of devices stay as they are")
    v.js("localStorage.removeItem('moc_lang'); return 1;"); v.load("/cc"); check("Quét mạng" in v.js("return document.body.textContent;"), "Vietnamese without the choice"); v.close()

    v = View(1180, 900); v.load("/cc")
    for want, got in [("zh-TW,en", "zh-Hant"), ("zh-CN", "zh-Hans"), ("zh-Hant-HK", "zh-Hant"), ("th,fr-CA,en", "fr"), ("pt-PT", "pt-BR"), ("ar", "en"), ("ja-JP", "ja"), ("vi", "vi")]:
        v.js("localStorage.removeItem('moc_lang'); localStorage.test_langs='%s'; return 1;" % want); v.load("/cc"); r = v.js(OVER); check(r["lang"] == got and r["pick"] == "", "browser %s gives %s, wanted %s" % (want, r, got))
    v.js("localStorage.moc_lang='de'; return 1;"); v.load("/upgrade"); check(v.js(OVER)["lang"] == "de", "the choice is kept against the browser")
    v.js("var p=document.querySelector('nav.moc select.lang'); p.value='ko'; window.__old=1; p.dispatchEvent(new Event('change')); return 1;"); v.stands("/upgrade"); check(v.js("return [localStorage.moc_lang, document.documentElement.lang];") == ["ko", "ko"], "the menu changes the language")
    v.js("localStorage.removeItem('moc_lang'); localStorage.removeItem('test_langs'); return 1;"); v.close()

def every_language(w, h):
    for code in sorted(LANGS):
        v = View(w, h); v.load("/cc"); v.js("localStorage.moc_lang='%s'; return 1;" % code)
        for path in ["/", "/cc", "/matrix_dict", "/upgrade"]:
            v.load(path); r = v.js(OVER); left = v.js(LEFT2); at = "%s %s @ %d" % (code, path, w)
            check(r["lang"] == code and r["pick"] == code and r["n"] == 12, "%s: language %s" % (at, r)); check(left == [], "%s: left in Vietnamese %s" % (at, left[:6]))
            check(r["sw"] <= w and not r["over"], "%s: wider than the window %s %s" % (at, r["sw"], r["over"])); v.clean(at); v.shot("lang_%s_%d%s" % (code, w, path.replace("/", "_")))
        v.js("localStorage.removeItem('moc_lang'); return 1;"); v.close()

PARTS = {"sizes": sizes, "glyphs": glyphs, "central": central, "upgrade": upgrade, "english": english, "phone": lambda: every_language(390, 844), "pc": lambda: every_language(1440, 900)}
part = os.environ.get("MOC_WEBKIT_PART", ""); broke = []
if part and part not in PARTS: sys.exit("MOC_WEBKIT_PART: one of " + " ".join(PARTS))
for name in [part] if part else PARTS:
    while True:
        STATE["running"] = False; plan.clear(); trace.clear(); calls.clear(); uploads.clear(); before = len(fails)
        try: PARTS[name]()
        except Broke as e:                                               # the browser, not the page: this part once more; more than two in all is a failure
            broke.append("%s: %s" % (name, e)); print("the browser of the test broke:", broke[-1])
            if len(broke) <= 2:
                del fails[before:]
                if View.now: View.now.close()
                continue
            check(False, "the browser broke %d times" % len(broke))
        except Exception: check(False, "%s stopped: %s" % (name, traceback.format_exc()))
        if View.now: View.now.close()
        break

print("WEBKIT OK" if not fails else "WEBKIT FAIL (%d)" % len(fails)); sys.stdout.flush(); os._exit(1 if fails else 0)            # not sys.exit: WebKitGTK may break while it is taken down, after the result is known
