import base64, hashlib, hmac, json, os, secrets, sqlite3, time
from contextlib import closing
from pathlib import Path
from wsgiref.simple_server import make_server

DB = os.getenv("MOC_DB", "moc.sqlite")
ADMIN = os.environ["MOC_ADMIN"]
if len(ADMIN) < 16:
    raise SystemExit("MOC_ADMIN cần ít nhất 16 ký tự")
PAGE = Path(__file__).with_name("admin.html").read_bytes()
os.umask(0o077)

def digest(text):
    return hashlib.sha256(text.encode()).hexdigest()

def handle(db, path, data):
    now = int(time.time())
    db.execute("BEGIN IMMEDIATE")
    if path == "/admin/list":
        return dict(items=[dict(r) for r in db.execute(
            "SELECT id, hint, expires, revoked, device IS NOT NULL AS bound FROM licenses ORDER BY id DESC")])
    if path in ("/admin/create", "/admin/extend"):
        days = data.get("days")
        if type(days) != int or not 1 <= days <= 3650:
            return dict(error="Số ngày phải từ 1 đến 3650")
        seconds = days * 86400
        if path == "/admin/create":
            key = secrets.token_urlsafe(24)
            db.execute("INSERT INTO licenses(token,hint,expires) VALUES(?,?,?)",
                       (digest(key), key[-6:], now + seconds))
            return dict(key=key)
        changed = db.execute("UPDATE licenses SET expires=max(expires,?)+? WHERE id=? AND revoked=0",
                             (now, seconds, data.get("id")))
        return dict(ok=True) if changed.rowcount else dict(error="Không thể gia hạn")
    if path == "/admin/revoke":
        changed = db.execute("UPDATE licenses SET revoked=1 WHERE id=?", (data.get("id"),))
        return dict(ok=bool(changed.rowcount))
    if path not in ("/activate", "/check"):
        return dict(error="Đường dẫn không hợp lệ")
    key, device = data.get("key"), data.get("device")
    if not all(isinstance(s,str) and 16 <= len(s) <= 128 for s in (key,device)):
        return dict(valid=False)
    row = db.execute("SELECT * FROM licenses WHERE token=?", (digest(key),)).fetchone()
    if not row or row["revoked"] or row["expires"] <= now:
        return dict(valid=False)
    if row["device"] is None and path == "/activate":
        db.execute("UPDATE licenses SET device=? WHERE id=?", (digest(device),row["id"]))
    elif row["device"] != digest(device):
        return dict(valid=False)
    return dict(valid=True, expires=row["expires"])

def app(env, start):
    path = env["PATH_INFO"]
    def reply(obj, status="200 OK", headers=None):
        html = isinstance(obj,bytes)
        start(status, [("Content-Type",("text/html" if html else "application/json")+"; charset=utf-8"),
                       ("Cache-Control","no-store"),("X-Frame-Options","DENY")] + (headers or []))
        return [obj if html else json.dumps(obj).encode()]
    if path == "/" or path.startswith("/admin/"):
        expected = b"Basic " + base64.b64encode(("admin:"+ADMIN).encode())
        if not hmac.compare_digest(env.get("HTTP_AUTHORIZATION","").encode(), expected):
            return reply({}, "401 Unauthorized", [("WWW-Authenticate",'Basic realm="Moc"')])
        if path == "/":
            return reply(PAGE)
        if env.get("HTTP_X_MOC") != "1":
            return reply({}, "403 Forbidden")
    try:
        size = int(env.get("CONTENT_LENGTH") or 0)
        if env["REQUEST_METHOD"] != "POST" or not 0 < size <= 2048:
            raise ValueError
        data = json.loads(env["wsgi.input"].read(size))
        if not isinstance(data,dict):
            raise ValueError
        if path in ("/admin/revoke","/admin/extend") and type(data.get("id")) != int:
            raise ValueError
        with closing(sqlite3.connect(DB)) as db, db:
            db.row_factory = sqlite3.Row
            result = handle(db,path,data)
        return reply(result)
    except (ValueError, OverflowError, RecursionError):
        return reply({}, "400 Bad Request")

def init():
    with closing(sqlite3.connect(DB)) as db:
        db.execute("""CREATE TABLE IF NOT EXISTS licenses(
        id INTEGER PRIMARY KEY, token TEXT UNIQUE NOT NULL, hint TEXT NOT NULL,
        expires INTEGER NOT NULL, revoked INTEGER DEFAULT 0, device TEXT)""")

if __name__ == "__main__":
    init()
    with make_server("127.0.0.1",8080,app) as server:
        server.serve_forever()
