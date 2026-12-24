/* Stress/biên: ép các path RỦI RO (cv/zip/image/json/base64/hex) vào trường hợp xấu để bắt
   crash/overflow/leak dưới ASan+UBSan. Dùng pcall: engine PHẢI báo lỗi Lua gọn, KHÔNG sập.
   Link tests/hoststub.c. Chạy qua run-automation.sh (bước 3f) + bản sanitizer. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ printf("%s\n", m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){
    if(!u||s<=0) return 1; int tw=(int)strlen(u)*6; if(tw<1)tw=1; int th=(int)s; if(th<1)th=1;
    size_t n=(size_t)tw*(size_t)th*4u; unsigned char*b=(unsigned char*)malloc(n); if(!b) return 1;
    for(size_t i=0;i<(size_t)tw*th;i++){ b[i*4]=(rgb>>16)&0xff; b[i*4+1]=(rgb>>8)&0xff; b[i*4+2]=rgb&0xff; b[i*4+3]=255; }
    *w=tw; *h=th; *r=b; return 0;
}

int main(void){
    char tmpl[] = "/tmp/stressXXXXXX"; char *dir = mkdtemp(tmpl);
    if(!dir){ fprintf(stderr,"mkdtemp fail\n"); return 2; }
    char script[8192], out[1024];
    static const char *BODY =
        "local function S(t) local b={} for i=1,#t do b[i]=string.char(t[i]) end return table.concat(b) end\n"
        /* must_fail: KHÔNG được thành công với kết quả hợp lệ — chấp nhận raise HOẶC trả nil (lỗi mềm). */
        "local function must_fail(f) local ok,a=pcall(f) assert((not ok) or not a,'phải thất bại mà lại thành công') end\n"
        /* ---- thread scheduler: biên/đối kháng (không sập/treo) ---- */
        "local fired=0\n"
        "for i=1,200 do thread.dispatch(function() fired=fired+1 end) end\n"  /* bão dispatch */
        "thread.run_loop(50)\n"                                              /* bị chặn số vòng, không treo */
        "assert(fired>=1)\n"
        "thread.emit('khong-ai-nghe', 1,2,3)\n"                              /* emit không listener → không sập */
        "thread.unregister_event('chua-dang-ky', 1)\n"                          /* huỷ cái chưa có → không sập */
        "local id=thread.register_event('ev', function() end)\n"
        "thread.unregister_event('ev', id)\n"
        "pcall(function() thread.kill(999999) end)\n"                        /* kill id không tồn tại */
        "do local after=false local t=thread.dispatch(function() thread.kill(thread.current_id()) after=true end) thread.wait(t) assert(not after) end\n"           /* a task that ends itself; in the script itself this ends the script, as in the original */
        "local t=thread.timer_start(1, function() end); thread.timer_stop(t); pcall(function() thread.timer_stop(t) end)\n" /* stop 2 lần */
        "for i=1,100 do thread.timer_start(0, function() end) end thread.run_loop(50)\n"  /* bão timer, bị chặn */
        /* ---- host features: nhánh degrade với tham số rác (weak NULL trên Linux) không được sập ---- */
        "must_fail(function() return utils.qr_encode('', 0) end)\n"          /* scale 0 → nil,err (validate C) */
        "must_fail(function() return utils.qr_encode(string.rep('x',4096), 999) end)\n" /* scale vượt → nil,err */
        "must_fail(function() return utils.add_contacts('') end)\n"
        "must_fail(function() return utils.video_to_album('') end)\n"
        "must_fail(function() return webview.show('') end)\n"
        "must_fail(function() return webview.eval(123456, 'x') end)\n"
        "assert(utils.close_code_scanner()==false)\n"
        /* ---- cv biên ---- */
        "local im=image.new(2,2,S({0,0,0,255, 255,255,255,255, 10,20,30,255, 40,50,60,255}))\n"
        "local big=image.new(4,4,string.rep(S({1,2,3,255}),16))\n"
        /* template lớn hơn ảnh → phải trả nil (không sập) */
        "must_fail(function() return cv.match_template(im, big) end)\n"
        /* op hình thái không hợp lệ → phải thất bại */
        "must_fail(function() return cv.morphology_ex(im,'bogus_op', cv.get_structuring_element('rect',3)) end)\n"
        "must_fail(function() return cv.canny(im, -1, -1, 99) end)\n"   /* aperture sai → nil */
        /* find_contours trên ảnh hợp lệ (không sập), rồi contour_area/bounding_rect contour rỗng */
        "local cs = cv.find_contours(cv.threshold(cv.cvt_color(big,'rgb2gray'),0,255,'otsu'), 'external','simple')\n"
        "assert(type(cs)=='table')\n"
        "must_fail(function() return cv.bounding_rect({}) end)\n"   /* contour rỗng → nil */
        "assert(cv.contour_area({{x=1,y=1}})==0, 'diện tích 1 điểm phải = 0')\n" /* suy biến = 0, hợp lệ */
        /* ---- image biên ---- */
        "must_fail(function() image.new(0,0,'') end)\n"
        "must_fail(function() image.new(100000,100000, '') end)\n"  /* vượt ngân sách, không tràn */
        "must_fail(function() im:crop(0,0,999,999) end)\n"
        "must_fail(function() im:pixel(99,99) end)\n"
        /* ---- zip biên ---- */
        "local z=assert(zip.open(dir..'/s.zip', zip.CREATE))\n"
        "assert(z:add('a.txt','x'))\n"
        "z:close()\n"
        "local r=assert(zip.open(dir..'/s.zip'))\n"
        "must_fail(function() return r:name(0) end)\n"     /* index 0 */
        "must_fail(function() return r:name(999) end)\n"   /* vượt */
        "must_fail(function() return r:read(-1) end)\n"
        "r:close()\n"
        "must_fail(function() return r:count() end)\n"     /* dùng sau close */
        "must_fail(function() return zip.open(dir..'/khong-ton-tai.zip') end)\n"  /* mở file không có */
        /* ---- json biên: lồng sâu + sai cú pháp ---- */
        "local deep='' for i=1,500 do deep=deep..'[' end deep=deep..'1' for i=1,500 do deep=deep..']' end\n"
        "pcall(function() return json.decode(deep) end)\n"  /* không được sập dù sâu */
        "must_fail(function() return json.decode('{bad json') end)\n"
        "local round=json.decode(json.encode({a=1,b={2,3,'x'},c=json.null}))\n"
        "assert(round.a==1 and round.b[2]==3)\n"
        /* ---- base64/hex malformed ---- */
        "pcall(function() return utils.base64_decode('!!!not base64===') end)\n"
        "pcall(function() return utils.hex_decode('zzz') end)\n"
        "assert(utils.base64_decode(utils.base64_encode('XtouchPR'))=='XtouchPR')\n"
        "assert(utils.md5('')=='d41d8cd98f00b204e9800998ecf8427e')\n"
        "sys.log('STRESS OK')\n";
    snprintf(script, sizeof script, "local dir=%s%s%s\n%s", "'", dir, "'", BODY);
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc) fprintf(stderr,"stress LỖI: %s\n", out);
    char cmd[256]; snprintf(cmd,sizeof cmd,"rm -rf '%s'", dir); int ig=system(cmd); (void)ig;
    return rc ? 1 : 0;
}
