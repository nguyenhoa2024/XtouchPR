/* integchain.c — INTEGRATION / CHAIN test: kiểm chuỗi chức năng liên-module xuyên engine,
   KHÔNG phải test hàm riêng lẻ. Mỗi chain truyền dữ liệu qua nhiều namespace và kiểm kiểu/giá trị,
   lỗi, giải phóng. Chạy thật trên FS tạm (file.* thao tác FS thật). Dưới ASan/UBSan phải sạch.
   Chuỗi phủ: File→JSON→Plist→ZIP · Crypto→Base64→File · HTTP→JSON→Lua ·
   Image→cv(vision) · Timer→Coroutine · LuaModule(lpeg/re)→require→runtime. */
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
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}
/* moc_host_http (test://echo), moc_host_cfversion, zip host: lấy từ tests/hoststub.c (link chung). */

/* Thân script (tham chiếu biến toàn cục D = thư mục tạm, do header cấp). KHÔNG định dạng qua printf. */
static const char *BODY =
    /* ===== CHAIN 1: File -> JSON -> Plist(binary) -> ZIP ===== */
    "local data = {name='XtouchPR', items={1,2,3}, meta={on=true, ts=1.5}, blob=plist.data('\\0\\1\\2')}\n"
    "local jdata = {name=data.name, items=data.items, meta=data.meta}\n"
    "assert(file.write(D..'/a.json', json.encode(jdata)), 'c1 write json')\n"
    "local jr = json.decode(file.read(D..'/a.json'))\n"
    "assert(jr.name=='XtouchPR' and jr.items[3]==3 and jr.meta.on==true and jr.meta.ts==1.5, 'c1 json rt')\n"
    "assert(file.write(D..'/a.plist', plist.encode(data,'binary')), 'c1 write plist')\n"
    "local pr = plist.decode(file.read(D..'/a.plist'), {typed=true})\n"
    "assert(pr.name=='XtouchPR' and plist.wrap_tag(pr.blob)=='data' and pr.blob.val=='\\0\\1\\2', 'c1 plist rt')\n"
    "local z = assert(zip.open(D..'/c.zip', zip.CREATE | zip.EXCL), 'c1 zip create')\n"
    "assert(z:add_file('a.json', D..'/a.json')) assert(z:add_file('a.plist', D..'/a.plist'))\n"
    "assert(z:add('note.txt', 'chain-1')) z:close()\n"
    "local zr = assert(zip.open(D..'/c.zip'))\n"
    "assert(zr:count()==3, 'c1 zip count')\n"
    "local byname={} for i=1,zr:count() do byname[zr:name(i)]=i end\n"
    "assert(json.decode(zr:read(byname['a.json'])).name=='XtouchPR', 'c1 zip->json')\n"
    "assert(plist.decode(zr:read(byname['a.plist']), {typed=true}).name=='XtouchPR', 'c1 zip->plist')\n"
    "local ed=D..'/unz' assert(zr:extract(ed)==3, 'c1 extract') zr:close()\n"
    "assert(json.decode(file.read(ed..'/a.json')).items[2]==2, 'c1 extracted json')\n"

    /* ===== CHAIN 2: Crypto -> Base64 -> File -> đọc lại -> Base64 -> verify ===== */
    "local msg = 'bí-mật Mộc ' .. string.rep('X', 1000)\n"
    "local dg = crypto.digest('sha256', msg, true) assert(#dg==32, 'c2 sha256 raw len='..#dg)\n"
    "local hm = crypto.hmac('sha256', 'key', msg, true) assert(#hm==32, 'c2 hmac raw len')\n"
    "local env = json.encode({dg=base64.encode(dg), hm=base64.encode(hm), pb=base64.encode(crypto.pbkdf2('pw','salt',64,16)),\n"
    "  hex=crypto.digest('sha256', msg)})\n"
    "assert(file.write(D..'/sec.json', env), 'c2 write')\n"
    "local back = json.decode(file.read(D..'/sec.json'))\n"
    "assert(base64.decode(back.dg)==dg, 'c2 digest rt qua base64+file')\n"
    "assert(base64.decode(back.hm)==hm, 'c2 hmac rt')\n"
    "assert(#base64.decode(back.pb)==16, 'c2 pbkdf2 rt')\n"
    "assert(utils.hex_encode(dg)==back.hex, 'c2 raw<->hex nhất quán')\n"
    "assert(crypto.digest('sha256', msg, true)==dg, 'c2 digest tất định')\n"

    /* ===== CHAIN 3: HTTP -> JSON -> Lua ===== */
    "local reqbody = json.encode({cmd='ping', n=7, tags={'a','b'}})\n"
    "local body, status = http.post('test://echo', reqbody, {['Content-Type']='application/json'})\n"
    "assert(status==200, 'c3 status')\n"
    "assert(body:sub(1,5)=='POST|', 'c3 echo method: '..body:sub(1,8))\n"
    "local parsed = json.decode(body:sub(6))\n"
    "assert(parsed.cmd=='ping' and parsed.n==7 and parsed.tags[2]=='b', 'c3 http->json->lua')\n"
    "local gcode, gh, gbody = http.get('test://echo', 15, {}) assert(gcode==200 and json.decode(gh)['X-Status']=='ok' and gbody=='GET|', 'c3 get (chữ ký gốc)')\n"
    "assert(http.get('test://fail', 15)==-1, 'c3 lỗi mạng -> -1 (như gốc)')\n"

    /* ===== CHAIN 4: Image -> cv (vision pipeline) ===== */
    "local function rgba(t) return string.char(table.unpack(t)) end\n"
    "local im = image.new(2,1, rgba{0,0,0,255, 255,255,255,255})\n"
    "assert(im:width()==2 and im:height()==1, 'c4 image.new')\n"
    "local gray = cv.cvt_color(im, 'rgb2gray') assert(gray:width()==2, 'c4 cvt dims')\n"
    "local big = cv.resize(im, 4, 4, 'nearest') assert(big:width()==4 and big:height()==4, 'c4 resize')\n"
    "local th = cv.threshold(image.new(2,1, rgba{50,50,50,255, 200,200,200,255}), 100, 255, 'binary')\n"
    "assert(select(1,th:pixel(1,1))==0 and select(1,th:pixel(2,1))==255, 'c4 threshold')\n"
    "local cr = cv.crop(big, 1, 1, 2, 2) assert(cr:width()==2 and cr:height()==2, 'c4 crop sau resize')\n"

    /* ===== CHAIN 5: Timer -> Coroutine (hợp tác) ===== */
    "local co = thread.create(function()\n"
    "  local acc=0 for i=1,3 do local t=timer.tick() assert(type(t)=='number') acc=acc + coroutine.yield(i) end return acc end)\n"
    "local ok,a = thread.resume(co, 10) assert(ok and a==1, 'c5 y1')\n"
    "ok,a = thread.resume(co, 20) assert(ok and a==2, 'c5 y2')\n"
    "ok,a = thread.resume(co, 30) assert(ok and a==3, 'c5 y3')\n"
    "local okf,sum = thread.resume(co, 40) assert(okf and sum==90, 'c5 tổng='..tostring(sum))\n"
    "assert(thread.status(co)=='dead', 'c5 dead')\n"
    "local e = timer.elapsed(function() timer.sleep(1) end) assert(e>=0, 'c5 elapsed')\n"

    /* ===== CHAIN 6: Lua module (lpeg/re) -> require -> runtime pipeline ===== */
    "local lpeg = require('lpeg') local re = require('re')\n"
    "assert(lpeg.version and re, 'c6 require')\n"
    "local N = lpeg.R('09')^1 / tonumber\n"
    "local Sum = lpeg.Cf(N * (lpeg.P(',') * N)^0, function(x,y) return x+y end)\n"
    "assert(Sum:match('3,4,5,6') == 18, 'c6 lpeg fold')\n"
    "assert(re.match('key=value', \"{%w+} '=' {%w+}\") == 'key', 'c6 re capture')\n"
    "assert(re.match('((()))', \"bal <- '(' bal* ')'\") == 7, 'c6 re grammar đệ quy')\n"

    "sys.log('INTEGCHAIN OK')\n";

int main(void){
    char tmpl[]="/tmp/moc-integ.XXXXXX";
    char *dir = mkdtemp(tmpl);
    if(!dir){ fprintf(stderr,"integchain: mkdtemp lỗi\n"); return 2; }

    char header[128];
    int hn = snprintf(header, sizeof header, "local D = '%s'\n", dir);
    if(hn < 0 || hn >= (int)sizeof header){ fprintf(stderr,"integchain: header\n"); return 2; }
    size_t need = strlen(header) + strlen(BODY) + 1;
    char *script = (char*)malloc(need);
    if(!script){ fprintf(stderr,"integchain: oom\n"); return 2; }
    memcpy(script, header, strlen(header));
    memcpy(script + strlen(header), BODY, strlen(BODY) + 1);

    char out[2048];
    int rc = moc_auto_run(script, out, sizeof out);
    free(script);
    if(rc) fprintf(stderr,"integchain LỖI: %s\n", out);

    char cmd[256]; snprintf(cmd, sizeof cmd, "rm -rf '%s'", dir); if(system(cmd)){}
    return rc ? 1 : 0;
}
