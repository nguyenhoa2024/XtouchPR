# photos.py <samples/data of OpenCV> <folder>: the grey pictures ph0.pgm … ph8.pgm for the cascades.
import sys
from PIL import Image
jobs = [('lena.jpg', 'ph0', None), ('messi5.jpg', 'ph1', None), ('basketball1.png', 'ph2', None), ('fruits.jpg', 'ph3', (256, 240)), ('lena.jpg', 'ph4', (301, 277)), ('baboon.jpg', 'ph5', (200, 200)), ('basketball2.png', 'ph6', (400, 300)), ('lena.jpg', 'ph7', (64, 128)), ('messi5.jpg', 'ph8', (137, 90))]
for src, name, size in jobs:
    im = Image.open(sys.argv[1] + '/' + src).convert('L')
    if size: im = im.resize(size, Image.BILINEAR)
    open(sys.argv[2] + '/' + name + '.pgm', 'wb').write(b'P5\n%d %d\n255\n' % im.size + im.tobytes())
