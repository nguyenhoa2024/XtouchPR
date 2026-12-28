# diff.py <ours> <theirs> [exact]: lines "name number ..."; prints the results that differ and how many are the same; fails on a missing one, on another count of numbers, on a difference above 1e-3 (with "exact": on any).
import sys
def read(p): return {l.split()[0]: l.split()[1:] for l in open(p)}
a, b = read(sys.argv[1]), read(sys.argv[2]); exact = len(sys.argv) > 3; bad = same = 0
for k in b:
    if k not in a: print('MISSING', k); bad += 1; continue
    if a[k] == b[k]: same += 1; continue
    x, y = [float(v) for v in a[k]], [float(v) for v in b[k]]
    if len(x) != len(y): print('LENGTH', k, len(x), len(y)); bad += 1; continue
    d = [abs(p - q) for p, q in zip(x, y)]; m = max(d); wrong = exact or not m <= 1e-3; bad += wrong
    print('%-22s n=%-6d largest difference %.3g, %d numbers%s' % (k, len(x), m, sum(v > 0 for v in d), '   <<<<' if wrong else ''))
for k in a:
    if k not in b: print('NOT IN THE LIBRARY', k); bad += 1
print('%d results, %d of them equal in every number' % (len(b), same)); sys.exit(bool(bad) or len(b) < 100)
