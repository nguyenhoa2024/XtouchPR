#!/bin/bash
# The Lua side of image.cv.videoio with the PC's video host (tests/videohost.h), and what only shows after the script: a writer still open when the script ends must have ended its file.
#   bash tests/cvh264/run.sh [folder for the build]
set -euo pipefail
cd "$(dirname "$0")/../.."
. tests/gentle.sh
d=${1:-$(mktemp -d "${TMPDIR:-/tmp}/moc-cvh264.XXXXXXXX")}; mkdir -p "$d/w"
cc -std=c11 -O1 -w -I Lua -I iOS tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c -lm -lpthread -o "$d/handbook"
bash tests/box.sh "$d/w" "$d/handbook" "$d/w" tests/compat/observed_cv_h264.lua tests/compat/observed_cv_video.lua > "$d/out.txt" 2>&1 || { tail -5 "$d/out.txt"; echo "CVH264 FAILED"; exit 1; }
grep -q "HANDBOOK OK" "$d/out.txt" || { tail -5 "$d/out.txt"; echo "CVH264 FAILED"; exit 1; }
f="$d/w/cb_cvh264_end.mp4"
[ "$(stat -c %s "$f")" = 105 ] && [ "$(tail -c 9 "$f")" = MOCRAWEND ] || { echo "CVH264 FAILED: the writer left open was not ended with the script"; exit 1; }
echo "CVH264 OK (PC host: routing, arguments, lifetime; H.264 itself only on a phone)"
[ -n "${1:-}" ] || rm -rf "$d"
