# Dựng các mô hình ONNX nhỏ cho tests/ort (không cần gói onnx): tự ghi protobuf theo onnx.proto3. Dùng: python3 -I tests/ort/models.py <thư mục>
import os, struct, sys
def var(n):
    n &= (1 << 64) - 1; o = b''
    while True:
        b = n & 127; n >>= 7; o += bytes([b | 128 if n else b])
        if not n: return o
def i(f, n): return var(f << 3) + var(n)
def s(f, b): b = b.encode() if isinstance(b, str) else b; return var(f << 3 | 2) + var(len(b)) + b
FLOAT, U8, I8, U16, I16, I32, I64, STR, BOOL, F16, F64, U32, U64, BF16 = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 16
def shape(d): return b''.join(s(1, i(1, x) if isinstance(x, int) else s(2, x)) for x in d)
def tensor_t(e, d): return s(1, i(1, e) + s(2, shape(d)))
def seq_t(t): return s(4, s(1, t))
def map_t(k, t): return s(5, i(1, k) + s(2, t))
def opt_t(t): return s(9, s(1, t))
def sparse_t(e, d): return s(8, i(1, e) + s(2, shape(d)))
def info(n, t): return s(1, n) + s(2, t)
def init(n, e, d, raw): return b''.join(i(1, x) for x in d) + i(2, e) + s(8, n) + s(9, raw)
def attr(n, v):
    if isinstance(v, int): return s(1, n) + i(3, v) + i(20, 2)
    if isinstance(v, bytes): return s(1, n) + s(6, v) + i(20, 5)                       # đồ thị con
    if isinstance(v[0], int): return s(1, n) + b''.join(i(8, x) for x in v) + i(20, 7)
    return s(1, n) + b''.join(s(9, x) for x in v) + i(20, 8)
def node(op, ins, outs, domain='', **a): return b''.join(s(1, x) for x in ins) + b''.join(s(2, x) for x in outs) + s(4, op) + b''.join(s(5, attr(k, v)) for k, v in a.items()) + (s(7, domain) if domain else b'')
def graph(nodes, ins, outs, inits=(), name='g'): return b''.join(s(1, n) for n in nodes) + s(2, name) + b''.join(s(5, x) for x in inits) + b''.join(s(11, x) for x in ins) + b''.join(s(12, x) for x in outs)
def model(g, ir=8, opset=17, **meta): return i(1, ir) + s(2, 'xtouchpr-test') + s(4, 'vn.test') + i(5, 7) + s(6, 'mô tả') + s(7, g) + s(8, s(1, '') + i(2, opset)) + s(8, s(1, 'ai.onnx.ml') + i(2, 3)) + s(8, s(1, 'com.microsoft') + i(2, 1)) + b''.join(s(14, s(1, k) + s(2, v)) for k, v in meta.items())
def f(*v): return struct.pack('<%df' % len(v), *v)
def q(*v): return struct.pack('<%dq' % len(v), *v)
T = tensor_t
M = {
    'add': model(graph([node('Add', ['x', 'bias'], ['y'])], [info('x', T(FLOAT, [1, 2])), info('bias', T(FLOAT, [1, 2]))], [info('y', T(FLOAT, [1, 2]))]), tac_gia='thử'),
    # w là initializer kiêm đầu vào: ghi đè được
    'mat': model(graph([node('MatMul', ['x', 'w'], ['y']), node('ReduceSum', ['y'], ['total'], keepdims=0)], [info('x', T(FLOAT, ['N', 3])), info('w', T(FLOAT, [3, 2]))], [info('y', T(FLOAT, ['N', 2])), info('total', T(FLOAT, []))], [init('w', FLOAT, [3, 2], f(1, 0, 0, 1, 1, 1))])),
    'str': model(graph([node('Identity', ['a'], ['b'])], [info('a', T(STR, ['N']))], [info('b', T(STR, ['N']))])),
    'seq': model(graph([node('SequenceAt', ['s', 'k'], ['e']), node('SequenceConstruct', ['e', 'e'], ['two']), node('SequenceLength', ['s'], ['n'])], [info('s', seq_t(T(FLOAT, ['N']))), info('k', T(I64, []))], [info('e', T(FLOAT, ['N'])), info('two', seq_t(T(FLOAT, ['N']))), info('n', T(I64, []))])),
    'map': model(graph([node('DictVectorizer', ['m'], ['v'], 'ai.onnx.ml', string_vocabulary=['a', 'b', 'c']), node('ZipMap', ['v'], ['z'], 'ai.onnx.ml', classlabels_int64s=[10, 20, 30])], [info('m', map_t(STR, T(FLOAT, [])))], [info('v', T(FLOAT, [1, 3])), info('z', seq_t(map_t(I64, T(FLOAT, []))))])),
    'opt': model(graph([node('OptionalHasElement', ['o'], ['has'])], [info('o', opt_t(T(FLOAT, ['N'])))], [info('has', T(BOOL, []))]), opset=18),
    'sparse': model(graph([node('SparseToDenseMatMul', ['a', 'b'], ['y'], 'com.microsoft')], [info('a', sparse_t(FLOAT, [2, 3])), info('b', T(FLOAT, [3, 2]))], [info('y', T(FLOAT, [2, 2]))])),
}
for name, e in dict(u8=U8, i8=I8, u16=U16, i16=I16, i32=I32, i64=I64, bool=BOOL, f16=F16, f64=F64, u32=U32, u64=U64, bf16=BF16).items():
    M['id_' + name] = model(graph([node('Identity', ['x'], ['y'])], [info('x', T(e, ['N']))], [info('y', T(e, ['N']))]))
# vòng lặp gần như vô hạn: kiểm Dừng và run_options:terminate()
body = graph([node('Identity', ['c'], ['c2']), node('Sin', ['v'], ['v2'])], [info('it', T(I64, [])), info('c', T(BOOL, [])), info('v', T(FLOAT, [64]))], [info('c2', T(BOOL, [])), info('v2', T(FLOAT, [64]))], name='body')
M['slow'] = model(graph([node('Loop', ['n', '', 'x'], ['y'], body=body)], [info('x', T(FLOAT, [64]))], [info('y', T(FLOAT, [64]))], [init('n', I64, [], q(1 << 40))]))
# recognisers of ddddocr and captcha_recognizer with fixed answers: text columns, one place in the first cell of the grid, two places with masks
def fixed(ins, outs, nodes, inits): return model(graph(nodes, ins, outs, inits))
def hot(cols, n): return [6.0 if c == k else 0.0 for c in cols for k in range(n)]
M['dd/common_old'] = fixed([info('input1', T(FLOAT, [1, 1, 64, 'w']))], [info('387', T(FLOAT, [8, 1, 5]))], [node('Identity', ['k'], ['387'])], [init('k', FLOAT, [8, 1, 5], f(*hot([1, 1, 0, 1, 2, 2, 4, 0], 5)))])
M['dd/common_det'] = fixed([info('images', T(FLOAT, [1, 3, 416, 416]))], [info('output', T(FLOAT, [1, 3549, 6]))], [node('Pad', ['k', 'p'], ['output'])], [init('k', FLOAT, [1, 2, 6], f(5.05, 4.05, 1.5, 1.25, .9, .9, 4.1, 4.05, 1.5, 1.25, .8, .9)), init('p', I64, [6], q(0, 0, 0, 0, 3547, 0))])
rows = [[40, 320, 40, 60, .96, 1], [500, 322, 42, 60, .9, 1], [300, 500, 50, 50, .95, 1], [501, 322, 42, 60, .85, 1], [100, 100, 9, 9, .3, 1]] + [[9, 9, 9, 9, .01, 1]] * 3
M['dd/slider'] = fixed([info('images', T(FLOAT, [1, 3, 640, 640]))], [info('output0', T(FLOAT, [1, 6, 8])), info('output1', T(FLOAT, [1, 1, 16, 16]))], [node('Identity', ['a'], ['output0']), node('Identity', ['b'], ['output1'])], [init('a', FLOAT, [1, 6, 8], f(*[r[k] for k in range(6) for r in rows])), init('b', FLOAT, [1, 1, 16, 16], f(*[1.0] * 256))])
# a detector with a fixed answer for yolo_onnx: 8 rows of x, y, w, h and two classes; the same file was given to the original
yrows = [[20, 20, 16, 16, .9, .05], [21, 21, 16, 16, .8, .05], [44, 40, 10, 20, .1, .7], [5, 5, 2, 2, .01, .01]] + [[9, 9, 2, 2, .01, .01]] * 4
M['det'] = fixed([info('images', T(FLOAT, [1, 3, 64, 64]))], [info('output0', T(FLOAT, [1, 6, 8]))], [node('Identity', ['a'], ['output0'])], [init('a', FLOAT, [1, 6, 8], f(*[r[k] for k in range(6) for r in yrows]))])
# the same for keypoints (one class, 17 points of three numbers) and masks (80 classes, 32 coefficients, 32 small pictures); the original was asked with these numbers on 26 Dec 2026
heads = [[20, 20, 16, 16, .9], [21, 21, 16, 16, .8], [44, 40, 10, 20, .7], [5, 5, 2, 2, .01]]
prows = [h + [x for k in range(17) for x in (10 * (a + 1) + k, 5 * (a + 1) + 2 * k, k / 20)] for a, h in enumerate(heads)]
srows = [h + [0.0] * 79 + [1.0 if k == a else 0.0 for k in range(32)] for a, h in enumerate(heads)]
proto = [(5.0 if x < 5 else -5.0) if c == 0 else (3.0 if y < 10 else -3.0) if c == 2 else 0.0 for c in range(32) for y in range(16) for x in range(16)]
def turned(rows): return f(*[r[k] for k in range(len(rows[0])) for r in rows])
IMAGES = [info('images', T(FLOAT, [1, 3, 64, 64]))]
M['pose'] = fixed(IMAGES, [info('output0', T(FLOAT, [1, 56, 4]))], [node('Identity', ['a'], ['output0'])], [init('a', FLOAT, [1, 56, 4], turned(prows))])
M['seg'] = fixed(IMAGES, [info('output0', T(FLOAT, [1, 116, 4])), info('output1', T(FLOAT, [1, 32, 16, 16]))], [node('Identity', ['a'], ['output0']), node('Identity', ['b'], ['output1'])], [init('a', FLOAT, [1, 116, 4], turned(srows)), init('b', FLOAT, [1, 32, 16, 16], f(*proto))])
# PP-OCR shaped models with fixed answers for paddleocr_onnx (the same bytes were given to the original): a recogniser that always reads "abc", a detector with one bright rectangle
M['pp_rec'] = fixed([info('x', T(FLOAT, [1, 3, 48, 'w']))], [info('y', T(FLOAT, [1, 6, 5]))], [node('Identity', ['k'], ['y'])], [init('k', FLOAT, [1, 6, 5], f(*hot([1, 1, 2, 0, 3, 0], 5)))])
M['pp_det'] = fixed([info('x', T(FLOAT, [1, 3, 64, 64]))], [info('y', T(FLOAT, [1, 1, 64, 64]))], [node('Identity', ['k'], ['y'])], [init('k', FLOAT, [1, 1, 64, 64], f(*[0.9 if (16 <= y < 32 and 8 <= x < 40) else 0.0 for y in range(64) for x in range(64)]))])
os.makedirs(sys.argv[1] + '/dd', exist_ok=True); open(sys.argv[1] + '/dd/common_old.json', 'w').write('{"charset":["","a","b","c","1"],"word":false,"image":[-1,64],"channel":1}')
os.makedirs(sys.argv[1], exist_ok=True)
for k, v in M.items(): open(os.path.join(sys.argv[1], k + '.onnx'), 'wb').write(v)
