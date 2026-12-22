#!/usr/bin/env bash
# onnxruntime.session & co. với thư viện ONNX Runtime THẬT trên Linux: iOS/OrtBridge.h + Lua/handbook/coreml.lua, mô hình ONNX tự dựng.
# Cần MOC_ORT_PREFIX = thư mục bung từ gói chính thức onnxruntime-linux-x64-<bản>.tgz (có include/ và lib/); không có -> SKIP.
set -euo pipefail
cd "$(dirname "$0")/.."
P=${MOC_ORT_PREFIX:-}
if [ -z "$P" ] || [ ! -f "$P/include/onnxruntime_c_api.h" ]; then echo "ORT-REAL SKIP (đặt MOC_ORT_PREFIX tới gói onnxruntime-linux-x64 chính thức)"; exit 0; fi
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
mkdir -p "$d/run/onnx"; python3 -I tests/ort/models.py "$d/run/onnx"
SO=$(ls "$P"/lib/libonnxruntime.so* | head -1)
${CC:-cc} -std=c11 -O1 -g -Wall -Wextra ${SAN:-} -I Lua -I iOS -I "$P/include" -DHB_ORT tests/handbook.c iOS/AutoBridge.c tests/hoststub.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c "$SO" -lm -lpthread -o "$d/ort" 2>"$d/cc.log" || { grep -E "error|undefined" "$d/cc.log" | head; exit 1; }
LD_LIBRARY_PATH="$P/lib" ${RUN:-} "$d/ort" "$d/run" tests/ort/*.lua | tail -${N:-12} | tee "$d/log"
grep -q "HANDBOOK OK" "$d/log"; echo "ORT-REAL OK (phiên ONNX Runtime $(cat "$P/VERSION_NUMBER" 2>/dev/null))"
