#!/usr/bin/env python3
"""client.py <nhị phân webdav> — nói chuyện THẬT qua TCP với máy chủ WebDAV: http.client + curl. In WEBDAV CLIENT OK nếu đạt."""
import base64, http.client, os, shutil, socket, subprocess, sys, tempfile, threading, xml.etree.ElementTree as ET

exe = sys.argv[1]
base = tempfile.mkdtemp(prefix="davclient-")
root = os.path.join(base, "root"); out = os.path.join(base, "out")
os.makedirs(root + "/lua/scripts"); os.makedirs(out)
open(out + "/secret", "w").write("s"); os.symlink(out, root + "/esc"); os.symlink("lua", root + "/in"); os.mkfifo(root + "/fifo")
open(root + "/webcontrol.p12", "w").write("khoá")
s = socket.socket(); s.bind(("127.0.0.1", 0)); port = s.getsockname()[1]; s.close()
srv = subprocess.Popen([exe, "serve", str(port), root], stdout=subprocess.PIPE, text=True)
assert srv.stdout.readline().strip() == "READY"
fails = 0
def check(ok, msg):
    global fails
    if not ok: fails += 1; print("FAIL:", msg)
def cred(p): return "Basic " + base64.b64encode(("u:" + p).encode()).decode()
ADMIN, VIEW = cred("mậtkhẩu"), cred("viewer")
def req(method, path, body=None, auth=ADMIN, **h):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    headers = {k.replace("_", "-"): v for k, v in h.items()}
    if auth: headers["Authorization"] = auth
    c.request(method, path, body=body.encode() if isinstance(body, str) else body, headers=headers)
    r = c.getresponse(); data = r.read(); c.close()
    return r.status, data, r
def st(*a, **k): return req(*a, **k)[0]
D = "{DAV:}"
def hrefs(data): return [e.findtext(D + "href") for e in ET.fromstring(data).findall(D + "response")]
try:
    # quyền
    check(st("GET", "/", auth=None) == 401 and st("GET", "/", auth=cred("sai")) == 401, "chưa đăng nhập")
    check(st("PUT", "/v.txt", "x", auth=VIEW) == 403 and st("DELETE", "/lua", auth=VIEW) == 403 and st("MKCOL", "/v", auth=VIEW) == 403, "viewer chỉ đọc")
    check(st("PROPFIND", "/", auth=VIEW, Depth="1") == 207, "viewer xem được")
    r = req("OPTIONS", "/")[2]; check(r.status == 200 and r.getheader("DAV") == "1, 2" and "LOCK" in r.getheader("Allow"), "OPTIONS")
    # ghi/đọc
    check(st("PUT", "/a%20b.txt", "một") == 201 and st("PUT", "/a%20b.txt", "hai") == 204, "PUT tạo/thay")
    code, data, r = req("GET", "/a%20b.txt"); tag = r.getheader("ETag"); check(data.decode() == "hai" and tag, "GET"); check(r.getheader("Content-Security-Policy") == "sandbox" and r.getheader("X-Content-Type-Options") == "nosniff" and "sandbox" in (req("GET", "/")[2].getheader("Content-Security-Policy") or ""), "a page among the files does not run")
    check(st("GET", "/a%20b.txt", If_None_Match=tag) == 304, "304")
    check(st("PUT", "/a%20b.txt", "ba", If_None_Match="*") == 412 and st("PUT", "/a%20b.txt", "ba", If_Match='"x"') == 412 and st("PUT", "/a%20b.txt", "ba", If_Match=tag) == 204, "điều kiện")
    code, data, r = req("HEAD", "/a%20b.txt"); check(code == 200 and data == b"" and r.getheader("Content-Length") == "2", "HEAD")
    check(st("PUT", "/khong/co.txt", "x") == 409 and st("PUT", "/lua", "x") == 405 and st("GET", "/zz") == 404, "PUT cha thiếu / vào thư mục / 404")
    # gốc + mục riêng
    for p in ["/../x", "/%2e%2e/x", "/lua/%2e%2e/%2e%2e/x", "/a%00b"]: check(st("GET", p) in (400, 403) and st("PUT", p, "x") in (400, 403), "thoát gốc " + p)
    check(st("GET", "/esc/secret") in (403, 404) and st("PUT", "/esc/new", "x") in (403, 404, 409) and st("DELETE", "/esc/secret") in (403, 404) and os.listdir(out) == ["secret"], "không đi qua symlink")
    check(st("GET", "/webcontrol.p12") == 403 and st("PUT", "/WebControl.p12", "x") == 403, "chứng chỉ TLS")
    check(st("GET", "/fifo") == 403, "FIFO")
    # PROPFIND
    code, data, _ = req("PROPFIND", "/", Depth="1"); h = hrefs(data)
    check(code == 207 and h == ["/", "/a%20b.txt", "/lua/"], "liệt kê: %s" % h)
    check(st("PROPFIND", "/", Depth="infinity") == 403 and st("PROPFIND", "/") == 403, "từ chối infinity")
    body = '<?xml version="1.0"?><propfind xmlns="DAV:"><prop><getcontentlength/><quota/><foo xmlns="urn:x"/></prop></propfind>'
    code, data, _ = req("PROPFIND", "/a%20b.txt", body, Depth="0"); x = ET.fromstring(data)
    check([p.findtext(D + "status") for p in x.iter(D + "propstat")] == ["HTTP/1.1 200 OK", "HTTP/1.1 404 Not Found"] and next(x.iter(D + "getcontentlength")).text == "2" and next(x.iter("{urn:x}foo")) is not None, "prop riêng")
    for bad in ("<x", "<a></b>", "không phải xml", "<propfind xmlns='DAV:'><prop>"): check(st("PROPFIND", "/", bad, Depth="0") == 400, "XML hỏng %r -> %s" % (bad, st("PROPFIND", "/", bad, Depth="0")))
    info = '<?xml version="1.0"?><D:lockinfo xmlns:D="DAV:"><D:lockscope><D:%s/></D:lockscope><D:locktype><D:write/></D:locktype><D:owner><D:href>may</D:href></D:owner></D:lockinfo>'
    code, data, r = req("HEAD", "/a%20b.txt", Range="bytes=0-0"); check(code == 200 and data == b"" and r.getheader("Content-Length") == "2" and not r.getheader("Content-Range"), "HEAD bỏ qua Range")
    many = '<?xml version="1.0"?><D:propfind xmlns:D="DAV:"><D:prop>%s</D:prop></D:propfind>'
    check(st("PROPFIND", "/a%20b.txt", many % "".join("<D:p%d/>" % i for i in range(256)), Depth="0") == 207, "256 thuộc tính")
    check(st("PROPFIND", "/a%20b.txt", many % "".join("<D:p%d/>" % i for i in range(257)), Depth="0") == 400, "257 thuộc tính: từ chối, không trả thiếu")
    check(st("LOCK", "/", info % "exclusive", Depth="1") == 400, "LOCK Depth 1")
    # MKCOL / COPY / MOVE / DELETE
    url = "http://127.0.0.1:%d" % port
    check(st("MKCOL", "/d") == 201 and st("MKCOL", "/d") == 405 and st("MKCOL", "/q/w") == 409 and st("MKCOL", "/e", "thân") == 415, "MKCOL")
    check(st("PUT", "/d/%E6%97%A5.lua", "return 1") == 201 and st("COPY", "/d", Destination=url + "/d2") == 201 and open(root + "/d2/日.lua").read() == "return 1", "COPY thư mục")
    check(st("COPY", "/d", Destination=url + "/d3", Depth="0") == 201 and os.listdir(root + "/d3") == [], "COPY Depth 0")
    check(st("COPY", "/d", Destination=url + "/d4", Depth="1") == 400 and not os.path.exists(root + "/d4"), "COPY Depth 1 bị từ chối")
    check(st("MOVE", "/d", Destination=url + "/d4", Depth="0") == 400 and os.path.exists(root + "/d") and not os.path.exists(root + "/d4"), "MOVE Depth 0 bị từ chối")
    check(st("COPY", "/a%20b.txt", Destination="/d4", Depth="banana") == 400 and st("MOVE", "/a%20b.txt", Destination="/d4", Depth="1") == 400 and not os.path.exists(root + "/d4"), "Depth vô nghĩa với tệp")
    check(st("COPY", "/a%20b.txt", Destination="/d2/%E6%97%A5.lua", Overwrite="F") == 412 and st("COPY", "/a%20b.txt", Destination="/d2/%E6%97%A5.lua") == 204 and open(root + "/d2/日.lua").read() == "ba", "Overwrite")
    check(st("MOVE", "/d", Destination=url + "/d/x") == 403 and st("MOVE", "/d/%E6%97%A5.lua", Destination="/d") == 403 and st("MOVE", "/d", Destination="/d") == 403, "vào chính nó")
    check(st("MOVE", "/d2", Destination=url + "/d") == 204 and open(root + "/d/日.lua").read() == "ba" and not os.path.exists(root + "/d2"), "MOVE ghi đè thư mục")
    check(st("MOVE", "/d", Destination=url + "/thieu/d") == 409 and st("MOVE", "/nope", Destination="/z") == 404 and st("MOVE", "/d", Destination="/../z") == 403, "MOVE lỗi")
    check(st("DELETE", "/d3") == 204 and st("DELETE", "/d3") == 404 and st("DELETE", "/") == 403, "DELETE")
    # khoá
    code, data, r = req("LOCK", "/a%20b.txt", info % "exclusive", Timeout="Second-100"); tok = r.getheader("Lock-Token")
    check(code == 200 and tok and b"Second-100" in data and b"may" in data, "LOCK")
    check(st("PUT", "/a%20b.txt", "x") == 423 and st("LOCK", "/a%20b.txt", info % "exclusive") == 423 and st("DELETE", "/a%20b.txt") == 423 and st("MOVE", "/a%20b.txt", Destination="/m") == 423, "bị khoá")
    check(st("PUT", "/a%20b.txt", "bốn", If="(%s)" % tok) == 204 and st("LOCK", "/a%20b.txt", If="(%s)" % tok) == 200, "có mã khoá / gia hạn")
    check(st("UNLOCK", "/a%20b.txt", Lock_Token="<urn:uuid:khac>") == 409 and st("UNLOCK", "/a%20b.txt", Lock_Token=tok) == 204 and st("PUT", "/a%20b.txt", "x") == 204, "UNLOCK")
    code, _, r = req("LOCK", "/d", info % "exclusive"); tok = r.getheader("Lock-Token")
    check(code == 200 and st("PUT", "/d/moi", "x") == 423 and st("PUT", "/d/moi", "x", If="(%s)" % tok) == 201 and st("UNLOCK", "/d/moi", Lock_Token=tok) == 204, "khoá sâu")
    t1 = req("LOCK", "/d", info % "shared")[2].getheader("Lock-Token"); t2 = req("LOCK", "/d", info % "shared")[2].getheader("Lock-Token")
    check(t1 and t2 and t1 != t2 and st("LOCK", "/d", info % "exclusive") == 423, "khoá chung"); st("UNLOCK", "/d", Lock_Token=t1); st("UNLOCK", "/d", Lock_Token=t2)
    check(st("DELETE", "/d") == 204, "xoá sau khi mở khoá")
    # PROPPATCH kiểu Windows / thuộc tính lạ
    pp = '<?xml version="1.0"?><D:propertyupdate xmlns:D="DAV:" xmlns:Z="%s"><D:set><D:prop><Z:Win32FileAttributes>00000020</Z:Win32FileAttributes></D:prop></D:set></D:propertyupdate>'
    check(b"200 OK" in req("PROPPATCH", "/a%20b.txt", pp % "urn:schemas-microsoft-com:")[1] and b"403" in req("PROPPATCH", "/a%20b.txt", pp % "urn:x")[1], "PROPPATCH")
    # curl: tải lên/xuống lớn, chunked, tiếp tục
    big = os.path.join(base, "big"); open(big, "wb").write(os.urandom(9 * 1024 * 1024 + 7)); url2 = url + "/big.bin"
    def curl(*a): return subprocess.run(["curl", "-sS", "-u", "u:mậtkhẩu", "-o", os.path.join(base, "got"), "-w", "%{http_code}", "--max-time", "30", *a], capture_output=True, text=True)
    same = lambda: open(big, "rb").read() == open(root + "/big.bin", "rb").read()
    r1 = curl("-T", big, url2); check(r1.stdout == "201" and same(), "curl -T 9 MiB: " + r1.stdout + r1.stderr)
    r2 = curl("-T", big, "-H", "Transfer-Encoding: chunked", url2); check(r2.stdout == "204" and same(), "curl chunked: " + r2.stdout + r2.stderr)
    r3 = curl(url2); check(r3.stdout == "200" and open(big, "rb").read() == open(base + "/got", "rb").read(), "curl tải xuống")
    r4 = curl("-r", "1000000-", url2); check(r4.stdout == "206" and open(big, "rb").read()[1000000:] == open(base + "/got", "rb").read(), "curl khoảng")
    open(base + "/huge", "wb").truncate(65 << 20); r5 = curl("-T", base + "/huge", url + "/huge"); check(r5.stdout == "413" and not os.path.exists(root + "/huge"), "quá trần 64 MiB: " + r5.stdout + r5.stderr)
    # song song + đứt giữa chừng
    res = []
    def many(i):
        for k in range(20): res.append(st("PUT", "/p%d.txt" % i, "n%d" % k) in (201, 204) and st("GET", "/p%d.txt" % i) == 200)
    ts = [threading.Thread(target=many, args=(i,)) for i in range(8)]; [t.start() for t in ts]; [t.join() for t in ts]
    check(len(res) == 160 and all(res), "song song")
    c = socket.create_connection(("127.0.0.1", port)); c.sendall(("PUT /cut HTTP/1.1\r\nAuthorization: %s\r\nContent-Length: 100\r\n\r\nabc" % ADMIN).encode()); c.close()
    check(st("GET", "/") == 200, "sau khi đứt")
    import time; time.sleep(0.3)
    left = [n for n in os.listdir(root) if n.startswith(".moc-") or n == "cut"]; check(not left, "tệp tạm còn lại: %s" % left)
finally:
    srv.kill(); srv.wait(); shutil.rmtree(base, ignore_errors=True)
print("WEBDAV CLIENT OK" if not fails else "WEBDAV CLIENT FAIL (%d)" % fails)
sys.exit(1 if fails else 0)
