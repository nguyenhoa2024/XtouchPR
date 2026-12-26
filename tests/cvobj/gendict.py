# Reads the predefined ArUco dictionaries of opencv_contrib 3.4.20 and writes a C header with the first rotation of each marker (the other three are computed and checked here).
import re, sys
src = sys.argv[1]
def arrays(path):
    t = open(path).read(); out = {}
    for m in re.finditer(r'static unsigned char (DICT_\w+)_BYTES\[\]\[4\]\[(\d+)\]\s*=', t):
        name, nb = m.group(1), int(m.group(2)); i = t.index('{', m.end()); depth = 0; j = i
        while True:
            c = t[j]
            if c == '{': depth += 1
            elif c == '}':
                depth -= 1
                if depth == 0: break
            j += 1
        nums = [int(x) for x in re.findall(r'\d+', re.sub(r'//[^\n]*', '', t[i:j]))]
        assert len(nums) % (4 * nb) == 0, name
        out[name] = (nb, nums)
    return out
A = arrays(src + '/predefined_dictionaries.hpp'); A.update(arrays(src + '/predefined_dictionaries_apriltag.hpp'))
def bits_of(bytes_, n):                      # Dictionary::getBitsFromByteList for one rotation
    total = n * n; bits = []; 
    for k, b in enumerate(bytes_):
        cnt = 8 if 8 * (k + 1) <= total else total - 8 * k
        for i in range(cnt): bits.append((b >> (cnt - 1 - i)) & 1)
    return bits
def rot(bits, n):                            # one step: what the tables hold as the next rotation
    return [bits[x * n + (n - 1 - y)] for y in range(n) for x in range(n)]
want = [('DICT_4X4_1000', 4, 1000), ('DICT_5X5_1000', 5, 1000), ('DICT_6X6_1000', 6, 1000), ('DICT_7X7_1000', 7, 1000), ('DICT_ARUCO', 5, 1024), ('DICT_APRILTAG_16h5', 4, 30), ('DICT_APRILTAG_25h9', 5, 35), ('DICT_APRILTAG_36h10', 6, 2320), ('DICT_APRILTAG_36h11', 6, 587)]
o = []
for name, n, count in want:
    nb, nums = A[name]; assert nb == (n * n + 7) // 8 and len(nums) == count * 4 * nb, (name, len(nums))
    rows = []
    for m in range(count):
        r = [bits_of(nums[(m * 4 + k) * nb:(m * 4 + k + 1) * nb], n) for k in range(4)]
        b = r[0]
        for k in range(1, 4):
            b = rot(b, n); assert b == r[k], (name, m, k)
        rows.append(', '.join(str(x) for x in nums[m * 4 * nb:m * 4 * nb + nb]))
    o.append('static const unsigned char MOC_ARUCO_%s[%d][%d] = {\n' % (name[5:], count, nb) + '\n'.join('    { %s },' % r for r in rows) + '\n};\n')
print('''/* The predefined marker dictionaries of OpenCV's aruco module (opencv_contrib 3.4.20, modules/aruco/src/predefined_dictionaries.hpp and predefined_dictionaries_apriltag.hpp),
   written by tests/cvobj/gendict.py: of the four rotations the upstream tables hold only the first is kept (N x N bits, row by row, eight to a byte from the high bit; the last byte holds the rest in
   its low bits). The next rotation of a marker is bit (y, x) <- bit (x, N - 1 - y); the generator checks that against upstream for every marker.
   Licence: 3-clause BSD, Copyright (C) 2013, OpenCV Foundation (see LICENSE next to this file). */
#ifndef MOC_ARUCO_DICTIONARIES_H
#define MOC_ARUCO_DICTIONARIES_H
''')
print('\n'.join(o)); print('#endif')
