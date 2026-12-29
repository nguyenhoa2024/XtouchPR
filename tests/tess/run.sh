#!/bin/bash
# image:ocr_text with Tesseract 3.02 (third_party/tesseract/port/bridge.cpp, third_party/tesseract, third_party/leptonica) against the recorded answers of the original: text, boxes and confidences must be equal.
# MOC_TESS_BUILD=<folder>: keeps the compiled library for the next run. SAN=-fsanitize=…: with checks.
cd "$(dirname "$0")/../.." || exit 1
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; O=${MOC_TESS_BUILD:-$D/lib}; mkdir -p "$O" "$D/pics" "$D/own/tessdata" "$D/home"; T=third_party/tesseract L=third_party/leptonica
I="-I $T/port -I $L -I iOS"; for d in ccutil ccstruct classify cutil dict image textord wordrec ccmain api viewer; do I="$I -I $T/$d"; done
H=$(ls -t $T/*/*.h $L/*.h iOS/TessBridge.h | head -1); new() { [ -f "$2" ] && [ "$2" -nt "$1" ] && [ "$2" -nt "$H" ] || echo "$1 $2"; }
for f in $T/*/*.cpp; do new "$f" "$O/$(basename "$f" .cpp).o"; done | xargs -r -P "${JOBS:-4}" -n 2 sh -c '"${CXX:-g++}" -std=gnu++98 -fpermissive -O2 -w -ffp-contract=off '"$SAN -include $T/port/port.h $I"' -c "$0" -o "$1" || { rm -f "$1"; exit 255; }' || { echo "TESS FAILED: does not compile"; exit 1; }
for f in $L/*.c $T/port/*.c; do new "$f" "$O/l_$(basename "$f" .c).o"; done | xargs -r -P "${JOBS:-4}" -n 2 sh -c '"${CC:-cc}" -std=gnu11 -O2 -w -ffp-contract=off '"$SAN -include $T/port/port.h $I"' -c "$0" -o "$1" || { rm -f "$1"; exit 255; }' || { echo "TESS FAILED: does not compile"; exit 1; }
cc -std=c11 -D_DEFAULT_SOURCE -O1 -g -w $SAN -I Lua -I iOS -c tests/tess/runner.c -o "$D/runner.o" && for f in iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c; do echo "$f"; done | xargs -P "${JOBS:-4}" -I{} sh -c 'cc -std=c11 -D_DEFAULT_SOURCE -O1 -g -w '"$SAN"' -I Lua -I iOS -c "{}" -o "'"$D"'/e_$(echo {} | tr / _).o"' || exit 1
g++ $SAN "$D"/*.o $(for f in $T/*/*.cpp; do echo "$O/$(basename "$f" .cpp).o"; done; for f in $L/*.c $T/port/*.c; do echo "$O/l_$(basename "$f" .c).o"; done) -lm -lpthread -o "$D/run" 2> "$D/ld.log" || { grep -E "undefined|error" "$D/ld.log" | head; echo "TESS FAILED: does not link"; exit 1; }
python3 -I tests/tess/pixels.py "$D/pics" tests/tess/pics/*.png || exit 1; cp Resources/tessdata/eng.traineddata "$D/own/tessdata/own.traineddata"; cp tests/tess/observed.lua "$D/pics/"
python3 -I tests/tess/damaged.py Resources/tessdata/eng.traineddata "$D/own/tessdata" > "$D/names" || exit 1
{ echo "PICS, HERE, OWN = '$D/pics/', '$D/pics/', '$D/own'"; echo "DAMAGED = '$(tr '\n' ' ' < "$D/names")'"; cat tests/tess/run.lua; } > "$D/run.lua"
MOC_STUB_DATA="$D/home" MOC_TESSDATA="$PWD/Resources/tessdata" bash tests/box.sh "$D" "$D/run" "$D/home" "$D/run.lua" "$D/pics/noise.bgra" "$D/pics/3_screen.bgra" > "$D/log" 2>&1; tail -${N:-14} "$D/log" | cut -c1-600; grep -q "^TESS OK" "$D/log"
