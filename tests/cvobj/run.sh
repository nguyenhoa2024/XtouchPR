#!/bin/bash
# tests/cvobj/run.sh <work folder>: image.cv's line_segment_detector, grab_cut, aruco.detect_markers, cascade_classifier and hog_descriptor against the real OpenCV 3.4.20, number for number.
#   MOC_OPENCV3_PREFIX  install prefix of OpenCV 3.4.20 built static with the modules core, imgproc, objdetect, calib3d, features2d, flann and (opencv_contrib) aruco, without IPP:
#                       cmake -DBUILD_LIST=core,imgproc,objdetect,calib3d,features2d,flann,aruco -DOPENCV_EXTRA_MODULES_PATH=<contrib>/modules -DBUILD_SHARED_LIBS=OFF -DWITH_IPP=OFF
#                       -DWITH_OPENCL=OFF -DWITH_TBB=OFF -DWITH_OPENMP=OFF -DWITH_PTHREADS_PF=OFF -DWITH_ITT=OFF -DWITH_LAPACK=OFF -DWITH_EIGEN=OFF  (one thread: the order of the cascade's finds)
#   MOC_OPENCV3_SRC     (optional) the source tree of OpenCV 3.4.20: its data/*cascades/*.xml and samples/data pictures (needs python3 with PIL) are used for the cascades
#   MOC_OPENCV3_FMA=1   the library was built as arm64 computes: clang, fused multiply-add, vectors of four values:
#                       -DCMAKE_C_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ -DCMAKE_CXX_FLAGS="-ffp-contract=on -DCV__SIMD_FORCE_WIDTH=128" -DCPU_BASELINE=AVX2 -DCPU_DISPATCH=
#                       Only then hog_descriptor is compared (needs MOC_OPENCV3_SRC): its float32 results are equal bit for bit to that build, not to one without FMA.
#                       line_segment_detector and grab_cut leave the fusing to the compiler: against such a library build the engine as the phone's is built,
#                       MOC_OPENCV3_ENGINE_CC="clang -mfma -ffp-contract=on" (hog_descriptor and the cascades give the same with any compiler).
#   MOC_OPENCV3_CXX     the compiler of the oracle program (default g++)
# Without MOC_OPENCV3_PREFIX: SKIP. Everything is written to the work folder; the engine runs in tests/box.sh.
cd "$(dirname "$0")/../.." || exit 1
[ -n "$MOC_OPENCV3_PREFIX" ] && [ -d "$MOC_OPENCV3_PREFIX/include/opencv2" ] || { echo "CVOBJ SKIP (MOC_OPENCV3_PREFIX is not set)"; exit 0; }
[ -n "$1" ] || { echo "usage: run.sh <work folder>"; exit 2; }
mkdir -p "$1" && W=$(cd "$1" && pwd) || exit 2; I=$MOC_OPENCV3_PREFIX; T=tests/cvobj; mkdir -p $W/img $W/home $W/o
nice -n 15 ${MOC_OPENCV3_CXX:-g++} -O1 -std=c++11 -I$I/include $T/oracle.cpp -o $W/oracle -L$I/lib -lopencv_aruco -lopencv_calib3d -lopencv_features2d -lopencv_flann -lopencv_objdetect -lopencv_imgproc -lopencv_core \
  -L$I/share/OpenCV/3rdparty/lib $(ls $I/share/OpenCV/3rdparty/lib 2>/dev/null | sed 's/^lib/-l/;s/\.a$//') -lz -lpthread -ldl || { echo "CVOBJ FAIL: the oracle does not build"; exit 1; }
LUA=(Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c)
nice -n 15 ${MOC_OPENCV3_ENGINE_CC:-cc} -std=c11 -O1 -w -I Lua -I iOS tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o $W/handbook || { echo "CVOBJ FAIL: the engine does not build"; exit 1; }
python3 -I $T/genlsd.py $W/img && python3 -I $T/gengc.py $W/img && $W/oracle argen $W/img || exit 1
: > $W/img/cc.txt
if [ -n "$MOC_OPENCV3_SRC" ] && [ -d "$MOC_OPENCV3_SRC/data/haarcascades" ]; then
  python3 -I - "$MOC_OPENCV3_SRC/samples/data" $W/img <<'PY' || exit 1
import sys
from PIL import Image
jobs = [('lena.jpg', 'ph0', None), ('messi5.jpg', 'ph1', None), ('basketball1.png', 'ph2', None), ('fruits.jpg', 'ph3', (256, 240)), ('lena.jpg', 'ph4', (301, 277)), ('baboon.jpg', 'ph5', (200, 200)), ('basketball2.png', 'ph6', (400, 300)), ('lena.jpg', 'ph7', (64, 128)), ('messi5.jpg', 'ph8', (137, 90))]
for src, name, size in jobs:
    im = Image.open(sys.argv[1] + '/' + src).convert('L')
    if size: im = im.resize(size, Image.BILINEAR)
    open(sys.argv[2] + '/' + name + '.pgm', 'wb').write(b'P5\n%d %d\n255\n' % im.size + im.tobytes())
PY
  for c in "$MOC_OPENCV3_SRC"/data/haarcascades/*.xml "$MOC_OPENCV3_SRC"/data/lbpcascades/*.xml "$MOC_OPENCV3_SRC"/data/haarcascades_cuda/*.xml; do for i in 0 1 2 3 4 5 6 7 8; do echo "$c $W/img/ph$i.pgm"; done; done > $W/img/cc.txt
fi
PARTS="lsd gc ar cc"; : > $W/img/hog.txt
if [ "$MOC_OPENCV3_FMA" = 1 ] && [ -d "$MOC_OPENCV3_SRC/samples/data" ]; then
  $W/oracle hoggen $W/img && python3 -I $T/genhog_img.py "$MOC_OPENCV3_SRC/samples/data" $W/img && python3 -I $T/genhog_img.py - $W/img errors || exit 1
  { $W/oracle hog $W/img/hog.txt; $W/oracle hogerr $(cat $W/img/hogerr.txt) | sed 's/ ok .*/ ok/'; $W/oracle hogo $W/img/hogo.txt; } > $W/hog.want; PARTS="$PARTS hog"
fi
( cd $W/img && ../oracle lsd lsd*.pgm ) > $W/lsd.want; $W/oracle gc $W/img > $W/gc.want; $W/oracle ar $W/img > $W/ar.want; $W/oracle cc $W/img/cc.txt > $W/cc.want
part() {   # one group of functions in a home folder of its own, so that all groups run at the same time
  local n=$1 h=$W/home.$1; rm -rf $h; mkdir -p $h; sed "s#@DIR@#$W/img#" $T/pre.lua | cat - $T/$n.lua > $W/o/$n.lua
  nice -n 15 bash tests/box.sh $h $W/handbook $h $W/o/$n.lua > $W/$n.log 2>&1; cp $h/out.txt $W/$n.have 2>/dev/null || : > $W/$n.have
  if cmp -s $W/$n.want $W/$n.have && [ -s $W/$n.want -o $n = cc ]; then echo "cvobj $n: $(wc -l < $W/$n.want) lines agree"; [ $n != cc ] || [ -s $W/$n.want ] || echo "CVOBJ SKIP cascades (MOC_OPENCV3_SRC is not set)"
  else echo "FAIL cvobj $n: $(diff $W/$n.want $W/$n.have | head -3)"; return 1; fi
}
bad=0; ids=; for n in $PARTS; do part $n & ids="$ids $!"; done; for i in $ids; do wait $i || bad=1; done
[ "$MOC_OPENCV3_FMA" = 1 ] && [ -d "$MOC_OPENCV3_SRC/samples/data" ] || echo "CVOBJ SKIP hog_descriptor (needs MOC_OPENCV3_FMA=1 and MOC_OPENCV3_SRC)"
[ $bad = 0 ] && echo "CVOBJ OK" || { echo "CVOBJ FAIL"; exit 1; }
