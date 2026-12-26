# Test pictures (PGM) for line segments: polygons, lines, gradients, noise; deterministic.
import random, math, sys
random.seed(7)
def save(name, w, h, px): open(sys.argv[1] + '/' + name + '.pgm', 'wb').write(b'P5\n%d %d\n255\n' % (w, h) + bytes(px))
def poly(w, h, pts, fg, bg, noise=0, blur=0):
    px = []
    for y in range(h):
        for x in range(w):
            inside = False; n = len(pts)
            for i in range(n):
                x1, y1 = pts[i]; x2, y2 = pts[(i + 1) % n]
                if (y1 > y + 0.5) != (y2 > y + 0.5) and x + 0.5 < (x2 - x1) * (y + 0.5 - y1) / (y2 - y1) + x1: inside = not inside
            v = fg if inside else bg
            if noise: v += random.randint(-noise, noise)
            px.append(max(0, min(255, v)))
    return px
k = 0
for i in range(40):
    w, h = random.randint(40, 200), random.randint(40, 160)
    n = random.randint(3, 6); cx, cy, r = w / 2, h / 2, min(w, h) * random.uniform(0.2, 0.45); a0 = random.uniform(0, 6.28)
    pts = [(cx + r * math.cos(a0 + 6.2832 * j / n) * random.uniform(0.7, 1.2), cy + r * math.sin(a0 + 6.2832 * j / n) * random.uniform(0.7, 1.2)) for j in range(n)]
    save('lsd%02d' % i, w, h, poly(w, h, pts, random.randint(120, 255), random.randint(0, 100), random.choice([0, 0, 3, 10, 25])))
for i in range(40, 50):   # smooth gradients and stripes
    w, h = random.randint(30, 120), random.randint(30, 120); f = random.uniform(0.05, 0.6); a = random.uniform(0, 3.14)
    save('lsd%02d' % i, w, h, [int(127 + 120 * math.sin(f * (x * math.cos(a) + y * math.sin(a)))) for y in range(h) for x in range(w)])
for i, (w, h) in enumerate([(1, 1), (2, 2), (3, 7), (8, 8), (5, 40), (40, 5), (16, 16), (300, 2)]):
    save('lsd%02d' % (50 + i), w, h, [random.randint(0, 255) if i % 2 else (255 if x > w // 2 else 0) for y in range(h) for x in range(w)])
save('lsd58', 320, 240, [random.randint(0, 255) for _ in range(320 * 240)])
save('lsd59', 240, 320, poly(240, 320, [(20, 30), (200, 50), (220, 280), (40, 300)], 200, 30, 4))
