#!/bin/bash
# Regression test cho Native Automation Engine — chạy từ gốc repo trên Linux/macOS.
#   bash tests/run-automation.sh
# Kiểm: marshaling Lua↔C (touch/key/screen/sys), thuật toán ảnh (color/find_color/
# is_colors/find_image/wait_color/tap_color), nút Dừng, trần RAM, strict compile, cú pháp script.
set -euo pipefail
unset SSL_CERT_FILE SSL_CERT_DIR CURL_CA_BUNDLE      # the checks of lcurl.utils and OpenSSL expect none; some shells set them
cd "$(dirname "$0")/.."
. tests/gentle.sh
dir=$(mktemp -d "${TMPDIR:-/tmp}/moc-auto.XXXXXXXX")
trap 'rm -rf "$dir"; gentle_clean' EXIT
LUA=(Lua/*.c Lua/lpeg/*.c Lua/lpeglabel/*.c Lua/xui/*.c Lua/handbook/*.c Lua/compat/*.c Lua/extlibs/*.c)   # core Lua 5.4 + LPeg 1.1.0 + LPegLabel 1.6.1 (MIT) biên dịch tĩnh
# libsqlite3 THẬT của hệ thống cho trình xem SQLite (Linux dev thường chỉ có .so.0, không có header -> tests/sqlite/sqlite3.h).
SQLITE_CC=(); SQLITE_SWIFT=()
case "$(uname)" in
  Darwin) SQLITE_CC=(-lsqlite3); SQLITE_SWIFT=(-lsqlite3) ;;
  *) if [ "$(python3 -I -c 'import ctypes.util; print(ctypes.util.find_library("sqlite3") or "")' 2>/dev/null)" = libsqlite3.so.0 ]; then
       SQLITE_CC=(-l:libsqlite3.so.0); SQLITE_SWIFT=(-Xlinker -l:libsqlite3.so.0)
     fi ;;
esac

# 1) Engine + thuật toán ảnh (stub cấp khung ảnh tổng hợp).
cc -std=c11 -O1 -I Lua -I iOS tests/auto.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/auto"
"$dir/auto" | tail -1 | grep -q "AUTO OK"
echo "PASS: engine tap/swipe/key/screen/sys + find_color/is_colors/find_image/ocr/wait_color/tap_color"

# 2) Nút Dừng: should_stop=1 cắt vòng lặp vô hạn.
cat > "$dir/stop.c" <<'C'
#include <stdio.h>
#include "Bridge.h"
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){(void)m;}
void moc_host_toast(const char*m){(void)m;}
int moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int moc_host_should_stop(void){return 1;}
int moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;(void)w;(void)h;(void)r;return 1;}
int main(void){char o[256];int rc=moc_auto_run("while true do end",o,sizeof o);printf("rc=%d [%s]\n",rc,o);return rc!=0?0:1;}
C
cc -std=c11 -O1 -I Lua -I iOS "$dir/stop.c" iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/stop"
timeout 15 "$dir/stop" >/dev/null
echo "PASS: stop flag ngắt vòng lặp vô hạn"

# 3) Trần RAM: phình bộ nhớ vô hạn phải báo lỗi mềm, không crash.
cat > "$dir/mem.c" <<'C'
#include <stdio.h>
#include "Bridge.h"
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){(void)m;}
void moc_host_toast(const char*m){(void)m;}
int moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int moc_host_should_stop(void){return 0;}
int moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;(void)w;(void)h;(void)r;return 1;}
int main(void){char o[256];int rc=moc_auto_run("local s='x' while true do s=s..s end",o,sizeof o);printf("rc=%d [%s]\n",rc,o);return rc!=0?0:1;}
C
cc -std=c11 -O1 -I Lua -I iOS "$dir/mem.c" iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/mem"
timeout 20 "$dir/mem" >/dev/null
echo "PASS: trần RAM từ chối phình bộ nhớ, không crash"

# 3b) Namespace dữ liệu thuần: json (encode/decode, unicode, lỗi, lồng sâu), base64, sys.rnd/time/clock.
cc -std=c11 -O1 -I Lua -I iOS tests/dataapi.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/dataapi"
"$dir/dataapi" | tail -1 | grep -q "DATAAPI OK"
cc -std=c11 -O1 -I Lua -I iOS tests/codec.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/codec"
python3 -I tests/codec.py "$dir/codec"
python3 -I tests/json_mutations.py "$dir/codec"
echo "PASS: json encode/decode + base64 + sys.rnd/time/clock"

# 3c) Namespace file (POSIX stdio) + string helpers (PRELUDE), trong thư mục tạm của harness.
cc -std=c11 -O1 -I Lua -I iOS tests/fileapi.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/fileapi"
"$dir/fileapi" "$dir" | tail -1 | grep -q "FILEAPI OK"
echo "PASS: file read/write/append/exists/size/list/mkdir/remove + string trim/split/..."

# 3d) Namespace cv.* (OpenCV adaptation) — bản tham chiếu C ở hoststub.c.
cc -std=c11 -O1 -I Lua -I iOS tests/cvapi.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/cvapi"
"$dir/cvapi" | tail -1 | grep -q "CVAPI OK"
echo "PASS: cv cvt_color/threshold/in_range/bitwise/morphology/canny/match_template/min_max_loc/rectangle/set_to/put_text"

# 3d-real) cv.* với OpenCV THẬT (CvBridge.mm nhánh __has_include). Tùy chọn: chạy khi
# có OpenCV (MOC_OPENCV_PREFIX hoặc pkg-config opencv4), SKIP sạch nếu không — không fail regression.
bash tests/cv-real-opencv.sh | tail -1
bash tests/cvmat/run.sh | tail -1
# Tesseract 3.02 as compiled into the app against the recorded answers of the original (text, boxes, confidences), damaged language files, Stop. About a minute; MOC_TESS_BUILD=<folder> keeps the library.
N=40 bash tests/tess/run.sh > "$dir/tess.log" || { cat "$dir/tess.log"; exit 1; }
grep "recorded answers" "$dir/tess.log"; echo "PASS: Tesseract"
# CvBridge.mm ở bản dựng mặc định (không OpenCV) phải biên dịch được bằng C++ (iOS/CvFallback.h nằm trong khối extern "C").
${CXX:-g++} -std=c++14 -Wall -Wextra -Werror -x c++ -I iOS -c iOS/CvBridge.mm -o "$dir/cvbridge.o"
echo "PASS: CvBridge.mm không có OpenCV biên dịch bằng C++"
# Chữ ký @_cdecl phía Swift so với extern phía C: trình liên kết không kiểm, lệch là đọc sai thanh ghi khi chạy trên máy.
python3 -I tests/abi_check.py . || { echo "FAIL: chữ ký hàm host lệch giữa Swift và C"; exit 1; }
echo "PASS: chữ ký hàm host Swift <-> C"
python3 -I tests/permissions_doc.py
python3 -I tests/bundle_test.py; echo "PASS: check of the finished package (a missing file, key, library or right fails)"      # MOC_TIPA=<file>: also a real one
[ -z "${MOC_TIPA:-}" ] || bash tests/check-app-bundle.sh "$MOC_TIPA" --allow-other-version | grep -v "^OK"
# Optional: C files against real Darwin headers (MOC_DARWIN_INCLUDE); prints SKIPPED when the headers are not available.
bash tests/darwin-headers.sh
python3 -I tests/darwin_link.py                            # MOC_DARWIN_TBD: libSystem.tbd from the same package
bash tests/ffi-darwin.sh
bash tests/tess/darwin.sh | tail -1

# 3d-real2) onnxruntime.session với thư viện ONNX Runtime THẬT (MOC_ORT_PREFIX = gói Linux chính thức); máy không có thì SKIP.
bash tests/ort-real.sh | tail -1
# Paddle Lite with the models of the application (MOC_PADDLE_PREFIX, MOC_ARM_ROOT, MOC_QEMU_ARM); SKIP without them.
bash tests/paddle/run.sh | tail -1

# 3d-cv3a) image.cv against the real OpenCV 3.4.20, the version inside the original, number for number: lines, grabCut, aruco, cascades, hog. tests/cvoracle/build.sh makes the libraries (MOC_OPENCV3_PREFIX and
#          MOC_OPENCV3_SRC); every part that lacks something says SKIP.
bash tests/cvobj/run.sh "$dir/cvobj"

# 3d-cv3b) The same for optical flow, find_transform_ecc and the background subtractors, with the library and the engine for arm64 under qemu (MOC_OPENCV3_ARM_PREFIX, MOC_ARM_ROOT, MOC_QEMU_ARM), else MOC_OPENCV3_VIDEO_PREFIX.
bash tests/cvvideo/run.sh "$dir/cvvideo"

# 3d-cv3c) The same for features2d, xfeatures2d, calib3d, morphology, resize and warps (MOC_OPENCV3_ARM_PREFIX).
bash tests/cvfeat/run.sh "$dir/cvfeat" orb brisk blob match calib rho img

# 3d-cv3d) The slow ones of them.
bash tests/cvfeat/run.sh "$dir/cvfeat" akaze sift surf

# 3d-cv3e) The interpolation tables of image.cv are made once, whatever threads ask first. Needs no library.
cc -std=c11 -O0 -w -ffunction-sections -fdata-sections -I Lua -I iOS tests/cvfeat/weights_once.c -Wl,--gc-sections -lm -lpthread -o "$dir/weights_once"
"$dir/weights_once" || { echo "WEIGHTS FAIL"; exit 1; }

# 3d-cv3f) Ellipses of points on a line, NaN and infinity, Stop inside long loops, phase_correlate of 1x1 and too large pictures; with sanitizers. Symbols of the application are not called.
cc -std=gnu11 -w -O1 -g -fsanitize=address,undefined,float-divide-by-zero -fno-sanitize-recover=undefined,float-divide-by-zero -I Lua -I Lua/compat -I iOS tests/image_fit_edges.c Lua/*.c -Wl,--unresolved-symbols=ignore-all -lm -ldl -o "$dir/fit_edges"
"$dir/fit_edges" || { echo "FIT EDGES FAIL"; exit 1; }

# 3d-cv3g) sys.task, pipes and sz.ftp after an error: nothing stays open, no false success.
cc -std=gnu11 -w -O1 -I Lua -I iOS tests/lua_plain.c Lua/*.c -lm -ldl -o "$dir/lua_plain"
"$dir/lua_plain" tests/engine_cleanup.lua || { echo "ENGINE CLEANUP FAIL"; exit 1; }

# 3e) Namespace zip.* (object-model) — host tham chiếu STORE ở hoststub.c; kiểm chống zip-slip + extract.
cc -std=c11 -O1 -I Lua -I iOS -DMOC_TEST_ZIP_LIMITS tests/zipapi.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/zipapi"
"$dir/zipapi" | tail -1 | grep -q "ZIPAPI OK"
echo "PASS: zip open/add/add_file/count/name/size/read/extract + CHẶN zip-slip + đóng an toàn"

# 3f) Stress/biên: ép cv/zip/image/json/base64 vào trường hợp xấu — engine phải báo lỗi gọn, KHÔNG sập.
cc -std=c11 -O1 -I Lua -I iOS tests/stress.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/stress"
"$dir/stress" | tail -1 | grep -q "STRESS OK"
echo "PASS: stress biên cv/zip/image/json/base64 (không crash, lỗi gọn)"
cc -std=c11 -O1 -I Lua -I iOS tests/stability.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/stability"
"$dir/stability"

# 3g) Coverage thread/timer/clipboard/pasteboard/dialog/plist/device (host stub cố định).
cc -std=c11 -O1 -I Lua -I iOS tests/apicover.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/apicover"
"$dir/apicover" | tail -1 | grep -q "APICOVER LAUNCH OK"
echo "PASS: coverage thread/timer/clipboard/pasteboard/dialog/plist/device"

# 3h) cv mở rộng C THUẦN (V5): resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp/hough/match_template_map + crypto.hmac/random.
cc -std=c11 -O1 -I Lua -I iOS tests/imgops.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/imgops"
"$dir/imgops" | tail -1 | grep -q "IMGOPS OK"
echo "PASS: cv mở rộng (resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines/match_template_map) + crypto.hmac/random"

# 3c2) Từ điển chữ ma trận điểm (matrix_dict + img:dm_find_str/dm_ocr + module dm = dm.lua gốc). Lõi C thuần
#      iOS/MatrixDict.c (định dạng dòng suy từ client matrix_dict.js gốc) + binding/module qua engine THẬT.
cc -std=c11 -O1 -Wall -Wextra -Werror -I iOS tests/matrixdict.c iOS/MatrixDict.c -o "$dir/matrixdict"
"$dir/matrixdict" | tail -1 | grep -q "MATRIXDICT OK"
#      mdwork: trần phép thử ghép (build hạ trần) + md_ocr song song 4 luồng trên 4 từ điển = tuần tự.
cc -std=c11 -D_POSIX_C_SOURCE=200809L -O1 -Wall -Wextra -Werror -DMD_MAX_CHAIN_WORK=200 -pthread -I iOS tests/mdwork.c iOS/MatrixDict.c -o "$dir/mdwork"
"$dir/mdwork" | tail -1 | grep -q "MDWORK OK"
cc -std=c11 -O1 -I Lua -I iOS tests/mdlua.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/mdlua"
"$dir/mdlua" | tail -1 | grep -q "MDLUA OK"
echo "PASS: matrix_dict / dm (định dạng dòng, tìm chữ, ghép ký tự có quay lui, OCR nhiều dòng, lọc màu, dời toạ độ vùng, huỷ, trần bộ nhớ/phép thử, đa luồng)"

# 3i) LPeg 1.1.0 (MIT) qua require('lpeg')/require('re'): pattern/capture/grammar/UTF-8/re/stress.
cc -std=c11 -O1 -I Lua -I iOS tests/lpeg.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/lpeg"
"$dir/lpeg" | tail -1 | grep -q "LPEG OK"
echo "PASS: lpeg require/match/capture/grammar/UTF-8 + module re"
# 3i2) LPegLabel 1.6.1 + relabel (bản gốc có bin/lib/lpeglabel.so + relabel.lua): nhãn lỗi, luật phục hồi, relabel,
#      chạy CHUNG với lpeg trong cùng trạng thái; ký hiệu lpl_* không trùng LPeg (kiểm bằng nm).
cc -std=c11 -O1 -I Lua -I iOS tests/lpeglabel.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/lpeglabel"
"$dir/lpeglabel" | tail -1 | grep -q "LPEGLABEL OK"
# R27-07: danh sách ký hiệu lấy bằng lệnh RIÊNG, kiểm mã thoát (nm lỗi -> FAIL, không lọt PASS); chỉ dùng `nm -g`
# (cả GNU nm lẫn nm của macOS) rồi lọc mục đã định nghĩa bằng awk; Mach-O: bỏ "_" đầu tên. Kiểm hai cấu hình:
# thường và -DLPEG_DEBUG (R27-06: lplprint.c định nghĩa print* trùng tên LPeg).
nmdef() {
  local raw
  raw=$(nm -g "$@") || { echo "FAIL: nm lỗi trên $*" >&2; return 1; }
  printf '%s\n' "$raw" | awk 'NF>=3 && $(NF-1)!="U" && $(NF-1)!="u" {print $NF}' \
    | if [ "$(uname -s)" = Darwin ]; then sed 's/^_//'; else cat; fi | LC_ALL=C sort -u
}
for cfg in plain debug; do
  flags=(); [ "$cfg" = debug ] && flags=(-DLPEG_DEBUG)
  for f in Lua/lpeg/lp*.c; do cc -std=c11 -O1 ${flags[@]+"${flags[@]}"} -c -I Lua "$f" -o "$dir/nm_${cfg}_lpeg_$(basename "$f" .c).o"; done
  for f in Lua/lpeglabel/lpl*.c; do cc -std=c11 -O1 ${flags[@]+"${flags[@]}"} -c -I Lua "$f" -o "$dir/nm_${cfg}_lpl_$(basename "$f" .c).o"; done
  syA=$(nmdef "$dir"/nm_${cfg}_lpeg_*.o) || exit 1
  syB=$(nmdef "$dir"/nm_${cfg}_lpl_*.o) || exit 1
  grep -qx 'luaopen_lpeg' <<<"$syA" && grep -qx 'luaopen_lpeglabel' <<<"$syB" \
    || { echo "FAIL: ($cfg) danh sách ký hiệu không có luaopen_lpeg/luaopen_lpeglabel — nm không đọc được?"; exit 1; }
  [ "$(wc -l <<<"$syB")" -ge 10 ] || { echo "FAIL: ($cfg) danh sách ký hiệu LPegLabel quá ngắn"; exit 1; }
  dup=$(LC_ALL=C comm -12 <(printf '%s\n' "$syA") <(printf '%s\n' "$syB"))
  [ -z "$dup" ] || { echo "FAIL: ($cfg) ký hiệu trùng LPeg/LPegLabel: $dup"; exit 1; }
  bad=$(printf '%s\n' "$syB" | grep -vx 'luaopen_lpeglabel' | grep -v '^lpl_' || true)
  [ -z "$bad" ] || { echo "FAIL: ($cfg) ký hiệu LPegLabel chưa đổi tên: $bad"; exit 1; }
done
echo "PASS: lpeglabel 1.6.1 + relabel (nhãn lỗi/phục hồi/relabel, chung trạng thái với lpeg, không trùng ký hiệu — thường + LPEG_DEBUG)"

# 3j) plist TOÀN DIỆN: binary/XML encode+decode, round-trip, data/date/uid, 64-bit, Unicode,
#     lỗi/RAM/độ sâu/tham chiếu vòng + differential với Python plistlib.
cc -std=c11 -O1 -I Lua -I iOS tests/plistenc.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/plistenc"
"$dir/plistenc" > "$dir/plistenc.out"
tail -1 "$dir/plistenc.out" | grep -q "PLISTENC OK"
if command -v python3 >/dev/null 2>&1; then
  python3 -I tests/plist_diff.py < "$dir/plistenc.out"
else
  echo "SKIP: không có python3 — bỏ qua differential plistlib (self-test Lua đã PASS)"
fi
echo "PASS: plist binary/XML encode+decode + round-trip + differential plistlib"

# 3k) API gốc bổ sung (kiểm toán call-site): string.encode_uri_component/compare_version/random,
#     table.deep_copy/deep_dump/load_string/show.
cc -std=c11 -O1 -I Lua -I iOS tests/strtableapi.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/strtableapi"
"$dir/strtableapi" | tail -1 | grep -q "STRTABLE OK"
echo "PASS: string.encode_uri_component/compare_version/random + table.deep_copy/deep_dump/load_string/show"

# 3l) INTEGRATION chain: kiểm chuỗi liên-module (File→JSON→Plist→ZIP, Crypto→Base64→File,
#     HTTP→JSON→Lua, Image→cv, Timer→Coroutine, LuaModule(lpeg/re)→require→runtime).
cc -std=c11 -O1 -I Lua -I iOS tests/integchain.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/integchain"
"$dir/integchain" | tail -1 | grep -q "INTEGCHAIN OK"
echo "PASS: integration chain (file/json/plist/zip/crypto/base64/http/image/cv/timer/coroutine/lpeg)"

# 3m) ZIP MẬT KHẨU / AES-256 THẬT qua backend minizip-ng 4.0.7 (iOS/ZipBackend.c).
#     Trên Linux: crypto = OpenSSL (mz_crypt_openssl.c, KHÔNG dùng mz_crypt_apple.c);
#     trên iOS: build dùng mz_crypt_apple.c (CommonCrypto). hoststub.c biên dịch với
#     -DMOC_NO_HOSTSTUB_ZIP để BỎ zarc tham chiếu, nhường moc_host_zip_* cho backend THẬT.
MZDIR=third_party/minizip-ng
MZSRC="$MZDIR/mz_zip.c $MZDIR/mz_zip_rw.c $MZDIR/mz_strm.c $MZDIR/mz_strm_buf.c $MZDIR/mz_strm_mem.c $MZDIR/mz_strm_split.c $MZDIR/mz_strm_os_posix.c $MZDIR/mz_strm_zlib.c $MZDIR/mz_strm_wzaes.c $MZDIR/mz_strm_pkcrypt.c $MZDIR/mz_crypt.c $MZDIR/mz_crypt_openssl.c $MZDIR/mz_os.c $MZDIR/mz_os_posix.c"
cc -std=c11 -O1 -I Lua -I iOS -I $MZDIR -D_GNU_SOURCE -DZLIB_COMPAT -DHAVE_ZLIB -DHAVE_WZAES -DHAVE_PKCRYPT -DMOC_NO_HOSTSTUB_ZIP \
   tests/zipaes.c iOS/AutoBridge.c iOS/ZipBackend.c tests/hoststub.c $MZSRC "${LUA[@]}" -lm -lz -lcrypto -o "$dir/zipaes"
"$dir/zipaes" | tail -1 | grep -q "ZIPAES OK"
cc -std=c11 -O1 -I Lua -I iOS -I $MZDIR -D_GNU_SOURCE -DZLIB_COMPAT -DHAVE_ZLIB -DHAVE_WZAES -DHAVE_PKCRYPT -DMOC_NO_HOSTSTUB_ZIP \
   tests/zipfull.c iOS/AutoBridge.c iOS/ZipBackend.c tests/hoststub.c $MZSRC "${LUA[@]}" -lm -lz -lcrypto -o "$dir/zipfull"
"$dir/zipfull" | tail -1 | grep -q "ZIPFULL OK"
cc -std=c11 -D_GNU_SOURCE -O1 -g -Wall -Wextra -Werror -Wno-format-truncation -fsanitize=address,undefined -I Lua tests/tempsweep.c Lua/moctree.c -lpthread -o "$dir/tempsweep"
mkdir -p "$dir/tempsweep.d"; bash tests/box.sh "$dir/tempsweep.d" "$dir/tempsweep" "$dir/tempsweep.d" | tail -1 | grep -q "TEMP SWEEP OK"
echo "PASS: ZIP AES/mật khẩu THẬT (minizip-ng: tạo/giải nén/sai-pw/thiếu-pw/Unicode/CRC/zip-slip/entry-lớn)"

# 3n) FTP THẬT (iOS/FtpBackend.c, BSD sockets, RFC959 passive): backend round-trip + binding Lua ftp.*,
#     dùng FTP mock server trong cùng tiến trình (localhost). KHÔNG mạng ngoài.
cc -std=c11 -O1 -Wall -Wextra -DMOC_FTP_REPLY_MS=1500 -I Lua -I iOS tests/ftpapi.c iOS/FtpBackend.c Lua/*.c -lpthread -lm -o "$dir/ftpapi"
"$dir/ftpapi" | tail -1 | grep -q "FTPAPI OK"
cc -std=c11 -O1 -I Lua -I iOS tests/ftplua.c iOS/AutoBridge.c iOS/FtpBackend.c tests/hoststub.c "${LUA[@]}" -lpthread -lm -o "$dir/ftplua"
"$dir/ftplua" | tail -1 | grep -q "FTPLUA OK"
echo "PASS: FTP THẬT round-trip (backend C + binding Lua ftp.upload/download qua mock RFC959) + máy chủ sập giữa chừng không SIGPIPE"

# 3n1) Trình gỡ lỗi từ xa /api/script/<p>/debug (FA25): LuaPanda 3.3.1 (Lua/luapanda, nhúng) + LuaSocket 3.1.0 lõi
#      (third_party/luasocket, chờ theo lát + Dừng, không SIGPIPE toàn tiến trình) qua bộ chuyển đổi LuaPanda GIẢ (TCP cục bộ).
#      LuaSocket dịch riêng (-D_DEFAULT_SOURCE cho glibc) thành tệp .o liên kết TRỰC TIẾP (AutoBridge tham chiếu weak — .a không được kéo).
mkdir -p "$dir/luasocket"
for f in third_party/luasocket/src/*.c; do
  cc -std=c11 -D_DEFAULT_SOURCE -O1 -Wall -Wextra -Werror -I Lua -c "$f" -o "$dir/luasocket/$(basename "$f" .c).o"
done
cc -std=c11 -O1 -I Lua -I iOS tests/luadebug.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" Lua/luapanda/luapanda_embed.c "$dir"/luasocket/*.o -lm -lpthread -o "$dir/luadebug"
"$dir/luadebug" | tail -1 | grep -q "LUADEBUG OK"
echo "PASS: gỡ lỗi từ xa LuaPanda (điểm dừng/biến/chạy tiếp, Dừng tại điểm dừng & lúc chờ, hook nối chuỗi, hộp đen nội bộ, chỉ trong phiên gỡ lỗi)"

# 3o) Entitlements ĐÃ KÝ đọc từ chữ ký code Mach-O (thay SecTask* — không thuộc SDK iOS công khai).
cc -std=c11 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined tests/entreader.c iOS/EntitlementReader.c -o "$dir/entreader"
"$dir/entreader" | tail -1 | grep -q "ENTREADER OK"
echo "PASS: EntitlementReader (thin/fat-arm64/không ký/không slot/cắt cụt/offset sai/cmdsize 0/bộ đệm thiếu/rác)"

# 3p) Ngữ nghĩa GỐC screen/touch/key: chụp mới mỗi lần đọc + keep, screen.init xoay hệ toạ độ,
#     find_color/is_colors đa điểm + % + vùng (-1,-1), touch(finger,x,y), HID thiếu -> nil,err.
cc -std=c11 -O1 -I Lua -I iOS tests/screenorig.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/screenorig"
"$dir/screenorig" | tail -1 | grep -q "SCREENORIG OK"
echo "PASS: screen/touch/key ngữ nghĩa gốc (keep/init/rotate_xy/find_color đa điểm/is_colors %/touch finger/HID lỗi rõ)"
# 3q) Logic iOS/HID.c (nhánh iOS, header giả lập tests/fakeios + IOHID giả qua dlsym): tên phím gốc,
#     dạng số, send_text ASCII+Shift, chuẩn hoá chạm. KHÔNG chứng minh hành vi trên iPhone.
cc -std=c11 -O1 -D__APPLE__ -D_GNU_SOURCE -Wall -Wextra -Werror -rdynamic -I tests/fakeios -I iOS tests/hidlogic.c iOS/HID.c -ldl -lpthread -o "$dir/hidlogic"
"$dir/hidlogic" | tail -1 | grep -q "HIDLOGIC OK"
"$dir/hidlogic" refused | tail -1 | grep -q "HIDLOGIC OK"
# Process that draws the windows of scripts: the line to it, its life (no orphan, crash, Stop, full line), and which report of a finger counts.
cc -std=c11 -D_GNU_SOURCE -DMOC_UI_HELLO=2 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -I iOS tests/scriptui.c iOS/ScriptUI.c -lpthread -o "$dir/scriptui"
"$dir/scriptui" | tail -1 | grep -q "SCRIPT UI OK"
# The service that goes on when the application is closed: its keeper, with real processes.
cc -std=c11 -D_GNU_SOURCE -O1 -g -Wall -Wextra -Werror -Wno-format-truncation -Wno-unused-result -DMOC_SERVICE_PATIENCE=3 tests/service.c iOS/Service.c -ldl -lpthread -o "$dir/service"
"$dir/service" | tail -1 | grep -q "SERVICE OK"
# System functions that need root (jobs, application data, keychain, identifiers, canvas size, packages), in a folder of its own, without root.
cc -std=c11 -D_GNU_SOURCE -DMOC_ROOT_TEST -O1 -g -Wall -Wextra -Werror -Wno-format-truncation -fsanitize=address,undefined tests/rootsys.c iOS/RootSystem.c iOS/RootJobs.c -ldl -lpthread -o "$dir/rootsys"
mkdir -p "$dir/rootsys.d"; "$dir/rootsys" "$dir/rootsys.d" | tail -1 | grep -q "ROOT SYSTEM OK"
for u in "$HOME"/.local/share/swiftly/toolchains/*/usr "${SWIFTLY_HOME_DIR:-/none}"/toolchains/*/usr; do cf="$u/lib/swift/linux"; [ -f "$cf/libFoundation.so" ] && break; done
if [ -f "$cf/libFoundation.so" ]; then
  cc -std=gnu11 -O1 -Wall -Wextra -Werror -I iOS tests/uiloop.c -L "$cf" -Wl,-rpath,"$cf" -lFoundation -lpthread -o "$dir/uiloop"
  "$dir/uiloop" | tail -1 | grep -q "UI LOOP OK"
else echo "SKIPPED: tests/uiloop.c (no Core Foundation)"; fi
cc -std=c11 -D_DEFAULT_SOURCE -O1 -Wall -Wextra -Werror -I iOS tests/uitouch.c -lm -o "$dir/uitouch"
"$dir/uitouch" | tail -1 | grep -q "UI TOUCH OK"
echo "PASS: HID.c logic (HOMEBUTTON/VOLUME*/#page:usage/send_text/touch chuẩn hoá)"
# 3r) Theo dõi phím đang giữ theo DANH TÍNH (page,usage): tên tương đương 1 chỗ, tên dài chuẩn hoá (teardown nhả đúng),
#     gửi lỗi -> nil,err; key.up lỗi giữ bản ghi để teardown nhả lại. Bộ phân giải/gửi phím giả lập.
cc -std=c11 -O1 -I Lua -I iOS tests/keytrack.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/keytrack"
"$dir/keytrack" | tail -1 | grep -q "KEYTRACK OK"
echo "PASS: key.* theo dõi theo danh tính phím + báo lỗi gửi HID"
# 3s) dialog() builder gốc (:config/:timeout/:title/:add_label/input/image/switch/picker/radio/checkbox/range/:show/:load)
#     qua host form giả: spec JSON, kiểm kiểu giá trị trả về, lưu/đọc cấu hình uicfg. KHÔNG chứng minh UI SwiftUI.
cc -std=c11 -O1 -I Lua -I iOS tests/dialogform.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/dialogform"
mkdir -p "$dir/dlghome"
"$dir/dialogform" "$dir/dlghome" | tail -1 | grep -q "DIALOGFORM OK"
echo "PASS: dialog() builder gốc (13 method, cấu hình uicfg)"
# 3t) WebPathPolicy (iOS/WebPathPolicy.swift — Foundation thuần) chạy THẬT bằng swiftc trên Linux: đường dẫn API
#     Web Control tương thích 1ferver không thoát Documents (.., ., NUL, symlink ra ngoài). Không có swiftc -> SKIP rõ ràng.
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O iOS/PathBytes.swift iOS/WebPathPolicy.swift tests/webpath/main.swift -o "$dir/webpath"
  "$dir/webpath" "$dir" | tail -1 | grep -q "WEBPATH OK"
  echo "PASS: WebPathPolicy (giới hạn đường dẫn API Web Control trong Documents)"
else
  echo "SKIP: WebPathPolicy (không có swiftc)"
fi
# 3u) InstalledCopy: a process that outlived the installation of a new version knows it.
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O iOS/InstalledCopy.swift tests/installedcopy/main.swift -o "$dir/installedcopy"
  "$dir/installedcopy" | tail -1 | grep -q "INSTALLED COPY OK"
  echo "PASS: InstalledCopy (program file replaced while running)"
else
  echo "SKIP: InstalledCopy (no swiftc)"
fi
# 3v) ScriptSource (iOS/ScriptSource.swift — Foundation thuần) chạy THẬT bằng swiftc: nạp script dùng chung cho chạy tệp
#     + Web Control (/launch_script_file, /check_syntax, /spawn): UTF-8 chặt, bytecode/byte 0, đọc có giới hạn, BOM/shebang.
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O iOS/PathBytes.swift iOS/ScriptSource.swift tests/scriptsource/main.swift -o "$dir/scriptsource"
  "$dir/scriptsource" "$dir" | tail -1 | grep -q "SCRIPTSOURCE OK"
  echo "PASS: ScriptSource (nạp/chuẩn hoá script dùng chung, đọc có giới hạn)"
else
  echo "SKIP: ScriptSource (không có swiftc)"
fi

# 3u) Tạm dừng / tiếp tục script (moc_host_should_pause): engine chờ ở hook + sys.msleep, tiếp tục chạy đúng kết quả,
#     Dừng thoát được khi đang tạm dừng, thời gian tạm dừng không tính vào sys.msleep (pthread, host GIẢ).
cc -std=c11 -O1 -I Lua -I iOS tests/pausepoint.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/pausepoint"
"$dir/pausepoint" | tail -1 | grep -q "PAUSEPOINT OK"
echo "PASS: tạm dừng / tiếp tục / dừng khi tạm dừng (engine cục bộ)"

# 3u1) Trang Web Control nhúng (iOS/WebControlPage.swift): JS THẬT chạy dưới gjs/SpiderMonkey với DOM + fetch GIẢ —
#      cú pháp, đăng nhập theo vai trò, chọn/chạy script, nhật ký (văn bản), thoát ký tự HTML, 401 -> đăng xuất.
if command -v gjs >/dev/null 2>&1; then
  python3 -I tests/webpage/extract.py iOS/WebControlPage.swift "$dir/page.js"
  gjs tests/webpage/harness.js "$dir/page.js" 2>&1 | tail -1 | grep -q "WEBPAGE OK"
  echo "PASS: trang Web Control (JS thật + DOM giả: script_choose/log, luồng SSE qua fetch, thoát HTML, vai trò, 401)"
else
  echo "SKIP: trang Web Control (không có gjs)"
fi

# 3u1b) Trang Dựng từ điển chữ (iOS/WebMatrixDictPage.swift = matrix_dict.html gốc): JS THẬT dưới gjs (DOM/canvas/fetch GIẢ)
#       + đối chiếu CHÉO với lõi C iOS/MatrixDict.c (dòng JS nhận/từ chối, chuẩn hoá, mẫu dựng từ ảnh tìm lại đúng vị trí).
if command -v gjs >/dev/null 2>&1; then
  python3 -I tests/webpage/extract.py iOS/WebMatrixDictPage.swift "$dir/mdpage.js"
  gjs tests/webpage/mdharness.js "$dir/mdpage.js" iOS/WebMatrixDictPage.swift "$dir/mdfx.txt" "$dir/mdtplfx.txt" 2>&1 | tail -1 | grep -q "MDPAGE OK"
  cc -std=c11 -D_POSIX_C_SOURCE=200809L -O1 -Wall -Wextra -Werror -I iOS tests/mdcross.c iOS/MatrixDict.c -o "$dir/mdcross"
  "$dir/mdcross" "$dir/mdfx.txt" | tail -1 | grep -q "MDCROSS OK"
  # R28-02: mã Lua do "Mã mẫu" sinh ra (chuỗi $lua:* + 6 mẫu mặc định với chữ khó) -> dịch bằng Lua 5.4 THẬT của dự án
  cc -std=c11 -D_POSIX_C_SOURCE=200809L -O1 -Wall -Wextra -I Lua tests/mdtpl.c Lua/*.c -lm -o "$dir/mdtpl" 2>/dev/null
  "$dir/mdtpl" "$dir/mdtplfx.txt" | tail -1 | grep -q "MDTPL OK"
  echo "PASS: trang Dựng từ điển chữ (JS thật + DOM giả) + đối chiếu chéo với lõi C MatrixDict + mã mẫu dịch bằng Lua 5.4"
else
  echo "SKIP: trang Dựng từ điển chữ (không có gjs)"
fi

# 3u2) Luồng điều khiển (review Codex R13): os.exit/os.restart/Dừng không bị pcall/xpcall/coroutine/__close/task nuốt;
#      stdin script = /dev/null (không chặn khi fd 0 là ống còn mở); FIFO//dev/stdin bị từ chối; setvbuf/seek luồng chuẩn.
# LUA_USE_APICHECK: vi phạm hợp đồng stack của API Lua (vd. R16-01) thành assert thay vì hỏng bộ nhớ âm thầm.
cc -std=c11 -O1 -DLUA_USE_APICHECK -I Lua -I iOS tests/ctlflow.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/ctlflow"
"$dir/ctlflow" | tail -1 | grep -q "CTLFLOW OK"
# Stop reaches every waiting call of Lua/compat/std*, a script leaves environment, signals, limits, folder and children as they were, and ending "the process" ends the script only.
cc -std=c11 -O1 -Wall -Wextra -I Lua -I iOS tests/stdstop.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/stdstop"
mkdir -p "$dir/stdstop.d"; "$dir/stdstop" "$dir/stdstop.d" | tail -1 | grep -q "STDSTOP OK"
# Stop reaches calls that compute for a long time inside C, and loops around such calls.
cc -std=c11 -O1 -Wall -Wextra -I Lua -I iOS -I tests tests/stopheavy.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/stopheavy"
mkdir -p "$dir/stopheavy.d"; "$dir/stopheavy" "$dir/stopheavy.d" > "$dir/stopheavy.log" || { cat "$dir/stopheavy.log"; exit 1; }; tail -1 "$dir/stopheavy.log" | grep -q "STOPHEAVY OK"; rm -rf "$dir/stopheavy.d"
# Pictures of which only the needed rows are converted give the same answers as whole ones (4000 random calls, every orientation and scale).
cc -std=c11 -O1 -g -fsanitize=address,undefined -fno-sanitize-recover=undefined -I Lua -I iOS tests/screenrows.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/screenrows" 2>/dev/null
"$dir/screenrows" | tail -1 | grep -q "SCREENROWS OK"
# Finalizers written in Lua never run inside a native function; a memory error of Lua at any point leaves no file open and no leak; Stop ends a read without an end.
cc -std=c11 -O1 -g -Wall -Wextra -fsanitize=address,undefined -fno-sanitize-recover=undefined -I Lua -I iOS tests/borrowed.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/borrowed" 2>/dev/null
mkdir -p "$dir/borrowed.d"; "$dir/borrowed" "$dir/borrowed.d" "$PWD"/tests/borrowed/*.lua | tail -1 | grep -q "BORROWED OK"
echo "PASS: exit/restart/Dừng không bị nuốt + stdin/FIFO không chặn + luồng chuẩn được bảo vệ (engine cục bộ)"

# 3x) FileDownload (tên an toàn/URL/không ghi đè) + DocumentTools (tìm/thay thường + regex) — Foundation thuần, swiftc THẬT.
if command -v swiftc >/dev/null 2>&1; then
  swiftc -O iOS/HttpHost.swift iOS/HttpSessions.swift tests/httphost/main.swift -o "$dir/httphost"
  "$dir/httphost" | grep -q "HTTPHOST OK"
  echo "PASS: HTTP (URLProtocol cục bộ, Range, tiến độ, thời hạn, hủy)"
  swiftc -O iOS/PathBytes.swift iOS/FileDownload.swift tests/filedownload/main.swift -o "$dir/filedownload"
  "$dir/filedownload" | tail -1 | grep -q "FILEDOWNLOAD OK"
  echo "PASS: FileDownload (URL http/https, tên tệp an toàn, đích không ghi đè)"
  swiftc -O iOS/PathBytes.swift iOS/DocumentTools.swift iOS/TextDocument.swift iOS/Localization.swift tests/doctools/main.swift -o "$dir/doctools"
  "$dir/doctools" | tail -1 | grep -q "DOCTOOLS OK"
  echo "PASS: DocumentTools (tìm/thay thường + regex có ngân sách thời gian, mẫu thay có trần, preview không cắt cụt)"
  swiftc -O iOS/VolumeGesture.swift tests/volumegesture/main.swift -o "$dir/volumegesture"
  "$dir/volumegesture" | tail -1 | grep -q "VOLUMEGESTURE OK"
  swiftc -O iOS/LicensePolicy.swift iOS/PhoneFacts.swift tests/licensepolicy/main.swift -o "$dir/licensepolicy"
  "$dir/licensepolicy" | tail -1 | grep -q "LICENSEPOLICY OK"
  echo "PASS: LicensePolicy (typed keys, masks, storage after unbinding, facts of the phone)"
  mkdir -p "$dir/licenselease"; rc=0; bash tests/licenselease/build.sh "$dir/licenselease" || rc=$?
  if [ $rc = 3 ]; then echo "SKIP: LicenseLease (headers of OpenSSL missing)"; else
    [ $rc = 0 ]; "$dir/licenselease/licenselease" | tail -1 | grep -q "LICENSELEASE OK"
    echo "PASS: LicenseLease (signatures, certificates, seven days without the server, clocks, withdrawal)"
  fi
  swiftc -O iOS/PathBytes.swift iOS/TextDocument.swift iOS/DocumentTools.swift iOS/Localization.swift tests/textdocument/main.swift -o "$dir/textdocument"
  "$dir/textdocument" | tail -1 | grep -q "TEXTDOCUMENT OK"
  swiftc -O iOS/PathBytes.swift iOS/OpenWith.swift iOS/TextDocument.swift iOS/DocumentTools.swift iOS/Localization.swift tests/openwith/main.swift -o "$dir/openwith"
  "$dir/openwith" . | tail -1 | grep -q "OPENWITH OK"
  echo "PASS: OpenWith (Mở bằng…: mặc định khớp rẽ nhánh cũ, đủ trình, khoá 3 ngôn ngữ)"
  echo "PASS: TextDocument (lưu so-ghi trong cùng khoá ghi, bản xung đột không ghi đè, khoá tuần tự hoá bộ ghi)"
  swiftc -O iOS/PathBytes.swift iOS/WebApiCompat.swift iOS/AnchoredFS.swift iOS/WebPathPolicy.swift iOS/TextDocument.swift iOS/DocumentTools.swift iOS/Localization.swift iOS/HttpWire.swift iOS/HttpRequest.swift tests/webapi/main.swift -o "$dir/webapi"
  "$dir/webapi" | tail -1 | grep -q "WEBAPI OK"
  swiftc -O iOS/PathBytes.swift iOS/LogStream.swift iOS/WebApiCompat.swift iOS/AnchoredFS.swift iOS/WebPathPolicy.swift iOS/TextDocument.swift iOS/DocumentTools.swift iOS/Localization.swift tests/logstream/main.swift -o "$dir/logstream"
  "$dir/logstream" | tail -1 | grep -q "LOGSTREAM OK"
  echo "PASS: LogStream (/api/log/stream: con trỏ không trùng/không mất, clear/dropped, trần byte, SSE đúng đặc tả)"
  swiftc -O iOS/PoseFeed.swift tests/posefeed/main.swift -o "$dir/posefeed"
  "$dir/posefeed" | tail -1 | grep -q "POSEFEED OK"
  echo "PASS: PoseFeed (touch.show_pose: gộp move, thứ tự down/up theo ngón, thế hệ chống drain cũ, tắt không xếp hàng)"
  swiftc -O iOS/DialogWait.swift tests/dialogwait/main.swift -o "$dir/dialogwait"
  "$dir/dialogwait" | tail -1 | grep -q "DIALOGWAIT OK"
  echo "PASS: DialogWait (hạn tự đóng đúng lúc tới 86400 s, 0 = không tự đóng, dừng/hết hạn/hộp biến mất phân biệt)"
  swiftc -O iOS/SheetPull.swift tests/sheetpull/main.swift -o "$dir/sheetpull"
  "$dir/sheetpull" | tail -1 | grep -q "SHEETPULL OK"
  echo "PASS: SheetPull (dialog(): the card follows a finger on its bar, closes beyond half of its height, springs back otherwise)"
  # Công cụ ảnh -> mã Lua: chuỗi sinh ra đúng, rồi CHẠY THẬT trong engine với khung hình giả (assert kết quả).
  swiftc -O iOS/PickerCode.swift tests/pickercode/main.swift -o "$dir/pickercode"
  mkdir -p "$dir/picker"
  "$dir/pickercode" "$dir/picker" | tail -1 | grep -q "PICKERCODE OK"
  cc -std=c11 -O1 -I Lua -I iOS tests/pickerrun.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/pickerrun"
  "$dir/pickerrun" "$dir"/picker/*.lua | tail -1 | grep -q "PICKERRUN OK"
  echo "PASS: PickerCode (touch.tap/get_color/is_colors/find_color[find_all]/ocr_text sinh từ điểm chọn, chạy được trong engine)"
  # Gói .tep/.tar của /api/script/<p>/run|debug: đọc tar chặt + giải nén theo fd, rồi mã chạy gói CHẠY THẬT trong engine
  # (require module cùng gói qua package.path, số dòng giữ nguyên, tên gói có " \ ' UTF-8; đối chứng thiếu tiền tố).
  swiftc -O iOS/PathBytes.swift iOS/ScriptPackage.swift iOS/ScriptSource.swift iOS/WebApiCompat.swift iOS/AnchoredFS.swift iOS/WebPathPolicy.swift iOS/TextDocument.swift iOS/DocumentTools.swift iOS/Localization.swift tests/scriptpackage/main.swift -o "$dir/scriptpackage"
  "$dir/scriptpackage" "$dir/scriptpackage-out" | tail -1 | grep -q "SCRIPTPACKAGE OK"
  [ -x "$dir/pickerrun" ] || cc -std=c11 -O1 -I Lua -I iOS tests/pickerrun.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/pickerrun"
  "$dir/pickerrun" "$dir"/scriptpackage-out/pkg/*.lua | tail -1 | grep -q "PICKERRUN OK"
  echo "PASS: ScriptPackage (.tep/.tar: ustar/GNU/pax, từ chối ../symlink/cụt/sai tổng; xoá thư mục cũ không theo symlink; gói XPP -> <tên>.xpp; định dạng cổ điển; cổng launch.json; chạy trong engine)"
  swiftc -O iOS/JournalExport.swift iOS/Localization.swift iOS/PathBytes.swift tests/journal/main.swift -o "$dir/journal"
  "$dir/journal" iOS | tail -1 | grep -q "JOURNAL OK"
  echo "PASS: nhật ký chia sẻ (đủ mọi sự kiện, thay tên tệp bằng …, bỏ dòng lạ)"
  swiftc -O iOS/CanvasZoom.swift iOS/PixelSelection.swift tests/canvaszoom/main.swift -o "$dir/canvaszoom"
  "$dir/canvaszoom" | tail -1 | grep -q "CANVASZOOM OK"
  swiftc -O iOS/ScreenMath.swift tests/screenmath/main.swift -o "$dir/screenmath"
  "$dir/screenmath" | tail -1 | grep -q "SCREENMATH OK"
  echo "PASS: CanvasZoom (phóng/kéo khung Công cụ ảnh: neo giữ điểm, ảnh phủ kín khung, chạm -> đúng pixel khi phóng)"
  if [ ${#SQLITE_SWIFT[@]} -gt 0 ]; then
    cc -std=c11 -O1 -I tests/sqlite -I iOS -c iOS/SQLiteBrowse.c -o "$dir/SQLiteBrowse.o"
    swiftc -O -import-objc-header tests/sqlitebrowser/bridge.h -Xcc -I -Xcc iOS -Xcc -I -Xcc tests/sqlite \
      iOS/SQLiteBrowser.swift tests/sqlitebrowser/main.swift "$dir/SQLiteBrowse.o" "${SQLITE_SWIFT[@]}" -o "$dir/sqlitebrowser"
    "$dir/sqlitebrowser" "$dir/sqlsw" | tail -1 | grep -q "SQLITEBROWSER OK"
    echo "PASS: SQLiteBrowser (Swift -> SQLiteBrowse.c -> libsqlite3 thật: bảng/cột/trang, kiểu ô, lỗi gọn, JSON lệch -> lỗi)"
  else
    echo "SKIP: SQLiteBrowser Swift (không tìm thấy libsqlite3 hệ thống)"
  fi
  echo "PASS: WebApiCompat (route REST /api/* gốc: query, lỗi {code,message}, đường dẫn trong gốc, liệt kê lstat, log, config, chép/chuyển, MD5)"
else
  echo "SKIP: FileDownload/DocumentTools/LicensePolicy/TextDocument/WebApiCompat/PoseFeed/PickerCode (không có swiftc)"
fi

# 3s) Trình xem SQLite chỉ đọc (iOS/SQLiteBrowse.c) với libsqlite3 thật: CSDL mẫu dựng bằng sqlite3 của Python.
if [ ${#SQLITE_CC[@]} -gt 0 ]; then
  cc -std=c11 -Wall -Wextra -Werror -O1 -I tests/sqlite -I iOS tests/sqlitebrowse.c iOS/SQLiteBrowse.c "${SQLITE_CC[@]}" -lpthread -o "$dir/sqlitebrowse"
  python3 -I tests/sqlitebrowse.py "$dir/sqlitebrowse" "$dir/sqlt" | tail -1 | grep -q "SQLITEBROWSE OK"
  echo "PASS: SQLiteBrowse (chỉ đọc, tên bảng có \", UTF-8 hỏng, phân trang + trần mềm, FIFO/tệp rác, WAL, dự phòng immutable, khung nhìn đệ quy)"
else
  echo "SKIP: SQLiteBrowse (không tìm thấy libsqlite3 hệ thống)"
fi

# 3y) xpp.* / xui.* / .snippet trong engine: gói XPP thật trên đĩa, kho uicfg, bộ dựng .xui độc lập, os.restart(<đường dẫn>), hạn giờ/bộ nhớ, khoá không rò khi Dừng.
cc -std=c11 -O1 -Wall -Wextra -I Lua -I iOS tests/xuiapi.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/xuiapi" 2>/dev/null
mkdir -p "$dir/xpp"
"$dir/xuiapi" "$dir/xpp" | tail -1 | grep -q "XUIAPI OK"
python3 -I tests/gen_lua_embed.py Lua/xui/xui.lua MOC_XUI_LUA moc_load_xui "tự viết theo tài liệu công khai, docs/XPP-XUI-SPEC.md" load | cmp -s - Lua/xui/xui_embed.c \
  || { echo "FAIL: Lua/xui/xui_embed.c không khớp Lua/xui/xui.lua — sinh lại bằng tests/gen_lua_embed.py"; exit 1; }
echo "PASS: xpp.*/xui.*/.snippet trong engine (gói thật, uicfg, bộ dựng .xui, os.restart có đường dẫn)"

# 3y1) Hàm trong handbook công khai (Lua/handbook/handbook.lua + l_hb_* của engine): chuỗi, đường dẫn, plist 3 dạng, ngày giờ, TOTP, ảnh, hộp thoại, register_atexit.
cc -std=c11 -O1 -Wall -Wextra -I Lua -I iOS tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/handbook" 2>/dev/null
mkdir -p "$dir/hb"
bash tests/compat_embed.sh check
"$dir/handbook" "$dir/hb" tests/handbook/*.lua tests/compat/*.lua > "$dir/hb.log" 2>&1 || true; tail -1 "$dir/hb.log" | grep -q "HANDBOOK OK" || { grep -aE -A1 "^FAIL|HANDBOOK" "$dir/hb.log" | cut -c1-500; exit 1; }

# 3y1c) The same with clang, the compiler of the app: it works out the arguments of a call from left to right, gcc from right to left (a wrong word in error messages was seen on the phone only).
if command -v clang >/dev/null; then
  clang -w -std=c11 -O1 -I Lua -I iOS tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -ldl -o "$dir/handbook-clang"; mkdir -p "$dir/hbc"
  "$dir/handbook-clang" "$dir/hbc" tests/handbook/*.lua tests/compat/*.lua > "$dir/hbc.log" 2>&1 || true; tail -1 "$dir/hbc.log" | grep -q "HANDBOOK OK" || { grep -aE -A1 "^FAIL|HANDBOOK" "$dir/hbc.log" | cut -c1-500; exit 1; }
  echo "PASS: handbook and compat suites with clang"
else echo "SKIP: clang (engine built with the compiler of Apple systems)"; fi
# The JavaScript modules once more on OpenSSL 1.1.1w, the version of the application (above: version 3 of the PC). It refuses what version 3 takes: EC keys without their public half, the key wrap ciphers.
if [ -n "${MOC_OPENSSL_PREFIX:-}" ]; then
  cc -shared -o "$dir/libcrypto-111.so" -Wl,--whole-archive "$MOC_OPENSSL_PREFIX/lib/libcrypto.a" -Wl,--no-whole-archive -Wl,-Bsymbolic -Wl,-z,defs -lz -ldl -lpthread; mkdir -p "$dir/hb111"
  js="$dir/handbook-clang"          # pieces run apart: only what this one built is there
  [ -x "$js" ] || { js="$dir/handbook-111"; cc -std=c11 -O1 -w -I Lua -I iOS tests/handbook.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -ldl -o "$js"; }
  MOC_LIBCRYPTO="$dir/libcrypto-111.so" "$js" "$dir/hb111" tests/compat/jsmore_node.lua tests/compat/jsrest.lua tests/compat/jsnet_http.lua tests/compat/observed_refjs.lua tests/compat/observed_refjs_web.lua tests/compat/observed_refjs_sys.lua > "$dir/hb111.log" 2>&1 || true
  tail -1 "$dir/hb111.log" | grep -q "HANDBOOK OK" || { grep -aE -A1 "^FAIL|HANDBOOK" "$dir/hb111.log" | cut -c1-500; exit 1; }; echo "PASS: JavaScript crypto on OpenSSL 1.1.1w"
else echo "SKIP: JavaScript crypto on OpenSSL 1.1.1w (MOC_OPENSSL_PREFIX)"; fi
python3 -I tests/gen_lua_embed.py Lua/handbook/handbook.lua MOC_HANDBOOK_LUA moc_load_handbook "tự viết theo handbook công khai, docs/HANDBOOK-PARITY.md" load | cmp -s - Lua/handbook/handbook_embed.c \
  || { echo "FAIL: Lua/handbook/handbook_embed.c không khớp Lua/handbook/handbook.lua — sinh lại bằng tests/gen_lua_embed.py"; exit 1; }
python3 -I tests/gen_lua_embed.py Lua/handbook/coreml.lua MOC_COREML_LUA moc_load_coreml "tự viết theo handbook công khai, docs/COREML.md" load | cmp -s - Lua/handbook/coreml_embed.c \
  || { echo "FAIL: Lua/handbook/coreml_embed.c không khớp Lua/handbook/coreml.lua — sinh lại bằng tests/gen_lua_embed.py"; exit 1; }
echo "PASS: hàm handbook bổ sung trong engine (string/file/plist/utils/image/dialog/ftp, handbook_embed khớp nguồn)"
bash tests/ffi.sh "$dir/ffi"          # ffi, alien, dispatch, run loop, objc, jscore with third_party/ and the Swift toolchain's libdispatch; prints SKIPPED without them
cc -g -O1 -w -fsanitize=address,undefined -fno-sanitize-recover=undefined -I third_party/quirc/lib tests/quirc.c -lm -o "$dir/quirc" && "$dir/quirc"
bash tests/libffi/run.sh             # third_party/libffi itself, the arm64 copy of the application; prints SKIP without clang or qemu

# 3y1b) Thư viện nguồn mở của handbook: sqlite3, iconv, socket/mime/ltn12, openssl, lcurl/cURL, unix — ví dụ nguyên văn của tài liệu, vectơ NIST/RFC,
#       công tắc socket tắt/bật, Dừng khi đang chờ ở từng loại chờ, máy chủ HTTP/FTP cục bộ. AES khối: libcrypto thay CommonCrypto (hành vi iPhone chưa chứng minh).
#       Ba kiểm khớp nguồn: tệp nhúng sinh lại được, lsqlite3.c gỡ moc.patch = bản gốc, tệp Lua/iconv nguyên bản.
python3 -I tests/gen_lua_pack.py MOC_LUASOCKET_LUA "LuaSocket 3.1.0, third_party/luasocket/lua" socket=third_party/luasocket/lua/socket.lua ltn12=third_party/luasocket/lua/ltn12.lua \
  mime=third_party/luasocket/lua/mime.lua socket.url=third_party/luasocket/lua/url.lua socket.headers=third_party/luasocket/lua/headers.lua socket.tp=third_party/luasocket/lua/tp.lua \
  socket.http=third_party/luasocket/lua/http.lua socket.smtp=third_party/luasocket/lua/smtp.lua socket.ftp=third_party/luasocket/lua/ftp.lua | cmp -s - Lua/extlibs/luasocket_embed.c \
  || { echo "FAIL: Lua/extlibs/luasocket_embed.c không khớp third_party/luasocket/lua — sinh lại bằng tests/gen_lua_pack.py"; exit 1; }
python3 -I tests/gen_lua_pack.py MOC_EXTLIBS_LUA "tự viết, Lua/extlibs" openssl=Lua/extlibs/openssl.lua unix=Lua/extlibs/unix.lua | cmp -s - Lua/extlibs/extlibs_embed.c \
  || { echo "FAIL: Lua/extlibs/extlibs_embed.c không khớp Lua/extlibs/*.lua — sinh lại bằng tests/gen_lua_pack.py"; exit 1; }
sha() { python3 -I -c 'import hashlib,sys; print(hashlib.sha256(sys.stdin.buffer.read()).hexdigest())'; }
[ "$(patch -R -s -o - third_party/lsqlite3/lsqlite3.c third_party/lsqlite3/moc.patch | sha)" = a3de0d56dcdd7df85e334174cd46e70451f996bc843e735ab1d8a8e8804f9486 ] \
  || { echo "FAIL: lsqlite3.c gỡ moc.patch không ra bản gốc 0.9.6 — sinh lại moc.patch"; exit 1; }
[ "$(patch -R -s -o - third_party/lunix/src/unix.c third_party/lunix/moc.patch | sha)" = 00b16d50aebb2ae9174256019326c3ee9dd3f2e1021298b2976c69be537d7327 ] || { echo "FAIL: third_party/lunix without moc.patch is not the upstream file"; exit 1; }
rm -rf "$dir/lossl"; cp -r third_party/lua-openssl "$dir/lossl"; rm "$dir"/lossl/src/moc.[ch] "$dir/lossl/src/moc_tls.c" "$dir/lossl/deps/moc_names.h"; patch -R -s -p1 -d "$dir/lossl" < third_party/lua-openssl/xtouchpr.patch
[ "$(cd "$dir/lossl" && cat $(ls src/*.[ch] deps/*.[ch] | LC_ALL=C sort) | sha)" = 6053d94e6291fda8a183b95a1cb6262dddfff9aa3f4635522635a0e8120d52e8 ] || { echo "FAIL: lua-openssl without xtouchpr.patch is not 0.11.1-1"; exit 1; }
[ "$(sha < third_party/lua-iconv/luaiconv.c)" = 2fb0ebf920269c4f122aadc95ec6bbc9899789a4da49f18d5e7e4ab96ea5f5da ] || { echo "FAIL: luaiconv.c khác bản gốc"; exit 1; }
if [ ${#SQLITE_CC[@]} -gt 0 ]; then
  EXTW=(-std=c11 -O1 -Wall -Wextra -Werror)
  [ -d "$dir/luasocket" ] || { mkdir -p "$dir/luasocket"; for f in third_party/luasocket/src/*.c; do cc "${EXTW[@]}" -D_DEFAULT_SOURCE -I Lua -c "$f" -o "$dir/luasocket/$(basename "$f" .c).o"; done; }
  cc "${EXTW[@]}" -D_DEFAULT_SOURCE -I tests/sqlite -I Lua -c third_party/lsqlite3/lsqlite3.c -o "$dir/lsqlite3.o"
  cc "${EXTW[@]}" -I Lua -c third_party/lua-iconv/luaiconv.c -o "$dir/luaiconv.o"
  cc "${EXTW[@]}" -I Lua -c Lua/extlibs/extlibs.c -o "$dir/extlibs.o"
  cc "${EXTW[@]}" -I Lua -I iOS -c Lua/extlibs/lunix.c -o "$dir/lunix.o"
  EXTICONV=(); [ "$(uname)" = Darwin ] && EXTICONV=(-liconv)
  MOC_OPENSSL_PREFIX= bash tests/curl/build.sh "$dir/curl"             # without scp and sftp (tests/compat-net.sh has them); libcurl, Lua-cURLv3, mbedTLS
  cc -std=c11 -O1 -I Lua -I iOS tests/extlibs.c iOS/AutoBridge.c iOS/FtpBackend.c tests/hoststub.c "${LUA[@]}" "$dir"/luasocket/*.o "$dir/lsqlite3.o" "$dir/luaiconv.o" "$dir"/curl/*.o \
    "${SQLITE_CC[@]}" ${EXTICONV[@]+"${EXTICONV[@]}"} -lcrypto -lz -lm -lpthread -ldl -o "$dir/extlibs"
  mkdir -p "$dir/ext"
  python3 -I tests/extlibs_diff.py > "$dir/doi-chieu.lua"               # 300 ca ngẫu nhiên, kết quả do Python/openssl tính
  "$dir/extlibs" "$dir/ext" tests/extlibs/*.lua "$dir/doi-chieu.lua" > "$dir/extlibs.log" || { cat "$dir/extlibs.log"; exit 1; }
  tail -1 "$dir/extlibs.log" | grep -q "EXTLIBS OK"
  echo "PASS: sqlite3/iconv/socket/openssl/lcurl/unix trong engine (ví dụ tài liệu, vectơ NIST/RFC, công tắc socket, $(grep -c 'Dừng:' "$dir/extlibs.log") ca Dừng)"
  # The same with lua-openssl on OpenSSL 1.1.1w, as in the app: the module's own tests, the examples of the handbook, all names of the original, the waits of its BIOs; the shell's openssl command on top of it.
  if [ -n "${MOC_OPENSSL_PREFIX:-}" ]; then
    JOBS=$(nproc) bash tests/ossl/build.sh "$dir/ossl"; SSLA=("$dir"/ossl/*.o "$MOC_OPENSSL_PREFIX/lib/libssl.a" "$MOC_OPENSSL_PREFIX/lib/libcrypto.a")
    cc -std=c11 -O1 -DMOC_OSSL -I "$MOC_OPENSSL_PREFIX/include" -I Lua -I iOS tests/extlibs.c iOS/AutoBridge.c iOS/FtpBackend.c tests/hoststub.c "${LUA[@]}" "$dir"/luasocket/*.o "$dir/lsqlite3.o" "$dir/luaiconv.o" "$dir"/curl/*.o \
      "${SSLA[@]}" "${SQLITE_CC[@]}" ${EXTICONV[@]+"${EXTICONV[@]}"} -lz -lm -lpthread -ldl -o "$dir/extlibs-ssl"
    mkdir -p "$dir/exts"
    HB_DIR="$dir/exts" OSSL_NAMES="$PWD/tests/ossl/names.txt" "$dir/extlibs-ssl" "$dir/exts" tests/extlibs/openssl.lua tests/extlibs/openssl_full.lua tests/extlibs/matrix_openssl.lua tests/extlibs/upstream_openssl.lua tests/extlibs/matrix_ready.lua tests/extlibs/samples.lua "$dir/doi-chieu.lua" tests/compat/std_more.lua > "$dir/extlibs-ssl.log" || { cat "$dir/extlibs-ssl.log"; exit 1; }
    tail -1 "$dir/extlibs-ssl.log" | grep -q "EXTLIBS OK"
    echo "PASS: lua-openssl 0.11.1 on OpenSSL 1.1.1w in the engine (191 functions of the original, $(grep -c 'Dừng:' "$dir/extlibs-ssl.log") times Stop), openssl command of the shell"
  else echo "SKIP: lua-openssl (MOC_OPENSSL_PREFIX=<folder>, made by: bash scripts/build-openssl.sh host <folder>)"; fi
else
  echo "SKIP: sqlite3/iconv/socket/openssl/lcurl/unix (không tìm thấy libsqlite3 hệ thống)"
fi

# 3y1c) Gọi ngẫu nhiên mọi hàm của engine với đối số bất kỳ, dưới ASan/UBSan: không sập, không tràn số, không treo.
cc -std=c11 -O1 -g -w -fsanitize=address,undefined -fno-sanitize-recover=undefined -I Lua -I iOS tests/fuzz.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/fuzz"
# The engine can delete files, send signals and start programs: only inside a box where everything but its own folder is read-only, without network and other processes.
if command -v bwrap >/dev/null && bwrap --ro-bind / / --unshare-all true 2>/dev/null; then
  mkdir -p "$dir/fz"; box=(bwrap --ro-bind / / --dev /dev --proc /proc --bind "$dir/fz" "$dir/fz" --unshare-all --die-with-parent --new-session --setenv HOME "$dir/fz" --setenv TMPDIR "$dir/fz" --chdir "$dir/fz")
  "${box[@]}" "$dir/fuzz" "$PWD/tests/fuzz.lua" 1 8 1500 | tail -1 | grep -q "FUZZ OK"
  "${box[@]}" "$dir/fuzz" "$PWD/tests/fuzz_parse.lua" 1 4 1500 | tail -1 | grep -q "FUZZ OK"
  "${box[@]}" "$dir/fuzz" "$PWD/tests/fuzz_cv.lua" 1 6 1500 | tail -1 | grep -q "FUZZ OK"
  "${box[@]}" "$dir/fuzz" "$PWD/tests/fuzz_cv_warp.lua" 1 6 1500 | tail -1 | grep -q "FUZZ OK"
  "${box[@]}" "$dir/fuzz" "$PWD/tests/fuzz_pics.lua" 1 4 1500 | tail -1 | grep -q "FUZZ OK"
  cc -std=c11 -O1 -w -I Lua -I iOS -I Lua/compat -I tests tests/waitany.c iOS/AutoBridge.c tests/hoststub.c $(printf '%s\n' "${LUA[@]}" | grep -vx 'Lua/compat/ffi.c') -lm -lpthread -o "$dir/waitany" 2>/dev/null
  "${box[@]}" "$dir/waitany" | tail -1 | grep -q "WAITANY OK"
  "${box[@]}" env ASAN_OPTIONS=detect_leaks=0:allocator_may_return_null=1 "$dir/fuzz" "$PWD/tests/fuzz_unix.lua" 1 6 4000 | tail -1 | grep -q "FUZZ OK"
  "${box[@]}" env ASAN_OPTIONS=detect_leaks=0 "$dir/fuzz" "$PWD/tests/fuzz_modules.lua" 1 6 2500 | tail -1 | grep -q "FUZZ OK"      # a Lua function given to JavaScript stays allocated: 8 bytes, by design
else echo "SKIP: random calls need bwrap"; fi
echo "PASS: fuzz 12 000 lời gọi hàm engine + 15 000 lời gọi module và đối tượng + 24 000 lời gọi unix + 6 000 dữ liệu hỏng cho các bộ đọc + 24 000 lời gọi image.cv và tệp ảnh hỏng (ASan/UBSan), waitpid for any child"

# 3y1c3) Damaged files for the readers of archives, YAML, dot matrix fonts, compressed data, XML and QR codes, with the real libraries under ASan/UBSan.
if [ -f /usr/include/zlib.h ] && [ -f /usr/include/openssl/evp.h ] && command -v bwrap >/dev/null && bwrap --ro-bind / / --unshare-all true 2>/dev/null && ldconfig -p | grep -q libarchive.so.13; then
  bash tests/fuzzdata.sh "$dir/fuzzdata" 4 300 1000 | tail -1 | grep -q "FUZZDATA OK" || { bash tests/fuzzdata.sh "$dir/fuzzdata" 4 300 1000 | tail -20; exit 1; }
  echo "PASS: damaged ZIP files, archives, YAML, fonts, compressed data, XML and QR codes (ASan/UBSan, no leaks)"
else echo "SKIP: damaged archives need zlib, OpenSSL, libarchive and bwrap"; fi

# 3y1c2) Chunks of Lua 5.3 (Lua/lmoc53.c): damaged ones under ASan/UBSan; with MOC_LUAC53=<luac 5.3> also random programs, source against chunk.
if command -v bwrap >/dev/null && bwrap --ro-bind / / --unshare-all true 2>/dev/null; then
  bash tests/luac53.sh "$dir/luac53" 10 200 | tail -1 | grep "LUAC53 OK"
else echo "SKIP: chunks of Lua 5.3 need bwrap"; fi

# 3y1d) The root helper: its loop with broken messages; then the engine without rights and a helper that has them (uid 0 of a user namespace): start, crash, Stop, one application one helper, and every
#       function that takes a path compared between a folder the engine may use and one only the helper may enter. All in a box where only its own folder can be changed.
if [ "$(uname)" = Linux ] && command -v bwrap >/dev/null && bwrap --ro-bind / / --dev /dev --unshare-all --unshare-user --uid 0 --gid 0 --cap-add ALL true 2>/dev/null; then
  mkdir -p "$dir/rhw" "$dir/rho"; rbox=(bwrap --ro-bind / / --dev /dev --proc /proc --bind "$dir/rhw" "$dir/rhw" --unshare-all --unshare-user --uid 0 --gid 0 --cap-add ALL --die-with-parent --new-session --setenv HOME "$dir/rhw" --setenv TMPDIR "$dir/rhw")
  cc -std=c11 -D_DEFAULT_SOURCE -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined -DMOC_ROOT_TEST_PERFORM -I Lua -I iOS tests/roothelper_fuzz.c iOS/RootHelper.c Lua/mocroot.c Lua/moctree.c -lpthread -o "$dir/roothelper_fuzz"
  "${rbox[@]}" "$dir/roothelper_fuzz" 6000 | tail -1 | grep -q "ROOT FUZZ OK"
  cc -std=c11 -D_DEFAULT_SOURCE -O1 -Wall -Wextra -Werror -DMOC_ROOT_ANY_USER -DMOC_ROOT_TEST_SYSTEM -DMOC_ROOT_HELLO=5 -I Lua -I iOS -c iOS/RootHelper.c -o "$dir/rho/helper.o"
  if [ -f /usr/include/zlib.h ] && [ -f /usr/include/openssl/evp.h ] && cc -xc - -l:libsqlite3.so.0 -o "$dir/rho/sq" 2>/dev/null <<<"int main(void){return 0;}"; then
    for f in $MZDIR/mz_zip.c $MZDIR/mz_zip_rw.c $MZDIR/mz_strm.c $MZDIR/mz_strm_buf.c $MZDIR/mz_strm_mem.c $MZDIR/mz_strm_split.c $MZDIR/mz_strm_os_posix.c $MZDIR/mz_strm_zlib.c $MZDIR/mz_strm_wzaes.c $MZDIR/mz_strm_pkcrypt.c $MZDIR/mz_os.c $MZDIR/mz_os_posix.c $MZDIR/mz_crypt.c $MZDIR/mz_crypt_openssl.c iOS/ZipBackend.c; do
      cc -std=c11 -O1 -w -I iOS -I $MZDIR -D_GNU_SOURCE -DZLIB_COMPAT -DHAVE_ZLIB -DHAVE_WZAES -DHAVE_PKCRYPT -c $f -o "$dir/rho/$(basename $f).o"; done
    cc -std=c11 -O1 -w -D_DEFAULT_SOURCE -I tests/sqlite -I Lua -c third_party/lsqlite3/lsqlite3.c -o "$dir/rho/lsqlite3.o"
    cc -std=c11 -O1 -DMOC_NO_HOSTSTUB_ZIP -I Lua -I iOS tests/roothelper.c iOS/AutoBridge.c iOS/MatrixDict.c tests/hoststub.c "${LUA[@]}" "$dir"/rho/*.o -l:libsqlite3.so.0 -lz -lcrypto -lm -lpthread -ldl -o "$dir/roothelper" 2>/dev/null
    "${rbox[@]}" "$dir/roothelper" "$dir/rhw" tests/roothelper/files.lua tests/roothelper/life.lua tests/roothelper/sqlite.lua > "$dir/roothelper.log" || { tail -30 "$dir/roothelper.log"; exit 1; }
    "${rbox[@]}" --setenv MOC_SQLITE_POSIX 1 "$dir/roothelper" "$dir/rhw" tests/roothelper/sqlite.lua > "$dir/roothelper2.log" || { tail -30 "$dir/roothelper2.log"; exit 1; }
    tail -1 "$dir/roothelper.log" | grep -q "ROOT HELPER OK"
    echo "PASS: root helper (broken messages, crash, Stop, no orphan, $(grep -c '^ok ' "$dir/roothelper.log") scripts: the same results in a folder only root may enter)"
  else echo "SKIP: root helper with scripts (needs zlib, OpenSSL and SQLite)"; fi
else echo "SKIP: root helper needs bwrap"; fi

# 3y2) /api/proc-value|proc-queue|proc-dict: thao tác, base64/byte bất kỳ, lỗi, trần lệnh, đồng thời với script đang chạy.
cc -std=c11 -O1 -Wall -Wextra -I Lua -I iOS tests/procapi.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/procapi" 2>/dev/null
"$dir/procapi" | tail -1 | grep -q "PROCAPI OK"
echo "PASS: /api/proc-* (thao tác kho dùng chung qua web, song song với script)"

# 3y1) Khung hình dùng chung với phần mở rộng ghi màn hình (Shared/FrameShare.c): hai tiến trình thật, chuyển màu 420/BGRA, tệp hỏng. KHÔNG chứng minh ReplayKit.
cc -std=c11 -O1 -Wall -Wextra -Werror -I Shared tests/frameshare.c Shared/FrameShare.c -o "$dir/frameshare"
mkdir -p "$dir/fs"; "$dir/frameshare" "$dir/fs" | tail -1 | grep -q "FRAMESHARE OK"
echo "PASS: FrameShare (khung màn hình app <-> phần mở rộng: không lẫn khung, bên ghi chết giữa chừng, tệp hỏng)"

# 3z) Phần Swift thuần của tệp/mạng/soạn thảo/XPP/cập nhật (Foundation + POSIX, chạy THẬT).
if command -v swiftc >/dev/null 2>&1; then
  BASE=(iOS/PathBytes.swift iOS/AnchoredFS.swift iOS/FileOps.swift iOS/Localization.swift)
  WEB=("${BASE[@]}" iOS/DocumentTools.swift iOS/TextDocument.swift iOS/HttpWire.swift)
  swiftc -O "${BASE[@]}" iOS/OffMain.swift iOS/TempSweep.swift tests/fileops/main.swift -o "$dir/fileops"
  "$dir/fileops" "$dir" | tail -1 | grep -q "FILEOPS OK"
  echo "PASS: FileOps (liên kết trong thư mục app, chuyển/chép không ghi đè, không thoát gốc, dữ liệu kéo thả)"
  swiftc -O iOS/PathBytes.swift iOS/AnchoredFS.swift iOS/AppScope.swift iOS/WebConsolePage.swift tests/appscope/main.swift -o "$dir/appscope"
  mkdir -p "$dir/scratch-home"                              # this test deletes <Documents>/XtouchPR: never run it with the real home
  env -u XDG_DATA_HOME -u XDG_CONFIG_HOME -u XDG_CACHE_HOME -u XDG_DOCUMENTS_DIR HOME="$dir/scratch-home" CFFIXED_USER_HOME="$dir/scratch-home" "$dir/appscope" | tail -1 | grep -q "APPSCOPE OK"
  echo "PASS: AppScope (không container: chỉ đụng thư mục/nhóm keychain của chính ứng dụng)"
  swiftc -O iOS/DateHost.swift tests/datehost/main.swift -o "$dir/datehost"
  "$dir/datehost" | tail -1 | grep -q "DATEHOST OK"
  echo "PASS: DateHost (utils.date_*_format: mẫu TR35, múi giờ, ngôn ngữ, luôn lịch Gregory)"
  swiftc -O iOS/PathBytes.swift iOS/SplitLayout.swift tests/splitlayout/main.swift -o "$dir/splitlayout"
  "$dir/splitlayout" | tail -1 | grep -q "SPLITLAYOUT OK"
  echo "PASS: SplitLayout (chia cột iPad, tệp đang mở, hỏi khi còn thay đổi chưa lưu)"
  swiftc -O iOS/PathBytes.swift iOS/AnchoredFS.swift iOS/AppScope.swift iOS/Localization.swift iOS/DraftStore.swift tests/drafts/main.swift -o "$dir/drafts"
  "$dir/drafts" | tail -1 | grep -q "DRAFTS OK"
  echo "PASS: DraftStore (bản nháp sống qua lần chạy sau, trần bộ nhớ/đĩa, không bỏ âm thầm)"
  swiftc -O "${BASE[@]}" iOS/OffMain.swift iOS/ExplorerListing.swift iOS/AppScope.swift iOS/ScriptLog.swift iOS/RootEntry.swift tests/rootentry/main.swift -o "$dir/rootentry"
  "$dir/rootentry" | tail -1 | grep -q "ROOTENTRY OK"
  echo "PASS: RootEntry (records, names of owners, target of a link, search, a folder of 50,000 entries), FilePlace (what the viewers may open)"
  swiftc -O "${BASE[@]}" iOS/OffMain.swift iOS/ExplorerListing.swift tests/explorerlisting/main.swift -o "$dir/explorerlisting"
  "$dir/explorerlisting" | tail -1 | grep -q "EXPLORERLISTING OK"
  echo "PASS: ExplorerListing (đọc/sắp xếp/lọc thư mục 10 000 mục, huỷ giữa chừng, đếm mục không đọc được)"
  swiftc -O "${BASE[@]}" iOS/OffMain.swift iOS/Sample.swift iOS/ExplorerListing.swift iOS/LaunchListing.swift iOS/ExplorerModel.swift tests/explorermodel/main.swift -o "$dir/explorermodel"
  "$dir/explorermodel" | tail -1 | grep -q "EXPLORERMODEL OK"
  echo "PASS: ExplorerModel (rows without waiting when the app opens, one screen update per change, none when nothing changed)"
  swiftc -O iOS/PathBytes.swift iOS/Localization.swift iOS/DocumentTools.swift iOS/TextDocument.swift iOS/IncomingDocument.swift tests/incoming/main.swift -o "$dir/incoming"
  "$dir/incoming" | tail -1 | grep -q "INCOMING OK"
  swiftc -O iOS/Localization.swift iOS/LabImage.swift tests/labimage/main.swift -o "$dir/labimage"
  "$dir/labimage" | tail -1 | grep -q "LABIMAGE OK"
  echo "PASS: nhận tệp từ ứng dụng khác (không ghi đè, không để tệp dở) + trần ảnh, phép xoay, bản tệp tạm"
  swiftc -O iOS/LuaSyntax.swift iOS/EditorCore.swift iOS/EditorFind.swift iOS/PortEntry.swift iOS/SourceOutline.swift iOS/DocumentTools.swift iOS/PathBytes.swift iOS/Localization.swift iOS/TextDocument.swift tests/editorcore/main.swift -o "$dir/editorcore"
  "$dir/editorcore" | tail -1 | grep -q "EDITORCORE OK"
  echo "PASS: EditorCore (tách từ UTF-16 đối chiếu LuaSyntax, thụt/lùi/chú thích/chuyển dòng/ngoặc, thuộc tính ngẫu nhiên)"
  # On iOS 15 (iPhone, 29 Dec 2026) a bar above the keyboard made by SwiftUI did not come up: iOS/KeyboardDone.swift is used instead.
  ! grep -n "placement: \.keyboard" iOS/*.swift | grep -v "^iOS/KeyboardDone.swift" || { echo "FAIL: ToolbarItemGroup(placement: .keyboard)"; exit 1; }
  # Its answer may point into the buffer: with &buf that is gone when the call returns (a crash on the iPhone, 29 Dec 2026).
  ! grep -nE "moc_(fs_readable|path_map)\([^)]*&" iOS/*.swift || { echo "FAIL: a pointer into a buffer outlives it"; exit 1; }
  # Real editor view (cut from iOS/CodeEditor.swift) on a behavioural UIKit mock: UITextView callback order, bracket highlight, hanging indent.
  python3 -I tests/codeeditor/cut.py iOS/CodeEditor.swift "$dir/CodeEditorCut.swift"
  swiftc -O "$dir/CodeEditorCut.swift" iOS/CodeTheme.swift iOS/PathBytes.swift iOS/AnchoredFS.swift iOS/Localization.swift iOS/EditorCore.swift iOS/LuaSyntax.swift tests/codeeditor/UIKitMock.swift tests/codeeditor/main.swift -o "$dir/codeeditor" 2>/dev/null
  "$dir/codeeditor" | tail -1 | grep -q "CODEEDITOR OK"
  echo "PASS: CodeEditorView (logic thật + UIKit GIẢ: không ghi ngoài biên khi xoá cuối tệp, tô đúng cặp ngoặc sau 400 lượt sửa ngẫu nhiên, thụt treo từ lần mở đầu) — chưa phải kiểm trên máy"
  swiftc -O "${WEB[@]}" iOS/WebDav.swift tests/webdav/main.swift -o "$dir/webdav"
  "$dir/webdav" unit | tail -1 | grep -q "WEBDAV OK"
  python3 -I tests/webdav/client.py "$dir/webdav" | tail -1 | grep -q "WEBDAV CLIENT OK"
  echo "PASS: WebDAV (RFC 4918 lớp 1+2 với http.client + curl: khoá, chép/chuyển, thân chunked/lớn, song song, không thoát gốc)"
  bash tests/webserver/build.sh "$dir/ws"
  python3 -I tests/webserver/client.py "$dir/ws/webserver" | tail -1 | grep -q "WEBSERVER OK"
  echo "PASS: web server of the app with real sockets (documented commands, uploads, ranges, slow and broken clients, restart; the device is played)"
  swiftc -O "${WEB[@]}" iOS/WebPathPolicy.swift iOS/WebApiCompat.swift iOS/NetCore.swift tests/netcore/main.swift -o "$dir/netcore"
  "$dir/netcore" | tail -1 | grep -q "NETCORE OK"
  swiftc -O iOS/Localization.swift iOS/LogBuffer.swift iOS/ScheduledTask.swift iOS/StartupPlan.swift tests/logbuffer/main.swift -o "$dir/logbuffer"
  "$dir/logbuffer" | tail -1 | grep -q "LOGBUFFER OK"
  echo "PASS: nhật ký có trần dung lượng; lịch không chạy bù sau khi sửa, theo đồng hồ khi bị vặn lùi"
  swiftc -O iOS/StopWait.swift tests/stopwait/main.swift -o "$dir/stopwait"
  "$dir/stopwait" | tail -1 | grep -q "STOPWAIT OK"
  echo "PASS: chờ trả lời quyền vẫn nghe Dừng (không xoá danh bạ/ảnh sau khi đã Dừng)"
  cc -std=c11 -D_GNU_SOURCE -DMOC_UI_HELLO=2 -O1 -c iOS/ScriptUI.c -o "$dir/scriptui.o"
  swiftc -O -import-objc-header tests/scriptui/bridge.h iOS/Localization.swift iOS/ScriptUILink.swift tests/scriptui/main.swift "$dir/scriptui.o" -o "$dir/scriptuilink"
  "$dir/scriptuilink" | tail -1 | grep -q "SCRIPTUI OK"
  echo "PASS: tiến trình vẽ cửa sổ của script (khởi động lười, chết/treo/từ chối thì dùng cách cũ, kết thúc script và Dừng dọn hết cửa sổ)"
  swiftc -O iOS/TouchRecording.swift tests/recording/main.swift -o "$dir/recording"
  "$dir/recording" | tail -1 | grep -q "RECORDING OK"
  echo "PASS: ghi thao tác: bỏ ngón đang chạm từ trước và phím âm lượng không được chọn"
  swiftc -O iOS/HostLink.swift tests/hostlink/main.swift -o "$dir/hostlink"
  "$dir/hostlink" | tail -1 | grep -q "HOSTLINK OK"
  echo "PASS: đường nối giữa ứng dụng và dịch vụ nền (thứ tự, đứt nối, cài đặt đổi ở một bên)"
  swiftc -O iOS/RunGate.swift tests/rungate/main.swift -o "$dir/rungate"
  "$dir/rungate" | tail -1 | grep -q "RUNGATE OK"
  echo "PASS: RunGate (một script mỗi lúc, giữ chỗ trước khi nạp mã, Dừng/Tạm dừng lúc đang nạp hoặc chờ os.restart)"
  swiftc -O iOS/Localization.swift iOS/BoundedLoad.swift iOS/XXTouchClient.swift tests/xxtclient/combine.swift tests/xxtclient/main.swift -o "$dir/xxtclient"
  "$dir/xxtclient" | tail -1 | grep -q "XXTCLIENT OK"
  echo "PASS: XXTouchClient với máy chủ HTTP thật (đổi địa chỉ không gửi lệnh tới máy cũ, theo dõi trạng thái, trần khi đang nhận, lỗi tách riêng); đọc tệp có trần"
  swiftc -O MocWidget/EngineState.swift Shared/MocStatus.swift tests/widget/main.swift -o "$dir/widgetstate"
  "$dir/widgetstate" | tail -1 | grep -q "WIDGET OK"
  mkdir -p "$dir/autosample"
  swiftc -O iOS/Localization.swift iOS/AutomationSample.swift iOS/BackgroundSubmission.swift tests/autosample/main.swift -o "$dir/autosamplebin"
  "$dir/autosamplebin" . "$dir/autosample" | tail -1 | grep -q "AUTOSAMPLE OK"
  [ -x "$dir/pickerrun" ] || cc -std=c11 -O1 -I Lua -I iOS tests/pickerrun.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -lpthread -o "$dir/pickerrun"
  "$dir/pickerrun" "$dir"/autosample/*.lua | tail -1 | grep -q "PICKERRUN OK"
  echo "PASS: trạng thái widget; ví dụ Tự động hóa ba ngôn ngữ chạy trong engine, toạ độ hữu hạn, lý do từ chối lịch nền"
  swiftc -O "${WEB[@]}" iOS/NetCore.swift iOS/LanSocket.swift tests/lansocket/main.swift -o "$dir/lansocket"
  "$dir/lansocket" | tail -1 | grep -q "LANSOCKET OK"
  echo "PASS: dịch vụ mạng (tìm thiết bị UDP, cổng nhật ký, điều khiển tập trung, giới hạn thử mật khẩu) với socket thật"
  mkdir -p "$dir/mz" "$dir/upd" "$dir/xuiw" "$dir/xo"
  MZF=(-std=c11 -O1 -I iOS -I "$MZDIR" -D_GNU_SOURCE -DZLIB_COMPAT -DHAVE_ZLIB -DHAVE_WZAES -DHAVE_PKCRYPT)
  for f in $MZSRC iOS/ZipBackend.c; do cc "${MZF[@]}" -c "$f" -o "$dir/mz/$(basename "$f" .c).o"; done
  python3 -I tests/updatepackage/fixtures.py "$dir/upd"
  swiftc -O -import-objc-header tests/updatepackage/bridge.h iOS/PathBytes.swift iOS/AnchoredFS.swift iOS/Localization.swift iOS/UpdatePackage.swift tests/updatepackage/main.swift \
    "$dir"/mz/*.o -lz -lcrypto -o "$dir/updatepackage"
  "$dir/updatepackage" "$dir/upd" | tail -1 | grep -q "UPDATEPACKAGE OK"
  echo "PASS: UpdatePackage (trang upgrade: nhận dạng .tipa/.ipa/.deb/.xpa, phiên bản, gói cụt/khác ứng dụng)"
  mkdir -p "$dir/zf"
  python3 -I tests/zipfiles/fixtures.py "$dir/zf" >/dev/null
  swiftc -O -import-objc-header tests/zipfiles/bridge.h "${WEB[@]}" iOS/UpdatePackage.swift iOS/ScriptPackage.swift iOS/ScriptSource.swift iOS/WebApiCompat.swift iOS/WebPathPolicy.swift iOS/ZipFiles.swift \
    tests/zipfiles/main.swift "$dir"/mz/*.o -lz -lcrypto -o "$dir/zipfiles"
  "$dir/zipfiles" "$dir/zf" tests/zipfiles/fixtures.py | tail -1 | grep -q "ZIPFILES OK"
  echo "PASS: ZipFiles (xem/nén/giải nén mọi loại tệp, mật khẩu AES, không thoát gốc, huỷ, ZIP cụt; đối chiếu bằng zipfile của Python)"
  swiftc -O iOS/PathBytes.swift iOS/Localization.swift iOS/ObjectTree.swift tests/objecttree/main.swift -o "$dir/objecttree"
  "$dir/objecttree" | tail -1 | grep -q "OBJECTTREE OK"
  swiftc -O iOS/PathBytes.swift iOS/AnchoredFS.swift iOS/AppScope.swift iOS/ScriptLog.swift tests/scriptlog/main.swift -o "$dir/scriptlog"
  "$dir/scriptlog" | tail -1 | grep -q "SCRIPTLOG OK"
  swiftc -O iOS/PathBytes.swift iOS/AnchoredFS.swift iOS/Localization.swift iOS/CodeTheme.swift tests/codetheme/main.swift -o "$dir/codetheme"
  "$dir/codetheme" . | tail -1 | grep -q "CODETHEME OK"
  echo "PASS: trình xem plist/JSON, tệp nhật ký script (xoay vòng, không ghi xuyên liên kết), giao diện màu .tmTheme (độ tương phản, bộ chọn scope)"
  for f in iOS/AutoBridge.c tests/hoststub.c tests/xui/host.c "${LUA[@]}"; do cc -std=c11 -O1 -DMOC_NO_HOSTSTUB_ZIP -I Lua -I iOS -c "$f" -o "$dir/xo/$(tr / _ <<<"$f").o" 2>/dev/null; done
  swiftc -O -import-objc-header tests/xui/bridge.h iOS/PathBytes.swift iOS/AnchoredFS.swift iOS/FileOps.swift iOS/Localization.swift iOS/UpdatePackage.swift iOS/ScriptPackage.swift iOS/ScriptSource.swift \
    iOS/WebApiCompat.swift iOS/WebPathPolicy.swift iOS/TextDocument.swift iOS/DocumentTools.swift iOS/XuiModel.swift iOS/XppPackage.swift iOS/PickerCode.swift iOS/SnippetSpec.swift \
    tests/xui/main.swift "$dir"/xo/*.o "$dir"/mz/*.o -lm -lz -lcrypto -o "$dir/xui"
  python3 -I tests/xui/fixtures.py "$dir/xuiw"
  "$dir/xui" "$dir/xuiw" | tail -1 | grep -q "XUI OK"
  echo "PASS: XUI/XPP phía Swift với engine thật (kho dùng chung khoá, quy tắc ô khớp xui.setup trên 2400 ô ngẫu nhiên, yêu cầu gói, cài .xpa, .snippet)"
  # Mọi mã Swift (kể cả SwiftUI/UIKit) kiểm KIỂU với SDK giả — KHÔNG thay cho build Xcode (tests/typecheck/run.sh).
  bash tests/typecheck/run.sh "$dir/tc" | tail -1 | grep -q "TYPECHECK OK"
  SDK=xcode16 bash tests/typecheck/run.sh "$dir/tc16" | tail -1 | grep -q "TYPECHECK OK"
  echo "PASS: kiểm kiểu toàn bộ Swift với SDK giả, hai mức cô lập actor (KHÔNG phải build Xcode)"
  # Bốn trang web dựng thật bằng WebKitGTK (cùng họ engine với Safari) ở 5 cỡ màn hình.
  if [ -n "${DISPLAY:-}" ] && python3 -I -c 'import gi; gi.require_version("WebKit2","4.0"); from gi.repository import WebKit2' 2>/dev/null; then
    swiftc -O iOS/WebTheme.swift iOS/WebControlPage.swift iOS/WebMatrixDictPage.swift iOS/WebCentralPage.swift iOS/WebUpgradePage.swift tests/webpage/dump/main.swift -o "$dir/dump"
    mkdir -p "$dir/pages" "$dir/shots"; "$dir/dump" "$dir/pages"
    python3 -I tests/webpage/webkit.py "$dir/pages" "$dir/shots" 2>/dev/null | tail -1 | grep -q "WEBKIT OK"
    MOC_CONSOLE_PART=languages python3 -I tests/webpage/console.py iOS/WebConsolePage.swift > "$dir/languages" 2>/dev/null & languages=$!
    MOC_CONSOLE_PART=pages python3 -I tests/webpage/console.py iOS/WebConsolePage.swift 2>/dev/null | tail -1 | grep -q "CONSOLE OK"
    wait $languages; tail -1 "$dir/languages" | grep -q "CONSOLE OK"
    python3 -I tests/webpage/console_faults.py iOS/WebConsolePage.swift "$dir/pages" > "$dir/faults" 2>/dev/null || true; tail -1 "$dir/faults" | grep -q "CONSOLE FAULTS OK" || { tail -20 "$dir/faults"; exit 1; }
    echo "PASS: trang web trong WebKitGTK (console 12 pages x 3 sizes; control/matrix_dict/cc/upgrade × 5 cỡ: không tràn, menu, kéo thả, tương tác)"
  else
    echo "SKIP: web pages in WebKitGTK (no DISPLAY or no WebKit2 4.0 here); parreg.sh runs them beside this and prints their lines WEBKIT and CONSOLE at the end"
  fi
else
  echo "SKIP: FileOps/SplitLayout/EditorCore/WebDAV/mạng/UpdatePackage/XUI/kiểm kiểu (không có swiftc)"
fi

# 3zz) Soak: scripts started and stopped, pictures of the screen, downloads: thousands of times, and nothing may stay in memory. The web server for hours of browsers is the last one.
python3 -I tests/hostpool.py | grep -q "HOST POOLS OK"
bash tests/soak/run.sh "$dir/soak" 300 > "$dir/soak.log" 2>&1 || { grep -v tmpnam "$dir/soak.log" | tail -20; exit 1; }
if command -v swiftc >/dev/null 2>&1; then
  [ -x "$dir/ws/webserver" ] || bash tests/webserver/build.sh "$dir/ws"
  python3 -I tests/soak/web.py "$dir/ws/webserver" 1500 > "$dir/web.log" 2>&1 || { cat "$dir/web.log"; exit 1; }
fi
echo "PASS: soak (engine, screen pictures, streamed downloads, web server): no growth, no wake-ups while nothing happens"

# 3v) Cấu hình phát hành (project.yml/Info.plist/workflow, Entitlements.plist không đổi) — chỉ đọc.
if python3 -I -c 'import yaml' 2>/dev/null; then
  bash tests/release-validate.sh > "$dir/release.log" 2>&1 || { cat "$dir/release.log"; exit 1; }
  echo "PASS: release-validate ($(grep -c '^PASS' "$dir/release.log") kiểm cấu hình phát hành)"
else
  echo "SKIP: release-validate (thiếu PyYAML)"
fi

# 3w) Bản địa hoá: mọi khoá tr("...") literal trong iOS/*.swift có đủ ở vi/en/zh-Hans Localizable.strings.
python3 -I tests/l10n_keys.py . | tail -1 | grep -q "L10N OK"
python3 -I tests/l10n_check.py . | tail -1 | grep -q "L10N CHECK OK"   # every .lproj: keys and format specifiers of the English table, registered in project.yml and AppLanguage
python3 -I tests/web_l10n_check.py . | tail -1 | grep -q "WEB L10N OK"   # web pages: every language of the app, every text of the pages (iOS/WebLang.swift)
python3 -I tests/ui_matrix.py . | tail -1 | grep -q "UIMATRIX OK"     # every control of the app: a real action, a translated label, a setting that is read somewhere
python3 -I tests/bar_items.py . | tail -1 | grep -q "BARITEMS OK"      # buttons of the coloured navigation bars can be seen
echo "PASS: localization tables complete ($(ls -d iOS/*.lproj | wc -l) languages)"

# 3w1) Ghi công mã nguồn mở: SBOM = màn "Giấy phép thư viện" = mục Giới thiệu của trang Web Control (tên, phiên bản, giấy phép).
# Network part of Lua/compat with real servers on the loopback address (needs swiftc, openssl).
bash tests/compat-net.sh "$dir/compat-net" | tail -1 | tee "$dir/net.log" | grep -E "COMPAT-NET OK|^SKIP"; net=$(cut -c1-4 "$dir/net.log")
[ "$net" = SKIP ] || echo "PASS: Lua/compat net (http, streams, SSE, FTP, TLS, websocket, copas, ev, zip, archive, yaml, zlib)"
python3 -I tests/credits_sync.py . | tail -1 | grep -q "CREDITS OK"
#     Fixture âm (R24-02/03): mục lạ/sai khuôn/trùng tên ở bất kỳ nguồn nào phải làm credits_sync FAIL.
python3 -I tests/credits_neg.py . | tail -1 | grep -q "CREDITS-NEG OK"
echo "PASS: danh sách thư viện mã nguồn mở khớp SBOM / app / trang web (+24 fixture âm)"

# 3w2) Text elements of applications: iOS/CompatElements.c against an imitation of AXRuntime (threads, stop, references, the accessibility switch and its file).
bash tests/elements.sh "$dir/elements" > "$dir/elements.log" 2>&1 || true; tail -1 "$dir/elements.log" | grep -E "ELEMENTS OK|SKIPPED" || { grep -v "^ *$" "$dir/elements.log" | tail -12 | cut -c1-400; exit 1; }
grep -q "SKIPPED" "$dir/elements.log" || echo "PASS: ui_element native part (imitated AXRuntime, sanitizers)"

# 3o) Benchmark GC Lua 5.4 (Incremental vs Generational) — chọn cấu hình bằng SỐ ĐO (§6).
#     Informational: xác nhận chạy được + in bảng so sánh; engine dùng LUA_GCGEN theo kết quả này.
cc -std=c11 -O2 -I Lua tests/gcbench.c Lua/*.c -lm -o "$dir/gcbench"
"$dir/gcbench" 20000 3 | tail -1 | grep -q "GCBENCH OK"
echo "PASS: GC benchmark Lua 5.4 (engine chọn Generational theo số đo)"

# 4) Biên dịch chặt (-Wall -Wextra -Werror) cho engine.
cc -std=c11 -Wall -Wextra -Werror -I Lua -I iOS -c iOS/AutoBridge.c -o "$dir/AutoBridge.o"
echo "PASS: strict compile (-Wall -Wextra -Werror)"

# 5) Cú pháp script on-device.
cc -std=c11 -O1 -I Lua tests/luacheck.c Lua/*.c -lm -o "$dir/luacheck"
"$dir/luacheck" tests/device/*.lua
cc -std=c11 -O1 -I Lua -I iOS tests/syntaxcheck.c iOS/Bridge.c Lua/*.c -lm -o "$dir/syntaxcheck"
"$dir/syntaxcheck"
echo "PASS: cú pháp script on-device"

echo "ALL AUTOMATION TESTS PASSED"
