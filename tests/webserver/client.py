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
        head, _, s.body = raw.partition(b"\r\n\r\n"); lines = head.decode().split("\r\n"); s.status = int((lines[0].split(" ") + ["0", "0"])[1] or 0); s.reason = lines[0]
        s.h = {l.split(":", 1)[0].lower(): l.split(":", 1)[1].strip() for l in lines[1:] if ":" in l}
    @property
    def j(s):
        try: return json.loads(s.body)
        except ValueError: return {}
def connect(): c = socket.create_connection(("127.0.0.1", PORT)); c.settimeout(20); return c
def raw(data, half=False):
    c = connect()
    try: c.sendall(data)
    except OSError: pass
    if half: c.shutdown(socket.SHUT_WR)
    return drain(c)
def drain(c):
    out = b""
    try:
        while True:
            d = c.recv(65536)
            if not d: break
            out += d
    except OSError as e: out += b"" if out else ("X-Error: %s" % e).encode()
    c.close(); return Reply(out)
def head(method, path, headers, n): return ("%s %s HTTP/1.1\r\nHost: 127.0.0.1:%d\r\n" % (method, path, PORT) + "".join("%s: %s\r\n" % h for h in headers.items()) + ("" if n is None else "Content-Length: %d\r\n" % n) + "\r\n").encode()
def req(method, path, body=None, **headers):
    if isinstance(body, (dict, list)): body = json.dumps(body).encode()
    if isinstance(body, str): body = body.encode()
    return raw(head(method, path, {k.replace("_", "-") if k != "spawn_args" else k: v for k, v in headers.items()}, None if body is None else len(body)) + (body or b""))
def post(path, body=b"", **h): return req("POST", path, body, **h)
def calls(): return [x for x in tell("calls").split("|") if x]
def run():
    tell("start"); check(until(lambda: tell("state").startswith("true")), "starts: " + tell("state")); calls()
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
    r = post("/spawn", b"y" * (30 << 20)); check(r.status == 413, "too large is said, not cut off: " + r.reason)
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
    r = raw(head("GET", "/api/status", {}, None) + head("GET", "/api/status", {}, None)); check(r.status == 200 and r.h.get("connection") == "close" and b"HTTP/1.1" not in r.body, "pipelined: the first one is answered, then closed")
def test_many_clients():
    out = []; ts = [threading.Thread(target=lambda: out.append(post("/is_running").j.get("code"))) for _ in range(50)]
    [t.start() for t in ts]; [t.join() for t in ts]; check(out == [0] * 50, "50 at once: %s" % out)
    calls(); ts = [threading.Thread(target=lambda: out.append(req("GET", "/snapshot?ext=jpg&t=%d" % i).status)) for i in range(20)]; t0 = time.time()
    [t.start() for t in ts]; [t.join() for t in ts]; n = calls().count("capture"); check(out[50:] == [200] * 20 and n <= 6, "20 watchers share pictures: %d captures" % n)
def test_nothing_waits_for_the_disk():
    tell("hold 1500"); t = time.time(); r = post("/is_running"); p = post("/proc_get", {"key": "nn"}); l = post("/file_list", {"directory": "/"}); check(time.time() - t < 1 and r.status == l.status == 200, "commands while a large file is written: %.1f s" % (time.time() - t))
    tell("password admin right"); t = time.time(); ts = [threading.Thread(target=lambda: post("/api/login", {"password": "wrong"})) for _ in range(3)]; [x.start() for x in ts]; time.sleep(0.05)
    r = post("/is_running"); check(time.time() - t < 0.3, "commands while passwords are checked: %.1f s" % (time.time() - t)); [x.join() for x in ts]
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
def test_photo():
    r = post("/image_to_album", b"\x89PNG" + bytes(2000000)); check(r.j.get("code") == 0 and "photo 2000004 outside" in calls(), "picture waits outside the shared folder")
    check(post("/image_to_album", b"text").j.get("code") == 1 and not os.path.exists(home + "/caches"), "not a picture")
    left = [f for d, _, fs in os.walk(base) if "moc-photos" in d for f in fs]; check(not left, "nothing left behind: %s" % left)
def test_restart():
    calls(); tell("break"); check(until(lambda: not tell("state").startswith("true")), "port is lost"); check(until(lambda: tell("state").startswith("true"), 4) and post("/is_running").status == 200, "comes back after the port was lost: " + tell("state"))
    c = calls(); check("keep off" not in c, "stays awake meanwhile: %s" % c)

if __name__ == "__main__":
    try: run()
    finally: srv.stdin.close(); srv.wait(10) if srv.poll() is None else None; shutil.rmtree(base, ignore_errors=True)
    print("WEBSERVER OK" if not bad else "WEBSERVER FAIL (%d)" % bad); sys.exit(bad != 0)
