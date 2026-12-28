# Colour test pictures (PPM, stored blue first as the matrices are) for grab_cut; the list of cases goes to gc.txt: name x y w h rounds.
# The command refuses a rectangle that leaves the picture ("invalid rectangle", as the original answers) while the library cuts it to the picture: gc.txt has the cut one, so that both sides compute
# the same, and gcbad.txt the refused ones (name x y w h), which gc.lua asks for between the cases: a refused call may not take a number from the random numbers of the calls after it.
import random, math, sys
random.seed(11); D = sys.argv[1]; cases = []; bad = []; size = {}
for i in range(24):
    w, h = random.randint(12, 70), random.randint(12, 60)
    bg = [random.randint(0, 255) for _ in range(3)]; fg = [random.randint(0, 255) for _ in range(3)]; noise = random.choice([0, 2, 8, 20, 40])
    x0, y0 = random.randint(1, w // 3), random.randint(1, h // 3); x1, y1 = random.randint(w // 2, w - 2), random.randint(h // 2, h - 2); kind = i % 4
    px = bytearray()
    for y in range(h):
        for x in range(w):
            if kind == 0: inside = x0 <= x <= x1 and y0 <= y <= y1
            elif kind == 1: inside = ((x - (x0 + x1) / 2) / ((x1 - x0) / 2 + .1)) ** 2 + ((y - (y0 + y1) / 2) / ((y1 - y0) / 2 + .1)) ** 2 <= 1
            elif kind == 2: inside = x0 <= x <= x1 and y0 <= y <= y1 and (x + y) % 7 < 5
            else: inside = False
            c = fg if inside else bg
            if kind == 3: c = [int(127 + 100 * math.sin(x * .3 + k)) for k in range(3)]
            for k in range(3): px.append(max(0, min(255, c[k] + (random.randint(-noise, noise) if noise else 0))))
    open('%s/gc%02d.ppm' % (D, i), 'wb').write(b'P6\n%d %d\n255\n' % (w, h) + bytes(px))
    m = random.randint(0, 3); size['gc%02d' % i] = (w, h)
    cases.append('gc%02d %d %d %d %d %d' % (i, max(0, x0 - m), max(0, y0 - m), x1 - x0 + 1 + 2 * m, y1 - y0 + 1 + 2 * m, random.choice([1, 1, 2, 3, 5, 0])))
cases += ['gc00 -5 -5 30 30 1', 'gc01 3 3 1000 1000 2', 'gc02 1 1 3 3 1', 'gc05 0 0 5 5 4', 'gc00 2 2 8 8 1', 'gc00 2 2 8 8 1']
for i, c in enumerate(cases):
    n, x, y, w, h, r = c.split(); x, y, w, h = int(x), int(y), int(w), int(h); W, H = size[n]
    if x < 0 or y < 0 or x + w > W or y + h > H:
        bad.append('%s %d %d %d %d' % (n, x, y, w, h)); x, y = max(x, 0), max(y, 0); cases[i] = '%s %d %d %d %d %s' % (n, x, y, min(w, W - x), min(h, H - y), r)
W, H = size['gc00']; bad += ['gc00 %d %d %d %d' % q for q in ((-1, 0, 5, 5), (0, -1, 5, 5), (1, 1, W, 5), (1, 1, 5, H), (W, 0, 1, 1), (3, 3, 0, 4), (3, 3, 4, 0), (3, 3, -2, 4))]
open(D + '/gc.txt', 'w').write('\n'.join(cases) + '\n'); open(D + '/gcbad.txt', 'w').write('\n'.join(bad) + '\n')
