/* plistenc.c — Kiểm toán sâu namespace `plist` TOÀN DIỆN:
   - Binary encode (bplist00) + Binary decode (round-trip).
   - XML encode (gồm <data>/<date>/uid) + XML decode.
   - Round-trip XML <-> Binary.
   - Wrapper data/date/uid; số nguyên 64-bit; Unicode (UTF-16 + surrogate); real.
   - Dữ liệu lỗi, giới hạn RAM, độ sâu lồng nhau, tham chiếu vòng.
   Phần self-test chạy bằng assert trong Lua. Ngoài ra phát ra 2 dòng HEX
   (BIN:/XML: của một cấu trúc canonical) để đối chiếu với Python plistlib
   (xem tests/plist_diff.py, gọi trong run-automation.sh).
   KHÔNG phải test thiết bị — chỉ chứng minh logic encode/decode đúng + marshaling. */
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

int main(void){
    char out[2048];
    const char *script =
        /* ---- deepeq: so sánh sâu, hiểu wrapper (tag+val) ---- */
        "local function deepeq(a,b)\n"
        "  if plist.is_wrapped(a) or plist.is_wrapped(b) then\n"
        "    if not (plist.is_wrapped(a) and plist.is_wrapped(b)) then return false end\n"
        "    return plist.wrap_tag(a)==plist.wrap_tag(b) and a.val==b.val end\n"
        "  if type(a)~=type(b) then return false end\n"
        "  if type(a)~='table' then return a==b end\n"
        "  local ka=0 for k,v in pairs(a) do ka=ka+1 if not deepeq(v,b[k]) then return false end end\n"
        "  local kb=0 for _ in pairs(b) do kb=kb+1 end\n"
        "  return ka==kb end\n"
        "local function rtb(v) return plist.decode(plist.encode_binary(v), {typed=true}) end\n"
        "local function assrt(v,msg) local r=rtb(v) assert(deepeq(v,r), (msg or 'rtb')..': lệch') end\n"

        /* ---- 1) số nguyên mọi độ rộng (1/2/4/8 byte) + âm + 64-bit ---- */
        "for _,x in ipairs({0,1,255,256,65535,65536,2147483647,2147483648,4294967295,4294967296,123456789012345,9007199254740993,-1,-5,-128,-1234567890123,math.maxinteger,math.mininteger}) do\n"
        "  local r=rtb(x) assert(r==x and math.type(r)=='integer', 'int '..tostring(x)..' -> '..tostring(r)) end\n"

        /* ---- 2) real (double, bảo toàn chính xác) ---- */
        "for _,x in ipairs({0.0,1.5,-2.25,3.141592653589793,1e300,-1e-300,0.1}) do\n"
        "  local r=rtb(x) assert(r==x and math.type(r)=='float','real '..tostring(x)) end\n"

        /* ---- 3) bool + nil top-level ---- */
        "assert(rtb(true)==true and rtb(false)==false)\n"
        "assert(rtb(nil)==nil)\n"

        /* ---- 4) chuỗi: rỗng, ASCII dài, NUL, UTF-8, surrogate (emoji), biên 14/15 ---- */
        "assrt('', 'str rỗng')\n"
        "assrt('hello')\n"
        "assrt(('a'):rep(14))\n"   /* biên nibble độ dài */
        "assrt(('a'):rep(15))\n"
        "assrt(('x'):rep(300))\n"
        "assrt('a\\0b', 'str có NUL')\n"
        "assrt('Mộc')\n"
        "assrt('Xin chào — Mộc 🚀')\n"
        "assrt('A'..utf8.char(0x1F600)..'B', 'emoji surrogate')\n"

        /* ---- 5) data wrapper: rỗng, nhị phân, dài ---- */
        "assrt(plist.data(''), 'data rỗng')\n"
        "assrt(plist.data('\\0\\1\\2\\255abc'), 'data nhị phân')\n"
        "assrt(plist.data(('\\255'):rep(300)), 'data dài')\n"

        /* ---- 6) date wrapper: số giây-2001 và chuỗi ISO ---- */
        "do local r=rtb(plist.date(0)) assert(plist.is_wrapped(r) and plist.wrap_tag(r)=='date' and r.val==0.0,'date 0') end\n"
        "do local b=plist.encode_binary(plist.date('2001-01-01T00:00:00Z')) local r=plist.decode(b,{typed=true})\n"
        "   assert(plist.wrap_tag(r)=='date' and math.abs(r.val-0)<1e-6,'date ISO->0: '..tostring(r.val)) end\n"
        "do local b=plist.encode_binary(plist.date('2024-02-29T12:30:45Z')) local r=plist.decode(b,{typed=true})\n"  /* năm nhuận */
        "   local iso=os.date('!%Y-%m-%dT%H:%M:%SZ', math.floor(r.val+978307200))\n"
        "   assert(iso=='2024-02-29T12:30:45Z','date nhuận: '..iso) end\n"

        /* ---- 7) uid wrapper mọi độ rộng ---- */
        "for _,u in ipairs({0,7,255,256,65535,65536,16777216}) do\n"
        "  local r=rtb(plist.uid(u)) assert(plist.wrap_tag(r)=='uid' and r.val==u,'uid '..u) end\n"

        /* ---- 8) array + dict + lồng + rỗng ---- */
        "assrt({1,2,3,'x',true})\n"
        "assrt({})\n"                 /* bảng rỗng -> dict rỗng (không phân biệt được mảng rỗng) */
        "assrt({name='XtouchPR', n=3, on=true, arr={1,2,3}})\n"
        "assrt({a={b={c={d=1}}}})\n"
        "assrt({list={{x=1},{x=2},{x=3}}})\n"

        /* ---- 9) cấu trúc giàu kiểu (trộn data/date/uid) ---- */
        "local rich = {tag='demo', items={plist.data('ab'), plist.uid(9), plist.date(1000.5)}, meta={ok=true, big=9007199254740993}}\n"
        "assrt(rich, 'rich')\n"

        /* ---- 10) Round-trip XML <-> Binary (hai chiều) ---- */
        "do local v={name='Mộc', n=42, r=1.5, arr={1,2,3}, nested={a=true}}\n"
        "   local xml=plist.encode(v) local vx=plist.decode(xml,{typed=true})\n"
        "   local bin=plist.encode(vx,'binary') local vb=plist.decode(bin,{typed=true})\n"
        "   assert(deepeq(vx,vb),'XML->BIN lệch')\n"
        "   local bin2=plist.encode_binary(v) local vb2=plist.decode(bin2,{typed=true})\n"
        "   local xml2=plist.encode(vb2) local vx2=plist.decode(xml2,{typed=true})\n"
        "   assert(deepeq(vb2,vx2),'BIN->XML lệch') end\n"
        /* data/date round-trip qua XML (base64 + <date>) */
        "do local v={blob=plist.data('\\0\\1\\2hi'), when=plist.date(0)}\n"
        "   local vx=plist.decode(plist.encode(v),{typed=true})\n"
        "   assert(plist.wrap_tag(vx.blob)=='data' and vx.blob.val=='\\0\\1\\2hi','XML data')\n"
        "   assert(plist.wrap_tag(vx.when)=='date','XML date') end\n"
        /* uid qua XML -> dict CF$UID (ghi rõ giới hạn: không round-trip thành uid) */
        "do local vx=plist.decode(plist.encode({u=plist.uid(5)}),{typed=true})\n"
        "   assert(type(vx.u)=='table' and vx.u['CF$UID']==5,'XML uid -> CF$UID dict') end\n"

        /* ---- 11) tham chiếu vòng: encode phải lỗi gọn, không treo ---- */
        "do local a={} a.self=a\n"
        "   local ok,err=plist.encode(a,'binary') assert(not ok and tostring(err):find('vòng'),'cycle bin')\n"
        "   local ok2,err2=plist.encode(a) assert(not ok2 and tostring(err2):find('vòng'),'cycle xml') end\n"

        /* ---- 12) kiểu/khoá không hợp lệ ---- */
        "do local ok=plist.encode_binary and select(1, pcall(plist.encode_binary, print)) assert(ok==false,'function -> lỗi') end\n"
        "do local ok=select(1, pcall(plist.encode_binary, {[1]='a', k='b'})) assert(ok==false,'khoá hỗn hợp -> lỗi') end\n"

        /* ---- 13) độ sâu: 60 OK, 200 lỗi gọn ---- */
        "do local d=1 for i=1,60 do d={d} end local r=plist.decode(plist.encode_binary(d),{typed=true})\n"
        "   local x=r for i=1,60 do x=x[1] end assert(x==1,'deep60') end\n"
        "do local d=1 for i=1,200 do d={d} end assert(select(1,pcall(plist.encode_binary,d))==false,'deep200 phải lỗi') end\n"

        /* ---- 14) giới hạn RAM / kích thước lớn ---- */
        "do local big=plist.data(('Z'):rep(50000)) local r=rtb(big) assert(#r.val==50000,'data 50k') end\n"
        "do local t={} for i=1,500 do t['k'..i]=i end local r=rtb(t) assert(r.k1==1 and r.k500==500,'dict 500 khoá') end\n"

        /* ---- 15) decode dữ liệu lỗi -> nil, không crash ---- */
        "assert(plist.decode('bplist00')==nil,'bplist quá ngắn')\n"
        "assert((plist.decode('bplist00'..('\\0'):rep(100)))==nil,'bplist rác')\n"
        "assert(plist.decode(42)==nil,'decode số -> nil')\n"
        "assert(plist.decode('<plist><x/></plist>')==nil,'xml thẻ lạ -> nil')\n"

        /* ---- 16) phát ra HEX cho đối chiếu Python plistlib ---- */
        "local canon = {name='Mộc', ascii='hello', count=42, big=9007199254740993, neg=-1234567890123,\n"
        "  ratio=1.5, on=true, off=false, arr={1,2,3,'x'}, nested={a={b={c=1}}},\n"
        "  blob=plist.data('\\0\\1\\2\\255'), when=plist.date(0), uid7=plist.uid(7)}\n"
        "sys.log('BIN:'..utils.hex_encode(plist.encode_binary(canon)))\n"
        "sys.log('XML:'..utils.hex_encode(plist.encode(canon)))\n"

        "sys.log('PLISTENC OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc) fprintf(stderr,"plistenc LỖI: %s\n", out);
    return rc ? 1 : 0;
}
