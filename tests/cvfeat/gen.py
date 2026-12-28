# gen.py <cases.txt> <folder>: the pictures (PGM) and the data files of the comparisons of image.cv's features2d and calib3d with OpenCV, and one list for each group, <group>.txt, that cases.lua and
# oracle.cpp both read. Lines:  name picture mode options,by,comma|- mask,by,comma|-      robust: name robust kind method threshold iterations confidence refinements points      match: name match norm cross k query train
import random, struct, sys
D = sys.argv[2] + '/'; made = {}; lists = {}
def pgm(name, w, h, px): open(D + name, 'wb').write(b'P5\n%d %d\n255\n' % (w, h) + bytes(px))
def tex(w, h, seed):                                    # rectangles and discs over a gradient, a little noise
    s = [seed]
    def rnd(n): s[0] = (s[0] * 1103515245 + 12345) % 2147483648; return (s[0] >> 8) % n
    px = [(x * 2 + y) % 256 // 4 + 40 for y in range(h) for x in range(w)]
    for i in range(1, 41):
        x0, y0, a, b, v = rnd(w), rnd(h), 5 + rnd(40), 5 + rnd(40), rnd(256)
        if i % 3 == 0:
            for y in range(max(0, y0 - a), min(h - 1, y0 + a) + 1):
                for x in range(max(0, x0 - a), min(w - 1, x0 + a) + 1):
                    if (x - x0) ** 2 + (y - y0) ** 2 <= a * a: px[y * w + x] = v
        else:
            for y in range(y0, min(h - 1, y0 + b) + 1):
                for x in range(x0, min(w - 1, x0 + a) + 1): px[y * w + x] = v
    return [max(0, min(255, v + rnd(9) - 4)) for v in px]
def blobs():
    o = []
    for y in range(120):
        for x in range(160):
            v = 0x404040
            if 20 <= x < 60 and 20 <= y < 50: v = 0xf0f0f0
            if 80 <= x < 130 and 60 <= y < 100: v = 0x2040c0
            if (x - 40) ** 2 + (y - 85) ** 2 <= 196: v = 0
            if 90 <= x < 100 and 15 <= y < 45: v = 0xffff00
            if 110 <= x < 150 and 20 <= y < 40 and (x // 5 + y // 5) % 2 == 0: v = 0xffffff
            o.append(((v >> 16) * 4899 + (v >> 8 & 255) * 9617 + (v & 255) * 1868 + 8192) >> 14)
    return o
def dots(w, h, seed):                                   # ellipses, light and dark, some cut by the edge
    r = random.Random(seed); px = [130 + (x + y) % 5 for y in range(h) for x in range(w)]
    for i in range(30):
        cx, cy, a, b, v = r.uniform(0, w), r.uniform(0, h), r.uniform(2, 14), r.uniform(2, 14), r.choice((0, 20, 60, 90, 180, 255))
        for y in range(h):
            for x in range(w):
                if ((x - cx) / a) ** 2 + ((y - cy) / b) ** 2 <= 1: px[y * w + x] = v
    return px
def picture(text):
    if text not in made:
        t = text.split(); a = [int(v) for v in t[1:]]; made[text] = '-'.join(t) + '.pgm'
        if t[0] == 'tex': pgm(made[text], a[0], a[1], tex(*a))
        elif t[0] == 'dots': pgm(made[text], a[0], a[1], dots(*a))
        elif t[0] == 'flat': pgm(made[text], a[0], a[1], [a[2]] * (a[0] * a[1]))
        else: pgm(made[text], 160, 120, blobs())
    return made[text]
for l in open(sys.argv[1], encoding='utf-8'):
    if l.startswith('#') or not l.strip(): continue
    g, name, pic, mode, opts, mask = [v.strip() for v in l.rstrip('\n').split('|')]
    lists.setdefault(g, []).append(' '.join((g + '_' + name, g, picture(pic), mode, opts.replace(' ', ',') or '-', mask.replace(' ', ',') or '-')))
# ---------- calib3d: point pairs with outliers ----------
r = random.Random(5); lines = lists.setdefault('calib', []); f32 = lambda v: struct.unpack('f', struct.pack('f', v))[0]
for i in range(60):
    n = r.choice((2, 3, 4, 4, 5, 6, 8, 12, 20, 50, 120)); wrong = r.choice((0, 0, .1, .3, .5)); noise = r.choice((0, .2, 1)); kind = ('homography', 'affine', 'partial')[i % 3]; at = []
    a, b, c, d = 1 + r.uniform(-.4, .4), r.uniform(-.4, .4), r.uniform(-.4, .4), 1 + r.uniform(-.4, .4); g, h = (r.uniform(-1e-3, 1e-3), r.uniform(-1e-3, 1e-3)) if kind == 'homography' else (0, 0)
    if kind == 'partial': c, d = -b, a
    for k in range(n):
        x, y = r.uniform(0, 400), r.uniform(0, 300); z = g * x + h * y + 1; u, v = (a * x + b * y + 30) / z + r.gauss(0, noise), (c * x + d * y - 20) / z + r.gauss(0, noise)
        if r.random() < wrong: u, v = r.uniform(-100, 500), r.uniform(-100, 400)
        if i % 7 == 6: x, y, u, v = round(x), round(y), round(u), round(v)
        at.append(' '.join('%.9g' % f32(q) for q in (x, y, u, v)))
    open(D + 'points%02d.txt' % i, 'w').write('\n'.join(at) + '\n')
    lines.append('calib_%02d robust %s %s %g %d %g %d points%02d.txt' % (i, kind, r.choice(('ransac', 'ransac', 'lmeds')), r.choice((3, 3, 1, 10)), r.choice((2000, 2000, 50, 1)), r.choice((.995, .99, .9)), r.choice((10, 10, 0, 3)), i))
# ---------- features2d: matchers ----------
def matrix(name, rows, cols, kind):
    v = [r.randrange(256) if kind == 'u' else f32(r.uniform(-100, 400)) for _ in range(rows * cols)]
    if kind == 'u' and rows > 4: v[cols:2 * cols] = v[:cols]             # equal rows: the first one wins
    open(D + name, 'wb').write(('%d %d %s\n' % (rows, cols, kind)).encode() + (bytes(v) if kind == 'u' else struct.pack('<%df' % len(v), *v)))
lines = lists.setdefault('match', [])
for i, (q, t, c) in enumerate(((6, 9, 11), (5, 7, 4), (40, 60, 32), (30, 25, 61), (20, 33, 64), (12, 12, 128), (3, 50, 1), (9, 10, 7))):
    for kind in 'uf':
        matrix('q%d%s' % (i, kind), q, c, kind); matrix('t%d%s' % (i, kind), t, c, kind)
        for norm in ('l2', 'l1') + (('hamming', 'hamming2') if kind == 'u' else ()):
            for cross, k in ((0, 0), (0, 1), (0, 3), (0, t + 5), (1, 0), (1, 1)): lines.append('match_%d%s_%s_%d_%d match %s %d %d q%d%s t%d%s' % (i, kind, norm, cross, k, norm, cross, k, i, kind, i, kind))
        # few rows, all of them asked for: the approximate search has to find every one, so the distances are the exact ones
        if t <= 12: lines.append('flann_%d%s match %s 0 %d q%d%s t%d%s' % (i, kind, 'kdtree' if kind == 'f' else 'lsh', t, i, kind, i, kind))
# ---------- calib3d: method rho, a list of its own ----------
r = random.Random(28); lines = lists.setdefault('rho', [])
for i in range(40):
    n = r.choice((4, 5, 7, 8, 12, 20, 50, 120, 300)); wrong = r.choice((0, .1, .3, .5)); noise = r.choice((0, .2, 1)); at = []
    a, b, c, d = 1 + r.uniform(-.4, .4), r.uniform(-.4, .4), r.uniform(-.4, .4), 1 + r.uniform(-.4, .4); g, h = r.uniform(-1e-3, 1e-3), r.uniform(-1e-3, 1e-3)
    for _ in range(n):
        x, y = r.uniform(0, 400), r.uniform(0, 300); z = g * x + h * y + 1; u, v = (a * x + b * y + 20) / z + r.gauss(0, noise), (c * x + d * y - 10) / z + r.gauss(0, noise)
        if r.random() < wrong: u, v = r.uniform(0, 400), r.uniform(0, 300)
        at.append('%.9g %.9g %.9g %.9g' % tuple(map(f32, (x, y, u, v))))
    open(D + 'rho%02d.txt' % i, 'w').write('\n'.join(at) + '\n')
    lines.append('rho_%02d robust homography rho %g %d %g 10 rho%02d.txt' % (i, r.choice((3, 3, 1, 10)), r.choice((2000, 2000, 50, 1)), r.choice((.995, .99, .9)), i))
# ---------- imgproc: kernels with gaps, hit-miss, INTER_LINEAR_EXACT, warps and remap ----------
# name img width height channels kind seed  erode|dilate|hit kw kh times kernel | exact dw dh | resize dw dh interpolation | affine|perspective|remap numbers dw dh interpolation border
r = random.Random(9); lines = lists.setdefault('img', []); KINDS = ('uint8', 'int8', 'uint16', 'int16', 'int32', 'float32', 'float64')
def img(*a): lines.append('img_%03d img %s' % (len(lines), ' '.join(str(v) for v in a)))
for i in range(48):
    kw, kh = r.choice(((3, 3), (5, 3), (4, 4), (2, 3), (7, 5), (1, 4), (6, 1))); k = ''.join(r.choice('011') for _ in range(kw * kh)) if i % 8 else '0' * (kw * kh)
    img(r.choice((9, 23, 40)), r.choice((7, 16, 31)), r.choice((1, 3, 4)), r.choice(('uint8', 'uint8', 'uint16', 'int16', 'float32', 'float64')), i, ('erode', 'dilate')[i % 2], kw, kh, r.choice((1, 1, 2, 3)), k)
for i in range(24): kw, kh = r.choice(((3, 3), (5, 3), (2, 2), (3, 4))); img(23, 17, 1, 'uint8', i, 'hit', kw, kh, r.choice((1, 1, 2)), ''.join(r.choice('01-0') for _ in range(kw * kh)) if i % 6 else ('0', '1', '-', '0')[i // 6] * (kw * kh))
for i in range(60): w, h = r.choice(((9, 7), (24, 18), (1, 5), (40, 31), (2, 2))); dw, dh = r.choice(((w * 2, h * 2), (max(1, w // 2), max(1, h // 2)), (13, 11), (w, 1), (37, 50), (5, 40))); img(w, h, r.choice((1, 2, 3, 4, 5)), KINDS[i % 7], i, 'exact', dw, dh)
for i in range(240):
    how = (0, 1, 2, 4, 3)[i % 5]; b = (0, 1, 2, 4, 3, 5)[i // 5 % 6]; op = ('affine', 'perspective', 'remap', 'affine')[i // 30 % 4]; kind = KINDS[r.choice((0, 0, 0, 2, 3, 5, 6))] if how else r.choice(KINDS); w, h = r.choice(((9, 7), (40, 31), (23, 50), (3, 3)))
    m = [1 + r.uniform(-.5, .5), r.uniform(-.6, .6), r.uniform(-9, 9), r.uniform(-.6, .6), 1 + r.uniform(-.5, .5), r.uniform(-9, 9)] if i % 9 else [1, 0, 2, 0, 1, 1]
    img(w, h, r.choice((1, 1, 2, 3, 4)), kind, i, op, *[repr(v) for v in ([] if op == 'remap' else m if op == 'affine' else m + [r.uniform(-.01, .01), r.uniform(-.01, .01), 1])], *r.choice(((w, h), (33, 20), (80, 12))), how, b)
for i in range(160): w, h = r.choice(((9, 7), (24, 18), (3, 5), (40, 31), (2, 2))); dw, dh = r.choice(((w * 2, h * 2), (max(1, w // 2), max(1, h // 2)), (13, 11), (w, 1), (37, 50), (5, 40))); img(w, h, r.choice((1, 2, 3, 4)), ('uint16', 'int16', 'float32', 'float64', 'uint8')[i % 5], i, 'resize', dw, dh, (1, 2, 4, 3)[i // 5 % 4])
for i in range(30):      # places in the middle between two steps: the library rounds sixteen of a row away from zero and the rest to even
    f = r.choice((.5, 1.5, .25)) if i % 3 == 0 else r.randrange(1, 64, 2) / 64.; img(23, 17, r.choice((1, 3)), r.choice(('uint8', 'uint16', 'float32')), i, 'perspective' if i % 5 else 'affine', *[repr(v) for v in [1, 0, -f, 0, 1, f - 3] + ([0, 0, 1] if i % 5 else [])], *r.choice(((37, 20), (16, 12), (9, 30))), i % 3, r.choice((0, 1, 4)))
for g, l in lists.items(): open(D + g + '.txt', 'w').write('\n'.join(l) + '\n')
