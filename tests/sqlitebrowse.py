"""tests/sqlitebrowse.py — kiểm iOS/SQLiteBrowse.c qua trình điều khiển C (tests/sqlitebrowse.c).

Dùng: python3 -I tests/sqlitebrowse.py <đường dẫn trình điều khiển> <thư mục tạm>
Dựng CSDL mẫu bằng mô-đun sqlite3 của Python (cùng libsqlite3 hệ thống), gọi trình điều khiển, kiểm JSON bằng
json.loads (JSON phải luôn hợp lệ, kể cả khi dữ liệu có UTF-8 hỏng / ký tự điều khiển). In "SQLITEBROWSE OK".
"""
import json
import os
import sqlite3
import subprocess
import sys
import time

drv, tmp = sys.argv[1], sys.argv[2]
os.makedirs(tmp, exist_ok=True)
fails = 0


def check(ok, name):
    global fails
    if not ok:
        fails += 1
        print("FAIL:", name)


def call(*args, timeout=60):
    t0 = time.time()
    r = subprocess.run([drv, *map(str, args)], capture_output=True, timeout=timeout)
    dt = time.time() - t0
    check(r.returncode == 0, "trình điều khiển thoát 0 %r (ASan/UBSan/rò bộ nhớ báo qua mã thoát): %s"
          % (args[:2], r.stderr.decode("utf-8", "replace")[-400:]))
    out = r.stdout.decode("utf-8")   # phải là UTF-8 hợp lệ
    ms = None
    if args and str(args[0]).startswith("cancel-"):
        body, _, tail = out.rpartition("\nMS ")
        out, ms = body, float(tail)
    if args and str(args[0]).startswith("inflight-"):     # ms = số lần progress handler chạy (HOOK)
        body, _, tail = out.rpartition("\nHOOK ")
        out, ms = body, float(tail)
    if out.startswith("ERR: "):
        return None, out[5:].strip(), (ms if ms is not None else dt)
    return json.loads(out), None, (ms if ms is not None else dt)


def table_rows(db_path, counts=1, *pre):
    obj, err, dt = call(*pre, "tables", db_path, counts)
    return (obj["tables"] if obj else None), err, dt, obj


db = os.path.join(tmp, "mẫu #1?.sqlite")      # tên có dấu, khoảng trắng, '#', '?' (URI phải mã hoá)
for suffix in ("", "-wal", "-shm"):
    if os.path.exists(db + suffix):
        os.remove(db + suffix)
con = sqlite3.connect(db)
con.executescript("""
CREATE TABLE t1(id INTEGER PRIMARY KEY, name TEXT NOT NULL, score REAL, data BLOB, note);
CREATE TABLE "we""ird name"(x);
CREATE TABLE big(n INTEGER);
CREATE TABLE seqd(id INTEGER PRIMARY KEY AUTOINCREMENT, v);
CREATE VIEW v1 AS SELECT * FROM t1;
""")
weird_text = 'q"uote \\ back\ttab\nnl\x01ctl 😀 tiếng Việt'
long_text = "ế" * 3000                      # 9000 byte: bị cắt ở 2000 byte, không vỡ ký tự
con.execute("INSERT INTO t1 VALUES (1, 'a', 1.5, x'00ff10', NULL)")
con.execute("INSERT INTO t1 VALUES (2, ?, -0.1, x'', 9223372036854775807)", (weird_text,))
con.execute("INSERT INTO t1 VALUES (3, ?, NULL, ?, -9223372036854775808)", (long_text, bytes(range(40))))
# Văn bản UTF-8 HỎNG lưu thẳng (CAST blob AS TEXT)
con.execute("INSERT INTO t1 VALUES (4, CAST(x'61ff62c3' AS TEXT), 1e300, NULL, 'x')")
con.execute('INSERT INTO "we""ird name" VALUES (\'ok\')')
con.executemany("INSERT INTO big VALUES (?)", [(i,) for i in range(1200)])
con.execute("INSERT INTO seqd(v) VALUES (1)")
REALS = [19.99, 0.1, 4.35, 20.0, -0.0, 1e300, 1/3, 123456789.123456789, 5e-324, 1e15, 1e22, float("inf")]
con.execute("CREATE TABLE reals(r REAL)")
con.executemany("INSERT INTO reals VALUES (?)", [(x,) for x in REALS])
con.commit()
con.close()

# --- tables
tables, err, _, obj = table_rows(db)
check(err is None, "liệt kê bảng: " + str(err))
check(obj is not None and obj["immutable"] == 0, "mở thường: immutable = 0")
if tables is not None:
    names = [t["name"] for t in tables]
    check(names == sorted(names), "sắp theo tên như gốc (ORDER BY name)")
    check("v1" not in names, "khung nhìn KHÔNG liệt kê (gốc: type='table')")
    check({"t1", 'we"ird name', "big", "seqd", "sqlite_sequence"} <= set(names), "đủ bảng, kể cả tên có \" và sqlite_sequence")
    rows = {t["name"]: t["rows"] for t in tables}
    check(rows.get("t1") == 4 and rows.get("big") == 1200 and rows.get('we"ird name') == 1, "đếm dòng đúng")
    check(all(t["atleast"] == 0 for t in tables), "bảng nhỏ: không đánh dấu ≥")
    fast, err, _, _ = table_rows(db, 0)
    check(err is None and fast and [t["name"] for t in fast] == names and all(t["rows"] == -1 for t in fast),
          "counts = 0: chỉ tên, không đếm (rows = -1)")

# --- columns
def columns(db_path, table):
    obj, err, _ = call("columns", db_path, table)
    return (obj["columns"] if obj else None), err
cols, err = columns(db, "t1")
check(err is None and [c["name"] for c in cols] == ["id", "name", "score", "data", "note"], "cột t1")
if cols:
    check(cols[0]["pk"] == 1 and cols[1]["notnull"] == 1 and cols[1]["type"] == "TEXT" and cols[4]["type"] == ""
          and all(c["generated"] == 0 for c in cols), "pk/notnull/type/generated")
cols, err = columns(db, 'we"ird name')
check(err is None and cols and cols[0]["name"] == "x", "cột của bảng tên có dấu \"")
_, err, _ = call("columns", db, "v1")
check(err is not None, "khung nhìn bị từ chối")
_, err, _ = call("columns", db, "nope); DROP TABLE t1; --")
check(err is not None and "không có bảng" in err, "tên bảng lạ bị từ chối (không ghép vào SQL)")

# --- rows
page, err, _ = call("rows", db, "t1", 0, 10)
check(err is None, "đọc dòng t1: " + str(err))
if page:
    check(page["columns"] == ["id", "name", "score", "data", "note"] and page["more"] is False, "tên cột + hết trang")
    r = page["rows"]
    check(len(r) == 4, "4 dòng")
    check(r[0] == [["i", "1"], ["t", "a"], ["r", "1.5"], ["b", "3", "00ff10"], None], "kiểu ô: int/text/real/blob/null")
    check(r[1][1] == ["t", weird_text], "văn bản có \" \\ tab xuống dòng ký tự điều khiển emoji giữ nguyên qua JSON")
    check(r[1][3] == ["b", "0", ""] and r[1][4] == ["i", "9223372036854775807"], "blob rỗng + int64 lớn nhất")
    cut = r[2][1]
    check(cut[0] == "t" and len(cut) == 3 and cut[2] == 1 and len(cut[1].encode()) <= 2000 and set(cut[1]) == {"ế"},
          "văn bản dài bị cắt ≤ 2000 byte, không vỡ ký tự, có cờ cắt")
    check(r[2][3] == ["b", "40", bytes(range(16)).hex()] and r[2][4] == ["i", "-9223372036854775808"], "blob dài: số byte + 16 byte hex; int64 nhỏ nhất")
    check(r[3][1] == ["t", "a\ufffdb\ufffd"], "UTF-8 hỏng -> U+FFFD, JSON vẫn hợp lệ")
    check(float(r[3][2][1]) == 1e300, "real giữ giá trị")
    check(page["immutable"] == 0, "trang: immutable = 0")

# reals: shortest form that reads back, always looks real (R60B-07)
page, err, _ = call("rows", db, "reals", 0, 50)
got = [x[0][1] for x in page["rows"]]
check(got[:4] == ["19.99", "0.1", "4.35", "20.0"] and all(float(a) == b for a, b in zip(got, REALS)) and all(any(c in a for c in ".en") for a in got), "số thực: " + str(got))

# phân trang
page, err, _ = call("rows", db, "big", 0, 500)
check(err is None and len(page["rows"]) == 500 and page["more"] is True and page["rows"][0] == [["i", "0"]], "trang 1")
page, err, _ = call("rows", db, "big", 1000, 500)
check(err is None and len(page["rows"]) == 200 and page["more"] is False and page["rows"][-1] == [["i", "1199"]], "trang cuối")
page, err, _ = call("rows", db, "big", 5000, 10)
check(err is None and page["rows"] == [] and page["more"] is False, "quá cuối -> rỗng")
page, err, _ = call("rows", db, "big", 0, 100000)
check(err is None and len(page["rows"]) == 500, "trần 500 dòng mỗi trang")
page, err, _ = call("rows", db, "big", -5, 0)
check(err is None and len(page["rows"]) == 1 and page["rows"][0] == [["i", "0"]], "offset âm -> 0, limit < 1 -> 1")

# trần mềm 4 MiB: ô toàn ký tự điều khiển (mỗi byte -> \u00XX, 6 byte JSON) -> trang NGẮN hơn limit, more = true;
# lật trang theo số dòng thực nhận phủ đủ mọi dòng, đúng thứ tự, không trùng
fat = os.path.join(tmp, "fat.sqlite")
if os.path.exists(fat):
    os.remove(fat)
f2 = sqlite3.connect(fat)
f2.execute("CREATE TABLE f(id INTEGER PRIMARY KEY, a, b, c, d, e)")
cell = "\x01" * 2000
f2.executemany("INSERT INTO f VALUES (?,?,?,?,?,?)", [(i, cell, cell, cell, cell, cell) for i in range(150)])
f2.commit(); f2.close()
seen, off, pages, short = [], 0, 0, False
while True:
    page, err, _ = call("rows", fat, "f", off, 100)
    if err is not None:
        check(False, "trang dữ liệu lớn: " + err)
        break
    pages += 1
    ids = [int(r[0][1]) for r in page["rows"]]
    check(len(ids) >= 1, "trang không rỗng khi còn dòng")
    if page["more"] and len(ids) < 100:
        short = True
    seen += ids
    off += len(ids)
    if not page["more"] or pages > 20:
        break
check(short, "có trang ngắn hơn limit do trần mềm")
check(seen == list(range(150)), "nối các trang = đủ 150 dòng, đúng thứ tự, không trùng (%d trang)" % pages)

# --- không phải CSDL / tệp đặc biệt / không tồn tại
junk = os.path.join(tmp, "junk.db")
with open(junk, "wb") as f:
    f.write(b"day khong phai sqlite" * 100)
_, err, _, _ = table_rows(junk)
check(err is not None and "không phải cơ sở dữ liệu" in err, "tệp rác -> báo không phải CSDL")
fifo = os.path.join(tmp, "pipe.db")
if os.path.exists(fifo):
    os.remove(fifo)
os.mkfifo(fifo)
_, err, dt, _ = table_rows(fifo)
check(err is not None and "tệp thường" in err and dt < 5, "FIFO bị từ chối, không treo")
_, err, _, _ = table_rows(tmp)
check(err is not None, "thư mục bị từ chối")
_, err, _, _ = table_rows(os.path.join(tmp, "khong-co.db"))
check(err is not None, "tệp không tồn tại -> lỗi")
r = subprocess.run([drv, "nullerr"], capture_output=True, timeout=20)
check(r.returncode == 0 and b"NULLERR OK" in r.stdout, "err = NULL không crash")
empty = os.path.join(tmp, "rong.db")
open(empty, "wb").close()
tables, err, _, _ = table_rows(empty)
check(err is None and tables == [], "tệp rỗng = CSDL rỗng (như sqlite)")

# --- CSDL không bị sửa (chỉ đọc)
before = os.path.getmtime(db), os.path.getsize(db)
call("rows", db, "t1", 0, 5)
check((os.path.getmtime(db), os.path.getsize(db)) == before, "không ghi vào CSDL")

# --- WAL đang mở bởi tiến trình khác (dữ liệu chưa gộp) vẫn đọc được
wal = os.path.join(tmp, "wal.sqlite")
for suffix in ("", "-wal", "-shm"):
    if os.path.exists(wal + suffix):
        os.remove(wal + suffix)
w = sqlite3.connect(wal)
w.execute("PRAGMA journal_mode=WAL")
w.execute("CREATE TABLE k(v)")
w.execute("INSERT INTO k VALUES ('wal-row')")
w.commit()                                  # còn trong -wal (kết nối giữ mở, chưa checkpoint)
page, err, _ = call("rows", wal, "k", 0, 10)
check(err is None and page["rows"] == [[["t", "wal-row"]]], "CSDL WAL: thấy dòng chưa checkpoint: " + str(err))
w.close()

# --- CSDL WAL trong thư mục CHỈ ĐỌC, chưa có -shm: chế độ chỉ đọc thường không mở được -> dự phòng immutable=1
rodir = os.path.join(tmp, "ro dir")
os.makedirs(rodir, exist_ok=True)
os.chmod(rodir, 0o755)
ro = os.path.join(rodir, "ro.sqlite")
for suffix in ("", "-wal", "-shm"):
    if os.path.exists(ro + suffix):
        os.remove(ro + suffix)
r2 = sqlite3.connect(ro)
r2.execute("PRAGMA journal_mode=WAL")
r2.execute("CREATE TABLE z(v)")
r2.execute("INSERT INTO z VALUES ('ro-row')")
r2.commit(); r2.close()                     # đóng sạch: checkpoint, xoá -wal/-shm
os.chmod(rodir, 0o555)
try:
    plain = sqlite3.connect("file:%s?mode=ro" % ro.replace("%", "%25").replace("#", "%23").replace("?", "%3f").replace(" ", "%20"), uri=True)
    try:
        plain.execute("SELECT * FROM z").fetchall()
        plain_ok = True
    except sqlite3.Error:
        plain_ok = False
    plain.close()
    page, err, _ = call("rows", ro, "z", 0, 10)
    check(err is None and page["rows"] == [[["t", "ro-row"]]], "WAL + thư mục chỉ đọc -> dự phòng immutable đọc được: " + str(err))
    check(err is None and page["immutable"] == 1, "dự phòng bất biến được BÁO (immutable = 1)")
    check(not os.path.exists(ro + "-shm"), "không tạo tệp phụ trong thư mục chỉ đọc")
    print("ghi chú: mở chỉ đọc thường %s ở trường hợp này" % ("ĐƯỢC (nhánh dự phòng không cần)" if plain_ok else "thất bại -> nhánh dự phòng đã được dùng"))
finally:
    os.chmod(rodir, 0o755)

# --- khung nhìn độc hại trong schema không chạy (chỉ đọc bảng); bảng ảo lạ -> lỗi gọn, không treo
evil = os.path.join(tmp, "evil.db")
if os.path.exists(evil):
    os.remove(evil)
e = sqlite3.connect(evil)
e.executescript("""
CREATE TABLE ok(a);
INSERT INTO ok VALUES (1);
CREATE VIEW boom AS WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM c) SELECT x FROM c;
""")
e.commit(); e.close()
tables, err, dt, _ = table_rows(evil)
check(err is None and [t["name"] for t in tables] == ["ok"] and dt < 5, "khung nhìn đệ quy vô hạn không được chạy")

# --- R16-06: CSDL đang bị khoá ghi (BUSY) -> báo lỗi, KHÔNG lặng lẽ đổi sang chế độ bất biến
busy = os.path.join(tmp, "busy.db")
for suffix in ("", "-journal", "-wal", "-shm"):
    if os.path.exists(busy + suffix):
        os.remove(busy + suffix)
bc = sqlite3.connect(busy, isolation_level=None)
bc.execute("PRAGMA journal_mode=DELETE")
bc.execute("CREATE TABLE b(v)")
bc.execute("INSERT INTO b VALUES (1)")
bc.execute("BEGIN EXCLUSIVE")
bc.execute("INSERT INTO b VALUES (2)")
tables, err, _, obj = table_rows(busy)
check(err is not None and "khoá" in err, "CSDL đang bị khoá ghi -> báo khoá, không đọc ảnh chụp bất biến: " + str(err or obj))
bc.execute("ROLLBACK")
bc.close()

# --- R16-07: cột sinh (generated) có trong Cấu trúc như trong lưới (table_xinfo)
gen = os.path.join(tmp, "gen.db")
if os.path.exists(gen):
    os.remove(gen)
g = sqlite3.connect(gen)
g.execute("CREATE TABLE g(a INTEGER, b AS (a * 2) VIRTUAL, c AS (a + 1) STORED)")
g.execute("INSERT INTO g(a) VALUES (5)")
g.commit(); g.close()
cols, err = columns(gen, "g")
page, err2, _ = call("rows", gen, "g", 0, 10)
check(err is None and [c["name"] for c in cols] == ["a", "b", "c"] and [c["generated"] for c in cols] == [0, 1, 1],
      "cột sinh có trong Cấu trúc + cờ generated: " + str(cols))
check(err2 is None and page["columns"] == ["a", "b", "c"] and page["rows"] == [[["i", "5"], ["i", "10"], ["i", "6"]]],
      "Cấu trúc khớp cột của lưới")

# --- R16-08: cắt UTF-8 — byte hỏng sát mép cắt không nuốt ký tự hợp lệ phía sau; ký tự vắt mép bị bỏ trọn
u8 = os.path.join(tmp, "u8.db")
if os.path.exists(u8):
    os.remove(u8)
u = sqlite3.connect(u8)
u.execute("CREATE TABLE u(t)")
u.execute("INSERT INTO u VALUES (CAST(? AS TEXT))", (b"a" * 1997 + b"\xff" + b"bc" + b"d" * 100,))
u.execute("INSERT INTO u VALUES (?)", ("a" * 1999 + "ế" + "z" * 10,))
u.commit(); u.close()
page, err, _ = call("rows", u8, "u", 0, 10)
check(err is None and page["rows"][0][0] == ["t", "a" * 1997 + "\ufffd" + "bc", 1], "byte hỏng sát mép: giữ 'bc' phía sau")
check(err is None and page["rows"][1][0] == ["t", "a" * 1999, 1], "ký tự hợp lệ vắt qua mép bị bỏ trọn")

# --- R16-09: dòng kế không vừa trần cứng 8 MiB -> trả các dòng trước (more), dòng đơn > 8 MiB -> lỗi rõ
wide = os.path.join(tmp, "wide.db")
if os.path.exists(wide):
    os.remove(wide)
wd = sqlite3.connect(wide)
ncol = 400
wd.execute("CREATE TABLE w(%s)" % ",".join("c%d" % i for i in range(ncol)))
cell = "\x01" * 2000                          # ~12 KB JSON mỗi ô
q = "INSERT INTO w VALUES (%s)" % ",".join("?" * ncol)
wd.execute(q, [cell] * 320 + [None] * (ncol - 320))   # ~3,8 MB < trần mềm 4 MiB
wd.execute(q, [cell] * ncol)                          # ~4,8 MB: cộng dồn > 8 MiB
wd.execute("CREATE TABLE h(%s)" % ",".join("c%d" % i for i in range(800)))
wd.execute("INSERT INTO h VALUES (%s)" % ",".join("?" * 800), [cell] * 800)   # ~9,6 MB một dòng
wd.commit(); wd.close()
page, err, _ = call("rows", wide, "w", 0, 100)
check(err is None and len(page["rows"]) == 1 and page["more"] is True, "dòng 2 không vừa trần cứng -> trang 1 dòng, more: " + str(err))
page, err, _ = call("rows", wide, "w", 1, 100)
check(err is None and len(page["rows"]) == 1 and page["more"] is False, "trang kế đọc được dòng 2")
_, err, _ = call("rows", wide, "h", 0, 100)
check(err is not None and "quá lớn" in err, "một dòng > 8 MiB -> lỗi rõ ràng: " + str(err))

# --- R16-05 / R16-10: đếm có chặn, ngân sách chung, huỷ
large = os.path.join(tmp, "large.db")
if not os.path.exists(large):
    lg = sqlite3.connect(large)
    lg.executescript("""
    CREATE TABLE a_small(v); INSERT INTO a_small VALUES (1),(2),(3);
    CREATE TABLE b_big(v);
    WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM c LIMIT 3000000) INSERT INTO b_big SELECT x FROM c;
    CREATE TABLE c_small(v); INSERT INTO c_small VALUES (1);
    """)
    lg.commit(); lg.close()
tables, err, dt, _ = table_rows(large)
rows = {t["name"]: (t["rows"], t["atleast"]) for t in (tables or [])}
check(err is None and rows.get("b_big") == (100000, 1) and rows.get("a_small") == (3, 0) and rows.get("c_small") == (1, 0),
      "bảng 3 triệu dòng: đếm dừng ở ≥ 100 000 (%s, %.2fs)" % (rows, dt))
tables, err, _, _ = table_rows(large, 1, "-L", 300, 0)        # ngân sách 300 000 lệnh VM cho CẢ lời gọi
rows = {t["name"]: t["rows"] for t in (tables or [])}
check(err is None and rows.get("a_small") == 3 and rows.get("b_big") == -1 and rows.get("c_small") == -1,
      "hết ngân sách khi đếm: danh sách vẫn trả, bảng còn lại 'không rõ' (%s, %s)" % (rows, err))
_, err, _ = call("-L", 300, 0, "rows", large, "b_big", 2999990, 5)
check(err is not None and "quá nặng" in err, "OFFSET lớn vượt NGÂN SÁCH -> báo đúng nguyên nhân: " + str(err))
_, err, _ = call("-L", 0, 10, "rows", large, "b_big", 2999990, 5)
check(err is not None and "quá thời gian" in err, "OFFSET lớn quá HẠN 10 ms -> báo quá thời gian: " + str(err))
_, err, _ = call("cancel-rows", -1, db, "t1", 0, 10)
check(err == "đã huỷ", "token đã huỷ TRƯỚC khi gọi -> 'đã huỷ' ngay cả với truy vấn nhỏ (R17-06): " + str(err))
_, err, _ = call("cancel-tables", -1, db)
check(err == "đã huỷ", "liệt kê với token đã huỷ trước -> 'đã huỷ': " + str(err))
_, err, _ = call("cancel-columns", -1, db, "t1")
check(err == "đã huỷ", "đọc cột với token đã huỷ trước -> 'đã huỷ' (kiểm trước khi mở): " + str(err))

# --- R17-15: ngân sách CHUNG cho cả lời gọi — mỗi bảng riêng vừa ngân sách, cộng dồn thì vượt
many = os.path.join(tmp, "many.db")
if not os.path.exists(many):
    mc = sqlite3.connect(many)
    for i in range(30):
        mc.execute("CREATE TABLE t%02d(v)" % i)
        mc.execute("WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x+1 FROM c LIMIT 3000) INSERT INTO t%02d SELECT x FROM c" % i)
    mc.commit(); mc.close()
tables, err, _, _ = table_rows(many)
check(err is None and all(t["rows"] == 3000 for t in tables), "không giới hạn thêm: 30 bảng đều đếm được")
tables, err, _, _ = table_rows(many, 1, "-L", 60, 0)
counts = [t["rows"] for t in (tables or [])]
k = next((i for i, v in enumerate(counts) if v == -1), len(counts))
check(err is None and 0 < k < 30 and all(v == 3000 for v in counts[:k]) and all(v == -1 for v in counts[k:]),
      "ngân sách cộng dồn: đếm được một đoạn đầu rồi dừng (%s)" % counts)

# --- R17-10: dòng NHÌN TRƯỚC (dòng 101) có ô vượt trần độ dài -> vẫn trả 100 dòng + more; trang sau báo lỗi đúng chỗ
la = os.path.join(tmp, "lookahead.db")
if os.path.exists(la):
    os.remove(la)
lc = sqlite3.connect(la)
lc.execute("CREATE TABLE la(v)")
lc.executemany("INSERT INTO la VALUES (?)", [("r%d" % i,) for i in range(100)] + [("x" * 5000,)])
lc.commit(); lc.close()
page, err, _ = call("-C", 4096, "rows", la, "la", 0, 100)
check(err is None and len(page["rows"]) == 100 and page["more"] is True and "warning" not in page,
      "dòng nhìn trước quá lớn không làm mất trang, trang đủ -> không cảnh báo: " + str(err or page.get("warning")))
# --- R18-09: trang dừng GIỮA CHỪNG vì lỗi thật -> vẫn trả dòng đã đọc NHƯNG kèm cảnh báo (không im lặng)
page, err, _ = call("-C", 4096, "rows", la, "la", 0, 150)
check(err is None and len(page["rows"]) == 100 and page["more"] is True and "quá lớn" in page.get("warning", ""),
      "ô quá lớn giữa trang -> 100 dòng + cảnh báo: " + str(err or page.get("warning")))
page, err, _ = call("-L", 1, 0, "rows", large, "b_big", 0, 500)
check(err is None and 0 < len(page["rows"]) < 500 and page["more"] is True and "quá nặng" in page.get("warning", ""),
      "hết ngân sách giữa trang -> dòng đã đọc + cảnh báo nguyên nhân (%s, %s)" % (err, page and (len(page["rows"]), page.get("warning"))))
_, err, _ = call("-C", 4096, "rows", la, "la", 100, 100)
check(err is not None and "quá lớn" in err, "trang sau báo ô quá lớn: " + str(err))
# --- R18-10: huỷ GIỮA CHỪNG tất định — luồng khác chỉ huỷ sau khi progress handler đã chạy (câu lệnh đang chạy)
_, err, hook = call("inflight-rows", large, "b_big", 2999990, 5)
check(err == "đã huỷ" and hook >= 1, "huỷ từ luồng khác cắt truy vấn ĐANG chạy (%s, handler %s lần)" % (err, hook))
_, err, hook = call("inflight-tables", large)
check(err == "đã huỷ" and hook >= 1, "huỷ khi đang liệt kê/đếm -> 'đã huỷ' (%s, handler %s lần)" % (err, hook))

# --- damaged files: an answer that is valid JSON or an error, never a crash
import random
rnd, hurt = random.Random(7), os.path.join(tmp, "hurt.sqlite")
con = sqlite3.connect(db)
con.execute("PRAGMA wal_checkpoint(TRUNCATE)")
con.close()
whole = open(db, "rb").read()
for i in range(60):
    b = bytearray(whole)
    for _ in range(rnd.randint(1, 12)):
        b[rnd.choice([rnd.randrange(100), rnd.randrange(4096), rnd.randrange(len(b))])] = rnd.choice([0, 1, 127, 128, 255, rnd.randrange(256)])
    if i % 7 == 0:
        del b[rnd.randrange(len(b)):]
    open(hurt, "wb").write(bytes(b))
    call("tables", hurt, 1); call("columns", hurt, "t1"); call("rows", hurt, "t1", 0, 50)

print("SQLITEBROWSE OK" if fails == 0 else "SQLITEBROWSE FAIL (%d)" % fails)
sys.exit(1 if fails else 0)
