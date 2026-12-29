"""ZIP do Python tạo (không qua mã của ứng dụng) + kiểm tệp ZIP ứng dụng tạo ra bằng zipfile."""
import os, struct, sys, zipfile
d = sys.argv[1]
def aes(path):                                          # mục đầu: phương thức 99, trường phụ 0x9901 = AES-256 (AE-1/AE-2)
    i = zipfile.ZipFile(path).infolist()[0]; e, k = i.extra, 0
    while k + 4 <= len(e):
        t, n = struct.unpack("<HH", e[k:k + 4])
        if t == 0x9901: return i.compress_type == 99 and bool(i.flag_bits & 1) and e[k + 8] == 3
        k += 4 + n
    return False
if len(sys.argv) > 3 and sys.argv[3] == "--aes": sys.exit(0 if aes(sys.argv[2]) else 1)
if len(sys.argv) > 2:                                   # verify <zip> <tên=nội dung>...
    z = zipfile.ZipFile(sys.argv[2]); assert z.testzip() is None
    got = {i.filename: z.read(i) for i in z.infolist()}
    for want in sys.argv[3:]:
        k, _, v = want.partition("=")
        assert k in got and got[k] == v.encode(), (k, got.get(k))
    print("ZIP OK", len(got)); sys.exit(0)
def make(name, entries, comp=zipfile.ZIP_DEFLATED):
    with zipfile.ZipFile(os.path.join(d, name), "w", comp) as z:
        for n, b in entries: z.writestr(n, b)
make("tot.zip", [("ảnh/hình 1.jpg", b"\xff\xd8jpg"), ("ảnh/", b""), ("ảnh/sâu/phim.mp4", b"\0" * 70000), ("rỗng/", b""), ("a.lua", b"return 1"), ("__MACOSX/._a.lua", b"x"), (".DS_Store", b"x"), ("ảnh/._hình", b"x")])
make("xau1.zip", [("../thoat.txt", b"x")]); make("xau2.zip", [("a/../../b", b"x")]); make("tuyetdoi.zip", [("/etc/x", b"x")])
make("trung.zip", [("A.txt", b"1"), ("a.txt", b"2")]); make("de.zip", [("a", b"1"), ("a/b", b"2")]); make("trong.zip", []); make("nhieu.zip", [("f%05d.txt" % i, b"%d" % i) for i in range(6000)], zipfile.ZIP_STORED)
make("quanhieu.zip", [("%d" % i, b"") for i in range(20001)], zipfile.ZIP_STORED)
with open(os.path.join(d, "hong.zip"), "wb") as f: f.write(open(os.path.join(d, "tot.zip"), "rb").read()[:-40])
b = bytearray(open(os.path.join(d, "tot.zip"), "rb").read()); i = b.find(b"\xff\xd8jpg"); b[i:i + 1] = b"\x00" if i >= 0 else b[i:i + 1]
z = zipfile.ZipFile(os.path.join(d, "tot.zip")); info = z.getinfo("a.lua"); off = info.header_offset + 30 + len("a.lua"); b[off] ^= 0x40
open(os.path.join(d, "crc.zip"), "wb").write(bytes(b))
# tên có NUL ở giữa; tên dài 5000 byte; tổng tên quá 16 MiB; quá 50 000 mục (bị chặn ngay trong C, trước khi cấp phát)
b = bytearray(open(os.path.join(d, "tot.zip"), "rb").read()); open(os.path.join(d, "nul.zip"), "wb").write(bytes(b).replace(b"a.lua", b"a\0lua"))
make("dai.zip", [("x" * 5000, b"1"), ("ok.txt", b"2")]); make("tenlon.zip", [("%06d" % i + "y" * 60000, b"") for i in range(300)], zipfile.ZIP_STORED); make("dongmuc.zip", [("%x" % i, b"") for i in range(50001)], zipfile.ZIP_STORED)
make("tronlan.zip", [("a", b"1" * 5000), ("hong", b"KHONG-NEN-MOC-" * 40), ("b", b"2" * 5000), ("c", b"3")], zipfile.ZIP_STORED)
b = bytearray(open(os.path.join(d, "tronlan.zip"), "rb").read()); b[b.find(b"KHONG-NEN-MOC-") + 100] ^= 1; open(os.path.join(d, "tronlan.zip"), "wb").write(bytes(b))
make("nguoidung.zip", [("._ghi chú", b"n"), (".DS_Store", b"d"), ("__MACOSX/tệp thật.txt", b"t"), ("__MACOSX/._tệp thật.txt", b"x"), ("con/._x", b"y")])
make("nhieuthumuc.zip", [("d%05d/" % i, b"") for i in range(9000)] + [("d%05d/f" % i, b"x") for i in range(9000)], zipfile.ZIP_STORED)
make("gbk.zip", [("ZZZZ.txt", b"1"), ("Y.txt", b"2"), ("ế.txt", b"3")]); b = open(os.path.join(d, "gbk.zip"), "rb").read().replace(b"ZZZZ", "中文".encode("gbk")).replace(b"Y.txt", "é.txt".encode("cp437")); open(os.path.join(d, "gbk.zip"), "wb").write(b)
make("phinh.zip", [("to.bin", b"\0" * (8 << 20))]); b = open(os.path.join(d, "phinh.zip"), "rb").read().replace(struct.pack("<I", 8 << 20), struct.pack("<I", 5)); open(os.path.join(d, "phinh.zip"), "wb").write(b)       # says 5 bytes, holds 8 MiB
print("FIXTURES OK")
