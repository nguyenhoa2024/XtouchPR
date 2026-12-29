# damaged.py <language file> <out folder>: files d_<name>.traineddata, each with one part of the language file changed so that its numbers lead outside of the tables. Prints the names.
import os, struct, sys
UNICHARSET, INTTEMP, CUTOFFS, NORMPROTO, SHAPES = 1, 3, 4, 5, 13
data = open(sys.argv[1], 'rb').read(); n = struct.unpack_from('<i', data)[0]; at = struct.unpack_from('<%dq' % n, data, 4); ends = sorted(a for a in at if a >= 0) + [len(data)]
parts = {i: data[a:ends[ends.index(a) + 1]] for i, a in enumerate(at) if a >= 0}
def write(name, changed):
    p = {**parts, **changed}; count = max(n, max(p) + 1); head, body = struct.pack('<i', count), b''; start = 4 + 8 * count
    for i in range(count): head += struct.pack('<q', start + len(body) if i in p else -1); body += p.get(i, b'')
    open(os.path.join(sys.argv[2], 'd_%s.traineddata' % name), 'wb').write(head + body); print('d_' + name)
lines = parts[UNICHARSET].split(b'\n'); count = int(lines[0])
def letters(name, change): l = list(lines); change(l); write(name, {UNICHARSET: b'\n'.join(l)})
def put(i, v): return lambda l: l.__setitem__(i, v)
def field(i, v): return lambda l: l.__setitem__(20, b' '.join(l[20].split(b' ')[:i] + [v] + l[20].split(b' ')[i + 1:]))
letters('no_letters', put(0, b'0')); letters('fewer_than_none', put(0, b'-5')); letters('billions', put(0, b'2000000000'))
letters('same_letter', lambda l: l.__setitem__(slice(2, count), [l[1 + 1]] * (count - 2))); letters('long_letter', put(count - 1, b'x' * 60 + lines[count - 1][1:]))
last = len(lines[20].split(b' ')) - 1; letters('other_case', field(last if last < 5 else 4, b'-70000'))
norm = parts[NORMPROTO].split(b'\n'); write('one_size', {NORMPROTO: b'1\n' + b'linear essential -0.25 0.75\n' + b''.join(b'%s 1\nsignificant elliptical 1\n0.5\n0.1\n' % l.split()[0] for l in lines[1:count + 1])})
def shape(*pairs): return struct.pack('<BBI', 1, 1, len(pairs)) + b''.join(struct.pack('<iI', u, len(f)) + struct.pack('<%di' % len(f), *f) for u, f in pairs)
def shapes(name, *s, number=None): write(name, {SHAPES: struct.pack('<I', len(s) if number is None else number) + b''.join(s), CUTOFFS: struct.pack('<I', 4000) + struct.pack('<4000H', *[200] * 4000) + parts[CUTOFFS]})
many = [shape((3, (0,)))] * 3000
shapes('few_shapes', shape((3, (0,)))); shapes('letter_of_a_shape', *[shape((900000000, (0,)))] * 3000); shapes('negative_letter', *[shape((-90000000, (0,)))] * 3000)
shapes('empty_shape', *[shape()] * 3000); shapes('shape_without_font', *[shape((3, ()))] * 3000); shapes('missing_shape', *[b'\0'] * 3000); shapes('billions_of_shapes', number=0xfffffff0)
write('few_limits', {SHAPES: struct.pack('<I', 3000) + b''.join(many), CUTOFFS: struct.pack('<I', 0) + parts[CUTOFFS]})
