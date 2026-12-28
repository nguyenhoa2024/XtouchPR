#!/bin/bash
# tests/cvobj/run.sh <work folder> [group ...]: image.cv's line_segment_detector (lsd), grab_cut (gc), aruco.detect_markers (ar), cascade_classifier (cc) and hog_descriptor (hog) against the real OpenCV
# 3.4.20, number for number. All groups run at the same time, hog in PARTS parts (default 4), cc in half as many.
#   MOC_OPENCV3_PREFIX  a library built by tests/cvoracle/build.sh; the engine is built to round as it does. arm64: as on the phone, needs MOC_ARM_ROOT and MOC_QEMU_ARM. obj-fma: nearly so, without qemu.
#                       obj: no fused operations; its float32 results of hog_descriptor differ from the phone's in the last bits, so hog is left out.
#   MOC_OPENCV3_SRC     the source tree of OpenCV 3.4.20: its data/*cascades/*.xml and the pictures of samples/data (python3 with PIL) are needed for cc and hog
# What is not set is listed as SKIP. Everything is written to the work folder; the engine runs in tests/box.sh. MOC_KEEP_ENGINE=1: a program left there by an earlier run is used again.
cd "$(dirname "$0")/../.." || exit 1
I=$MOC_OPENCV3_PREFIX O=$MOC_OPENCV3_SRC N=${PARTS:-4} T=tests/cvobj; [ -n "$I" ] && [ -f "$I/lib/libopencv_aruco.a" ] || { echo "CVOBJ SKIP (MOC_OPENCV3_PREFIX is not set)"; exit 0; }
W=${1:?work folder}; shift; mkdir -p "$W" && W=$(cd "$W" && pwd) || exit 2; [ $# -gt 0 ] || set -- lsd gc ar cc hog
rm -rf "$W/img" "$W/p"; mkdir -p "$W/img" "$W/p"
bash tests/cvoracle/oracle.sh "$W/oracle" $T/oracle.cpp "$I" || { echo "CVOBJ FAIL: the oracle does not build"; exit 1; }
[ -x "$W/handbook" ] && [ -n "$MOC_KEEP_ENGINE" ] || bash tests/cvoracle/engine.sh "$W/handbook" "for:$I" || { echo "CVOBJ FAIL: the engine does not build"; exit 1; }
photos=; [ -d "$O/data/haarcascades" ] && [ -d "$O/samples/data" ] && python3 -c 'import PIL' 2> /dev/null && photos=1
split() { awk -v n="$N" -v k="$2" -v b="$3" 'int((NR-1)/b)%n==k' "$W/img/$1.txt" > "$W/p/$4/$1.txt"; }      # every n-th block of b lines
JOB=()
for g in "$@"; do
  case $g in
    lsd) python3 -I $T/genlsd.py "$W/img" || exit 1; JOB+=(lsd);;
    gc) python3 -I $T/gengc.py "$W/img" || exit 1; JOB+=(gc);;
    ar) "$W/oracle" argen "$W/img" || exit 1; JOB+=(ar);;
    cc) [ -n "$photos" ] || { echo "CVOBJ SKIP cascade_classifier (needs MOC_OPENCV3_SRC and PIL)"; continue; }
      python3 -I $T/photos.py "$O/samples/data" "$W/img" || exit 1
      for c in "$O"/data/haarcascades/*.xml "$O"/data/lbpcascades/*.xml "$O"/data/haarcascades_cuda/*.xml; do for i in 0 1 2 3 4 5 6 7 8; do echo "$c $W/img/ph$i.pgm"; done; done > "$W/img/cc.txt"
      N=$(((N+1)/2)); for ((k = 0; k < N; k++)); do mkdir "$W/p/cc.$k"; split cc $k 9 cc.$k; JOB+=(cc.$k); done; N=${PARTS:-4};;
    hog) { [ -f "$I/AARCH64" ] || [ -f "$I/FMA" ]; } && [ -n "$photos" ] || { echo "CVOBJ SKIP hog_descriptor (needs a library with fused operations as MOC_OPENCV3_PREFIX, MOC_OPENCV3_SRC and PIL)"; continue; }
      "$W/oracle" hoggen "$W/img" && python3 -I $T/genhog_img.py "$O/samples/data" "$W/img" && python3 -I $T/genhog_img.py - "$W/img" errors || exit 1
      for ((k = 0; k < N; k++)); do mkdir "$W/p/hog.$k"; for l in hog hogerr hogo; do split $l $k 1 hog.$k; done; JOB+=(hog.$k); done;;
    *) echo "no group $g"; exit 2;;
  esac
done
want() { case $1 in
  lsd) cd "$W/img" && ../oracle lsd lsd*.pgm;; gc | ar) "$W/oracle" $1 "$W/img";; cc.*) "$W/oracle" cc "$W/p/$1/cc.txt";;
  hog.*) "$W/oracle" hog "$W/p/$1/hog.txt" && { [ ! -s "$W/p/$1/hogerr.txt" ] || "$W/oracle" hogerr $(cat "$W/p/$1/hogerr.txt") | sed 's/ ok .*/ ok/'; } && "$W/oracle" hogo "$W/p/$1/hogo.txt";; esac; }
part() {   # one part in a home folder of its own
  local n=$1 g=${1%.*} h=$W/home.$1 o t=$SECONDS; rm -rf "$h"; mkdir -p "$h"; sed "s#@DIR@#$W/img#;s#@LIST@#$W/p/$n#" $T/pre.lua | cat - $T/$g.lua > "$W/$n.lua"
  want $n > "$W/$n.want" 2> "$W/$n.err" & o=$!
  nice -n 15 bash tests/box.sh "$h" "$W/handbook" "$h" "$W/$n.lua" > "$W/$n.log" 2>&1; cp "$h/out.txt" "$W/$n.have" 2> /dev/null || : > "$W/$n.have"; [ -z "$TIMES" ] || echo "$n: engine $((SECONDS-t)) s"
  wait $o || { echo "FAIL cvobj $n: the oracle ended with $?: $(tail -2 "$W/$n.err")"; return 1; }; [ -z "$TIMES" ] || echo "$n: with the library $((SECONDS-t)) s"
  if [ -s "$W/$n.want" ] && cmp -s "$W/$n.want" "$W/$n.have"; then echo "cvobj $n: $(wc -l < "$W/$n.want") lines agree"
  else echo "FAIL cvobj $n: $(diff "$W/$n.want" "$W/$n.have" | head -3 | cut -c1-400)"; return 1; fi
}
bad=0; ids=; for n in "${JOB[@]}"; do part $n & ids="$ids $!"; done; for i in $ids; do wait $i || bad=1; done
[ $bad = 0 ] && [ ${#JOB[@]} -gt 0 ] && echo "CVOBJ OK ($*)" || { echo "CVOBJ FAIL"; exit 1; }
