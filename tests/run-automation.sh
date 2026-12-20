#!/bin/bash
# Regression test cho Native Automation Engine — chạy từ gốc repo trên Linux/macOS.
#   bash tests/run-automation.sh
# Kiểm: marshaling Lua↔C (touch/key/screen/sys), thuật toán ảnh (color/find_color/
# is_colors/find_image/wait_color/tap_color), nút Dừng, trần RAM, strict compile, cú pháp script.
set -euo pipefail
cd "$(dirname "$0")/.."
dir=$(mktemp -d "${TMPDIR:-/tmp}/moc-auto.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
LUA=(Lua/*.c Lua/lpeg/*.c)   # core Lua 5.4 + LPeg 1.1.0 (MIT) biên dịch tĩnh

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
"$dir/apicover" | tail -1 | grep -q "APICOVER OK"
echo "PASS: coverage thread/timer/clipboard/pasteboard/dialog/plist/device"

# 3h) cv mở rộng C THUẦN (V5): resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp/hough/match_template_map + crypto.hmac/random.
cc -std=c11 -O1 -I Lua -I iOS tests/imgops.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/imgops"
"$dir/imgops" | tail -1 | grep -q "IMGOPS OK"
echo "PASS: cv mở rộng (resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines/match_template_map) + crypto.hmac/random"

# 3i) LPeg 1.1.0 (MIT) qua require('lpeg')/require('re'): pattern/capture/grammar/UTF-8/re/stress.
cc -std=c11 -O1 -I Lua -I iOS tests/lpeg.c iOS/AutoBridge.c tests/hoststub.c "${LUA[@]}" -lm -o "$dir/lpeg"
"$dir/lpeg" | tail -1 | grep -q "LPEG OK"
echo "PASS: lpeg require/match/capture/grammar/UTF-8 + module re"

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
echo "PASS: ZIP AES/mật khẩu THẬT (minizip-ng: tạo/giải nén/sai-pw/thiếu-pw/Unicode/CRC/zip-slip/entry-lớn)"

# 3n) FTP THẬT (iOS/FtpBackend.c, BSD sockets, RFC959 passive): backend round-trip + binding Lua ftp.*,
#     dùng FTP mock server trong cùng tiến trình (localhost). KHÔNG mạng ngoài.
cc -std=c11 -O1 -Wall -Wextra -I Lua -I iOS tests/ftpapi.c iOS/FtpBackend.c -lpthread -o "$dir/ftpapi"
"$dir/ftpapi" | tail -1 | grep -q "FTPAPI OK"
cc -std=c11 -O1 -I Lua -I iOS tests/ftplua.c iOS/AutoBridge.c iOS/FtpBackend.c tests/hoststub.c "${LUA[@]}" -lpthread -lm -o "$dir/ftplua"
"$dir/ftplua" | tail -1 | grep -q "FTPLUA OK"
echo "PASS: FTP THẬT round-trip (backend C + binding Lua ftp.upload/download qua mock RFC959)"

# 3o) Benchmark GC Lua 5.4 (Incremental vs Generational) — chọn cấu hình bằng SỐ ĐO (§6).
#     Informational: xác nhận chạy được + in bảng so sánh; engine dùng LUA_GCGEN theo kết quả này.
cc -std=c11 -O2 -I Lua tests/gcbench.c "${LUA[@]}" -lm -o "$dir/gcbench"
"$dir/gcbench" 20000 3 | tail -1 | grep -q "GCBENCH OK"
echo "PASS: GC benchmark Lua 5.4 (engine chọn Generational theo số đo)"

# 4) Biên dịch chặt (-Wall -Wextra -Werror) cho engine.
cc -std=c11 -Wall -Wextra -Werror -I Lua -I iOS -c iOS/AutoBridge.c -o "$dir/AutoBridge.o"
echo "PASS: strict compile (-Wall -Wextra -Werror)"

# 5) Cú pháp script on-device.
cc -std=c11 -O1 -I Lua tests/luacheck.c "${LUA[@]}" -lm -o "$dir/luacheck"
"$dir/luacheck" tests/device/*.lua
echo "PASS: cú pháp script on-device"

echo "ALL AUTOMATION TESTS PASSED"
