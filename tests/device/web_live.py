#!/usr/bin/env python3
"""web_live.py http://<phone>:46980 [folder for pictures]: the web console of a real phone in WebKitGTK. Opens every page, reads only: script errors, overflow, the live picture and its speed,
the file list, colours of the editor, picker code. It runs one harmless script (prints and sleeps 4 s) to see that the state and the Stop button follow. Needs DISPLAY; remote access on; no script running."""
import json, os, sys, time, urllib.request
import gi
gi.require_version("Gtk", "3.0"); gi.require_version("WebKit2", "4.0")
from gi.repository import GLib, Gtk, WebKit2

BASE = sys.argv[1].rstrip("/"); shots = sys.argv[2] if len(sys.argv) > 2 else ""; bad = 0
if shots: os.makedirs(shots, exist_ok=True)
def check(ok, what):
    global bad
    print("PASS" if ok else "FAIL", what); bad += not ok
def ask(path, body=None, token=""):
    r = urllib.request.Request(BASE + path, data=None if body is None else body.encode(), headers={"Content-Type": "application/json", **({"Authorization": "Bearer " + token} if token else {})})
    with urllib.request.urlopen(r, timeout=15) as x: return x.read()
Gtk.init(None); loop = GLib.MainLoop()
box = WebKit2.UserContentManager(); box.add_script(WebKit2.UserScript.new("window.__err=[];addEventListener('error',function(e){__err.push(String(e.message))});addEventListener('unhandledrejection',function(e){__err.push('promise '+e.reason)});",
    WebKit2.UserContentInjectedFrames.TOP_FRAME, WebKit2.UserScriptInjectionTime.START, None, None))
v = WebKit2.WebView.new_with_user_content_manager(box); win = Gtk.OffscreenWindow(); win.set_default_size(1280, 860); win.add(v); win.show_all()
def wait(s): GLib.timeout_add(int(s * 1000), loop.quit); loop.run()
def js(code):
    out = {}
    def done(o, r):
        try: out["v"] = o.run_javascript_finish(r).get_js_value().to_string()
        except Exception as e: out["v"] = json.dumps({"__error": str(e)})
        loop.quit()
    v.run_javascript("(function(){try{return JSON.stringify((function(){%s})())}catch(e){return JSON.stringify({__error:String(e)})}})()" % code, None, done); loop.run()
    return json.loads(out["v"]) if out["v"] not in ("undefined", "null") else None
def until(code, seconds):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        r = js("return " + code + ";")
        if r is True: return True
        wait(0.1)
    return False
def shot(name):
    if not shots: return
    def done(o, r): o.get_snapshot_finish(r).write_to_png(os.path.join(shots, name + ".png")); loop.quit()
    v.get_snapshot(WebKit2.SnapshotRegion.VISIBLE, WebKit2.SnapshotOptions.NONE, None, done); loop.run()
def load(path):
    t = time.monotonic(); v.load_uri(BASE + path); wait(0.2); until("document.readyState==='complete'", 15); return time.monotonic() - t

token = json.loads(ask("/api/login", '{"password":""}'))["token"]
state = json.loads(ask("/api/status", token=token)); check(isinstance(state.get("running"), bool) and isinstance(state.get("paused"), bool), "/api/status has running and paused")
if state.get("running"): sys.exit("a script is running on the phone: stopped here")
READY = {"script_choose": "!!document.querySelector('.files .row')&&document.querySelector('.phone').naturalWidth>0", "script_edit": "!!document.querySelector('.nums')", "screen": "document.querySelector('.phone').naturalWidth>0", "log": "!!document.querySelector('.logs')",
    "applist": "document.querySelectorAll('.app').length>0", "xxtouch_service": "main.children.length>0", "xxtouch_auth": "main.textContent.length>20", "picker": "document.querySelector('.mi b').textContent!==''&&document.querySelector('.pv').width>0", "action_conf": "document.querySelectorAll('main select').length===5",
    "startup_conf": "document.querySelectorAll('.set').length>0", "user_conf": "document.querySelectorAll('.set').length>5", "about": "main.children.length>0"}
for name, ready in READY.items():
    spent = load("/%s.html" % name); ok = until(ready, 12); r = js("return {err:__err,sw:document.documentElement.scrollWidth,toast:document.getElementById('toast').className.indexOf('bad')>=0?document.getElementById('toast').textContent:''};")
    check(ok and r.get("err") == [] and r.get("sw", 9999) <= 1280 and not r.get("toast"), "%s (%.1f s) %s" % (name, spent, "" if ok and r.get("err") == [] else r)); shot(name)
for name in ("panel.html", "matrix_dict", "cc", "upgrade"):
    load("/" + name); wait(1); r = js("return {err:__err,nav:document.querySelectorAll('nav.moc a').length,sw:document.documentElement.scrollWidth};"); check(r.get("err") == [] and r.get("nav") == 11 and r.get("sw", 9999) <= 1280, "%s %s" % (name, r)); shot(name.split(".")[0])
load("/screen.html"); until(READY["screen"], 12); js("window.__n=0;var i=document.querySelector('.phone'),o=i.onload;new MutationObserver(function(){__n++}).observe(i,{attributes:true,attributeFilter:['src']});return 1;"); wait(4); n = js("return __n;"); same = ask("/snapshot?format=png&zoom=0.2", token=token); wait(1); still = same == ask("/snapshot?format=png&zoom=0.2", token=token)
check(n >= 12 or still, "live screen: %.1f pictures a second%s" % (n / 4, " (the screen does not move: nothing is sent)" if still else ""))
load("/script_choose.html"); until(READY["script_choose"], 12)
ask("/spawn", "print('web_live') sys.msleep(4000)", token)
check(until("document.getElementById('state').className==='chip on'&&!document.getElementById('stop').disabled", 4.5), "a running script is shown and can be stopped"); shot("running")
check(until("document.getElementById('state').className==='chip'&&document.getElementById('stop').disabled", 9), "its end is shown")
load("/script_edit.html"); until(READY["script_edit"], 8); js("var a=document.querySelector('textarea');a.value='local x = screen.get_color(1, 2) -- ok';a.dispatchEvent(new Event('input'));return 1;"); wait(0.4); check(js("return document.querySelectorAll('.back span').length;") == 7, "editor colours the code"); js("document.querySelector('textarea').value='';return 1;")
load("/picker.html"); until("document.querySelector('.mi code').textContent.length===8", 8); wait(1.5)
js("var i=document.querySelector('.pv'),r=i.getBoundingClientRect();i.setPointerCapture=function(){};['pointermove','pointerdown','pointerup'].forEach(function(n){i.dispatchEvent(new PointerEvent(n,{clientX:r.left+r.width/2,clientY:r.top+r.height/2,pointerId:1,pointerType:'mouse',bubbles:true}))});[].filter.call(document.querySelectorAll('.quick button'),function(b){return b.textContent==='is_colors'})[0].click();return 1;"); wait(0.3)
code = js("return document.querySelector('.pcode .out').dataset.code;") or ""; check(code.startswith("if screen.is_colors({\n    {") and "0x" in code, "picker makes code: %s" % code.replace("\n", " ")); shot("picker_code")
check(js("return __err;") == [], "no script error at the end"); print("WEB LIVE OK" if not bad else "WEB LIVE FAIL (%d)" % bad); sys.exit(bad != 0)
