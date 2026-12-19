/* Kiểm LPeg 1.1.0 (MIT, PUC-Rio) nhúng tĩnh: require('lpeg')/require('re') qua package.preload
   (require bị sandbox — module biên dịch sẵn trong binary). Kiểm pattern/capture/grammar/UTF-8/re/stress.
   Chạy hoàn toàn Linux qua run-automation.sh + bản ASan/UBSan. Link hoststub.c (host không cần cho lpeg). */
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
    char out[1024];
    const char *script =
        "local lpeg = require('lpeg')\n"
        "assert(type(lpeg)=='table','require lpeg ra bảng')\n"
        "assert(type(lpeg.version)=='string' and lpeg.version:find('1.1.0'),'version 1.1.0: '..tostring(lpeg.version))\n"
        "local P,R,S,C,V,Ct = lpeg.P,lpeg.R,lpeg.S,lpeg.C,lpeg.V,lpeg.Ct\n"

        /* match cơ bản: trả vị trí sau khớp (1-based) */
        "assert(lpeg.match(P('hello'),'hello world')==6,'P literal')\n"
        "assert(P('hello'):match('hi')==nil,'không khớp → nil')\n"
        "assert(P(3):match('abcd')==4,'P(n) khớp n ký tự')\n"

        /* lớp ký tự + lặp */
        "local digits = R('09')^1\n"
        "assert(digits:match('12345x')==6,'R range ^1')\n"
        "assert((S('+-')^-1 * digits):match('-42')==4,'S tuỳ chọn + số')\n"

        /* capture + biến đổi / */
        "assert(C(P(2)):match('ab')=='ab','C đơn')\n"
        "assert((C(R('09')^1)/tonumber):match('42')==42,'C / tonumber')\n"
        "local t = Ct(C(R('az')^1) * P(',') * C(R('az')^1)):match('foo,bar')\n"
        "assert(t[1]=='foo' and t[2]=='bar','Ct bắt nhiều')\n"

        /* grammar đệ quy: ngoặc lồng cân bằng */
        "local balanced = P{ 'S'; S = P('(') * V('S')^0 * P(')') }\n"
        "assert(balanced:match('(())')==5,'grammar ngoặc khớp')\n"
        "assert(balanced:match('(()')==nil,'grammar ngoặc lệch → nil')\n"

        /* Cf (fold capture) gấp đôi một: tổng dãy số cách nhau bởi '+' */
        "local Space = S(' \\t')^0\n"
        "local Number = (C(R('09')^1)/tonumber) * Space\n"
        "local sum = lpeg.Cf(Number * (P('+') * Space * Number)^0, function(a,b) return a+b end)\n"
        "assert(sum:match('10 + 5 + 3')==18,'Cf tổng dãy số')\n"

        /* UTF-8: utfR khớp theo CODEPOINT, tiêu thụ đúng số byte */
        "local anycp = lpeg.utfR(0,0x10FFFF)\n"
        "assert((anycp^0 * -P(1)):match('Mộc')~=nil,'utfR khớp hết chuỗi UTF-8')\n"
        "assert(lpeg.match(anycp^0,'Mộc')==6,'Mộc = 5 byte (M+ộ3+c) → vị trí 6')\n"
        "local ncp = lpeg.match(Ct((C(anycp))^0),'Mộc')\n"
        "assert(#ncp==3 and ncp[2]=='ộ','đếm 3 codepoint, giữ ộ nguyên 3 byte')\n"

        /* module re */
        "local re = require('re')\n"
        "assert(type(re)=='table' and type(re.match)=='function','require re')\n"
        "assert(re.match('hello','{.*}')=='hello','re capture toàn bộ')\n"
        "assert(re.match('123abc','%d+')==4,'re lớp %d+ trả vị trí')\n"
        "assert(re.match('abc','[a-c]+')==4,'re tập [a-c]+')\n"
        "local rv = re.match('key=val', \"{%w+} '=' {%w+}\")\n"
        "assert(rv=='key','re nhiều capture trả cái đầu')\n"

        /* stress: 20000 chữ số không crash, không tràn ngăn xếp */
        "local big = string.rep('7', 20000)\n"
        "assert(digits:match(big)==20001,'stress 20000 số')\n"
        /* Ngoặc lồng sâu 150 (< giới hạn backtrack MAXBACK=400 của LPeg — chặn tràn ngăn xếp, tính năng an toàn upstream) */
        "local deep = string.rep('(',150)..string.rep(')',150)\n"
        "assert(balanced:match(deep)==301,'stress ngoặc lồng sâu 150')\n"
        /* Vượt giới hạn backtrack → lỗi GỌN, không crash */
        "local toodeep = string.rep('(',600)..string.rep(')',600)\n"
        "assert(select(1,pcall(function() return balanced:match(toodeep) end))==false,'vượt MAXBACK báo lỗi gọn, không crash')\n"

        /* require cache: cùng một bảng */
        "assert(require('lpeg')==lpeg,'require cache lpeg')\n"

        "sys.log('LPEG OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    fprintf(stderr, "rc=%d out=[%s]\n", rc, out);
    return (rc==0) ? 0 : 1;
}
