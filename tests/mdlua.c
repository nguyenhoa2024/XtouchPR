/* tests/mdlua.c — matrix_dict + img:dm_find_str/img:dm_ocr + module dm (dm.lua gốc) qua engine THẬT (AutoBridge.c +
   iOS/MatrixDict.c). Khung màn hình giả 64x32 (nền trắng): "+" màu tối ở (20,10), "相" (40,4), "机" (46,4) màu tối,
   "+" màu ĐỎ ở (5,20) — kiểm lọc màu, dời toạ độ theo vùng, thứ tự tìm, OCR nhiều dòng, lỗi tham số, nạp từ tệp. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ printf("%s\n", m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=64;*h=32;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}

enum { FW = 64, FH = 32 };
static void put(unsigned char *b, int x, int y, const char *const *rows, int h, unsigned r, unsigned g, unsigned bl) {
    for (int i = 0; i < h; i++) for (int c = 0; rows[i][c]; c++) if (rows[i][c] == '#') {
        unsigned char *p = b + ((size_t)(y + i) * FW + (x + c)) * 4; p[0] = (unsigned char)r; p[1] = (unsigned char)g; p[2] = (unsigned char)bl;
    }
}
int moc_host_capture(int *w, int *h, unsigned char **rgba) {
    static const char *PLUS[] = { ".#.", "###", ".#." };
    static const char *XIANG[] = { "#..#", "#..#", "####", "#..#" };
    static const char *JI[] = { "####", "#..#", "#..#", "#..#" };
    unsigned char *b = (unsigned char *)malloc((size_t)FW * FH * 4);
    if (!b) return 1;
    memset(b, 255, (size_t)FW * FH * 4);
    put(b, 20, 10, PLUS, 3, 0x10, 0x20, 0x30);
    put(b, 40, 4, XIANG, 4, 0x12, 0x22, 0x32);
    put(b, 46, 4, JI, 4, 0x0E, 0x1E, 0x2E);
    put(b, 5, 20, PLUS, 3, 0xFF, 0, 0);
    *w = FW; *h = FH; *rgba = b; return 0;
}

int main(void) {
    char base[] = "/tmp/moc-mdlua.XXXXXX";
    if (!mkdtemp(base)) { perror("mkdtemp"); return 2; }
    static char script[32768];
    snprintf(script, sizeof script,
        "local DIR = '%s'\n"
        "local DICT = '5D0$+$0.0.5$3.3\\nF22F$相$0.0.10$4.4\\nF88F$机$0.0.10$4.4\\n'\n"
        "local function errs(f, pat) local ok, e = pcall(f) assert(not ok, 'phải lỗi: '..pat) assert(tostring(e):find(pat, 1, true), 'lỗi khác: '..tostring(e)) end\n"
        /* ---- matrix_dict ---- */
        "local d = matrix_dict.new() assert(d:count() == 0 and #d == 0, 'mới rỗng')\n"
        "assert(d:add_with_string('5D0$+$0.0.5$3.3') == 1, 'add')\n"
        "local ok, why = d:add_with_string('xx') assert(ok == 0 and type(why) == 'string' and #why > 0, 'add sai -> 0, lý do')\n"
        "assert(#d == 1 and d:line(1) == '5D0$+$0.0.5$3.3' and d:line(2) == nil and d:line(0) == nil, 'line')\n"
        "local w, ww, hh = d:word(1) assert(w == '+' and ww == 3 and hh == 3 and d:word(9) == nil, 'word')\n"
        "assert(tostring(d):find('1 mẫu', 1, true), 'tostring')\n"
        "local d2, e2 = matrix_dict.load_string('5D0$+$0.0.5$3.3\\nZZ$q$0.0.1$1.1') assert(d2 == nil and e2:find('dòng 2', 1, true), 'load_string dòng sai: '..tostring(e2))\n"
        "local dd = assert(matrix_dict.load_string(DICT)) assert(dd:count() == 3, 'load_string 3 mẫu')\n"
        "errs(function() matrix_dict.load_string(5 and {}) end, 'string expected')\n"
        "assert(file.write(DIR..'/d.txt', DICT))\n"
        "local df = assert(matrix_dict.load_file(DIR..'/d.txt')) assert(df:count() == 3, 'load_file')\n"
        "local dn, en = matrix_dict.load_file(DIR..'/khong-co.txt') assert(dn == nil and type(en) == 'string', 'load_file thiếu tệp -> nil, lý do')\n"
        /* ---- img:dm_find_str / dm_ocr trực tiếp trên ảnh màn hình ---- */
        "local img = screen.image() img:binaryzation('102030-101010')\n"
        "local x, y, b = img:dm_find_str(dd, { sim = 100, find = { '-', '+' } })\n"
        "assert(x == 20 and y == 10 and #b == 1 and b[1].word == '+' and b[1].sim == 100 and b[1].line == 1 and b[1].w == 3, 'find_str opts: '..tostring(x)..','..tostring(y))\n"
        "x, y, b = img:dm_find_str(dd, 100, '相机') assert(x == 40 and y == 4 and #b == 2 and b[2].word == '机' and b[2].x == 46, 'find_str 3 tham số, ghép 2 ký tự')\n"
        "x, y, b = img:dm_find_str(dd, 100, 'Q') assert(x == -1 and y == -1 and type(b) == 'table' and #b == 0, 'không thấy -> -1,-1,{}')\n"
        "x, y = img:dm_find_str(dd, { find = '+' }) assert(x == 20, 'find là chuỗi, sim mặc định 100')\n"
        "errs(function() img:dm_find_str(dd, {}) end, 'chữ cần tìm phải là chuỗi hoặc danh sách chuỗi (nhận nil)')\n"
        "errs(function() img:dm_find_str(dd, { find = {} }) end, 'rỗng')\n"
        "errs(function() img:dm_find_str(dd, { find = { 1, {} } }) end, 'phần tử 1 phải là chuỗi (nhận number)')\n"
        /* R25-10: chữ phải là chuỗi Lua thật, không rỗng, <= 1024 byte */
        "errs(function() img:dm_find_str(dd, 100, 5) end, 'phải là chuỗi hoặc danh sách chuỗi (nhận number)')\n"
        "errs(function() img:dm_find_str(dd, { find = { '+', 7 } }) end, 'phần tử 2 phải là chuỗi')\n"
        "errs(function() img:dm_find_str(dd, { find = { '+', '' } }) end, 'phần tử 2 rỗng')\n"
        "errs(function() img:dm_find_str(dd, 100, '') end, 'chữ cần tìm rỗng')\n"
        "errs(function() img:dm_find_str(dd, 100, string.rep('a', 1025)) end, 'dài quá 1024 byte')\n"
        "errs(function() img:dm_find_str(dd, { find = { string.rep('a', 1025) } }) end, 'phần tử 1 dài quá 1024 byte')\n"
        "assert(img:dm_find_str(dd, 100, string.rep('+', 1024)) == -1, '1024 byte: hợp lệ, không thấy')\n"
        /* tìm ghép vượt trần phép thử (MD_MAX_CHAIN_WORK) -> lỗi rõ, không trả "không thấy" */
        "do local ia = image.new(500, 20, string.rep(string.char(0,0,0,255), 500 * 20))\n"
        "  local da = assert(matrix_dict.load_string('8$a$0.0.1$1.1'))\n"
        "  errs(function() ia:dm_find_str(da, { find = { 'b', string.rep('a', 600) } }) end, 'tìm ghép chữ 2 vượt ngân sách phép thử') end\n"
        "errs(function() img:dm_find_str(dd, { find = setmetatable({}, { __len = function() return 70000 end }) }) end, 'quá 65536 chữ')\n"
        /* R25-01: metatable từ điển khoá; tuỳ chọn/danh sách reentrant không giải phóng được từ điển */
        "assert(getmetatable(dd) == 'matrix_dict', 'metatable khoá: '..tostring(getmetatable(dd)))\n"
        "do\n"
        "  local im3 = screen.image() im3:binaryzation('102030-101010')\n"
        "  local dz = assert(matrix_dict.load_string(DICT))\n"
        "  local calls = 0\n"
        "  local opts = setmetatable({}, { __index = function(_, k)\n"
        "    calls = calls + 1\n"
        "    local mt = getmetatable(dz) if type(mt) == 'table' and mt.__gc then mt.__gc(dz) end\n"
        "    collectgarbage()\n"
        "    if k == 'find' then return setmetatable({}, { __len = function() collectgarbage() return 2 end,\n"
        "      __index = function(_, i) collectgarbage() return i == 1 and '-' or '相机' end }) end\n"
        "  end })\n"
        "  local x3, y3, b3 = im3:dm_find_str(dz, opts)\n"
        "  assert(calls == 2 and x3 == 40 and y3 == 4 and #b3 == 2 and b3[2].word == '机' and dz:count() == 3, 'tuỳ chọn reentrant')\n"
        /* huỷ ẢNH trong danh sách -> lỗi gọn (ảnh đã giải phóng), không đọc vùng nhớ đã free */
        "  local im4 = screen.image()\n"
        "  local lst = setmetatable({}, { __len = function() return 2 end, __index = function(_, i) if i == 2 then im4:destroy() end return '+' end })\n"
        "  errs(function() im4:dm_find_str(dz, { find = lst }) end, 'ảnh đã giải phóng')\n"
        /* finalizer Lua chạy giữa các cấp phát trong binding: huỷ ảnh / gọi GC — kết quả đúng hoặc lỗi gọn, không UAF */
        "  collectgarbage('incremental', 1, 1000)\n"
        "  local okn, errn = 0, 0\n"
        "  for r = 1, 200 do\n"
        "    local im5 = screen.image() im5:binaryzation('102030-101010')\n"
        "    for _ = 1, 3 do setmetatable({}, { __gc = function() if r %% 2 == 0 then im5:destroy() end collectgarbage('step') end }) end\n"
        "    local ok5, a5, _, b5 = pcall(im5.dm_find_str, im5, dz, 100, '相机')\n"
        "    if ok5 then assert(a5 == 40 and #b5 == 2, 'kết quả lệch khi finalizer chạy') okn = okn + 1\n"
        "    else assert(tostring(a5):find('ảnh đã giải phóng', 1, true), tostring(a5)) errn = errn + 1 end\n"
        "    local ok6, t6 = pcall(im5.dm_ocr, im5, dz, 100)\n"
        "    if ok6 then assert(t6 == '相机\\n+' or t6 == '', 'ocr lệch: '..tostring(t6)) end\n"
        "  end\n"
        "  collectgarbage('generational') collectgarbage()\n"
        "  assert(okn + errn == 200 and okn > 0, 'finalizer stress')\n"
        "end\n"
        /* R25-11: chuỗi màu — mỗi thành phần 1..6 chữ số hex, không phần rỗng */
        "do\n"
        "  local ib = image.new(2, 1, string.rep(string.char(16,32,48,255), 2))\n"
        "  for _, bad in ipairs({ '1020304-101010', '102030-1010101', '+102030-101010', '0x102030-101010', '102030-', '-101010', '', ',', 'zz' }) do\n"
        "    errs(function() ib:copy():binaryzation(bad) end, 'image:binaryzation')\n"
        "  end\n"
        "  errs(function() ib:copy():binaryzation({{0x1000000, 0}}) end, '0..0xFFFFFF')\n"
        "  errs(function() ib:copy():binaryzation({{-1, 0}}) end, '0..0xFFFFFF')\n"
        "  errs(function() ib:copy():binaryzation(102030) end, 'table or string expected')\n"
        "  errs(function() ib:copy():binaryzation('0x102030-101010') end, 'ký tự lạ sau cặp màu 1')\n"
        "  errs(function() ib:copy():binaryzation('102030-1010g0') end, 'ký tự lạ sau cặp màu 1')\n"
        "  assert(ib:copy():binaryzation('102030'):get_color(0, 0) == 0xFFFFFF, 'thiếu lệch = 0')\n"
        /* R26-11: phân cách thừa (đầu/cuối/lặp) và NUL giữa chuỗi -> lỗi; khoảng trắng quanh cặp/phân cách vẫn hợp lệ */
        "  for _, bad in ipairs({ ',FF-00', 'FF-00,,AA-00', 'FF-00|', 'FF-00, ', ' ,102030-0|FFFFFF-0, ', 'FF-00|,AA-00', '|', '  ' }) do\n"
        "    errs(function() ib:copy():binaryzation(bad) end, 'image:binaryzation')\n"
        "  end\n"
        "  errs(function() ib:copy():binaryzation('FF-00,,AA-00') end, 'thiếu cặp màu sau dấu phân cách thứ 1')\n"
        "  errs(function() ib:copy():binaryzation('FF-00|') end, 'thiếu cặp màu sau dấu phân cách thứ 1')\n"
        "  errs(function() ib:copy():binaryzation(',FF-00') end, 'cặp màu 1 phải dạng')\n"
        "  errs(function() ib:copy():binaryzation('  ') end, 'chuỗi màu rỗng')\n"
        "  errs(function() ib:copy():binaryzation('FF-00\\0invalid') end, 'ký tự NUL')\n"
        "  errs(function() ib:copy():binaryzation('102030-0\\0zz') end, 'ký tự NUL')\n"
        "  assert(ib:copy():binaryzation(' 102030-0 | FFFFFF-0 , 000000-0\\t'):get_color(0, 0) == 0xFFFFFF, 'khoảng trắng quanh cặp/phân cách hợp lệ')\n"
        "  assert(ib:copy():binaryzation('FFFFFF-0 102030-0'):get_color(0, 0) == 0xFFFFFF, 'phân cách bằng khoảng trắng hợp lệ')\n"
        "  errs(function() ib:copy():binaryzation(string.rep('000000-0,', 256)..'102030-0') end, 'tối đa 256 cặp màu')\n"
        "  assert(ib:copy():binaryzation(string.rep('000000-0,', 255)..'102030-0'):get_color(0, 0) == 0xFFFFFF, '256 cặp: cặp cuối vẫn dùng')\n"
        "  assert(ib:copy():binaryzation('f-f'):get_color(0, 0) == 0 and ib:copy():binaryzation('102030-0'):get_color(0, 0) == 0xFFFFFF, '1 chữ số hex = 0x00000F')\n"
        "end\n"
        "errs(function() img:dm_find_str({}, 100, '+') end, 'matrix_dict')\n"
        "local text, ob = img:dm_ocr(dd, 100) assert(text == '相机\\n+' and #ob == 3 and ob[1].word == '相' and ob[3].line == 2, 'ocr: ['..text..']')\n"
        "text = img:dm_ocr(dd) assert(text == '相机\\n+', 'ocr sim mặc định')\n"
        /* ---- module dm ---- */
        "local dm = require('dm') assert(dm == require('dm') and dm.findStr == dm.FindStr and dm.find_str == dm.FindStr and dm.ocr == dm.Ocr, 'module + bí danh')\n"
        "errs(function() dm.FindStr(0,0,0,0,'+','102030-101010',1.0) end, 'chưa nạp từ điển')\n"
        "dm.LoadDict(0, DICT) dm.UseDict(0)\n"
        "local f, fx, fy, fb = dm.FindStr(0,0,0,0,'相机|+','102030-101010',1.0)\n"
        "assert(f == true and fx == 40 and fy == 4 and #fb == 2 and fb[1].x == 40, 'FindStr thử theo thứ tự: '..tostring(fx))\n"
        "f, fx, fy, fb = dm.FindStr(30,0,63,31,'+|相机','102030-101010',1.0)\n"
        "assert(f == true and fx == 40 and fy == 4 and fb[2].x == 46 and fb[2].y == 4, 'FindStr vùng: dời toạ độ theo góc vùng: '..tostring(fx))\n"
        "f, fx, fy = dm.FindStr(0,0,0,0,'+','FF0000-000000',1.0) assert(f and fx == 5 and fy == 20, 'lọc màu: chỉ + đỏ')\n"
        "f, fx, fy, fb = dm.FindStr(0,0,30,31,'相机','102030-101010',1.0) assert(f == false and fx == -1 and fy == -1 and #fb == 0, 'ngoài vùng: không thấy')\n"
        "local t, tb = dm.Ocr(0,0,0,0,'102030-101010',1.0) assert(t == '相机\\n+' and #tb == 3, 'Ocr: ['..t..']')\n"
        "t, tb = dm.Ocr(35,0,63,31,'102030-101010',1.0) assert(t == '相机' and tb[1].x == 40, 'Ocr vùng')\n"
        "local m, mx, my, mw, mb = dm.FindMatrix(0,0,0,0,'5D0$+$0.0.5$3.3\\n\\nF22F$相$0.0.10$4.4','102030-101010',1.0)\n"
        "assert(m == true and mx == 20 and my == 10 and mw == '+' and #mb == 1, 'FindMatrix')\n"
        "m, mx, my, mw = dm.FindMatrix(0,0,0,0,'F88F$机$0.0.10$4.4','102030-101010',1.0) assert(m and mx == 46 and mw == '机', 'FindMatrix 机')\n"
        "m, mx, my, mw, mb = dm.FindMatrix(0,0,0,0,'F88F$机$0.0.10$4.4','FF0000-000000',1.0) assert(m == false and mx == -1 and mw == '' and #mb == 0, 'FindMatrix không thấy')\n"
        "errs(function() dm.FindMatrix(0,0,0,0,'5D0$+$0.0.5$3.3\\nZZ','102030-101010',1.0) end, '#5[2]')\n"
        "errs(function() dm.FindStr(10,10,5,5,'+','102030-101010',1.0) end, 'bad argument rect')\n"
        "errs(function() dm.FindStr(0,0,0,0,'+','zz',1.0) end, 'RRGGBB-LLLLLL')\n"
        "for _, bad in ipairs({ '1020304-101010', '102030-1010101', '102030-101010,', ',102030-101010', '102030-101010,,FF0000-0', '102030', '102030-10-10', '' }) do\n"
        "  errs(function() dm.FindStr(0,0,0,0,'+',bad,1.0) end, 'RRGGBB-LLLLLL')\n"
        "  errs(function() dm.Ocr(0,0,0,0,bad,1.0) end, 'RRGGBB-LLLLLL')\n"
        "  errs(function() dm.FindMatrix(0,0,0,0,'5D0$+$0.0.5$3.3',bad,1.0) end, 'RRGGBB-LLLLLL')\n"
        "end\n"
        "assert(dm.FindStr(0,0,0,0,'+',' 102030 - 101010 |fF0000-0',1.0) == true, 'khoảng trắng quanh thành phần, | = ,, chữ thường')\n"
        "assert(select(2, dm.FindStr(0,0,0,0,'+','ff0000-0',1.0)) == 5, '6 chữ số hex chữ thường')\n"
        "assert(dm.Ocr(0,0,0,0,' 102030 - 101010 ',1.0) == '相机\\n+', 'Ocr: chuỗi màu được chuẩn hoá (khoảng trắng quanh -)')\n"
        "assert(dm.FindMatrix(0,0,0,0,'5D0$+$0.0.5$3.3',' 102030 - 101010 ',1.0) == true, 'FindMatrix: chuỗi màu được chuẩn hoá')\n"
        "errs(function() dm.FindStr(0,0,0,0,'','102030-101010',1.0) end, 'rỗng')\n"
        "errs(function() dm.FindStr(0,0,0,0,'+','102030-101010','x') end, 'number expected')\n"
        "errs(function() dm.UseDict(1.5) end, 'integer expected')\n"
        "dm.UseDict(7) errs(function() dm.Ocr(0,0,0,0,'102030-101010',1.0) end, 'chưa nạp từ điển số 7')\n"
        "errs(function() dm.SetPath(DIR..'/khong-co') end, 'không phải thư mục')\n"
        "dm.SetPath(DIR) dm.SetDict(3, 'd.txt') dm.UseDict(3)\n"
        "f, fx = dm.FindStr(0,0,0,0,'+','102030-101010',1.0) assert(f and fx == 20, 'SetDict từ tệp')\n"
        "errs(function() dm.SetDict(4, 'khong-co.txt') end, 'không phải tệp')\n"
        "errs(function() dm.LoadDict(5, 'xx') end, 'LoadDict')\n"
        /* vượt trần 64 MiB điểm giải mã -> nil, lý do (dòng N) — không ném lỗi, không nạp gì */
        "local dbig, ebig = matrix_dict.load_string(string.rep('8$x$0.0.1$512.512\\n', 257))\n"
        "assert(dbig == nil and ebig:find('dòng 257', 1, true) and ebig:find('64 MiB', 1, true), 'load_string vượt trần: '..tostring(ebig))\n"
        "errs(function() dm.LoadDict(6, string.rep('8$x$0.0.1$512.512\\n', 257)) end, '64 MiB')\n"
        /* sim < 1: cho phép lệch (bỏ tâm "+" trên ảnh tự tạo) */
        "local im2 = image.new(8, 8, string.rep(string.char(255,255,255,255), 64))\n"
        "for _, p in ipairs({{3,1},{2,2},{4,2},{3,3}}) do im2:set_color(p[1], p[2], 0x000000) end\n"
        "assert(im2:dm_find_str(dd, 100, '+') == -1, 'thiếu tâm: sim 100 không thấy')\n"
        "local sx, sy, sb = im2:dm_find_str(dd, 80, '+') assert(sx == 2 and sy == 1 and sb[1].sim == 80, 'sim 80 thấy, sim kết quả 80')\n"
        "assert(im2:dm_find_str(dd, { sim = 80, find = '+' }) == 2 and im2:dm_find_str(dd, { sim = 81, find = '+' }) == -1, 'sim qua bảng tuỳ chọn')\n"
        "local ot = im2:dm_ocr(dd, 80) assert(ot == '+' and im2:dm_ocr(dd, 100) == '', 'ocr sim 80 / 100')\n"
        "sys.log('MDLUA OK')\n", base);
    char out[1024];
    int rc = moc_auto_run(script, out, sizeof out);
    fprintf(stderr, "rc=%d out=[%s]\n", rc, out);
    char cmd[256]; snprintf(cmd, sizeof cmd, "rm -rf '%s'", base); if (system(cmd)) {}
    return rc == 0 ? 0 : 1;
}
