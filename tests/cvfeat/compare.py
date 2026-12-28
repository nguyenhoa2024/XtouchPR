# compare.py <theirs> <ours>: case by case, exactly. A case named in ORDER may give the same keypoints and descriptors in another order.
import sys
# more corners than max_features: the library picks the best with std::nth_element, whose leftover order is that of the C++ library; the engine follows libc++ (the phone), the oracle has libstdc++
ORDER = {'orb_few', 'orb_sf', 'orb_many', 'orb_deep', 'orb_det', 'orb_t320', 'orb_comp', 'orb_compshift', 'orb_compang', 'orb_mask', 'sift_opt'}
def read(p):
    d, c = {}, None
    for l in open(p, encoding='utf-8', errors='replace'):
        l = l.rstrip('\n')
        if l.startswith('== '): c = d[l[3:]] = []
        else: c.append(l)
    return d
def together(c):                                        # each keypoint with its descriptor
    k = c[0].split(' ')[1:]; r = c[2:]
    return sorted(zip(k, r)) if len(r) == len(k) else sorted(k)
a, b = read(sys.argv[1]), read(sys.argv[2]); same = moved = bad = empty = 0
for n, x in a.items():
    y = b.get(n, ['not run'])
    if x == y: same += 1; empty += x[:1] in (['0'], ['nil'], [''])
    elif n in ORDER and len(x) == len(y) and x[1:2] == y[1:2] and together(x) == together(y): moved += 1
    else:
        bad += 1; i = next((i for i, (p, q) in enumerate(zip(x, y)) if p != q), min(len(x), len(y))); p, q = [(v[i] if i < len(v) else 'no line').split(' ') for v in (x, y)]
        j = next((j for j, (s, t) in enumerate(zip(p, q)) if s != t), min(len(p), len(q)))
        print('FAIL %s: line %d word %d: OpenCV %s, engine %s (%d / %d words, %d / %d lines)' % (n, i, j, ' '.join(p[j:j + 2])[:120], ' '.join(q[j:j + 2])[:120], len(p), len(q), len(x), len(y)))
print('%d cases, %d the same%s%s%s' % (len(a), same, ' (%d of them with nothing found)' % empty if empty else '', ', %d in another order' % moved if moved else '', ', %d DIFFERENT' % bad if bad else ''))
sys.exit(bad > 0 or not a)
