# client.py <webserver program>: the real web server of the app, driven through sockets. Runs in a folder of its own; every check names what a user would notice.
import json, os, re, shutil, socket, struct, subprocess, sys, tempfile, threading, time
exe = os.path.abspath(sys.argv[1]); base = tempfile.mkdtemp(prefix="webserver."); home = os.path.join(base, "home"); os.makedirs(home + "/lua/scripts"); bad = 0
probe = socket.socket(); probe.bind(("127.0.0.1", 0)); PORT = probe.getsockname()[1]; probe.close()
srv = subprocess.Popen([exe, home, str(PORT)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, env=dict(os.environ, HOME=base, TMPDIR=base))
gate = threading.Lock()
def tell(line):
    with gate: srv.stdin.write(line + "\n"); srv.stdin.flush(); return srv.stdout.readline().rstrip("\n")
def check(ok, what):
    global bad
    if not ok: bad += 1; print("FAIL [%d]: %s" % (sys._getframe(1).f_lineno, what))
def until(f, s=5):
    end = time.time() + s
    while time.time() < end:
        v = f()
        if v: return v
        time.sleep(0.02)
    return f()
def write(name, data): p = os.path.join(home, name); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, "wb").write(data if isinstance(data, bytes) else data.encode())
def read(name):
    try: return open(os.path.join(home, name), "rb").read()
    except OSError: return None
class Reply:
    def __init__(s, raw):
        head, _, s.body = raw.partition(b"\r\n\r\n"); lines = head.decode().split("\r\n"); code = (lines[0].split(" ") + ["", ""])[1]; s.status = int(code) if code.isdigit() else 0; s.reason = lines[0]
        s.h = {l.split(":", 1)[0].lower(): l.split(":", 1)[1].strip() for l in lines[1:] if ":" in l}
    @property
    def j(s):
        try: return json.loads(s.body)
        except ValueError: return {}
def record(data, r, out=os.environ.get("MOC_TRACE_WEB")):
    """tests/apitrace: which addresses were asked, how each answered, from which line"""
    if not out: return
    f = sys._getframe(1)
    while f.f_code.co_name in ("raw", "req", "post") and f.f_back: f = f.f_back
    try: a, code = data.split(b"\r\n")[0].decode().split(" "), json.loads(r.body).get("code", 0) if r.body[:1] == b"{" else 0
    except (ValueError, AttributeError): return
    if len(a) == 3: open(out, "a", encoding="utf-8").write("%s %s\t%s\t%s\t%d\t%s\n" % (a[0], a[1].split("?")[0], r.status, code, f.f_lineno, r.j.get("message", "") if isinstance(r.j, dict) else ""))
def connect(): c = socket.create_connection(("127.0.0.1", PORT)); c.settimeout(20); return c
def raw(data, half=False):
    c = connect()
    try: c.sendall(data)
    except OSError: pass
    if half: c.shutdown(socket.SHUT_WR)
    r = drain(c, data.startswith(b"HEAD ")); record(data, r); return r
def drain(c, nobody=False):
    """One answer, as every HTTP client reads it: to the end it announces, then this side closes. Without a length: until the server closes."""
    out, want = b"", None
    try:
        while want is None or len(out) < want:
            d = c.recv(65536)
            if not d: break
            out += d
            if want is None and b"\r\n\r\n" in out:
                h, n = out.split(b"\r\n\r\n")[0], 0
                m = re.search(rb"(?i)\r\ncontent-length: *(\d+)", h); n = int(m.group(1)) if m else None
                if nobody or b" 204 " in h.split(b"\r\n")[0]: n = 0
                if n is not None: want = len(h) + 4 + n
    except OSError as e: out += b"" if out else ("X-Error: %s" % e).encode()
    c.close(); return Reply(out)
def head(method, path, headers, n): return ("%s %s HTTP/1.1\r\n" % (method, path) + ("" if "Host" in headers else "Host: 127.0.0.1:%d\r\n" % PORT) + "".join("%s: %s\r\n" % h for h in headers.items()) + ("" if n is None else "Content-Length: %d\r\n" % n) + "\r\n").encode()
def req(method, path, body=None, **headers):
    if isinstance(body, (dict, list)): body = json.dumps(body).encode()
    if isinstance(body, str): body = body.encode()
    return raw(head(method, path, {k.replace("_", "-") if k != "spawn_args" else k: v for k, v in headers.items()}, None if body is None else len(body)) + (body or b""))
def post(path, body=b"", **h): return req("POST", path, body, **h)
def calls(): return [x for x in tell("calls").split("|") if x]
def page_scripts():
    for name, size in (("jquery.min.js", 85659), ("jquery.json.min.js", 1925)):      # pages of webview.show load them; without a login, byte for byte the published files
        r = req("GET", "/js/" + name); check(r.status == 200 and len(r.body) == size and "javascript" in r.h.get("content-type", ""), "/js/%s: %s, %d bytes" % (name, r.reason, len(r.body)))
    check(req("GET", "/js/none.js").status == 404, "a script that is not there")
def run():
    tell("start"); check(until(lambda: tell("state").startswith("true")), "starts: " + tell("state")); calls()
    page_scripts()
    for name in sorted(n for n in globals() if n.startswith("test_")):
        if len(sys.argv) > 2 and not any(w in name for w in sys.argv[2:]): continue
        try: globals()[name]()
        except Exception as e: check(False, "%s: %r (line %d)" % (name, e, sys.exc_info()[2].tb_next.tb_lineno if sys.exc_info()[2].tb_next else 0))
        post("/stop_script"); until(lambda: tell("engine") == "false false"); calls()

# --- the wire
def test_head_and_paths():
    write("lua/scripts/tên 100% a.lua", "return 1\n")
    r = req("HEAD", "/read_file?filename=/lua/scripts/t%C3%AAn%20100%25%20a.lua"); check(r.status == 200 and r.h.get("content-length") == "9" and r.body == b"", "HEAD has the length and no body: %s %r" % (r.reason, r.body))
    check(req("HEAD", "/snapshot").status == 200 and req("HEAD", "/no_such").body == b"" and req("HEAD", "/api/log/stream").status == 200, "HEAD of every GET route")
    check(req("GET", "/read_file?filename=/lua/scripts/t%C3%AAn%20100%25%20a.lua").body == b"return 1\n", "encoded name")
    check(raw(("GET /read_file?filename=/lua/scripts/tên 100% a.lua HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n").encode()).status in (200, 404), "name typed as it is does not break the request line")
    write("lua/scripts/a b.lua", "x"); check(raw(b"GET /read_file?filename=/lua/scripts/a b.lua HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n").body == b"x", "space typed as it is")
    check(raw(("GET http://127.0.0.1:%d/api/status HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n" % PORT).encode()).status == 200, "full address, as proxies send it")
    r = req("GET", "/no_such_route"); check(r.status == 404 and r.j.get("message") == "page not found." and r.j.get("code") == 404, "unknown route: %r" % r.body)
    r = raw(b"x" * 40000); check(r.status == 431, "endless header: " + r.reason)
def test_forms_of_a_request():
    """All of these were answered by the original (24 Dec 2026)."""
    b = '{"key":"none"}'; H = "Host: 127.0.0.1\r\n"; ok = {"code": 0, "message": "operation completed", "key": "none", "value": ""}
    for what, text in [("chunked", "POST /proc_get HTTP/1.1\r\n%sTransfer-Encoding: chunked\r\n\r\n%x\r\n%s\r\n0\r\n\r\n" % (H, len(b), b)), ("chunks with extension and trailer", "POST /proc_get HTTP/1.1\r\n%sTransfer-Encoding: chunked\r\n\r\n5\r\n%s\r\n%x;a=b\r\n%s\r\n0\r\nX: y\r\n\r\n" % (H, b[:5], len(b) - 5, b[5:])),
                       ("body with GET", "GET /proc_get HTTP/1.1\r\n%sContent-Length: %d\r\n\r\n%s" % (H, len(b), b)), ("lower case names", "POST /proc_get HTTP/1.1\r\nhost: 127.0.0.1\r\ncontent-length: %d\r\n\r\n%s" % (len(b), b))]:
        r = raw(text.encode()); check(r.j == ok, "%s: %s %r" % (what, r.reason, r.body))
    r = raw(("POST /proc_get HTTP/1.1\r\n%s\r\n%s" % (H, b)).encode()); check(r.j == {"code": 1, "message": "Operation failed"}, "body without a length: %r" % r.body)
    for what, text in [("fragment", "GET /is_running#a HTTP/1.1\r\n%s\r\n" % H), ("method in small letters", "get /is_running HTTP/1.1\r\n%s\r\n" % H), ("line without a colon", "GET /is_running HTTP/1.1\r\n%sabc\r\n\r\n" % H), ("folded line", "GET /is_running HTTP/1.1\r\n%sA: b\r\n  c\r\n\r\n" % H), ("line of 20 KB", "GET /is_running HTTP/1.1\r\n%sA: %s\r\n\r\n" % (H, "a" * 20000)),
                       ("keep-alive in HTTP/1.0", "GET /is_running HTTP/1.0\r\n%sConnection: keep-alive\r\n\r\n" % H), ("no version", "GET /is_running\r\n\r\n")]:
        r = raw(text.encode()); check(r.status == 200 and r.body == b'{"code":0,"message":"Operation succeeded","pid":%d}' % srv.pid, "%s: %s %r" % (what, r.reason, r.body))
    check(req("GET", "/read_file?filename=lua%zz").status == 404 and req("DELETE", "/api/file?path=lua%zz").status == 404 and os.path.isdir(home + "/lua"), "a name that cannot be decoded is no other name")
def test_range():
    data = bytes(range(256)) * 4000; write("big.bin", data); u = "/download_file?filename=/big.bin"
    r = req("GET", u); tag = r.h.get("etag"); check(r.body == data and r.h.get("accept-ranges") == "bytes" and tag, "whole file")
    r = req("GET", u, Range="bytes=1000000-"); check(r.status == 206 and r.body == data[1000000:] and r.h.get("content-range") == "bytes 1000000-1023999/1024000", "rest of a file: %s %s" % (r.reason, r.h.get("content-range")))
    check(req("GET", u, Range="bytes=-5").body == data[-5:] and req("GET", "/read_file?filename=/big.bin", Range="bytes=3-4").body == data[3:5] and req("GET", "/api/file?path=/big.bin", Range="bytes=0-0").body == data[:1], "tail, middle, all three routes")
    r = req("GET", u, Range="bytes=2000000-"); check(r.status == 416 and r.h.get("content-range") == "bytes */1024000", "outside: " + r.reason)
    check(req("GET", u, Range="bytes=5-", If_Range='"other"').status == 200 and req("GET", u, Range="bytes=5-", If_Range=tag).status == 206, "changed file starts again")
    check(req("GET", u, Range="bytes=5-", Host="127.0.0.1").status == 206 and req("HEAD", u, Range="bytes=5-9").h.get("content-length") == "5", "HEAD of a range")
    import base64, hashlib
    check(req("GET", "/read_file?md5=1&filename=/big.bin").h.get("content-md5") == base64.b64encode(hashlib.md5(data).digest()).decode(), "Content-MD5")
    with open(os.path.join(home, "huge.bin"), "wb") as f: f.truncate(40 << 20)
    r = req("GET", "/api/file/md5?path=/huge.bin"); check(r.status == 200 and r.body.decode() == hashlib.md5(bytes(40 << 20)).hexdigest(), "sum of a file above 32 MB: %s %r" % (r.reason, r.body[:80]))
    c = connect(); c.sendall(head("GET", "/download_file?filename=/huge.bin", {}, None)); c.recv(1000); c.close()
    check(until(lambda: tell("open") == "0"), "a download that is given up closes: " + tell("open"))
def test_continue():
    c = connect(); c.sendall(head("POST", "/check_syntax", {"Expect": "100-continue"}, 8)); c.settimeout(2)
    try: got = c.recv(100)
    except OSError: got = b""
    check(got.startswith(b"HTTP/1.1 100"), "small body that waits for 100 Continue: %r" % got)
    c.sendall(b"return 1"); check(drain(c).j.get("code") == 0, "then the answer")
def test_big_bodies():
    import base64
    data = os.urandom(3 << 20); t = time.time(); r = post("/write_file", {"filename": "/up/none.bin", "data": base64.b64encode(data).decode()}); check(r.j.get("code") not in (0, None), "folder is missing: %r" % r.body[:80])
    r = post("/write_file", {"filename": "/pic.bin", "data": base64.b64encode(data).decode()}); check(r.j.get("code") == 0 and read("pic.bin") == data and time.time() - t < 5, "POST /write_file of 3 MB: %r" % r.body[:80])
    script = "-- \"\\n\n" * 40000 + "short"; r = post("/api/run", {"script": script[:262000]}); check(r.status == 200, "a script of 256 KiB inside JSON: %r" % r.body[:80])
    r = req("PUT", "/api/script/large.lua", b"x" * 400000); check(r.status == 204 and len(read("lua/scripts/large.lua")) == 400000, "large script file: " + r.reason)
    r = post("/spawn", b"y" * (34 << 20)); check(r.status == 413 and r.j.get("code") == 413, "too large is said, not cut off: %s %r" % (r.reason, r.body))
def test_early_answers():
    tell("set webOpenLan 0")
    for m, p in [("POST", "/write_file"), ("PUT", "/api/file?path=/x.bin"), ("POST", "/image_to_album"), ("PUT", "/api/script/x.lua")]:
        r = req(m, p, b"z" * (6 << 20)); check(r.status == 401, "%s %s without a password: %s" % (m, p, r.reason))
    tell("set webOpenLan 1"); check(read("x.bin") is None and tell("calls").find("photo") < 0, "nothing was written")
    r = req("PUT", "/api/file?path=/none/../x.bin", b"z" * (3 << 20)); check(r.status == 400, "bad path: " + r.reason)
def test_dribble():
    c = connect(); m = head("POST", "/proc_put", {}, 26) + b'{"key":"kk","value":"abc"}'
    for b in m: c.sendall(bytes([b])); time.sleep(0.0005)
    check(drain(c).j.get("value") == "abc", "byte by byte")
    r = raw(head("POST", "/proc_get", {}, 12) + b'{"key":"kk"}\r\n'); check(r.j.get("value") == "abc", "extra line break after the body: %r" % r.body)
    r = raw(head("POST", "/proc_get", {}, 12) + b'{"key":"kk"}', half=True); check(r.j.get("value") == "abc", "client that closes its side")
    c = connect(); c.sendall(head("GET", "/api/status", {}, None) + head("GET", "/api/status", {}, None)); all = rest(c, 4)[0]; r = Reply(all); check(r.status == 200 and r.h.get("connection") == "close" and b"HTTP/1.1" not in r.body, "pipelined: the first one is answered, then closed")
def test_many_clients():
    out = []; ts = [threading.Thread(target=lambda: out.append(post("/is_running").j.get("code"))) for _ in range(50)]
    [t.start() for t in ts]; [t.join() for t in ts]; check(out == [0] * 50, "50 at once: %s" % out)
    calls(); ts = [threading.Thread(target=lambda: out.append(req("GET", "/snapshot?ext=jpg&t=%d" % i).status)) for i in range(20)]; t0 = time.time()
    [t.start() for t in ts]; [t.join() for t in ts]; n = calls().count("capture"); check(out[50:] == [200] * 20 and n <= 6, "20 watchers share pictures: %d captures" % n)
def test_idle_clients_make_room():
    idle = [connect() for _ in range(64)]; [c.sendall(b"GET /is_running HTTP/1.1\r\nHost: x\r\n") for c in idle]; check(until(lambda: tell("open") == "64"), "64 unfinished requests: " + tell("open")); time.sleep(1.1)
    out = []; ts = [threading.Thread(target=lambda: out.append(post("/is_running").j.get("code"))) for _ in range(20)]; [t.start() for t in ts]; [t.join() for t in ts]; check(out == [0] * 20, "others are served while 64 clients do not finish their request: %s" % out)
    [c.close() for c in idle]; check(until(lambda: tell("open") == "0"), "all closed: " + tell("open"))
    done = [connect() for _ in range(64)]; [c.sendall(head("GET", "/is_running", {}, None)) for c in done]; [c.recv(2000) for c in done]; check(post("/is_running").j.get("code") == 0, "clients that keep an answered connection make room"); [c.close() for c in done]; until(lambda: tell("open") == "0")
def test_nothing_waits_for_the_disk():
    tell("hold 1500"); t = time.time(); r = post("/is_running"); p = post("/proc_get", {"key": "nn"}); l = post("/file_list", {"directory": "/"}); check(time.time() - t < 1 and r.status == l.status == 200, "commands while a large file is written: %.1f s" % (time.time() - t))
    tell("password admin right"); t = time.time(); ts = [threading.Thread(target=lambda: post("/api/login", {"password": "wrong"})) for _ in range(3)]; [x.start() for x in ts]; time.sleep(0.05)
    r = post("/is_running"); check(time.time() - t < 0.3, "commands while passwords are checked: %.1f s" % (time.time() - t)); [x.join() for x in ts]
BROWSER = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36", "Accept-Language": "en"}
def sent_from(address, method, path, body=None, port=None, **headers):
    """The same from another computer: every 127.x.x.x is one."""
    body = json.dumps(body).encode() if isinstance(body, dict) else body; c = socket.create_connection(("127.0.0.1", port or PORT), 5, (address, 0)); c.settimeout(20)
    c.sendall(head(method, path, {k.replace("_", "-"): v for k, v in headers.items()}, None if body is None else len(body)) + (body or b"")); return drain(c)
def test_password_doors():
    """Whoever knows the password for looking gets no more guesses at the other one by it, and a stranger who guesses locks out himself alone."""
    tell("password admin right"); tell("password viewer look"); tell("set webOpenLan 0"); enter = lambda who, word: sent_from(who, "POST", "/api/login", {"password": word})
    check([enter("127.0.0.2", w).status for w in ("a", "b", "c", "d")] == [401] * 4 and enter("127.0.0.2", "look").j.get("role") == "viewer", "four guesses, then the password for looking")
    check([enter("127.0.0.2", w).status for w in ("e", "f", "right")] == [401, 429, 429], "one more, and it is locked"); check(enter("127.0.0.3", "right").j.get("role") == "admin", "the owner at another computer gets in")
    check([enter("127.0.0.4", w).status for w in ("a", "b", "c", "d", "right", "a", "b", "c", "d", "right")] == [401, 401, 401, 401, 200] * 2, "the password for everything clears the count"); tell("set webOpenLan 1")
# Every address of the server and who may use it. A new one in the sources has to be entered here.
OPEN = ["ANY /", "ANY /index.html", "GET /panel.html", "GET /matrix_dict", "GET /matrix_dict.html", "GET /cc", "GET /cc.html", "GET /upgrade", "GET /upgrade.html", "GET /update", "GET /update.html", "POST /api/login", "POST /api/logout"]
VIEWER = """ANY /snapshot|GET /api/screen/stream|GET /app_icon|ANY /applist|ANY /is_remote_access_opened|ANY /device_auth_info|ANY /get_volume_action_conf|ANY /get_startup_conf|ANY /get_record_conf|ANY /record_state|ANY /deviceinfo|ANY /file_list|ANY /read_file
ANY /get_selected_script_file|ANY /check_syntax|ANY /get_user_conf|ANY /is_running|ANY /device_front_orien|ANY /proc_get|GET /api/status|ANY /download_file|GET /read_file|GET /api/log/stream|GET /api/config|GET /api/system/log|GET /api/script|GET /api/app/state
GET /api/script/selected|GET /api/file|GET /api/script/a.lua|GET /api/file/md5|POST /api/proc-value/get|POST /api/proc-queue/read""".replace("\n", "|").split("|")
ADMIN = """ANY /touch|ANY /press|ANY /app_run|ANY /app_close|ANY /clear_app_data|ANY /respring|ANY /reboot2|ANY /halt|ANY /restart|ANY /uicache|ANY /clear_all|ANY /close_remote_access|ANY /set_volume_action_conf|ANY /set_startup_conf|ANY /set_click_volume_up_action
ANY /set_click_volume_down_action|ANY /set_hold_volume_up_action|ANY /set_hold_volume_down_action|ANY /set_startup_run_on|ANY /set_startup_run_off|ANY /select_startup_script_file|ANY /set_record_volume_up_on|ANY /set_record_volume_up_off|ANY /set_record_volume_down_on
ANY /set_record_volume_down_off|ANY /start_record|ANY /stop_record|ANY /set_record_legacy_format|ANY /set_no_nosim_alert_on|ANY /set_no_nosim_alert_off|ANY /set_no_low_power_alert_on|ANY /set_no_low_power_alert_off|ANY /set_no_need_pushid_alert_on
ANY /set_no_need_pushid_alert_off|ANY /set_device_name|ANY /set_volume|ANY /lock_screen|ANY /unlock_screen|ANY /open_remote_access|ANY /bind_code|ANY /encript_file|ANY /api/check-xxt|ANY /api/mouse|ANY /api/keyboard|POST /encript|GET /download_encript
ANY /api/cc/devices|ANY /api/cc/scan|ANY /api/cc/run|ANY /api/cc/picture|ANY /api/update|PUT /api/update/package|ANY /api/update/package|ANY /update_deb|ANY /install_deb|POST /api/run|POST /api/stop|POST /api/script/pause|POST /api/script/resume|GET /api/pasteboard/read
POST /api/pasteboard/write|PUT /api/config|DELETE /api/system/log|PUT /api/script/selected|POST /api/script/run|POST /api/script/stop|POST /api/file/move|POST /api/file/copy|PUT /api/file|DELETE /api/file|PUT /api/script/a.lua|DELETE /api/script/a.lua
POST /api/script/a.lua/run|POST /api/script/a.lua/debug|POST /api/proc-value/put|POST /api/proc-queue/push|POST /api/proc-queue/pop|POST /api/proc-queue/clear|POST /api/proc-dict/run|ANY /write_file|PUT /write_file|ANY /remove_file|ANY /rename_file|ANY /mkdir|ANY /rmdir
ANY /select_script_file|ANY /launch_script_file|ANY /spawn|ANY /recycle|ANY /set_user_conf|ANY /stop_script|ANY /pause_script|ANY /resume_script|ANY /proc_put|ANY /proc_queue_push|ANY /proc_queue_pop|ANY /proc_queue_clear|ANY /set_brightness|ANY /image_to_album""".replace("\n", "|").split("|")
def test_who_may_do_what():
    known, found = {r.split(" ")[1] for r in OPEN + VIEWER + ADMIN}, set(); top = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../iOS/")
    for name in ("WebControl", "WebConsoleApi", "WebApiCompat", "NetCore", "UpdatePackage"):
        text = open(top + name + ".swift", encoding="utf-8").read()
        for part in re.findall(r"static let (?:apiRoutes|compatRoutes|routes)[^=]*= \[(.*?)\n    \]|static let (?:routes|all): Set<String> = \[(.*?)\]", text, re.S): found |= set(re.findall(r'"(/[a-z0-9_/.-]+)"', " ".join(part)))
        if name == "WebControl": found |= {p for l in text.split("\n") if re.match(r'        case \((_|"[A-Z]+"), "/', l) for p in re.findall(r'"(/[a-z0-9_/.-]+)"', l)}
    check(len(found) > 100 and not found - known - {"/api/app/register", "/ui"}, "addresses without an entry: %s" % sorted(found - known - {"/api/app/register", "/ui"}))
    tell("password admin right"); tell("password viewer look"); tell("set webOpenLan 0"); write("lua/scripts/a.lua", "return 1\n"); write("one.txt", "1"); calls()
    A, V = ["Bearer %s" % sent_from("127.0.0.5", "POST", "/api/login", {"password": w}).j.get("token") for w in ("right", "look")]
    def ask(r, **h):
        m, p = r.split(" "); m = "POST" if m == "ANY" else m; p += {"/api/file": "?path=/one.txt", "/api/file/md5": "?path=/one.txt", "/write_file": "?filename=/one.txt" if m == "PUT" else "", "/api/update/package": "?filename=a.tipa"}.get(p, "")
        if "stream" in p: m = "HEAD"
        return raw(head(m, p, {k.replace("_", "-"): v for k, v in h.items()}, None if m in ("GET", "HEAD") else 2) + (b"" if m in ("GET", "HEAD") else b"{}")).status
    for r in VIEWER + ADMIN: check(ask(r) == 401 and ask(r, Authorization="Bearer " + "0" * 64) == 401, "without signing in: %s %s" % (r, ask(r)))
    for r in ADMIN: check(ask(r, Authorization=V) == 403, "signed in for looking: %s %s" % (r, ask(r, Authorization=V)))
    for r in VIEWER: check(ask(r, Authorization=V) not in (401, 403), "looking is allowed: %s %s" % (r, ask(r, Authorization=V)))
    tell("set webOpenLan 1")
    for r in ADMIN:                                          # nobody here has signed in: the network itself is trusted, web sites in it are not
        check(ask(r, **BROWSER) == 401, "a web site that does not say who it is: %s %s" % (r, ask(r, **BROWSER))); check(ask(r, Origin="http://evil.com", **BROWSER) == 401 and ask(r, Referer="http://evil.com/x", **BROWSER) == 401, "a foreign web site: " + r)
    for r in VIEWER: check(ask(r, Origin="http://evil.com") == 401 and ask(r, **BROWSER) not in (401, 403), "typed into a browser: %s %s" % (r, ask(r, **BROWSER)))
    got = [[x for x in calls() if x != "capture"], read("one.txt"), read("lua/scripts/a.lua"), tell("engine")]; check(got == [[], b"1", b"return 1\n", "false false"], "nothing has happened: %s" % got)
    own = "http://127.0.0.1:%d" % PORT
    for how in (dict(Origin=own), dict(Referer=own + "/panel.html"), dict(Authorization=A), {"Content-Type": "application/json"}): check(req("POST", "/recycle", b"{}", **BROWSER, **how).status == 200, "our own page: %s" % how)
    check(all(post("/recycle", "{}", **h).status == 200 for h in ({}, {"User-Agent": "curl/8.5.0"}, {"User-Agent": "Mozilla/4.0 (compatible; Win32; WinHttp.WinHttpRequest.5)", "Accept-Language": "vi"})), "tools of the network, as before")
def test_allowed_computer():
    """The port of TouchElf: the computer is allowed, web sites in its browser are not."""
    p = socket.socket(); p.bind(("127.0.0.1", 0)); port = p.getsockname()[1]; p.close(); check(tell("elf %d 1" % port) == "ok", "opens"); time.sleep(0.1)
    ask = lambda path="/recycle", **h: sent_from("127.0.0.1", "POST", path, b"{}", port, **h).status
    check(ask() == 200 and ask(User_Agent="curl/8") == 200, "tools of that computer"); check([ask(Origin="http://evil.com"), ask(Host="evil.com"), ask("/is_running", Origin="http://evil.com"), ask(**{k.replace("-", "_"): v for k, v in BROWSER.items()})] == [403] * 4, "web sites")
    tell("elf %d 0" % port); time.sleep(0.1); check(ask() == 403 and ask("/is_running") == 403, "another computer"); tell("elf 0")
def test_pages_are_ours():
    for p in ("/screen", "/panel.html", "/cc", "/matrix_dict", "/upgrade"): r = req("GET", p); check("frame-ancestors 'self'" in r.h.get("content-security-policy", ""), "in no frame of another site: " + p); check("frame-ancestors" in req("GET", p, If_None_Match=r.h["etag"]).h.get("content-security-policy", ""), "nor when it is kept: " + p)
    tell("log <script>alert(1)</script>"); r = req("GET", "/api/system/log"); check(r.h.get("content-type", "").startswith("text/html") and r.h.get("content-security-policy", "").startswith("sandbox;"), "the log is a page, as in the original; nothing in it runs: %s" % r.h)
def test_two_readings():
    for h in ("Content-Length: 0\r\nContent-Length: 2", "Host: 127.0.0.1\r\nHost: evil.com", "Content-Length: 2\r\nTransfer-Encoding: chunked"):
        for line in ("POST /is_running", "PUT /write_file?filename=/two.txt"): r = raw(("%s HTTP/1.1\r\n%s\r\n\r\nab" % (line, h)).encode()); check(r.status == 400, "%s, %r: %s" % (line, h, r.reason))
    check(read("two.txt") is None, "nothing was written")
def test_login():
    tell("password admin right"); tell("password viewer look"); tell("set webOpenLan 0")
    r = post("/api/login", {"password": "right"}); a = r.j.get("token"); v = post("/api/login", {"password": "look"}).j.get("token"); A, V = "Bearer %s" % a, "Bearer %s" % v
    check(r.j.get("role") == "admin" and req("GET", "/api/status").status == 401 and req("GET", "/api/status", Authorization=A).status == 200, "password")
    check(req("GET", "/api/status", Authorization=V).status == 200 and post("/stop_script", Authorization=V).status == 403 and post("/spawn", "x", Authorization=V).status == 403, "viewer looks only")
    r = req("GET", "/api/status"); check(r.j.get("code") == 401 and r.j.get("message") == r.j.get("error"), "refusal has code and message: %r" % r.body)
    out = []; ts = [threading.Thread(target=lambda: out.append(post("/api/login", {"password": "no"}).status)) for _ in range(9)]; [x.start() for x in ts]; [x.join() for x in ts]
    check(sorted(out) == [401] * 5 + [429] * 4, "guesses sent together count one by one: %s" % sorted(out)); check(post("/api/login", {"password": "right"}).status == 429, "locked for a while")
    tell("set webOpenLan 1"); t = post("/api/login", {"password": ""}, Content_Type="application/json").j.get("token"); T = "Bearer %s" % t; check(t and req("GET", "/api/status", Authorization=T).status == 200, "no password in the local network, also while locked")
    tell("set webOpenLan 0"); check(req("GET", "/api/status", Authorization=T).status == 401 and req("GET", "/api/status", Authorization=A).status == 200, "that session ends with the setting, the one with a password stays"); tell("set webOpenLan 1")
def stream(headers=None):
    c = connect(); c.sendall(head("GET", "/api/log/stream?last=5", headers or {}, None)); c.settimeout(3); return c
def test_log_stream():
    tell("log one"); c = stream(); got = b""
    try:
        while b"data: one" not in got: got += c.recv(4096)
    except OSError: pass
    check(got.startswith(b"HTTP/1.1 200") and b"data: one" in got, "log without a token in the local network: %r" % got[:60])
    tell("log two"); got = b""
    try:
        while b"data: two" not in got: got += c.recv(4096)
    except OSError: pass
    check(b"data: two" in got, "new lines come"); c.close(); check(until(lambda: tell("open") == "0", 4), "closed stream is let go: " + tell("open"))
def test_status_names():
    post("/spawn", "loop"); r = req("GET", "/api/status").j; check(r.get("running") is True and r.get("engineRunning") is True and r.get("paused") is False, "running: %s" % r)
    post("/pause_script"); check(req("GET", "/api/status").j.get("paused") is True, "paused")
# --- uploads
def test_upload():
    data = os.urandom(5 << 20)
    check(req("PUT", "/api/file?path=/new%20dir/%C3%A9.bin", data).status == 204 and read("new dir/é.bin") == data, "large file into a new folder")
    r = req("PUT", "/write_file?filename=/new%20dir/k.txt", b"kk"); check(r.status == 204 and read("new dir/k.txt") == b"kk", "documented PUT")
    c = connect(); c.sendall(head("PUT", "/write_file?filename=/new%20dir/k.txt", {}, 1000000) + b"half"); time.sleep(0.2); c.close(); until(lambda: tell("open") == "0")
    check(read("new dir/k.txt") == b"kk" and sorted(os.listdir(home + "/new dir")) == ["k.txt", "é.bin"], "an upload that breaks off leaves the old file and nothing else: %s" % os.listdir(home + "/new dir"))
def test_upload_and_stop():
    write("keep.txt", "old"); tell("hold 600"); c = connect(); c.sendall(head("PUT", "/write_file?filename=/keep.txt", {}, 3) + b"new"); time.sleep(0.2); tell("stop"); time.sleep(0.7)
    check(read("keep.txt") == b"old" and not [n for n in os.listdir(home) if n.startswith(".moc")], "switched off before the file was complete: %r" % read("keep.txt")); c.close()
    tell("start"); until(lambda: tell("state").startswith("true")); calls()
def test_nothing_outside():
    import hashlib, urllib.parse
    out = os.path.join(base, "secret.txt"); open(out, "w").write("SECRET"); os.path.lexists(home + "/link") or os.symlink(base, home + "/link"); os.path.lexists(home + "/lua/scripts/l.lua") or os.symlink(out, home + "/lua/scripts/l.lua")
    names = ["../secret.txt", "/../secret.txt", "lua/../../secret.txt", "./../secret.txt", "lua//..//..//secret.txt", "link/secret.txt", "/link/secret.txt", "lua/scripts/l.lua", out, "//" + out, "..\\secret.txt", "../secret.txt\0.lua", " ../secret.txt", "link/../secret.txt", "%2e%2e/secret.txt", "..%2fsecret.txt", "\u2025/secret.txt"]
    for n in names:
        q = urllib.parse.quote(n, safe=""); j = {"filename": n, "directory": n, "data": "YmFk", "newfilename": "taken.txt"}
        got = [req("GET", "/read_file?filename=" + q), req("GET", "/download_file?filename=" + q), req("GET", "/api/file?path=" + q), req("GET", "/api/file/md5?path=" + q), req("GET", "/api/script/" + q), req("GET", "/api/script/..%2f..%2f" + q), post("/read_file", j), post("/file_list", {"directory": os.path.dirname(n)}),
               post("/launch_script_file", j), post("/rename_file", j), post("/api/file/copy", {"from": n, "to": "taken2.txt"}), post("/api/file/move", {"from": n, "to": "taken3.txt"}), post("/remove_file", j), post("/rmdir", j), post("/write_file", j), req("PUT", "/write_file?filename=" + q, b"bad"), req("PUT", "/api/file?path=" + q, b"bad"), req("PUT", "/api/file?path=" + q, b"b" * 300000), req("PUT", "/api/script/" + q, b"bad"), req("DELETE", "/api/file?path=" + q), post("/mkdir", {"directory": n + "/new"})]
        leak = [i for i, r in enumerate(got) if b"SECRET" in r.body or b'"secret.txt"' in r.body or b"U0VDUkVU" in r.body or hashlib.md5(b"SECRET").hexdigest().encode() in r.body]
        check(not leak and open(out).read() == "SECRET", "%r reaches outside of the home folder: %s, file %r" % (n, leak, open(out).read() if os.path.exists(out) else None))
        for r in ("lua/scripts/l.lua",): os.path.lexists(home + "/" + r) or os.symlink(out, home + "/" + r)
        os.path.lexists(home + "/link") or os.symlink(base, home + "/link")
        for t in ("taken.txt", "taken2.txt", "taken3.txt"): check(not (read(t) or b"").startswith(b"SECRET"), "%r was taken inside as %s" % (n, t)); os.path.lexists(home + "/" + t) and os.remove(home + "/" + t)
    for r in ("/link", "/lua/scripts/l.lua"): os.path.lexists(home + r) and os.remove(home + r)
def test_rubbish():
    """Requests that are broken in every way: each gets an answer or its end, and the server goes on."""
    import random
    rnd = random.Random(5); parts = [b"GET ", b"POST ", b"/is_running", b"/read_file?filename=", b"%", b"%zz", b"?", b"&", b"=", b" HTTP/1.1", b" HTTP/9.9", b"\r\n", b"\n", b"\r", b"\0", b":", b" ", b"Host: x", b"Content-Length: 5", b"Content-Length: -5", b"Content-Length: 99999999999999999999", b"Transfer-Encoding: chunked", b"Transfer-Encoding: gzip, chunked", b"\r\n\r\n", b"5\r\nabcde\r\n0\r\n\r\n", b"ffffffffffffffff\r\n", b"{\"key\":", b"\xff\xfe", b"Range: bytes=9-1", b"Range: bytes=-", b"Expect: 100-continue", b"Authorization: Bearer ", b"Authorization: Bearer x", b"/api/script//run", b"/api/file/", b"/snapshot?zoom=1e999&left=nan", b"/proc_put", b"{\"filename\":1e400}"]
    jobs = [b"".join(rnd.choice(parts) for _ in range(rnd.randint(1, 14))) + rnd.choice([b"", b"\r\n\r\n"]) for _ in range(400)]; slow = []
    def work():
        while jobs:
            try: j = jobs.pop()
            except IndexError: return
            t = time.time(); raw(j, half=True)
            if time.time() - t > 4: slow.append(j)
    ts = [threading.Thread(target=work) for _ in range(12)]; [t.start() for t in ts]; [t.join() for t in ts]
    check(srv.poll() is None and post("/is_running").status == 200 and not slow, "the server survives rubbish: %s %s" % (srv.poll(), slow[:3])); check(until(lambda: tell("open") == "0", 6), "nothing stays open: " + tell("open"))
def test_photo():
    r = post("/image_to_album", b"\x89PNG" + bytes(2000000)); check(r.j.get("code") == 0 and "photo 2000004 outside" in calls(), "picture waits outside the shared folder")
    check(post("/image_to_album", b"text").j.get("code") == 1 and not os.path.exists(home + "/caches"), "not a picture")
    left = [f for d, _, fs in os.walk(base) if "moc-photos" in d for f in fs]; check(not left, "nothing left behind: %s" % left)
# --- who closes first. The side that does keeps the port for a while (TIME_WAIT), and the app cannot open it when it is started again within that time
def held():
    """Connections of the server's port that the system still remembers: remote ports in TIME_WAIT or FIN_WAIT."""
    rows = [l.split() for l in open("/proc/net/tcp").read().split("\n")[1:] if l]; return {r[2] for r in rows if int(r[1].split(":")[1], 16) == PORT and r[3] in ("04", "05", "06")}
def rest(c, s):
    """What comes until the server ends the connection: bytes, how it ended, after how many seconds."""
    out, t = b"", time.time(); c.settimeout(s)
    try:
        while True:
            d = c.recv(65536)
            if not d: return out, "end", time.time() - t
            out += d
    except ConnectionResetError: return out, "reset", time.time() - t
    except OSError: return out, "nothing", time.time() - t
    finally: c.close()
def test_client_closes_first():
    old = held()
    for i in range(12): req("GET", "/api/status"); post("/file_list", {"directory": "/"}); req("HEAD", "/api/status"); req("PUT", "/api/file?path=/tw.bin", b"x" * 300000); req("DELETE", "/api/file?path=/tw.bin"); req("GET", "/no"); req("GET", "/script_choose.html"); post("/spawn", b"y" * 400000)
    check(until(lambda: tell("open") == "0"), "all closed: " + tell("open")); check(not held() - old, "%d connections hold the port after ordinary requests" % len(held() - old))
def test_client_that_does_not_close():
    old = held(); c = connect(); c.sendall(head("GET", "/api/status", {}, None)); out, how, t = rest(c, 6); check(Reply(out).j.get("running") is False and how == "reset" and 1.5 < t < 3.5 and not held() - old, "reset after two seconds: %s after %.1f s" % (how, t))
    c = connect(); c.sendall(head("GET", "/api/status", {"Connection": "close"}, None)); out, how, t = rest(c, 6); check(Reply(out).status == 200 and how == "end" and 0.05 < t < 1, "one that asked for the end gets it in order: %s after %.1f s" % (how, t))
    c = connect(); c.sendall(b"GET /api/status HTTP/1.0\r\n\r\n"); out, how, t = rest(c, 6); check(Reply(out).status == 200 and how == "end" and t < 1, "HTTP/1.0 is told at once: %s after %.1f s" % (how, t))
def test_slow_reader_gets_everything():
    """The answer is with the kernel long before a slow client has it: the reset for clients that do not close must not cut it off."""
    data = os.urandom(6 << 20); write("slow.bin", data); old = held()
    c = socket.socket(); c.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 8192); c.settimeout(20); c.connect(("127.0.0.1", PORT))
    c.sendall(head("GET", "/download_file?filename=/slow.bin", {}, None)); out, how = b"", "end"
    try:
        while len(out) < len(data) + 2000:
            d = c.recv(65536)
            if not d: break
            out += d; time.sleep(0.04)
    except ConnectionResetError: how = "reset"
    except OSError: how = "nothing"
    c.close(); body = out.split(b"\r\n\r\n", 1)[-1]
    check(body == data, "a slow reader gets the whole file: %d of %d bytes, %s" % (len(body), len(data), how))
    check(until(lambda: not held() - old), "and nothing holds the port afterwards"); os.remove(os.path.join(home, "slow.bin"))
def test_dropped_connections():
    tell("set webOpenLan 1"); old = held(); t = post("/api/login", {"password": ""}, Content_Type="application/json").j.get("token"); s = stream({"Authorization": "Bearer %s" % t}); s.recv(100); idle = connect(); idle.sendall(b"GET /half"); time.sleep(0.1)
    post("/api/logout", Authorization="Bearer %s" % t); out, how, sec = rest(s, 6); check(how == "reset", "signing out drops the log: %s" % how)
    s = stream(); s.recv(100); tell("quit"); a, b = rest(s, 3)[1], rest(idle, 3)[1]; check(a == b == "reset" and not held() - old, "the end of the application: %s, %s, %d hold the port" % (a, b, len(held() - old)))
    tell("start"); check(until(lambda: tell("state").startswith("true")), "opens again: " + tell("state"))
def test_port_of_the_last_run():
    tell("stop"); calls(); tell("busy 3500"); t = time.time(); tell("start"); check(until(lambda: tell("reopening") == "true") and tell("state").endswith(" -"), "waits without an error: " + tell("state"))
    check(until(lambda: tell("state").startswith("true"), 8) and time.time() - t < 6.5 and tell("reopening") == "false", "open %.1f s after a port that was held for 3.5 s" % (time.time() - t)); n = calls().count("refused"); check(2 <= n <= 4, "asked %d times" % n)
    tell("stop"); tell("busy 60000"); tell("start"); until(lambda: tell("reopening") == "true"); tell("stop"); time.sleep(2); check(tell("reopening") == "false" and tell("state").startswith("false false false"), "turning it off ends the waiting: " + tell("state")); tell("busy 0"); tell("start"); until(lambda: tell("state").startswith("true"))
def test_restart():
    calls(); tell("break"); check(until(lambda: not tell("state").startswith("true")), "port is lost"); check(until(lambda: tell("state").startswith("true"), 4) and post("/is_running").status == 200, "comes back after the port was lost: " + tell("state"))
    c = calls(); check("keep off" not in c, "stays awake meanwhile: %s" % c)
    # the two commands that end the connections answer first (https://xxtouch.app/docs/OpenAPI/); after /restart the same token goes on, after /close_remote_access nobody listens until the owner opens it again
    s = stream(); s.recv(100); r = post("/restart"); check(r.status == 200 and r.j.get("code") == 0, "/restart answers first: %r" % r.body[:120]); check(rest(s, 6)[1] == "reset", "/restart ends the open connections"); check(until(lambda: tell("state").startswith("true"), 6) and until(lambda: post("/is_running").status == 200, 4), "open again after /restart: " + tell("state"))
    r = post("/close_remote_access"); check(r.status == 200 and r.j.get("code") == 0, "/close_remote_access answers first: %r" % r.body[:120]); check(until(lambda: tell("state").startswith("false"), 4), "closed: " + tell("state"))
    try: connect().close(); refused = False
    except OSError: refused = True
    check(refused, "nobody listens after /close_remote_access"); tell("start"); check(until(lambda: tell("state").startswith("true"), 6) and post("/is_running").status == 200, "the owner opens it again: " + tell("state"))
# --- the documented commands (https://xxtouch.app/docs/OpenAPI/ and answers of the original)
def is_(path, body, code, data=None, **more):
    r = post(path, body); ok = r.status == 200 and r.j.get("code") == code and isinstance(r.j.get("message", ""), str) and (data is None or r.j.get("data") == data) and all(r.j.get(k) == v for k, v in more.items())
    if not ok: check(False, "%s %s -> %r, wanted code %s %s" % (path, str(body)[:60], r.body[:160], code, data if data is not None else more or ""))
    return r.j
def is_running(): return post("/is_running").j.get("code")
def test_file_commands():
    write("d/a.lua", "return 1"); write("d/b.txt", "bb"); os.makedirs(home + "/d/sub", exist_ok=True)
    l = is_("/file_list", {"directory": "/d"}, 0)["data"]["list"]; keys = "access blksize blocks change dev gid ino mode modification name nlink permissions rdev size uid".split()
    check([e["name"] for e in l] == [".", "..", "a.lua", "b.txt", "sub"] and sorted(l[2]) == sorted(keys), "list and its keys: %s" % sorted(l[2]))
    check(l[2]["mode"] == "file" and l[2]["size"] == 8 and l[4]["mode"] == "directory" and len(l[2]["permissions"]) == 9 and isinstance(l[2]["modification"], int), "attributes: %s" % l[2])
    is_("/file_list", {"directory": "/does_not_exist"}, 6); is_("/file_list", {}, 8); check("d" in [e["name"] for e in is_("/file_list", b"", 0)["data"]["list"]], "empty body: the root folder")
    is_("/read_file", {"filename": "/d/b.txt"}, 0, "YmI="); is_("/read_file", {"filename": "/d/none"}, 4); is_("/read_file", {}, 8); is_("/read_file", {"filename": "/d"}, 4); is_("/read_file", {"filename": "../x"}, 8)
    is_("/write_file", {"filename": "d/c.txt", "data": "Y2M="}, 0); check(read("d/c.txt") == b"cc", "written"); is_("/write_file", {"filename": "none/c.txt", "data": "Y2M="}, 4); is_("/write_file", {"filename": "d/sub", "data": ""}, 4); is_("/write_file", {"filename": "d/c.txt"}, 8)
    is_("/mkdir", {"directory": "d/new/deep"}, 1, detail="No such file or directory"); is_("/mkdir", {"directory": "d/new"}, 0); is_("/mkdir", {"directory": "d/new/"}, 1, detail="File exists"); is_("/mkdir", {"directory": "/d/new/deep/"}, 0); is_("/mkdir", {}, 8); is_("/mkdir", {"directory": "d/a.lua/x"}, 1, detail="Not a directory")
    for b in ("Y2M", "Y2\nM=", "***", "Y2_-", "Y2M===", "===="): is_("/write_file", {"filename": "d/c.txt", "data": b}, 2, message="Content encoding incorrect")
    check(read("d/c.txt") == b"cc", "text that is no base64 leaves the file alone: %r" % read("d/c.txt")); is_("/write_file", {"filename": "d/e.txt", "data": ""}, 0); is_("/write_file", {"filename": "none/c.txt", "data": "Y2M="}, 4, detail=home + "/none/c.txt"); is_("/file_list", {"directory": 7}, 6)
    is_("/rename_file", {"filename": "d/none", "newfilename": "d/x"}, 4); is_("/rename_file", {"filename": "d/a.lua", "newfilename": "d/b.txt"}, 11, message="File or directory is already existing"); is_("/rename_file", {"filename": "d/a.lua", "newfilename": "d/none/z"}, 1, detail="No such file or directory"); is_("/rename_file", {"filename": "d/a.lua"}, 8); is_("/rename_file", {"filename": "d/a.lua", "newfilename": "d/z.lua"}, 0)
    check(read("d/z.lua") == b"return 1" and read("d/a.lua") is None, "renamed"); is_("/rename_file", {"filename": "d", "newfilename": "d/sub/d"}, 1)
    is_("/remove_file", {"filename": "d/none"}, 4); is_("/remove_file", {}, 8); write("1", "one"); is_("/remove_file", {"filename": True}, 8); check(read("1") == b"one", "true is no name"); is_("/remove_file", {"filename": 1}, 0); is_("/remove_file", {"filename": "d/new"}, 1, detail=home + "/d/new: Directory not empty"); is_("/remove_file", {"filename": "d/sub"}, 0); is_("/remove_file", {"filename": "d/z.lua"}, 0); is_("/rmdir", {}, 8); is_("/rmdir", {"directory": "d/none"}, 0); write("d/plain", "x"); is_("/rmdir", {"directory": "d/plain"}, 0); check(read("d/plain") is None, "rmdir takes a file too")
    os.symlink("nowhere", home + "/d/dead"); is_("/remove_file", {"filename": "d/dead"}, 0); check(not os.path.lexists(home + "/d/dead"), "dead link can be removed"); is_("/rmdir", {"directory": "d/new"}, 0); check(not os.path.exists(home + "/d/new") and read("d/b.txt") == b"bb", "folder with contents, nothing else")
def test_raw_files():
    write("r/t.bin", b"\0\1"); r = req("GET", "/read_file?filename=r/t.bin"); check(r.status == 200 and r.body == b"\0\1", "raw read")
    r = req("GET", "/read_file?filename=r/none"); check(r.status == 404 and b"HTTP Error 404: File not found" in r.body and r.h["content-type"].startswith("text/html"), "raw read, missing: %r" % r.body); r = req("GET", "/read_file?filename=r"); check(r.status == 415 and b"HTTP Error 415: File is a directory" in r.body, "raw read, folder: %r" % r.body)
    r = req("GET", "/download_file?filename=r/none"); check(r.status == 404 and b"HTTP Error 404: File not found" in r.body, "download, missing"); check(req("GET", "/download_file?filename=r").status == 415, "download, a folder"); r = req("GET", "/download_file"); check(r.status == 400 and r.j == {"code": 8, "message": "Argument error"}, "download, nothing named: %r" % r.body);
    # any method, the sentences of the original (24 Dec 2026), ours for a browser that asks for Vietnamese; a foreign page gets nothing
    for m in ("GET", "POST", "PUT"): r = req(m, "/is_running"); check(r.status == 200 and r.j == {"code": 0, "message": "Operation succeeded", "pid": srv.pid}, "%s /is_running: %r" % (m, r.body))
    # keys the newest original answers with (asked of 1.3.8-20261225 on 25 Dec 2026): "pid" of the process that runs scripts, idle or running; the lock state and the other ports in /deviceinfo; the lock state in /api/app/state
    d = req("GET", "/deviceinfo").j.get("data", {}); s = req("GET", "/api/app/state").j.get("system", {}); check(type(d.get("is_locked")) is bool and s.get("is_locked") is d.get("is_locked"), "lock state: %r %r" % (d.get("is_locked"), s.get("is_locked")))
    check((d.get("port"), d.get("udp_port"), d.get("webdav_port"), d.get("log_port")) == (PORT, 46953, 46981, 46982), "ports of the services: %r" % ([d.get(k) for k in ("port", "udp_port", "webdav_port", "log_port")],))
    for u in ("/deviceinfo", "/get_selected_script_file", "/get_user_conf", "/get_record_conf", "/device_front_orien"): r = req("GET", u); check(r.status == 200 and r.j.get("code") == 0 and "data" in r.j, "GET %s: %r" % (u, r.body[:80]))
    check(req("GET", "/is_running", Accept_Language="vi-VN,vi;q=0.9").j.get("message") != "Operation succeeded", "Vietnamese for a browser"); check(post("/file_list", "{}").j == {"code": 8, "message": "Argument error"}, "argument error"); check(post("/check_syntax", "return 1").j.get("message") == "Syntax detection passed", "syntax")
    r = post("/read_file", {"filename": "r/none"}); check(r.j.get("code") == 4 and r.j.get("message") == "File cannot be read" and r.j.get("detail", {}).get("filename", "").endswith("/r/none"), "read_file, missing: %r" % r.body)
    check(req("GET", "/is_running", Sec_Fetch_Site="cross-site").status == 401 and req("GET", "/recycle", Referer="http://evil.example/x").status == 401 and req("GET", "/is_running", Sec_Fetch_Site="same-origin").status == 200, "a picture in a foreign page steers nothing"); check("attachment" in req("GET", "/download_file?filename=r/t.bin").h.get("content-disposition", ""), "download")
    r = req("PUT", "/write_file?filename=r/new/x", b"x"); check(r.status == 204 and read("r/new/x") == b"x", "raw write makes the folder: " + r.reason); r = req("PUT", "/write_file", b"x"); check(r.status == 400, "raw write, no name: " + r.reason)
    r = req("PUT", "/write_file?filename=r/t.bin/x", b"x"); check(r.status == 404 and b"HTTP Error 404: invalid path" in r.body and read("r/t.bin") == b"\0\1", "raw write under a file: %s %r" % (r.reason, r.body)); r = req("PUT", "/write_file?filename=r", b"x"); check(r.status == 404 and os.path.isdir(home + "/r"), "raw write onto a folder: " + r.reason)
    write("r/tệp \"1.lua", "12"); r = req("GET", "/read_file?filename=r/t%E1%BB%87p%20%221.lua"); check(r.h.get("content-disposition") == "attachment; filename=\"t?p ?1.lua\"; filename*=UTF-8''t%E1%BB%87p%20%221.lua" and r.h.get("content-type") == "text/lua", "name and type: %s" % r.h)
    for m in ("POST", "PUT", "DELETE"): check(req(m, "/download_file?filename=r/t.bin", b"").body == b"\0\1" and read("r/t.bin") is not None, "download with " + m); check(req(m, "/read_file?filename=r/t.bin", b"").j == {"code": 8, "message": "Argument error"}, "read_file with " + m)
    check(req("GET", "/read_file").j == {"code": 8, "message": "Argument error"}, "read_file, nothing named"); tag = req("GET", "/read_file?filename=r/t.bin").h["etag"]; check(req("GET", "/read_file?filename=r/t.bin", If_None_Match=tag).status == 304 and req("GET", "/read_file?filename=r/t.bin", If_None_Match="*").status == 304 and req("GET", "/read_file?filename=r/t.bin", If_None_Match='"x"').status == 200, "a copy that is still good")
    r = req("GET", "/"); check(r.status == 200 and b"url=/script_choose.html" in r.body and req("POST", "/index.html", b"").status == 200, "front page"); check(req("GET", "/is%5Frunning").j.get("code") == 0 and req("POST", "/snapshot", b"").body.startswith(b"PNG"), "address written in another way, picture with POST")
    # what the console page needs for a dropped folder, the clipboard card and the address of the encryption page (0.41)
    r = req("GET", "/encript.html"); check(r.status == 200 and b"P.encript" in r.body and r.h.get("content-type", "").startswith("text/html") and post("/encript", b"x").status == 400, "encript.html is a page, POST /encript still the command: %s" % r.reason)
    a = post("/mkdir", {"directory": "/lua/scripts/dropped"}).j.get("code"); b = post("/mkdir", {"directory": "/lua/scripts/dropped/in"}).j.get("code"); c = post("/mkdir", {"directory": "/lua/scripts/dropped"}).status; r = req("PUT", "/api/file?path=%2Flua%2Fscripts%2Fdropped%2Fin%2Fa.lua", b"print(1)")
    check(a == 0 and b == 0 and c == 200 and r.status < 300 and read("lua/scripts/dropped/in/a.lua") == b"print(1)", "folders of an upload, one level after the other, and the file below: %s %s %s %s" % (a, b, c, r.reason))
    w = post("/api/pasteboard/write", {"uti": "public.plain-text", "data": "from the page"}, Content_Type="application/json"); r = req("GET", "/api/pasteboard/read"); check(w.status == 204 and r.status == 200 and r.body == b"from the page" and r.h.get("content-type", "").startswith("text/"), "clipboard text there and back: %s %s %r" % (w.reason, r.reason, r.body[:40]))
def test_rest_routes():
    """/api/*, answers of the original (24 Dec 2026)."""
    r = [req("PUT", "/api/file?directory&path=" + p, b"").status for p in ("rest", "rest", "rest/a/b")]; check(r == [204] * 3 and os.path.isdir(home + "/rest/a/b"), "folders: %s" % r)
    check(req("PUT", "/api/file?path=rest/x/t%E1%BB%87p.lua", b"return 12").status == 204, "file into a new folder"); r = req("GET", "/api/file?path=rest/x/t%E1%BB%87p.lua&md5"); check(r.body == b"return 12" and r.h.get("content-type") == "text/lua" and r.h.get("content-disposition") == "attachment; filename=\"t?p.lua\"; filename*=UTF-8''t%E1%BB%87p.lua" and r.h.get("content-md5"), "file: %s" % r.h)
    for m, u in (("GET", "rest/none"), ("DELETE", "rest/none"), ("DELETE", ""), ("PUT", "rest")): r = req(m, "/api/file?path=" + u, b"x"); check(r.status == 404 and b"HTTP Error 404: invalid path" in r.body and r.h["content-type"].startswith("text/html"), "%s %s: %s %r" % (m, u, r.reason, r.body[:80]))
    r = req("POST", "/api/file?path=rest", b""); check(r.status == 400 and r.j == {"code": 400, "message": "/api/file: operation failed: method POST not allowed"}, "wrong method: %s %r" % (r.reason, r.body)); check(req("GET", "/api/file/copy").status == 405, "wrong method elsewhere")
    write("rest/1", "1"); check(post("/api/file/copy", {"from": "rest/1", "to": "rest/2"}).status == 204, "copy"); r = post("/api/file/move", {"from": "rest/1", "to": "rest/2"}); check(r.status == 400 and r.j.get("message") == "Target exists", "move onto a file: %r" % r.body)
    check([post("/api/script/" + x, b"").status for x in ("pause", "resume")] == [204, 204], "pause without a script")
    write("log/sys.log", "2026-12-24 10:00:00  one\n2026-12-24 10:00:01  hai\r\n"); r = req("GET", "/api/system/log?last=2"); check(r.body.decode() == "2026-12-24 10:00:00  one\r\n2026-12-24 10:00:01  hai" and r.h["content-type"].startswith("text/html"), "log of the file: %r" % r.body); check(req("GET", "/api/system/log").body == b"2026-12-24 10:00:01  hai", "its last line")
    d = req("GET", "/api/app/state").j; check(d["system"]["log"] == "2026-12-24 10:00:01  hai" and d["app"]["license"].startswith("2099-01-01"), "state: %s" % d); check(req("DELETE", "/api/system/log").status == 204 and read("log/sys.log") is None and req("GET", "/api/system/log").body == b"", "log cleared"); tell("log shown"); check(req("GET", "/api/system/log").body == b"shown", "without the file: what the application shows")
    check(req("GET", "/api/file/?path=rest/1").j == {"code": 404, "message": "page not found."}, "sum without a name")
def test_scripts():
    write("lua/scripts/ok.lua", "loop"); write("lua/scripts/bad.lua", "syntax error"); write("lua/scripts/p.xpp/main.lua", "loop"); write("elsewhere.lua", "loop here")
    is_("/check_syntax", "return 1", 0); j = is_("/check_syntax", "syntax error", 2); check(j.get("detail") == "1: syntax error" and j["message"] == j["detail"], "syntax error: %s" % j)
    is_("/launch_script_file", {"filename": "none.lua"}, 4); is_("/select_script_file", {"filename": "none.lua"}, 4); is_("/select_script_file", {}, 8)
    is_("/select_script_file", {"filename": "ok.lua"}, 0); is_("/get_selected_script_file", b"", 0, {"filename": "ok.lua"}); is_("/launch_script_file", {"filename": "bad.lua"}, 2)
    calls(); is_("/launch_script_file", {"filename": "elsewhere.lua"}, 0); check("run elsewhere.lua loop here args=- debug=-" in calls(), "the named script runs, not the chosen one"); post("/recycle"); until(lambda: is_running() == 0)
    # a file of the home folder and one of lua/scripts with the same name: the path of the chosen one ("reported", own pages) means that one and no other; the plain name the one in lua/scripts, as always
    def ran(body, code=0): calls(); r = is_("/launch_script_file", body, code); l = [x for x in calls() if x.startswith("run ")]; post("/recycle"); until(lambda: is_running() == 0); return l, r
    def chosen(name): is_("/select_script_file", {"filename": name}, 0); return {"path": "", **post("/get_selected_script_file", {"path": True}).j["data"]}
    write("ok.lua", "loop at home"); inner, outer = chosen("ok.lua"), chosen(os.path.join(os.path.realpath(home), "ok.lua")); check(inner["filename"] == outer["filename"] == "ok.lua" and inner["path"].endswith("/lua/scripts/ok.lua") and outer["path"].endswith("/ok.lua") and inner["path"] != outer["path"], "paths: %s %s" % (inner, outer)); is_("/get_selected_script_file", b"", 0, {"filename": "ok.lua"})
    HOME_RAN, INNER_RAN = ["run ok.lua loop at home args=- debug=-"], ["run ok.lua loop args=- debug=-"]
    for body, want in (({"filename": outer["path"]}, HOME_RAN), ({"filename": outer["path"], "reported": True}, HOME_RAN), ({}, HOME_RAN), ({"filename": "ok.lua"}, INNER_RAN)): l, _ = ran(body); check(l == want, "%s ran %s" % (body, l))
    for now, old in (("bad.lua", outer), ("bad.lua", inner), ("ok.lua", outer), (outer["path"], inner)):
        chosen(now)
        for stale in (old["path"], "ok.lua", "", None): l, r = ran({"filename": stale, "reported": True}, 1); check(l == [] and r.get("detail") == "selection changed", "%s is chosen, %s was shown: ran %s %s" % (now, stale, l, r))
    chosen("ok.lua"); l, _ = ran({"filename": inner["path"], "reported": True}); check(l == INNER_RAN, "chosen again: %s" % l); is_("/launch_script_file", {"filename": "elsewhere.lua"}, 0); is_("/get_selected_script_file", b"", 0, {"filename": "ok.lua"})
    d = is_("/is_running", b"", 3); check(d.get("data") == {"runtime_error": "", "is_script_paused": False} and d.get("pid") == srv.pid, "state of a running script: %s" % d); is_("/launch_script_file", b"", 3); is_("/spawn", "loop", 3); is_("/launch_script_file", {"filename": "none.lua"}, 3); is_("/pause_script", b"", 0); is_("/pause_script", b"", 0); is_("/resume_script", b"", 0); is_("/stop_script", b"", 0); check(until(lambda: is_running() == 0), "stops"); check("data" not in is_("/is_running", b"", 0), "a script that was stopped has no error"); is_("/pause_script", b"", 0); is_("/resume_script", b"", 0)
    calls(); is_("/launch_script_file", b"", 0); check("run ok.lua loop args=- debug=-" in calls(), "chosen script"); post("/recycle"); until(lambda: is_running() == 0)
    is_("/spawn", "short fails", 0); until(lambda: is_running() == 0); d = is_("/is_running", b"", 0); check(d.get("data", {}).get("runtime_error") == "1: boom", "error of the last script: %s" % d); post("/recycle"); check("data" not in is_("/is_running", b"", 0), "/recycle clears it")
    is_("/spawn", "short", 0); until(lambda: is_running() == 0); check("data" not in is_("/is_running", b"", 0), "no error, no data")
    is_("/select_script_file", {"filename": "p.xpp"}, 0); is_("/get_selected_script_file", b"", 0, {"filename": "p.xpp"})
    is_("/spawn", b"", 0); post("/stop_script"); until(lambda: is_running() == 0); is_("/spawn", "short", 0, message="Script launching"); until(lambda: is_running() == 0); check(req("GET", "/spawn").j.get("code") == 8, "no script at all")
    calls(); is_("/check_syntax", "\ufeff#!/bin/lua\nshort", 0); is_("/check_syntax", b"--" + b"x" * 3000000 + b"\nsyntax error", 2); is_("/spawn", b"\xff\0", 0); post("/stop_script"); until(lambda: is_running() == 0); c = [x for x in calls() if x.startswith("run")]; check(c and "io.open" in c[0], "bytes that are no text are left to the engine: %s" % c)
    is_("/spawn", b"short " + b"-" * 3000000, 0); until(lambda: is_running() == 0); is_("/spawn", b"\x1bXXT", 1); r = post("/spawn", "short", spawn_args="words"); check(r.j.get("code") == 0 and is_("/proc_get", {"key": "spawn_args"}, 0)["value"] == "words", "spawn_args may be any text"); until(lambda: is_running() == 0)
    write("lua/scripts/long.lua", b"--" + b"x" * 300000 + b"\nsyntax error"); is_("/launch_script_file", {"filename": "long.lua"}, 2); is_("/spawn", "syntax error", 2); check(tell("engine") == "false false", "a script with a syntax error does not start"); calls(); r = post("/spawn", "loop", spawn_args='{"a": 1}'); check(r.j.get("code") == 0 and any('args={"a": 1}' in c for c in calls()), "spawn_args"); is_("/proc_get", {"key": "spawn_args"}, 0, value='{"a": 1}'); post("/stop_script"); until(lambda: is_running() == 0)
    calls(); r = post("/api/script/ok.lua/debug?debug_port=9000"); check(r.status == 204 and "run ok.lua loop args=- debug=127.0.0.1:9000" in calls(), "the debugger is called back by its address alone: %s" % r.reason)
def test_proc():
    is_("/proc_put", {"key": "k1", "value": "1"}, 0, key="k1", old_value="", value="1"); is_("/proc_put", {"key": "k1", "value": "2"}, 0, old_value="1"); is_("/proc_get", {"key": "k1"}, 0, value="2"); is_("/proc_get", {"key": "none"}, 0, message="operation completed", key="none", value=""); is_("/proc_get", {}, 1, message="Operation failed"); is_("/proc_put", {"key": "k1", "value": 5}, 1); is_("/proc_get", {"key": "k1"}, 0, value="2")
    is_("/proc_queue_push", {"key": "q", "value": "a"}, 0, size=1); is_("/proc_queue_push", {"key": "q", "value": "b"}, 0, size=2); is_("/proc_queue_pop", {"key": "q"}, 0, value="a"); is_("/proc_queue_clear", {"key": "q"}, 0, values=["b"]); is_("/proc_queue_pop", {"key": "q"}, 0, value="")
def test_device_commands():
    d = is_("/deviceinfo", b"", 0)["data"]; want = "height wifimac remote_addr boardconfig tsversion deviceid battery_level ipaddr front_orien regulatory_model devname port zeversion is_paused devsn battery_state is_running btmac expireDate devmac width marketing_name pkgtype nowDate licenceName model devtype sysversion ndid chipid wifi_ip ecid bonjour_webserver_url sysvertion buildid bonjour_name zevertion webserver_url ethernetmac".split()
    check(not set(want) - set(d), "deviceinfo lacks %s" % sorted(set(want) - set(d))); check(d["port"] == PORT and d["devmac"] == "WifiAddress-value" and d["is_running"] is False and re.fullmatch(r"127\.0\.0\.1:\d+", d["remote_addr"]) and d["bonjour_name"] == "Mock phone" and d["expireDate"] == 4070908800, "deviceinfo values: %s" % d)
    a = is_("/applist", {"no_icon": True}, 0)["data"]; check([x["bid"] for x in a] == ["com.demo", "com.apple.x"] and "icon" not in a[0] and a[0]["type"] == "User" and a[0]["name"] == "Demo en" and a[1]["name"] == "com.apple.x" and req("GET", "/applist").j.get("code") == 0 and {"name", "bundle_path", "data_path", "version"} <= set(a[0]), "applist: %s" % a)
    check(is_("/applist", b"", 0)["data"][0].get("icon") == "iVBORw==", "icons unless they are not wanted"); is_("/device_front_orien", b"", 0, {"orien": 1})
    v = is_("/get_volume_action_conf", b"", 0)["data"]; check({k: v[k] for k in v if "volume" in k} == dict(click_volume_up="0", click_volume_down="0", hold_volume_up="2", hold_volume_down="2") and v["activator_installed"] is False, "volume actions are text: %s" % v)
    is_("/set_hold_volume_up_action", "1", 0); is_("/set_volume_action_conf", {"click_volume_down": "2"}, 0); v = is_("/get_volume_action_conf", b"", 0)["data"]; check(v["hold_volume_up"] == "1" and v["click_volume_down"] == "2", "volume actions are set: %s" % v); is_("/set_click_volume_up_action", "7", 8)
    c = is_("/get_user_conf", b"", 0)["data"]; check({"no_idle", "script_end_hint", "record_volume", "startup_run", "device_control_toggle", "no_paste_alert_16"} <= set(c), "user_conf: %s" % sorted(c)); c["no_idle"] = True; is_("/set_user_conf", c, 0); check(is_("/get_user_conf", b"", 0)["data"]["no_idle"] is True, "what was read can be sent back"); is_("/set_user_conf", {"no_idle": 1}, 8)
    write("lua/scripts/boot.lua", "x"); is_("/select_startup_script_file", {"filename": "boot.lua"}, 0); is_("/select_startup_script_file", {"filename": "none"}, 4); is_("/set_startup_run_on", b"", 0); check(is_("/get_startup_conf", b"", 0)["data"] == {"startup_run": True, "startup_script": "lua/scripts/boot.lua"}, "start-up script"); is_("/set_startup_run_off", b"", 0)
    is_("/get_record_conf", b"", 0, {"record_volume_up": False, "record_volume_down": False, "record_legacy_format": False}); is_("/set_record_volume_up_on", b"", 0); check(is_("/get_record_conf", b"", 0)["data"]["record_volume_up"] is True, "record volume +"); is_("/set_record_volume_up_off", b"", 0); is_("/start_record", b"", 0); check(is_("/record_state", b"", 0)["data"]["recording"] is True, "it records"); check(is_("/stop_record", b"", 0)["data"]["path"] == "/lua/scripts/rec_1.lua", "the recording"); is_("/stop_record", b"", 1); is_("/set_no_nosim_alert_on", b"", 1); is_("/set_no_low_power_alert_off", b"", 0)
    calls(); is_("/set_device_name", {"name": "Ann"}, 0); is_("/set_device_name", {}, 8); is_("/set_brightness", {"level": 0.5}, 0); is_("/set_brightness", {"level": 2}, 8); is_("/set_volume", {"level": 0.25}, 0); is_("/clear_app_data", {}, 8)
    before = calls(); is_("/clear_app_data", {"bid": "com.demo"}, 0); check(calls() == ["host sys_clear com.demo"], "the data of the application named, once"); is_("/set_click_volume_up_action", "1", 0); check(is_("/get_volume_action_conf", b"", 0)["data"]["click_volume_up"] == "1", "volume + is set"); is_("/set_click_volume_up_action", "0", 0)
    check(before == ["name Ann", "brightness 0.5", 'network volume {"value":0.25}'], "commands reach the device"); is_("/unlock_screen", b"", 0); is_("/lock_screen", b"", 0); check(calls() == ["wake", "key HOMEBUTTON 1", "key HOMEBUTTON 0", "key LOCK 1", "key LOCK 0"], "lock and unlock")
    d = is_("/device_auth_info", b"", 0)["data"]; check({"nowDate", "expireDate", "licenceName"} <= set(d) and d["expireDate"] > d["nowDate"], "licence dates"); d = is_("/is_remote_access_opened", b"", 0)["data"]; check(d["opened"] is True and d["webserver_url"].endswith(":%d/" % PORT), "address: %s" % d); is_("/open_remote_access", b"", 0)
    calls(); is_("/respring", b"", 0); is_("/reboot2", b"", 0); is_("/halt", b"", 0); check(calls() == ["respring", "reboot", "halt"], "the three commands reach the device once each, in this order")
    is_("/uicache", b"", 0); is_("/clear_all", b"", 0); is_("/set_click_volume_down_action", "1", 0); is_("/set_hold_volume_down_action", "0", 0); v = is_("/get_volume_action_conf", b"", 0)["data"]; check(v["click_volume_down"] == "1" and v["hold_volume_down"] == "0", "volume - actions are set: %s" % v); is_("/set_click_volume_down_action", "x", 8); is_("/set_hold_volume_down_action", b"", 8)
    is_("/set_record_volume_down_on", b"", 0); check(is_("/get_record_conf", b"", 0)["data"]["record_volume_down"] is True, "record volume -"); is_("/set_record_volume_down_off", b"", 0); check(is_("/get_record_conf", b"", 0)["data"]["record_volume_down"] is False, "record volume - off")
    for name in ("nosim_alert", "low_power_alert", "need_pushid_alert"): is_("/set_no_%s_off" % name, b"", 0); is_("/set_no_%s_on" % name, b"", 1)
    is_("/set_no_nosim_alert_off", b"", 0); is_("/set_no_low_power_alert_on", b"", 1); is_("/set_no_need_pushid_alert_off", b"", 0); is_("/set_no_need_pushid_alert_on", b"", 1); is_("/encript_file", {"filename": "boot.lua"}, 1); is_("/update_deb", b"x", 1)
    r = req("GET", "/download_encript"); check(r.status == 400 and r.j.get("code") == 2, "no encrypted file to fetch")
    r = post("/encript", "return 1"); check(r.status == 400 and r.j.get("code") == 2, "encrypting is refused, not pretended"); is_("/api/check-xxt", {"filename": "x"}, 4)
def test_snapshot():
    def shot(q): r = req("GET", "/snapshot" + q); return r.h.get("content-type"), r.body.decode()
    check(shot("") == ("image/png", "PNG 8x16"), "whole screen"); s = shot("?ext=png&zoom=0.4"); check(s == ("image/png", "PNG (4x7<~8x16)~4x7"), "smaller, with alpha: %s" % (s,))
    s = shot("?ext=jpg&compress=0.6&zoom=0.4"); check(s[0] == "image/jpeg" and s[1].startswith("LIVE 0.6 4x7 1\0"), "live view: %r" % s[1][:40])
    check(shot("?ext=png&compress=0.5")[0] == "image/jpeg" and shot("?ext=png&compress=1")[0] == "image/png", "compress below 1 is jpg"); s = shot("?ext=png&zoom=2&left=0&top=0&right=5&bottom=2"); check(s == ("image/png", "PNG (12x6<~6x3)~12x6"), "region, enlarged: %s" % (s,))
    s = shot("?orient=3&left=2&top=0&right=99&bottom=99"); check(shot("?orient=1")[1] == "PNG ~16x8" and s[1] == "PNG ~6x16" and shot("?orient=9&zoom=x&left=-4")[1] == "PNG 8x16", "turned, cut at the edge, nonsense: %s" % (s,))
    for q in ("?right=5&bottom=5", "?left=5&top=5&right=1&bottom=1", "?left=-1&top=0&right=5&bottom=5", "?left=90&top=90&right=99&bottom=99", "?left=1&top=1"): check(shot(q)[1] == "PNG 8x16", "no region: the whole screen " + q)
    check(shot("?ext=jpg")[1].startswith("LIVE 1.0 8x16") and shot("?ext=jpg&compress=x")[1].startswith("LIVE 0.0"), "best quality unless something else is asked for: %s" % shot("?ext=jpg")[1][:20])
def test_live_view():
    def look(z): return req("GET", "/snapshot?ext=jpg&compress=0.6&zoom=%s&t=%f" % (z, time.time())).body[:20].split(b"\0")[0].decode()
    tell("screen 5"); calls(); first = look(0.5); check(first == "LIVE 0.6 4x8 5", first); [look(0.5) for _ in range(5)]; check(calls().count("encode") == 1, "a screen that shows the same is not encoded again")
    check(look(0.25) == "LIVE 0.6 2x4 5" and look(0.5) == first and calls().count("encode") == 1, "each size has its own"); tell("screen 6"); check(look(0.5).endswith("6") and look(0.25).endswith("6"), "a change is seen at once")
    t = time.time(); [look(0.5) for _ in range(12)]; quick = time.time() - t; t = time.time(); [look(0.5) for _ in range(4)]; slow = (time.time() - t) / 4; check(quick / 12 < 0.12 and slow > 0.15, "a screen that stands still is looked at less often: %.2f s, then %.2f s each" % (quick / 12, slow))
    is_("/press", {"key": "HOMEBUTTON"}, 0); t = time.time(); look(0.5); check(time.time() - t < 0.14, "a key wakes it: %.2f s" % (time.time() - t)); tell("screen 1"); check(look(0.5).endswith("1"), "and shows it"); calls()
def test_touch():
    calls(); is_("/touch", {"phase": "down", "x": 10, "y": 20.5}, 0); is_("/touch", {"phase": "move", "x": 11, "y": 21}, 0); is_("/touch", {"phase": "up", "x": 12, "y": 22}, 0); check(calls() == ["touch 0 9 10 20.5", "touch 1 9 11 21", "touch 2 9 12 22"], "touch"); is_("/touch", {"phase": "down"}, 8)
    tell("holdlimit 300"); is_("/touch", {"phase": "down", "x": 5, "y": 6}, 0); is_("/touch", {"phase": "move", "x": 7, "y": 8}, 0); check(until(lambda: "touch 2 9 7 8" in calls(), 2), "a finger whose page is gone is lifted"); is_("/touch", {"phase": "up", "x": 7, "y": 8}, 0); check(calls() == [], "late up")
    tell("holdlimit 30000"); is_("/touch", {"phase": "down", "x": 1, "y": 1}, 0); is_("/touch", {"phase": "down", "x": 2, "y": 2}, 0); check(calls() == ["touch 0 9 1 1", "touch 2 9 1 1", "touch 0 9 2 2"], "lost up"); is_("/touch", {"phase": "up", "x": 2, "y": 2}, 0)
    calls(); is_("/press", {"key": "HOMEBUTTON"}, 0); is_("/press", {"key": "NOPE"}, 8); check(calls() == ["key HOMEBUTTON 1", "key HOMEBUTTON 0"], "key")
def test_languages():
    # the texts of a language are a file of their own, readable like the pages themselves (before the session of the page exists)
    tell("password admin right"); tell("set webOpenLan 0"); r = req("GET", "/moc_lang/ja.js"); check(r.status == 200 and r.body.startswith(b'window.MOC_T={"c":{') and r.body.rstrip().endswith(b"}};") and "javascript" in r.h.get("content-type", ""), "table of a language: %s %r" % (r.status, r.body[:30]))
    check(json.loads(r.body.decode()[len("window.MOC_T="):-1])["c"]["Activate"] and all(req("GET", "/moc_lang/%s.js" % c).status == 200 for c in "zh-Hans zh-Hant ko es pt-BR ru fr de".split()), "every language is served")
    check(all(req("GET", p).status == 404 for p in ("/moc_lang/vi.js", "/moc_lang/xx.js", "/moc_lang/", "/moc_lang/../ja.js", "/moc_lang/ja")) and req("POST", "/moc_lang/ja.js").status in (401, 404, 405), "nothing else there")
    tell("password admin"); tell("set webOpenLan 1")
def test_mouse():
    # the virtual mouse of the live screen: one device for many reports, steps the device can report, buttons as a mask, gone when the page is
    tell("mouseidle 30000"); calls(); is_("/api/mouse", {"dx": 3, "dy": -4}, 0); is_("/api/mouse", {"buttons": 1}, 0); is_("/api/mouse", {"dx": 5000, "dy": -10, "buttons": 1}, 0); is_("/api/mouse", {"buttons": 0, "wheel": -3, "pan": 2}, 0)
    c = calls(); check(c == ["device open XXTouch Mouse 6 67 05", "mouse 0 3 -4 0 0", "mouse 1 0 0 0 0", "mouse 1 2047 -10 0 0", "mouse 1 2047 0 0 0", "mouse 1 906 0 0 0", "mouse 0 0 0 -3 2"], "mouse reports: %s" % c)
    for bad_ in ({"dx": "1"}, {"dx": 1e9}, {"wheel": 200}, {"buttons": 8}, {"buttons": -1}, {"dy": None}, {"pan": [1]}): is_("/api/mouse", bad_, 8)
    check(calls() == [], "nothing is sent for a wrong request"); is_("/api/mouse", {"buttons": 2}, 0); is_("/api/mouse", {"off": True}, 0); check(calls() == ["mouse 2 0 0 0 0", "mouse 0 0 0 0 0", "device close"], "let go: buttons up, the device leaves")
    tell("mouseidle 250"); is_("/api/mouse", {"dx": 1, "buttons": 1}, 0); check(until(lambda: "device close" in tell("calls"), 2), "a mouse whose page is gone leaves"); tell("mouseidle 30000"); calls()
    tell("mouserefuse 1"); r = is_("/api/mouse", {"dx": 1}, 1); check("entitlement" in r.get("message", "") and calls() == [], "refused by iOS: said so, nothing pretended: %r" % r); tell("mouserefuse 0")
def test_keyboard():
    # the virtual keyboard of the live screen: states of the keys, one report for each that is new, nothing left down
    tell("boardidle 30000 30000"); calls(); is_("/api/keyboard", {"keys": []}, 0); is_("/api/keyboard", {"keys": [[4], [], [225], [225, 5], []]}, 0); is_("/api/keyboard", {"keys": [[4, 5]]}, 0); is_("/api/keyboard", {"keys": [[5, 4]]}, 0); is_("/api/keyboard", {"keys": [[4, 5, 6, 7, 8, 9, 10, 224]]}, 0)
    c = calls(); check(c == ["device open XXTouch Keyboard 5 65 05", "keys 00 00 4 0 0 0 0 0", "keys 00 00 0 0 0 0 0 0", "keys 02 00 0 0 0 0 0 0", "keys 02 00 5 0 0 0 0 0", "keys 00 00 0 0 0 0 0 0", "keys 00 00 4 5 0 0 0 0", "keys 01 00 1 1 1 1 1 1"], "keyboard reports: %s" % c)
    for bad_ in ({}, {"keys": 4}, {"keys": [4]}, {"keys": [[3]]}, {"keys": [[232]]}, {"keys": [["a"]]}, {"keys": [[4.5]]}, {"keys": [[None]]}, {"keys": [[4]] * 65}, {"off": False}): is_("/api/keyboard", bad_, 8)
    check(calls() == [], "nothing is sent for a wrong request"); is_("/api/keyboard", {"off": True}, 0); is_("/api/keyboard", {"off": True}, 0); check(calls() == ["keys 00 00 0 0 0 0 0 0", "keyboard close"], "let go: keys up, the device leaves, once")
    tell("boardidle 700 200"); is_("/api/keyboard", {"keys": [[42]]}, 0); calls(); got = []
    check(until(lambda: got.extend(calls()) or got[:1] == ["keys 00 00 0 0 0 0 0 0"], 2) and "keyboard close" not in got, "keys of a page that is gone go up first: %s" % got); check(until(lambda: got.extend(calls()) or "keyboard close" in got, 3), "then the keyboard leaves: %s" % got)
    tell("boardidle 30000 30000"); is_("/api/keyboard", {"keys": [[4]]}, 0); is_("/api/mouse", {"dx": 1}, 0); is_("/api/keyboard", {"off": True}, 0); is_("/api/mouse", {"off": True}, 0); calls()
    tell("mouserefuse 1"); r = is_("/api/keyboard", {"keys": [[4]]}, 1); check("entitlement" in r.get("message", "") and calls() == [], "refused by iOS: said so, nothing pretended: %r" % r); tell("mouserefuse 0")
    tell("password admin right"); tell("password viewer look"); tell("set webOpenLan 0"); v = "Bearer %s" % post("/api/login", {"password": "look"}).j.get("token")
    check(post("/api/keyboard", {"keys": [[4]]}).status == 401 and post("/api/keyboard", {"keys": [[4]]}, Authorization=v).status == 403 and post("/api/cc/picture", {"device": "x"}).status == 401 and post("/api/cc/picture", {"device": "x"}, Authorization=v).status == 403, "keyboard and pictures of other devices need the administrator")
    tell("password admin"); tell("password viewer"); tell("set webOpenLan 1"); check(calls() == [], "nobody else typed")
class Show:
    """GET /api/screen/stream, picture by picture."""
    def __init__(s, q="?compress=0.6&zoom=0.5", **more):
        s.c = connect(); s.c.settimeout(10); s.c.sendall(("GET /api/screen/stream%s HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n%s\r\n" % (q, PORT, "".join("%s: %s\r\n" % x for x in more.items()))).encode()); s.buf = b""
        while b"\r\n\r\n" not in s.buf: s.more()
        s.head, _, s.buf = s.buf.partition(b"\r\n\r\n"); s.status = int(s.head.split()[1])
    def more(s):
        d = s.c.recv(65536)
        if not d: raise EOFError
        s.buf += d
    def next(s):                                        # b"" = still the same
        while len(s.buf) < 4: s.more()
        n = struct.unpack(">I", s.buf[:4])[0]
        while len(s.buf) < 4 + n: s.more()
        r, s.buf = s.buf[4:4 + n], s.buf[4 + n:]; return r
    def ended(s):
        try:
            while True: s.next()
        except (EOFError, ConnectionResetError): return True
        except socket.timeout: return False
def test_frames():
    name = lambda b: b[:20].split(b"\0")[0].decode(); tell("screen 5"); a = Show(); check(a.status == 200 and b"octet-stream" in a.head and b"Content-Length" not in a.head, "head of the stream: %r" % a.head); check(name(a.next()) == "LIVE 0.6 4x8 5", "the first picture at once")
    t = time.time(); tell("screen 6"); check(name(a.next()) == "LIVE 0.6 4x8 6" and time.time() - t < 1, "a change comes by itself"); b = Show("?ext=png&compress=0.6&zoom=0.5"); check(name(b.next()) == "LIVE 0.6 4x8 6", "a second watcher, always JPEG")
    t = time.time(); check(a.next() == b"" and 3 < time.time() - t < 9, "a screen that stands still costs nothing but a sign of life: %.1f s" % (time.time() - t)); tell("screen 7"); check(name(a.next()).endswith("7") and until(lambda: name(b.next()).endswith("7"), 9), "both see the next change")
    check(name(req("GET", "/snapshot?ext=jpg&compress=0.6&zoom=0.5").body).endswith("7"), "/snapshot beside it"); check(req("HEAD", "/api/screen/stream").body == b"" and req("POST", "/api/screen/stream", b"").status in (404, 405), "HEAD, POST")
    others = [Show() for _ in range(2)]; check(all(x.status == 200 for x in others) and Show().status == 503, "four at a time"); [x.c.close() for x in others + [b]]; check(until(lambda: Show().status == 200, 5), "a browser that left makes room")
    tell("showlife 300"); check(a.ended(), "ends after its time"); tell("showlife 1800000"); time.sleep(0.3)
    tell("password viewer look"); tell("password admin right"); tell("set webOpenLan 0"); check(Show().status == 401, "not without signing in"); v = "Bearer %s" % post("/api/login", {"password": "look"}).j.get("token"); a = Show(Authorization=v); n = name(a.next()) if a.status == 200 else ""; check(n.endswith("7"), "a viewer may look: %s %r" % (a.status, n))
    post("/api/logout", {}, Authorization=v); check(a.ended(), "signed out: the pictures stop"); check(Show(Authorization=v).status == 401, "and do not come back"); tell("password admin"); tell("password viewer"); tell("set webOpenLan 1"); tell("screen 1"); calls()
def test_kept_pages():
    # pages are kept by the browser and only asked for: the mark holds, a wrong one does not; what is about the device is never kept
    for p in ("/script_choose.html", "/screen.html", "/cc", "/matrix_dict", "/upgrade", "/panel.html", "/moc_lang/de.js"):
        r = req("GET", p); tag = r.h.get("etag", ""); check(r.status == 200 and len(r.body) > 1000 and len(tag) == 26 and r.h.get("cache-control") == "no-cache", "%s: %s %s" % (p, tag, r.h.get("cache-control")))
        k = req("GET", p, If_None_Match="W/x, " + tag); check(k.status == 304 and k.body == b"" and k.h.get("etag") == tag, "%s kept: %d" % (p, k.status))
        check(req("GET", p, If_None_Match='"old"').body == r.body, p + " after an update")
    check(req("GET", "/moc_lang/none.js").status == 404 and req("GET", "/").h.get("cache-control") == "no-store" and req("GET", "/api/status").h.get("cache-control") == "no-store", "answers of the device are not kept")
def test_small_view():
    # the small picture beside the list takes the stream too, four a second at most, and nothing while the screen stands still
    tell("screen 1"); b = Show("?compress=0.6&zoom=0.4&every=250"); b.next(); t = time.time(); [(tell("screen %d" % (20 + i)), b.next()) for i in range(4)]; w = time.time() - t; check(0.7 < w < 2.5, "four pictures a second: %.2f s" % w)
    for odd in ("x", "-5", "1e9", "nan", ""): a = Show("?compress=0.6&zoom=0.4&every=" + odd); check(len(a.next()) > 0, "every=" + odd); a.c.close()
    b.c.close(); tell("screen 1"); calls()
def test_bind_code():
    # a licence key from the browser goes to the licence page of the application (played by main.swift: no server is asked); the key itself comes back nowhere
    KEY = "XTPR-2222-3333-4444-5555"; tell("activation app 50"); calls()
    r = post("/bind_code", {"code": " xtpr 2222 3333 4444 5555\n"}); check(r.j.get("code") == 0 and r.j.get("data") == {"active": True, "expires": 1900000000, "key": "\u2022" * 12 + "5555"} and KEY.encode() not in r.body and b"2222" not in r.body, "activated, masked: %r" % r.body)
    check(calls() == ["activate " + "\u2022" * 12 + "5555 24"], "the page of the application got it once"); r = post("/bind_code", {"code": "XTPR-AAAA-BBBB-CCCC-DDDD"}); check(r.j.get("code") == 1 and r.j.get("message") == "refused by the page" and b"AAAA" not in r.body, "refused: %r" % r.body)
    r = post("/bind_code", KEY); check(r.j.get("code") == 0, "the key as the body alone, as the original's page sends it: %r" % r.body); calls()
    for none in ({}, {"code": ""}, {"code": "a b"}, {"code": "x" * 300}, {"code": 5}): check(post("/bind_code", none).j.get("code") == 8, "no key: %s" % none)
    check(calls() == [], "nothing reaches the licence page without a key"); tell("activation app 2"); out = [post("/bind_code", {"code": KEY}).j.get("code") for _ in range(8)]; check(out.count(2) >= 5 and out.count(0) <= 2, "tries are counted: %s" % out)
    tell("activation slow 50"); time.sleep(0.05); out = []; ts = [threading.Thread(target=lambda: out.append(post("/bind_code", {"code": KEY}).j.get("code"))) for _ in range(3)]; [t.start() for t in ts]; [t.join() for t in ts]; check(sorted(out) == [0, 2, 2], "one at a time: %s" % out); calls()
    tell("password admin right"); tell("password viewer look"); tell("set webOpenLan 0"); v = "Bearer %s" % post("/api/login", {"password": "look"}).j.get("token")
    check(post("/api/mouse", {"dx": 1}).status == 401 and post("/api/mouse", {"dx": 1}, Authorization=v).status == 403 and post("/bind_code", {"code": "XTPR-2222-3333-4444-5555"}).status == 401 and post("/bind_code", {"code": "XTPR-2222-3333-4444-5555"}, Authorization=v).status == 403, "mouse and licence key need the administrator")
    tell("password admin"); tell("password viewer"); tell("set webOpenLan 1"); check(calls() == [], "nobody else moved it or asked")
    tell("activation none 50"); t = time.time(); r = post("/bind_code", {"code": KEY}); check(r.j.get("code") == 3 and time.time() - t < 4, "no application: said so: %r" % r.body); tell("activation app 50"); calls()
def test_rename_follows():
    write("lua/scripts/r1.lua", "x"); write("fold/in.lua", "y"); tell("draft lua/scripts/r1.lua text"); tell("draft fold/in.lua text"); is_("/select_script_file", {"filename": "r1.lua"}, 0); is_("/select_startup_script_file", {"filename": "r1.lua"}, 0)
    is_("/rename_file", {"filename": "lua/scripts/r1.lua", "newfilename": "lua/scripts/r2.lua"}, 0); check(tell("drafts lua/scripts") == "r2.lua" and tell("selected") == "lua/scripts/r2.lua", "draft and selection follow: %s %s" % (tell("drafts lua/scripts"), tell("selected"))); check(is_("/get_startup_conf", b"", 0)["data"]["startup_script"] == "lua/scripts/r2.lua", "start-up script follows")
    calls(); r = post("/api/file/move", {"from": "fold", "to": "fold2"}); check("task fold > fold2" in calls(), "scheduled tasks follow"); check(r.status == 204 and tell("drafts fold2") == "in.lua", "drafts of a moved folder: %s %s" % (r.reason, tell("drafts")))
    is_("/remove_file", {"filename": "lua/scripts/r2.lua"}, 0); check(tell("selected") == "-" and is_("/get_startup_conf", b"", 0)["data"]["startup_script"] == "", "nothing points to a deleted script: %s" % tell("selected"))
def test_no_network():
    tell("waiting"); check(until(lambda: "Network is down" in tell("state")), "says why it is not reachable: " + tell("state")); tell("ready"); check(until(lambda: tell("state").endswith(" -")), "and forgets it when the network is back: " + tell("state"))
def test_stale_token():
    check(req("GET", "/api/status", Authorization="Bearer old").status == 200, "a page that was open while the app started again goes on in the local network"); tell("set webOpenLan 0")
    check(req("GET", "/api/status", Authorization="Bearer old").status == 401, "not where a password is needed"); tell("set webOpenLan 1")
def test_plain_clients():
    r = raw(b"POST /is_running HTTP/1.0\r\n\r\n"); check(r.status == 200 and r.j.get("code") == 0, "HTTP/1.0 without Host: " + r.reason); r = raw(b"POST /is_running HTTP/1.1\r\nHost: evil.com\r\n\r\n"); check(r.status == 401, "foreign name")
    check(post("/is_running", Origin="http://evil.com").status == 401 and post("/is_running", Origin="http://127.0.0.1:%d" % PORT).status == 200, "foreign page")
    check(req("OPTIONS", "/file_list").status == 405, "CORS is off"); tell("set webAllowCORS 1"); r = req("OPTIONS", "/spawn", Origin="http://x"); h = r.h.get("access-control-allow-headers", ""); check(r.status == 204 and r.h.get("access-control-allow-origin") == "*" and all(w in h for w in ("Authorization", "spawn_args", "Range")), "CORS: %s" % h); tell("set webAllowCORS 0")
def test_pages_of_scripts():
    """Pages of webview.show { html } without remote access: a small server of their own on 127.0.0.1."""
    def ask(base, method, path, body=b"", page=None, at="127.0.0.1", **more):
        port = int(base.split(":")[2].split("/")[0]); own = "http://127.0.0.1:%d" % port; h = {"Host": "127.0.0.1:%d" % port, "Content-Length": len(body), "Origin": own, "Referer": base if page is None else page}
        h.update({k.replace("_", "-"): v for k, v in more.items()}); c = socket.create_connection((at, port), 5); c.settimeout(20)
        c.sendall(("%s %s HTTP/1.1\r\n" % (method, path) + "".join("%s: %s\r\n" % x for x in h.items() if x[1] is not None) + "\r\n").encode() + body); return drain(c, method == "HEAD")
    def shut(base, at="127.0.0.1", family=socket.AF_INET):
        s = socket.socket(family); s.settimeout(2)
        try: s.connect((at, int(base.split(":")[2].split("/")[0]))); return False
        except OSError: return True
        finally: s.close()
    def serves(base, what):
        r = ask(base, "GET", "/js/jquery.min.js"); check(r.status == 200 and len(r.body) == 85659 and "javascript" in r.h.get("content-type", ""), what + ": jQuery: %s, %d bytes" % (r.reason, len(r.body)))
        r = ask(base, "POST", "/proc_queue_push", b'{"key":"page","value":"hi"}'); check(r.status == 200 and r.j == {"code": 0, "message": "operation completed", "size": 1}, what + ": talks to the script: %s %s" % (r.reason, r.body[:80]))
        check(ask(base, "POST", "/proc_queue_pop", b'{"key":"page"}').j.get("value") == "hi", what + ": the value is there")
    check(tell("page") == "http://127.0.0.1:%d/" % PORT, "remote access is on: its server, as before: " + tell("page")); tell("stop"); check(until(lambda: tell("state").startswith("false")), "remote access is off"); calls()
    base = tell("page"); check(re.fullmatch(r"http://127\.0\.0\.1:\d+/[0-9a-f]{64}/", base) and base != "http://127.0.0.1:%d/" % PORT and tell("page") == base, "one address for all pages of a run: " + base); serves(base, "without remote access")
    check(tell("state").startswith("false false false 0") and calls() == [], "remote access stays off, nothing keeps the phone awake"); check(shut("http://127.0.0.1:%d/" % PORT), "and its port closed")
    # nobody else gets in
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try: probe.connect(("192.0.2.1", 9)); lan = probe.getsockname()[0]                       # sends nothing: only the address this computer would use
    except OSError: lan = "127.0.0.2"
    probe.close(); check(all(shut(base, a) for a in ("127.0.0.2", lan)) and shut(base, "::1", socket.AF_INET6), "not from the network (%s)" % lan)
    listening = [l.split()[1] for f in ("tcp", "tcp6") for l in open("/proc/net/" + f).read().split("\n")[1:] if l and l.split()[3] == "0A" and l.split()[1].endswith(":%04X" % int(base.split(":")[2].split("/")[0]))]
    check(listening == ["0100007F" + listening[0][8:]] if listening else False, "one socket, on 127.0.0.1: %s" % listening)
    own = base[:base.index("/", 8)]; put = ("POST", "/proc_put", b'{"key":"page","value":"bad"}')
    for what, how in dict(no_page=dict(Referer=None), origin_only=dict(page=own + "/"), wrong_secret=dict(page=own + "/" + "0" * 64 + "/"), another_port=dict(page="http://127.0.0.1:1/" + base.split("/")[3] + "/"), foreign_page=dict(Origin="http://evil.com"),
                          no_origin_of_its_own=dict(Origin="null"), foreign_name=dict(Host="evil.com"), other_name=dict(Host="localhost" + own[16:]), no_name=dict(Host=None)).items(): check(ask(base, *put, **how).status == 404, "refused: " + what)
    check(ask(base, "POST", "/proc_get", b'{"key":"page"}').j.get("value") == "", "and nothing was written")
    check(ask(base, "GET", "/js/jquery.json.min.js", page="", Origin=None, Referer=None).status == 200, "the published files are for every page")
    # nothing but /js and /proc_
    for m, p in (("GET", "/"), ("GET", "/index.html"), ("GET", "/js/none.js"), ("GET", "/js/../proc_get"), ("POST", "/spawn"), ("POST", "/launch_script_file"), ("POST", "/stop_script"), ("POST", "/is_running"), ("GET", "/deviceinfo"), ("POST", "/file_list"), ("POST", "/read_file"),
                 ("PUT", "/api/file?path=/x"), ("PUT", "/api/script/x.lua"), ("POST", "/upload?filename=x"), ("POST", "/api/login"), ("GET", "/api/status"), ("POST", "/api/proc-dict/run"), ("GET", "/snapshot"), ("GET", "/panel.html"), ("POST", "/js/jquery.min.js"), ("OPTIONS", "/proc_get"), ("GET", "/proc_"), ("GET", "//")):
        r = ask(base, m, p, b"{}"); check(r.status == 404 and ask(base, m, base[len(own):-1] + p, b"{}").status == 404, "nothing at %s %s: %s" % (m, p, r.reason))
    check(calls() == [] and tell("engine") == "false false", "nothing reached the device")
    # as the web server answers
    r = ask(base, "GET", base[len(own):] + "js/jquery.json.min.js", Origin=None); check(len(r.body) == 1925, "a page that asks for js/… below its address: " + r.reason); check(ask(base, "POST", base[len(own):] + "proc_get", b'{"key":"none"}', page="").j.get("value") == "", "and for proc_get there")
    is_page = lambda path, body: ask(base, "POST", path, json.dumps(body, ensure_ascii=False).encode()).j; check(is_page("/proc_put", {"key": "p1", "value": "x"}).get("old_value") == "" and is_page("/proc%5Fget", {"key": "p1"}).get("value") == "x" and is_page("/proc_put", {"key": 5}) == {"code": 1, "message": "Operation failed"}, "values")
    [is_page("/proc_queue_push", {"key": "p2", "value": v}) for v in "ab"]; check(is_page("/proc_queue_clear", {"key": "p2"}).get("values") == ["a", "b"], "clearing gives what was there"); r = ask(base, "HEAD", "/js/jquery.min.js"); check(r.status == 200 and r.h["content-length"] == "85659" and not r.body, "HEAD")
    big = "é" * 900000; check(is_page("/proc_queue_push", {"key": "p3", "value": big}).get("size") == 1 and is_page("/proc_queue_pop", {"key": "p3"}).get("value") == big, "a long value there and back"); check(ask(base, "POST", "/proc_put", b"x" * (3 << 20)).status == 413, "too long")
    port = int(own.split(":")[2]); idle = [socket.create_connection(("127.0.0.1", port)) for _ in range(40)]; serves(base, "with 40 connections that say nothing"); [c.close() for c in idle]
    c = socket.create_connection(("127.0.0.1", port)); c.settimeout(5); c.sendall(b"nonsense\r\n\r\n"); check(drain(c).status == 400, "nonsense")
    done = []; ts = [threading.Thread(target=lambda n=n: done.append(ask(base, "POST", "/proc_queue_push", b'{"key":"many","value":"%d"}' % n).j.get("size"))) for n in range(24)]; [t.start() for t in ts]; [t.join() for t in ts]; check(sorted(done) == list(range(1, 25)), "24 at once: %s" % sorted(map(str, done)))
    # the end, and the next run
    tell("pagebreak"); check(until(lambda: not shut(base)) and tell("page") == base, "the system took the port: the same one is open again"); serves(base, "afterwards")
    c = socket.create_connection(("127.0.0.1", port)); c.settimeout(5); c.sendall(b"POST /proc_put HTTP/1.1\r\n"); time.sleep(0.1); tell("pageend"); check(until(lambda: shut(base)), "closed with the script")
    try: check(c.recv(1) == b"", "nothing for whoever was still asking")
    except ConnectionResetError: pass
    c.close(); probe = socket.socket(); probe.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); probe.bind(("127.0.0.1", port)); probe.listen(1); tell("pageend"); probe.close()                                                # the port is free, a second end is none
    after = tell("page"); check(after.split("/")[3] != base.split("/")[3], "a new secret for the next script"); serves(after, "next script"); check(ask(after, *put, page=after[:22 + after[22:].index("/")] + "/" + base.split("/")[3] + "/").status == 404, "the old one is worth nothing")
    # with TLS a page could not check the certificate: the small server again
    tell("tls 1"); tell("start"); until(lambda: tell("state").startswith("true"), 2); check(tell("page") == after, "TLS"); tell("stop"); tell("tls 0"); tell("start"); check(until(lambda: tell("state").startswith("true")), "remote access is back: " + tell("state"))
    check(tell("page") == "http://127.0.0.1:%d/" % PORT and not shut(after), "new pages use it, the open ones keep theirs"); serves(after, "both at once"); tell("taken 1"); check(tell("page") == after, "another application sits on 127.0.0.1 with this port: " + tell("page")); tell("taken 0"); check(tell("page") == "http://127.0.0.1:%d/" % PORT, "it is gone"); tell("pageend"); check(until(lambda: shut(after)), "the end")
def test_suspend_keeps_awake():
    calls(); tell("suspend"); tell("resume"); check(until(lambda: tell("state").startswith("true")), "comes back"); c = calls(); check("keep on" in c and "keep off" not in c, "the app is not allowed to sleep in between: %s" % c)

if __name__ == "__main__":
    try: run()
    finally: srv.stdin.close(); srv.wait(10) if srv.poll() is None else None; shutil.rmtree(base, ignore_errors=True)
    print("WEBSERVER OK" if not bad else "WEBSERVER FAIL (%d)" % bad); sys.exit(bad != 0)
