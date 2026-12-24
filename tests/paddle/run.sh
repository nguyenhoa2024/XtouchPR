#!/bin/bash
# image:paddle_ocr and image.cv.new_paddle_ocr with the real library: iOS/PaddleBridge.cpp, Lua/compat/image_paddle.* and the models of the application against what the original read in the same pictures.
# The models hold kernels for ARM only, so the library runs in tests/paddle/server.cc under qemu-aarch64. Needs, otherwise SKIP:
#   MOC_PADDLE_PREFIX   folder "cxx" of inference_lite_lib.armlinux.armv8.gcc.with_extra.tar.gz (release v2.14-rc of Paddle Lite)
#   MOC_ARM_ROOT        folder with the packages libc6, libc6-dev, libstdc++6, libstdc++-10-dev, libgcc-s1, libgcc-10-dev, linux-libc-dev, libgomp1 of Debian 11 (arm64), unpacked
#   MOC_QEMU_ARM        qemu-aarch64 (package qemu-user-static); clang++ with lld, python3 with Pillow, the fonts DejaVu Sans and Noto CJK
cd "$(dirname "$0")/../.." || exit 1
P=${MOC_PADDLE_PREFIX:-} R=${MOC_ARM_ROOT:-} Q=${MOC_QEMU_ARM:-}
if [ ! -f "$P/include/paddle_api.h" ] || [ ! -d "$R/usr/lib" ] || [ ! -x "$Q" ] || ! python3 -c 'import PIL' 2> /dev/null; then echo "PADDLE-REAL SKIP (MOC_PADDLE_PREFIX, MOC_ARM_ROOT, MOC_QEMU_ARM)"; exit 0; fi
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
clang++ --target=aarch64-linux-gnu --sysroot="$R" --gcc-toolchain="$R/usr" -stdlib=libstdc++ -fuse-ld=lld -std=c++17 -O1 -Wall -Wextra -Werror -Wno-unused-function -I iOS -isystem "$P/include" tests/paddle/server.cc iOS/PaddleBridge.cpp -L"$P/lib" -lpaddle_light_api_shared -o "$d/server" || exit 1
${CC:-cc} -std=c11 -O1 -g -w -D_GNU_SOURCE -I Lua -I iOS tests/handbook.c iOS/AutoBridge.c tests/hoststub.c tests/paddle/host.c Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c -lm -lpthread -o "$d/hb" || exit 1
python3 tests/paddle/pictures.py "$d/pictures" || { echo "PADDLE-REAL SKIP (fonts)"; exit 0; }
# the box shows only the folder of this run
mkdir -p "$d/run" "$d/arm/lib"; cp -r "$R/lib/." "$d/arm/lib/"; cp -d "$R"/usr/lib/aarch64-linux-gnu/lib{stdc++,gcc_s,gomp}.so.* "$P"/lib/libpaddle_light_api_shared.so "$d/arm/lib/aarch64-linux-gnu/" 2> /dev/null; cp "$Q" "$d/qemu"; cp tests/paddle/real.lua "$d/"
export MOC_PADDLE_SERVER="'$d/qemu' -cpu cortex-a57 -L '$d/arm' -E LD_LIBRARY_PATH='$d/arm/lib/aarch64-linux-gnu' '$d/server'" MOC_PADDLE_MODELS="$PWD/Resources/models" MOC_PICTURES="$d/pictures"
bash tests/box.sh "$d/run" "$d/hb" "$d/run" "$d/real.lua" | tail -"${N:-6}" | tee "$d/log"; grep -q "HANDBOOK OK" "$d/log" && echo "PADDLE-REAL OK"
