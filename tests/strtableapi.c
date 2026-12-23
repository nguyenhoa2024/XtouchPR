/* strtableapi.c — API gốc bổ sung (phát hiện qua kiểm toán call-site):
   string.encode_uri_component / compare_version / random,
   table.deep_copy / deep_dump / load_string / show.
   Self-test bằng assert trong Lua. KHÔNG phải test thiết bị. */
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
        /* ---- deepeq ---- */
        "local function deepeq(a,b)\n"
        "  if type(a)~=type(b) then return false end\n"
        "  if type(a)~='table' then return a==b end\n"
        "  local ka=0 for k,v in pairs(a) do ka=ka+1 if not deepeq(v,b[k]) then return false end end\n"
        "  local kb=0 for _ in pairs(b) do kb=kb+1 end return ka==kb end\n"

        /* ---- string.encode_uri_component ---- */
        "assert(string.encode_uri_component('a b')=='a%20b', 'uri space')\n"
        "assert(string.encode_uri_component('/?&=')=='%2F%3F%26%3D', 'uri reserved: '..string.encode_uri_component('/?&='))\n"
        "assert(string.encode_uri_component(\"-_.!~*'()\")==\"-_.!~*'()\", 'uri unreserved giữ nguyên')\n"
        "assert(string.encode_uri_component('ABCxyz019')=='ABCxyz019', 'uri alnum')\n"
        "assert(string.encode_uri_component('Mộc')=='M%E1%BB%99c', 'uri utf8: '..string.encode_uri_component('Mộc'))\n"

        /* ---- string.compare_version (so SỐ, không so chuỗi) ---- */
        "assert(string.compare_version('1.3.8','1.3.8')==0, 'ver eq')\n"
        "assert(string.compare_version('1.3.7','1.3.8')==-1, 'ver lt')\n"
        "assert(string.compare_version('1.3.10','1.3.9')==1, 'ver numeric 10>9')\n"
        "assert(string.compare_version('2.0','1.9.9')==1, 'ver major')\n"
        "assert(string.compare_version('1.3.8-20250428120000','1.3.8-20250428110000')==1, 'ver suffix')\n"
        "assert(string.compare_version('1.3','1.3.0')==0, 'ver pad 0')\n"

        /* ---- string.random ---- */
        "assert(string.random('A',4)=='AAAA', 'random charset 1')\n"
        "assert(#string.random('AB',5)==5, 'random len')\n"
        "do local s=string.random('AB',200) for i=1,#s do assert(s:sub(i,i)=='A' or s:sub(i,i)=='B','random charset') end end\n"
        "assert(string.random('XYZ',0)=='', 'random n=0')\n"
        "assert(not pcall(string.random,'',3), 'an empty pool is an error')\n"
        "assert(not pcall(string.random) and not pcall(string.random,nil,8), 'the pool is required')\n"

        /* ---- table.deep_copy ---- */
        "do local a={x=1, nested={y=2, arr={3,4}}}\n"
        "   local b=table.deep_copy(a)\n"
        "   assert(deepeq(a,b) and b~=a and b.nested~=a.nested, 'deep_copy độc lập')\n"
        "   b.nested.y=99 assert(a.nested.y==2, 'deep_copy không ảnh hưởng gốc') end\n"
        "do local c={} c.self=c local d=table.deep_copy(c) assert(d.self==d and d~=c, 'deep_copy vòng') end\n"

        /* ---- deep_dump + load_string round-trip ---- */
        "do local cases={ {}, {1,2,3}, {a=1,b='hai',c=true}, {n=3.5, neg=-7, s='x\\ny\\tz'},\n"
        "     {nested={deep={1,2,{k='v'}}}}, {[1]='a',[10]='b',name='mix'}, {'Mộc', u='Xin chào'} }\n"
        "   for _,t in ipairs(cases) do\n"
        "     local r1 = table.load_string(table.deep_dump(t))\n"
        "     assert(deepeq(t,r1), 'round-trip deep_dump/load_string')\n"
        "     local r2 = table.load_string(table.deep_dump(t, true))\n"  /* compact */
        "     assert(deepeq(t,r2), 'round-trip compact') end end\n"
        "do local a={x=1} a.self=a local r=table.load_string(table.deep_dump(a)) assert(r.x==1 and (r.self==nil or type(r.self)=='string'), 'deep_dump vòng') end\n"
        /* load_string sandbox: mã tuỳ ý KHÔNG chạy được (env rỗng) */
        "do local r,e = table.load_string('return os.time()') assert(r==nil, 'load_string chặn os (env rỗng)') end\n"
        "do local r = table.load_string('return {1,2,3}') assert(r[2]==2, 'load_string literal') end\n"
        "do local r,e = table.load_string('@#$%') assert(r==nil and e~=nil, 'load_string cú pháp sai -> nil,err') end\n"

        /* ---- table.show ---- */
        "do local s = table.show({a=1}, 'cfg') assert(type(s)=='string' and s:find('^cfg = '), 'show nhãn: '..s) end\n"

        "sys.log('STRTABLE OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc) fprintf(stderr,"strtableapi LỖI: %s\n", out);
    return rc ? 1 : 0;
}
