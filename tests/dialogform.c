/* dialogform.c — dialog() builder gốc (:config/:timeout/:title/:add_xxx / :show / :load) qua host form GIẢ:
 *  - gọi chuỗi trả chính object; spec JSON gửi host có title/timeout/items đúng kiểu
 *  - :show() -> xác_nhận, bảng giá trị theo tiêu đề; giá trị host sai kiểu/ngoài lựa chọn -> giữ mặc định
 *  - :config(tên) lưu giá trị đã xác nhận; dialog khác cùng tên :load() đọc lại, :show() dùng làm mặc định
 *  - huỷ -> false + giá trị (không lưu); host lỗi -> nil, err; tham số sai -> lỗi rõ
 * KHÔNG chứng minh UI SwiftUI trên iPhone (chỉ marshaling + logic Lua). */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

static char g_spec[65536];
static const char *g_reply = NULL;   /* NULL -> host lỗi */
int moc_host_dialog(const char *kind, const char *spec, char **out, void *ctx, int (*cancelled)(void *)){
    (void)ctx; (void)cancelled; if(strcmp(kind,"form")) return 1;
    snprintf(g_spec, sizeof g_spec, "%s", spec);
    if(!g_reply) return 1;
    *out = strdup(g_reply); return *out ? 0 : 1;
}

void moc_hid_touch(int p,int f,double x,double y){ (void)p;(void)f;(void)x;(void)y; }
void moc_hid_key(const char*n,int d){ (void)n;(void)d; }
int  moc_hid_available(void){ return 0; }
int  moc_hid_key_known(const char *n){ (void)n; return 0; }
void moc_host_log(const char*m){ printf("%s\n", m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){ *w=10; *h=10; return 0; }
int  moc_host_should_stop(void){ return 0; }
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}

int main(int argc, char **argv){
    if(argc < 2){ fprintf(stderr, "dùng: dialogform <thư_mục_tạm>\n"); return 2; }
    char out[2048], code[8192]; int rc;
    /* 1) xác nhận: giá trị hợp lệ được nhận; sai kiểu/ngoài lựa chọn -> mặc định; lưu cấu hình */
    g_reply = "{\"confirmed\":true,\"values\":{\"Tên\":\"abc\",\"Bật\":true,\"Chọn\":\"B\",\"Một\":\"Z\","
              "\"Nhiều\":[\"A\",\"C\"],\"Mức\":30.0,\"Lạ\":1}}";
    snprintf(code, sizeof code,
        "XXT_HOME_PATH = '%s'\n"
        "local d = dialog()\n"
        "assert(d:config('cfg1'):timeout(5):title('Thiết lập') == d)\n"
        "assert(d:add_label('Ghi chú'):add_input('Tên', 'mặc định'):add_switch('Bật', false) == d)\n"
        "d:add_picker('Chọn', {'A','B','C'}, 'A'):add_radio('Một', {'X','Y'}, 'Y')\n"
        "d:add_checkbox('Nhiều', {'A','B','C'}, {'B'}):add_range('Mức', {0, 100, 5}, 50)\n"
        "local ok, v = d:show()\n"
        "assert(ok == true, 'xác nhận')\n"
        "assert(v['Tên'] == 'abc' and v['Bật'] == true and v['Chọn'] == 'B', 'giá trị hợp lệ')\n"
        "assert(v['Một'] == 'Y', 'ngoài lựa chọn -> mặc định')\n"
        "assert(#v['Nhiều'] == 2 and v['Nhiều'][1] == 'A' and v['Nhiều'][2] == 'C', 'checkbox')\n"
        "assert(v['Mức'] == 30 and math.type(v['Mức']) == 'integer', 'range số nguyên')\n"
        "assert(v['Lạ'] == nil and v['Ghi chú'] == nil, 'chỉ mục có giá trị')\n"
        "assert(file.exists(XXT_HOME_PATH .. '/uicfg/cfg1.xcfg') == 'file', 'đã lưu cấu hình')\n",
        argv[1]);
    rc = moc_auto_run(code, out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\nspec=%s\n", rc, out, g_spec); puts("DIALOGFORM FAIL (1)"); return 1; }
    if(!strstr(g_spec, "\"timeout\":5") || !strstr(g_spec, "\"title\":\"Thiết lập\"") || !strstr(g_spec, "\"type\":\"label\"")
       || !strstr(g_spec, "\"default\":\"mặc định\"") || !strstr(g_spec, "\"options\":[\"A\",\"B\",\"C\"]")
       || !strstr(g_spec, "\"default\":[\"B\"]") || !strstr(g_spec, "\"step\":5")){
        printf("spec=%s\n", g_spec); puts("DIALOGFORM FAIL (spec)"); return 1; }

    /* 2) dialog khác cùng cấu hình: :load() đọc giá trị đã lưu; :show() gửi chúng làm mặc định; huỷ -> false, không lưu */
    g_reply = "{\"confirmed\":false,\"values\":{\"Tên\":\"không lưu\"}}";
    snprintf(code, sizeof code,
        "XXT_HOME_PATH = '%s'\n"
        "local function mk() return dialog():config('cfg1'):add_input('Tên', 'x'):add_switch('Bật'):add_checkbox('Nhiều', {'A','B','C'})"
        ":add_range('Mức', {0, 100, 5}, 50):add_input('Mới', 'm') end\n"
        "local no, v = mk():load() assert(no == false)\n"
        "assert(v['Tên'] == 'abc' and v['Bật'] == true and v['Nhiều'][2] == 'C' and v['Mức'] == 30 and v['Mới'] == 'm', 'load')\n"
        "local ok, w = mk():show()\n"
        "assert(ok == false and w['Tên'] == 'không lưu', 'huỷ trả giá trị hiện tại')\n"
        "assert(select(2, mk():load())['Tên'] == 'abc', 'huỷ không ghi cấu hình')\n",
        argv[1]);
    rc = moc_auto_run(code, out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\nspec=%s\n", rc, out, g_spec); puts("DIALOGFORM FAIL (2)"); return 1; }
    if(!strstr(g_spec, "\"default\":\"abc\"") || !strstr(g_spec, "\"default\":true")){
        printf("spec=%s\n", g_spec); puts("DIALOGFORM FAIL (spec 2)"); return 1; }

    /* 3) host lỗi -> nil, err; tham số sai -> lỗi; kết quả host không phải JSON -> nil, err */
    g_reply = NULL;
    rc = moc_auto_run(
        "local ok, e = dialog():add_input('a'):show() assert(ok == nil and e:find('không hiển thị', 1, true))\n"
        "assert(not pcall(function() dialog():config('../x') end) and not pcall(function() dialog():config('a/b') end))\n"
        "assert(not pcall(function() dialog():add_range('r', {5, 1}) end) and not pcall(function() dialog():add_picker('p', {}) end))\n"
        "assert(not pcall(function() dialog():timeout(-1) end) and not pcall(function() dialog():add_image(42) end))\n"
        "local d = dialog() for i = 1, 200 do d:add_label(i) end assert(not pcall(d.add_label, d, 'quá'))\n", out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\n", rc, out); puts("DIALOGFORM FAIL (3)"); return 1; }
    g_reply = "không-phải-json";
    rc = moc_auto_run("local ok, e = dialog():show() assert(ok == nil and e:find('không hợp lệ', 1, true))", out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\n", rc, out); puts("DIALOGFORM FAIL (4)"); return 1; }
    if(!strstr(g_spec, "\"items\":[]")){ printf("spec=%s\n", g_spec); puts("DIALOGFORM FAIL (spec rỗng)"); return 1; }
    /* R6-01: false hợp lệ KHÔNG bị thay bằng mặc định (khi trả về, khi lưu, khi nạp lại) */
    g_reply = "{\"confirmed\":true,\"values\":{\"Bật\":false}}";
    snprintf(code, sizeof code,
        "XXT_HOME_PATH = '%s'\n"
        "local function mk() return dialog():config('cfgf'):add_switch('Bật', true) end\n"
        "local ok, v = mk():show() assert(ok == true and v['Bật'] == false, 'trả false')\n"
        "assert(select(2, mk():load())['Bật'] == false, 'nạp lại false')\n", argv[1]);
    rc = moc_auto_run(code, out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\n", rc, out); puts("DIALOGFORM FAIL (false)"); return 1; }
    g_reply = "{\"confirmed\":false,\"values\":{}}";
    snprintf(code, sizeof code,
        "XXT_HOME_PATH = '%s'\n"
        "local ok, v = dialog():config('cfgf'):add_switch('Bật', true):show() assert(ok == false and v['Bật'] == false, 'huỷ giữ false hiện tại')\n", argv[1]);
    rc = moc_auto_run(code, out, sizeof out);
    if(rc || !strstr(g_spec, "\"default\":false")){ printf("rc=%d out=[%s] spec=%s\n", rc, out, g_spec); puts("DIALOGFORM FAIL (false 2)"); return 1; }
    /* R6-03 / R6-06: khoảng không hữu hạn / bước sai / trùng tiêu đề -> lỗi; min == max = giá trị cố định */
    rc = moc_auto_run(
        "assert(not pcall(function() dialog():add_range('r', {0, math.huge}) end), 'inf')\n"
        "assert(not pcall(function() dialog():add_range('r', {0, 10, 0/0}) end), 'nan bước')\n"
        "assert(not pcall(function() dialog():add_range('r', {0/0, 10}) end), 'nan min')\n"
        "assert(not pcall(function() dialog():add_range('r', {0, 1, 10}) end), 'bước > khoảng')\n"
        "assert(not pcall(function() dialog():add_range('r', {0, 1e9, 1}) end), '> 1e6 nấc')\n"
        "assert(not pcall(function() dialog():timeout(math.huge) end) and not pcall(function() dialog():timeout(0/0) end), 'timeout')\n"
        "assert(select(2, dialog():add_range('cố định', {5, 5}, 9):load())['cố định'] == 5)\n"
        /* R7-02: biên cực trị — khoảng tính bằng số thực một lần, phải hữu hạn; không tràn số nguyên Lua */
        "assert(not pcall(function() dialog():add_range('r', {-1e308, 1e308, 1e300}) end), 'khoảng tràn số thực')\n"
        "assert(not pcall(function() dialog():add_range('r', {math.mininteger, math.maxinteger}) end), 'nguyên cực trị bước 1')\n"
        "assert(not pcall(function() dialog():add_range('r', {math.maxinteger, math.mininteger, 1}) end), 'nguyên đảo chiều')\n"
        "assert(select(2, dialog():add_range('rộng', {math.mininteger, math.maxinteger, 1e14}, 0):load())['rộng'] == 0, 'nguyên cực trị bước lớn')\n"
        "assert(select(2, dialog():add_range('cố định lớn', {math.maxinteger, math.maxinteger}):load())['cố định lớn'] == math.maxinteger)\n"
        "assert(select(2, dialog():add_range('cố định thực', {1e308, 1e308}):load())['cố định thực'] == 1e308)\n"
        "assert(not pcall(function() dialog():add_input('V', 'a'):add_switch('V', true) end), 'trùng tiêu đề')\n"
        "assert(select(2, dialog():add_label('V'):add_input('V'):add_label('V'):load())['V'] == '', 'nhãn không phải khoá')\n", out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\n", rc, out); puts("DIALOGFORM FAIL (range/dup)"); return 1; }
    /* R6-07: lưu cấu hình thất bại -> giá trị trả thứ 3 báo lỗi (không im lặng) */
    g_reply = "{\"confirmed\":true,\"values\":{\"a\":\"x\"}}";
    snprintf(code, sizeof code,
        "XXT_HOME_PATH = '%s/khong-ton-tai/sau'\n"
        "file.write('%s/khong-ton-tai', 'là tệp, không phải thư mục')\n"
        "local ok, v, e = dialog():config('cfgx'):add_input('a'):show()\n"
        "assert(ok == true and v.a == 'x' and type(e) == 'string' and e:find('không lưu được', 1, true), tostring(e))\n", argv[1], argv[1]);
    rc = moc_auto_run(code, out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\n", rc, out); puts("DIALOGFORM FAIL (persist)"); return 1; }
    puts("DIALOGFORM OK");
    return 0;
}
