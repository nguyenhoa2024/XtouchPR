# pixels.py <out folder> <picture.png>…: rows of B, G, R, A, colours multiplied by alpha, after a line "width height"; and noise.bgra. Reads PNG (8 bits, red green blue alpha, no interlace) by itself.
import os, struct, sys, zlib
def rows(p):
    b = open(p, 'rb').read(); at, data = 8, b''
    while at < len(b):
        n, k = struct.unpack('>I4s', b[at:at + 8]); body = b[at + 8:at + 8 + n]; at += 12 + n
        if k == b'IHDR': w, h, depth, kind, _, _, lace = struct.unpack('>IIBBBBB', body); assert (depth, kind, lace) == (8, 6, 0), p
        elif k == b'IDAT': data += body
    d = zlib.decompress(data); old, out, s = bytearray(w * 4), bytearray(), w * 4
    for y in range(h):
        f, r = d[y * (s + 1)], bytearray(d[y * (s + 1) + 1:(y + 1) * (s + 1)])
        for i in range(s):
            a, u, c = r[i - 4] if i > 3 else 0, old[i], old[i - 4] if i > 3 else 0
            if f == 1: v = a
            elif f == 2: v = u
            elif f == 3: v = (a + u) >> 1
            elif f == 4: q = a + u - c; pa, pb, pc = abs(q - a), abs(q - u), abs(q - c); v = a if pa <= pb and pa <= pc else u if pb <= pc else c
            else: v = 0
            r[i] = (r[i] + v) & 255
        old = r
        for x in range(0, s, 4): m = r[x + 3]; out += bytes(((r[x + 2] * m + 127) // 255, (r[x + 1] * m + 127) // 255, (r[x] * m + 127) // 255, m))
    return w, h, bytes(out)
for p in sys.argv[2:]:
    w, h, d = rows(p); open(os.path.join(sys.argv[1], os.path.basename(p)[:-4] + '.bgra'), 'wb').write(b'%d %d\n' % (w, h) + d)
s, o = 1, bytearray()
for i in range(700 * 1200): s = (s * 1103515245 + 12345) & 0x7fffffff; v = s >> 16 & 255; o += bytes((v, v, v, 255))
open(os.path.join(sys.argv[1], 'noise.bgra'), 'wb').write(o)
