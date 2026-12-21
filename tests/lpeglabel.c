/* Kiểm LPegLabel 1.6.1 (MIT, Sérgio Medeiros; phần gốc LPeg © Lua.org/PUC-Rio) nhúng tĩnh CÙNG LPeg 1.1.0:
   require('lpeglabel')/require('relabel') qua package.preload (require bị sandbox — không nạp đĩa).
   Kiểm theo ngữ nghĩa trong README của LPegLabel 1.6.1: nil, nhãn, vị trí khi khớp hỏng; ném nhãn T(l); luật phục hồi
   cùng tên nhãn; vị từ #p/-p không lan nhãn; relabel %{l} và p^l, calcline, lỗi cú pháp "Ln:Cm"; dùng chung với lpeg
   trong cùng trạng thái Lua; trần backtrack; stress. Bộ kiểm tự viết (không chạy tệp test của upstream).
   Chạy Linux qua run-automation.sh (+ ASan/UBSan). */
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
        "local m = require('lpeglabel')\n"
        "assert(type(m)=='table' and m.version=='LPegLabel 1.6.1','version: '..tostring(m.version))\n"
        "assert(require('lpeglabel')==m,'require cache')\n"
        "local P,R,S,C,V,T,Ct = m.P,m.R,m.S,m.C,m.V,m.T,m.Ct\n"

        /* khớp hỏng thường: nil, 'fail', vị trí hỏng XA nhất (ví dụ README) */
        "local p = P'a'^0 * P'b' + P'c'\n"
        "assert(p:match('abc')==3 and p:match('c')==2,'khớp được')\n"
        "local r,lab,pos = p:match('aac') assert(r==nil and lab=='fail' and pos==3,'aac: '..tostring(lab)..' '..tostring(pos))\n"
        "r,lab,pos = p:match('xxc') assert(r==nil and lab=='fail' and pos==1,'xxc: '..tostring(pos))\n"

        /* T(l): nhãn chuỗi hoặc số, vị trí = vị trí lúc ném */
        "r,lab,pos = (P'ab' * T'ErrC'):match('abz') assert(r==nil and lab=='ErrC' and pos==3,'T chuỗi')\n"
        "r,lab,pos = (P'a' * T(7)):match('ab') assert(r==nil and lab==7 and pos==2,'T số: '..tostring(lab))\n"
        "r,lab,pos = (P'a' * (P'b' + T'ErrB')):match('ax') assert(lab=='ErrB' and pos==2,'lựa chọn rồi ném')\n"

        /* luật phục hồi cùng tên nhãn: khớp tiếp từ chỗ ném */
        "local g = P{ 'S', S = P'a' * (P'b' + T'ErrB') * P'c', ErrB = (1 - P'c')^0 }\n"
        "assert(g:match('abc')==4,'không lỗi')\n"
        "assert(g:match('axxc')==5,'phục hồi ErrB bỏ x rồi khớp c: '..tostring(g:match('axxc')))\n"
        "r,lab = g:match('ab') assert(r==nil and lab=='fail','phục hồi rồi vẫn hỏng -> fail')\n"
        /* nhãn không có luật phục hồi -> cả lần khớp hỏng với nhãn đó */
        "local g2 = P{ 'S', S = P'a' * (P'b' + T'NoRule') }\n"
        "r,lab,pos = g2:match('ac') assert(r==nil and lab=='NoRule' and pos==2,'không có luật phục hồi')\n"

        /* vị từ #p / -p: nhãn ném bên trong làm p hỏng nhưng KHÔNG lan ra */
        "assert((#T'E' + P'x'):match('x')==2,'#T không lan nhãn')\n"
        "assert((-T'E'):match('')==1,'-T không lan nhãn')\n"

        /* bắt giữ vẫn như LPeg */
        "local t = Ct(C(R'az'^1) * (P',' * C(R'az'^1))^0):match('ab,cd,ef')\n"
        "assert(#t==3 and t[3]=='ef','Ct/C')\n"
        "assert((C(R'09'^1)/tonumber):match('42')==42,'C / hàm')\n"

        /* relabel: cú pháp re + %{l} + p^l */
        "local re = require('relabel')\n"
        "assert(type(re.compile)=='function' and type(re.calcline)=='function','relabel API')\n"
        "assert(re.match('abc', \"'a' 'b' 'c'\")==4,'relabel.match')\n"
        "r,lab,pos = re.compile(\"'a' ('b' / %{ErrB}) 'c'\"):match('axc') assert(r==nil and lab=='ErrB' and pos==2,'%{l}')\n"
        "r,lab,pos = re.compile(\"'a' 'b'^ErrB 'c'\"):match('axc') assert(r==nil and lab=='ErrB' and pos==2,'p^l')\n"
        "local rg = re.compile([[ S <- 'a' ('b' / %{ErrB}) 'c'\n ErrB <- (!'c' .)* ]])\n"
        "assert(rg:match('azzc')==5,'relabel: luật phục hồi')\n"
        "local i,e = re.find('xxabcxx', \"'abc'\") assert(i==3 and e==5,'relabel.find')\n"
        "assert(re.gsub('a-b-c', \"'-'\", '+')=='a+b+c','relabel.gsub')\n"
        "local l1,c1 = re.calcline('ab\\ncd', 4) assert(l1==2 and c1==2,'calcline (ab\\\\ncd, 4) = 2,2: '..l1..','..c1)\n"
        "assert(select(2, re.calcline('abc', 1))==1,'calcline(…, 1) = 1,1')\n"
        /* lỗi cú pháp có dòng/cột + mô tả */
        "local ok, err = pcall(re.compile, \"'a' (\")\n"
        "assert(not ok and err:find('syntax error(s) in pattern', 1, true) and err:find('L1:C', 1, true)\n"
        "       and err:find(\"expected a pattern after '('\", 1, true),'lỗi cú pháp: '..tostring(err))\n"
        "assert(m.type(re.compile(\"'a'\"))=='pattern','compile ra pattern')\n"

        /* dùng CHUNG với LPeg trong cùng trạng thái: hai thư viện độc lập, không trùng ký hiệu */
        "local lpeg = require('lpeg')\n"
        "assert(lpeg ~= m and lpeg.version:find('1.1.0') and lpeg.P'ab':match('abc')==3,'lpeg vẫn chạy')\n"
        "assert(select(2, (P'a' * T'L'):match('ab'))=='L' and lpeg.match(lpeg.P'a' * lpeg.P'b','ab')==3,'xen kẽ hai thư viện')\n"
        "assert(require('re').match('abc', \"'a' {'b'}\")=='b' and re.match('abc', \"'a' {'b'}\")=='b','re + relabel')\n"
        "assert(not pcall(function() return lpeg.P'a' * P'b' end),'trộn pattern hai thư viện -> lỗi, không crash')\n"

        /* stress + trần backtrack (lỗi gọn, không crash) */
        "local digits = R'09'^1\n"
        "assert(digits:match(string.rep('7', 20000))==20001,'stress 20000')\n"
        "local bal = P{ 'B', B = P'(' * V'B'^0 * P')' }\n"
        "assert(bal:match(string.rep('(',150)..string.rep(')',150))==301,'lồng 150')\n"
        "assert(not pcall(function() return bal:match(string.rep('(',2000)..string.rep(')',2000)) end),'vượt trần backtrack -> lỗi gọn')\n"

        "sys.log('LPEGLABEL OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    fprintf(stderr, "rc=%d out=[%s]\n", rc, out);
    return (rc==0) ? 0 : 1;
}
