#!/usr/bin/env python3
"""Small ncnn models (.param text, .bin weights) for tests/ncnn/*.lua, written by hand in ncnn's public file format:  python3 -I tests/ncnn/models.py <folder>
   a      in0 {3,5,4} -> Convolution 3x3 (2 maps, pad 1) -> ReLU -> [global mean -> InnerProduct (3) -> Softmax = out0] and [Sigmoid = out1]; a_expect.txt holds what the formulas of these layers give
   det    a detector with a fixed answer {6,8}: the rows of tests/ort/models.py `det` (x, y, w, h, two classes)
   rec    a recogniser of text lines that always reads "abc": {6,5};  ocrdet: a detector of text with one bright rectangle {1,64,64}"""
import math, os, struct, sys
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
def save(name, param, blobs):
    open(os.path.join(out, name + '.param'), 'w').write('\n'.join(param) + '\n')
    with open(os.path.join(out, name + '.bin'), 'wb') as f:
        for tagged, values in blobs:
            if tagged: f.write(struct.pack('<I', 0))                         # weights of a layer start with a tag: 0 = plain float32
            f.write(struct.pack('<%df' % len(values), *values))
f32 = lambda v: struct.unpack('<f', struct.pack('<f', v))[0]

# ---- a ----
cw = [((i * 37 % 19) - 9) / 16 for i in range(54)]; cb = [0.25, -0.5]; fw = [((i * 5 % 7) - 3) / 8 for i in range(6)]; fb = [0.125, -0.25, 0.5]
save('a', ['7767517', '8 9',
    'Input            in0      0 1 in0',
    'Convolution      conv0    1 1 in0 c0 0=2 1=3 2=1 3=1 4=1 5=1 6=54',
    'ReLU             relu0    1 1 c0 r0',
    'Split            sp0      1 2 r0 r0a r0b',
    'Pooling          pool0    1 1 r0a p0 0=1 4=1',
    'InnerProduct     fc0      1 1 p0 f0 0=3 1=1 2=6',
    'Softmax          sm0      1 1 f0 out0 0=0 1=1',
    'Sigmoid          sg0      1 1 r0b out1'], [(True, cw), (False, cb), (True, fw), (False, fb)])
C, H, W = 3, 5, 4
x = [((i * 13 % 23) - 11) / 8 for i in range(C * H * W)]
at = lambda c, y, xx: x[(c * H + y) * W + xx] if 0 <= y < H and 0 <= xx < W else 0.0
conv = [[[cb[m] + sum(cw[((m * C + c) * 3 + ky) * 3 + kx] * at(c, y + ky - 1, xx + kx - 1) for c in range(C) for ky in range(3) for kx in range(3)) for xx in range(W)] for y in range(H)] for m in range(2)]
relu = [[[max(v, 0.0) for v in row] for row in m] for m in conv]
mean = [sum(sum(row) for row in m) / (H * W) for m in relu]
fc = [fb[k] + sum(fw[k * 2 + m] * mean[m] for m in range(2)) for k in range(3)]
top = max(fc); e = [math.exp(v - top) for v in fc]; soft = [v / sum(e) for v in e]
sig = [1 / (1 + math.exp(-v)) for m in relu for row in m for v in row]
with open(os.path.join(out, 'a_expect.txt'), 'w') as f:
    for name, values in (('in0', x), ('c0', [v for m in conv for row in m for v in row]), ('p0', mean), ('f0', fc), ('out0', soft), ('out1', sig)): f.write(name + ' ' + ' '.join('%.9g' % v for v in values) + '\n')

# ---- models with a fixed answer: the mean of every colour (3 numbers) -> InnerProduct with weights 0, so the answer is its bias -> the shape wanted ----
def fixed(name, values, w, h, c=0):
    n = len(values); shape = '0=%d 1=%d' % (w, h) + (' 2=%d' % c if c else '')
    save(name, ['7767517', '4 4',
        'Input            in0      0 1 in0',
        'Pooling          mean     1 1 in0 m 0=1 4=1',
        'InnerProduct     answer   1 1 m a 0=%d 1=1 2=%d' % (n, 3 * n),
        'Reshape          shape    1 1 a out0 ' + shape], [(True, [0.0] * (3 * n)), (False, values)])
yrows = [[20, 20, 16, 16, .9, .05], [21, 21, 16, 16, .8, .05], [44, 40, 10, 20, .1, .7], [5, 5, 2, 2, .01, .01]] + [[9, 9, 2, 2, .01, .01]] * 4
fixed('det', [r[k] for k in range(6) for r in yrows], 8, 6)
crows = [[20, 20, 16, 16, .9, .05], [21, 21, 16, 16, .05, .8], [44, 40, 10, 20, .1, .7], [5, 5, 2, 2, .01, .01]] + [[9, 9, 2, 2, .01, .01]] * 4      # two boxes of different classes at one place
fixed('clash', [r[k] for k in range(6) for r in crows], 8, 6)
fixed('rec', [6.0 if k == i else 0.0 for i in [1, 1, 2, 0, 3, 0] for k in range(5)], 5, 6)
fixed('ocrdet', [0.9 if (16 <= y < 32 and 8 <= xx < 40) else 0.0 for y in range(64) for xx in range(64)], 64, 64, 1)
# keypoints and masks: the numbers of tests/ort/models.py `pose`, `seg`; the original was asked with them on 26 Dec 2026
def fixed2(name, outs):
    param = ['7767517', '', 'Input            in0      0 1 in0', 'Pooling          mean     1 1 in0 m 0=1 4=1']; blobs = 2; src = ['m']; data = []
    if len(outs) > 1: param.append('Split            sp       1 2 m m1 m2'); src = ['m1', 'm2']; blobs = 4
    for i, (v, shape) in enumerate(outs):
        param += ['InnerProduct     answer%d  1 1 %s a%d 0=%d 1=1 2=%d' % (i, src[i], i, len(v), 3 * len(v)), 'Reshape          shape%d   1 1 a%d out%d %s' % (i, i, i, shape)]; blobs += 2; data += [(True, [0.0] * (3 * len(v))), (False, v)]
    param[1] = '%d %d' % (len(param) - 2, blobs); save(name, param, data)
heads = [[20, 20, 16, 16, .9], [21, 21, 16, 16, .8], [44, 40, 10, 20, .7], [5, 5, 2, 2, .01]]
prows = [h + [x for k in range(17) for x in (10 * (a + 1) + k, 5 * (a + 1) + 2 * k, k / 20)] for a, h in enumerate(heads)]
srows = [h + [0.0] * 79 + [1.0 if k == a else 0.0 for k in range(32)] for a, h in enumerate(heads)]
turned = lambda rows: [r[k] for k in range(len(rows[0])) for r in rows]
fixed2('pose', [(turned(prows), '0=4 1=56')])
fixed2('seg', [(turned(srows), '0=4 1=116'), ([(5.0 if xx < 5 else -5.0) if c == 0 else (3.0 if y < 10 else -3.0) if c == 2 else 0.0 for c in range(32) for y in range(16) for xx in range(16)], '0=16 1=16 2=32')])
# models that give their input back, so that the prepared picture can be read from the answer; the original was asked with them on 28 Dec 2026 (observed_prep.lua)
N = 768                                                                      # echo: 768 tiny boxes at places of their own, the score of each is one number of the input {3,16,16}
save('echo', ['7767517', '4 4', 'Input in0 0 1 in0', 'MemoryData b 0 1 b 0=768 1=4', 'Reshape r 1 1 in0 p 0=768 1=1', 'Concat c 2 1 b p out0 0=0'],
     [(False, [1 + 0.29 * (k % 48) for k in range(N)] + [5 + 0.4 * (k // 48) for k in range(N)] + [0.05] * (2 * N))])
save('echo_cls', ['7767517', '2 2', 'Input in0 0 1 in0', 'Reshape r 1 1 in0 out0 0=192'], [])
# echo_rec: every step of the line is one number of row 24, its class the nearest of 1001 levels
save('echo_rec', ['7767517', '7 7', 'Input in0 0 1 in0', 'MemoryData lev 0 1 lev 0=1002 1=1', 'Crop cr 1 1 in0 g 0=0 1=24 2=0 3=-233 4=1 5=-233', 'Reshape r 1 1 g p 0=1 1=-1', 'BinaryOp s 2 1 p lev d 0=1', 'UnaryOp a 1 1 d a 0=0', 'UnaryOp n 1 1 a out0 0=1'],
     [(False, [1e9] + [-3 + 0.006 * k for k in range(1001)])])
open(os.path.join(out, 'broken.param'), 'w').write('7767517\n1 1\nNoSuchLayer x 0 1 in0\n')
