# genhog_img.py <opencv samples/data> <out dir> [errors]: the pictures of the hog test (gray .pgm and colour .ppm, sizes that leave 0 to 3 columns to the plain loops, one wider than 1024) and hog.txt
import sys
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
if len(sys.argv) > 3:                         # after "oracle hoggen": files HOGDescriptor::load stumbles over, listed in hogerr.txt
    base = open(out + '/hog_none.yml').read(); svm = base.rstrip('\n') + '\n   SVMDetector: [ 1., 2., 3. ]\n'; E = {}
    E['e_empty.yml'] = ''; E['e_junk.yml'] = 'hello world'; E['e_nowin.yml'] = base.replace('   winSize: [ 64, 128 ]\n', ''); E['e_win0.yml'] = base.replace('winSize: [ 64, 128 ]', 'winSize: [ 64, 0 ]')
    E['e_win1.yml'] = base.replace('winSize: [ 64, 128 ]', 'winSize: [ 64 ]'); E['e_wins.yml'] = base.replace('winSize: [ 64, 128 ]', 'winSize: 64'); E['e_noblock.yml'] = base.replace('   blockSize: [ 16, 16 ]\n', '')
    E['e_nostride.yml'] = base.replace('   blockStride: [ 8, 8 ]\n', ''); E['e_cell0.yml'] = base.replace('cellSize: [ 8, 8 ]', 'cellSize: [ 0, 8 ]'); E['e_nbins.yml'] = base.replace('nbins: 9', 'nbins: 0')
    E['e_nonbins.yml'] = base.replace('   nbins: 9\n', ''); E['e_nlevels.yml'] = base.replace('nlevels: 64', 'nlevels: -1'); E['e_svm3.yml'] = svm; E['e_svm0.yml'] = base.rstrip('\n') + '\n   SVMDetector: [ ]\n'
    E['e_cell5.yml'] = svm.replace('cellSize: [ 8, 8 ]', 'cellSize: [ 5, 8 ]'); E['e_stride5.yml'] = svm.replace('blockStride: [ 8, 8 ]', 'blockStride: [ 8, 5 ]')
    E['e_nosig.yml'] = base.replace('   winSigma: 4.\n', '').replace('   L2HysThreshold: 2.0000000000000001e-01\n', '').replace('   gammaCorrection: 1\n', '')
    E['e_space.yml'] = ' ' + base
    for n, t in E.items(): open(out + '/' + n, 'w', encoding='utf-8').write(t)
    open(out + '/hogerr.txt', 'w').write(''.join(out + '/' + n + '\n' for n in sorted(E)) + out + '/e_missing.yml\n' + out + '/hog_d.json\n' + out + '/hog_half.xml\n')
    sys.exit(0)
jobs = [('basketball1.png', 'hg0', None, 'L'), ('basketball2.png', 'hc1', None, 'RGB'), ('messi5.jpg', 'hc2', None, 'RGB'), ('messi5.jpg', 'hg3', (411, 258), 'L'), ('lena.jpg', 'hg4', (64, 128), 'L'), ('lena.jpg', 'hc5', (65, 129), 'RGB'),
        ('fruits.jpg', 'hc6', (130, 203), 'RGB'), ('baboon.jpg', 'hg7', (203, 262), 'L'), ('basketball1.png', 'hc8', (1030, 400), 'RGB'), ('basketball2.png', 'hg9', (1029, 300), 'L'), ('home.jpg', 'hca', (323, 241), 'RGB'),
        ('lena.jpg', 'hgb', (63, 128), 'L'), ('building.jpg', 'hcc', (300, 400), 'RGB'), ('stuff.jpg', 'hgd', (97, 131), 'L'), ('messi5.jpg', 'hce', (67, 150), 'RGB')]
names = []
for f, name, size, mode in jobs:
    im = Image.open(src + '/' + f).convert(mode)
    if size: im = im.resize(size, Image.BILINEAR)
    if mode == 'RGB':
        r, g, b = im.split(); im = Image.merge('RGB', (b, g, r)); name += '.ppm'; head = b'P6'
    else: name += '.pgm'; head = b'P5'
    open(out + '/' + name, 'wb').write(head + b'\n%d %d\n255\n' % im.size + im.tobytes()); names.append(name)
models = ['-', 'hog_d.yml', 'hog_d.xml', 'hog_d.json', 'hog_easy.yml', 'hog_none.yml', 'hog_odd.yml', 'hog_half.xml', 'hog_daimler.yml']
with open(out + '/hog.txt', 'w') as o:          # not hc8 with hog_odd: 60 million numbers, more than a matrix may hold here
    for i, n in enumerate(names):
        for j, m in enumerate(models):
            if (j == 0 or j >= 4 or (i + j) % 5 == 0) and not (m == 'hog_odd.yml' and n.startswith('hc8')): o.write('%s/%s %s\n' % (out, n, m if m == '-' else out + '/' + m))
opts = ['0 8 8 1.05 0', '-0.5 8 8 1.05 2', '0.3 16 8 1.1 1', '0 8 16 1.3 0', '-1 16 16 1.02 3', '0 8 8 1 0', '0 8 8 0.9 0', '0.1 24 8 1.05 2.9']
with open(out + '/hogo.txt', 'w') as o:
    for i, n in enumerate(['hg0.pgm', 'hc1.ppm', 'hg3.pgm', 'hca.ppm', 'hgd.pgm']):
        for j, q in enumerate(opts):
            if i < 2 or (i + j) % 3 == 0: o.write('%s/%s - %s\n' % (out, n, q))
    for n in ['hc6.ppm', 'hg7.pgm']:
        for q in ['0 5 5 1.05 0', '0.5 10 5 1.2 1', '0 15 15 1.05 2']: o.write('%s/%s %s/hog_odd.yml %s\n' % (out, n, out, q))
