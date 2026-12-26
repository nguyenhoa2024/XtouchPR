/* keytrack.c — theo dõi phím đang giữ trong engine (AutoBridge.c) theo DANH TÍNH (page, usage):
 *  - "a" / "A" / key.down(7,4) / "#0007:4" là CÙNG một phím -> 1 chỗ theo dõi; key.up bằng tên khác vẫn gỡ đúng
 *  - tên dài (vd "#000...0007:225") được chuẩn hoá -> teardown nhả đúng phím (không cắt cụt)
 *  - gửi sự kiện thất bại: key.down -> nil,err và KHÔNG ghi nhận; key.up -> nil,err và GIỮ bản ghi để teardown nhả lại
 * Bộ phân giải/gửi phím giả lập ở đây (HID thật kiểm riêng ở tests/hidlogic.c). */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

static char rec[8192];
static void add(const char *s){ size_t l=strlen(rec); snprintf(rec+l, sizeof rec - l, "%s", s); }
static int g_fail_up = 0, g_fail_down = 0;
static int g_mods = 0;   /* bit phím bổ trợ đang giữ (giả lập gModsHeld của HID.c) */   /* số lần gửi lỗi còn lại (đếm ngược) */

int moc_hid_key_resolve(const char *name, unsigned *page, unsigned *usage){
    if(name[0]=='#'){ unsigned p,u; char t; if(sscanf(name+1,"%u:%u%c",&p,&u,&t)!=2 || p>0xFFFF || u>0xFFFF) return 0; *page=p; *usage=u; return 1; }
    if(strlen(name)==1){ char c=name[0]; if(c>='a'&&c<='z') c=(char)(c-32); if(c>='A'&&c<='Z'){ *page=7; *usage=4u+(unsigned)(c-'A'); return 1; } }
    if(!strcmp(name,"HOMEBUTTON")){ *page=12; *usage=64; return 1; }
    if(!strcmp(name,"RETURN")){ *page=7; *usage=40; return 1; }
    return 0;
}
int moc_hid_key2(const char *n, int d){
    if(d && g_fail_down){ g_fail_down--; return 1; }
    { unsigned pg, us; if(sscanf(n,"#%u:%u",&pg,&us)==2 && pg==7 && us>=224 && us<=231){ if(d) g_mods |= 1<<(us-224); else g_mods &= ~(1<<(us-224)); } }
    if(!d && g_fail_up){ g_fail_up--; return 1; }
    char b[96]; snprintf(b,sizeof b,"K %s %d\n",n,d); add(b); return 0;
}
void moc_hid_key(const char*n,int d){ (void)moc_hid_key2(n,d); }
int  moc_hid_send_text(const char *s){ char b[128]; snprintf(b,sizeof b,"TXT %s\n",s); add(b); return 0; }
/* dán giả: giữ phím bổ trợ (theo key.down #7:224..231 trong bản ghi) -> 3 */
/* bảng ASCII giả (chữ thường + '\n') để engine kiểm xung đột với phím đang giữ */
int  moc_hid_ascii_usage(unsigned char c, unsigned *u, int *sh){
    if(c>='a'&&c<='z'){ *u=4u+(unsigned)(c-'a'); *sh=0; return 1; }
    if(c=='\n'){ *u=40; *sh=0; return 1; }
    return 0; }
int  moc_hid_paste(int dry){ if(g_mods) return 3; char b[32]; snprintf(b,sizeof b,"PASTE %d\n",dry); add(b); return 0; }
int  moc_hid_available(void){ return 1; }
int  moc_hid_key_known(const char *n){ unsigned p,u; return moc_hid_key_resolve(n,&p,&u); }
void moc_hid_touch(int p,int f,double x,double y){ (void)p;(void)f;(void)x;(void)y; }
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

static int fails = 0;
#define CHECK(c,m) do{ if(!(c)){ fprintf(stderr,"FAIL: %s\nrec:\n%s", m, rec); fails++; } }while(0)

int main(void){
    char out[2048]; int rc;
    /* 1) cùng phím qua nhiều tên -> 1 bản ghi; up bằng tên khác gỡ đúng; không còn gì để teardown nhả */
    rec[0]=0;
    rc = moc_auto_run("assert(key.down('a') and key.down('A') and key.down(7,4) and key.down('#0007:4'))\n"
                      "for i=1,15 do assert(key.down(7,4+i)) end\n"          /* 16 phím khác nhau = đầy */
                      "assert(key.up(7,4))\n"                                  /* gỡ phím 'a' bằng dạng số */
                      "assert(key.down('HOMEBUTTON'))\n"                      /* còn đúng 1 chỗ trống */
                      "local ok,e=key.down(7,225) assert(ok==nil and e:find('tối đa',1,true))\n"
                      "for i=1,15 do assert(key.up(7,4+i)) end assert(key.up('#12:64'))\n", out, sizeof out);
    CHECK(rc==0, out);
    CHECK(strstr(rec,"K #7:4 1") && strstr(rec,"K #7:4 0") && strstr(rec,"K #12:64 1") && !strstr(rec,"K #7:225 1"), "danh tính phím");
    { const char *last = strstr(rec,"K #12:64 0"); CHECK(last && !strstr(last+1,"K #"), "không còn phím nào phải nhả khi kết thúc"); }

    /* 2) tên dài được chuẩn hoá: teardown nhả đúng "#7:225" */
    rec[0]=0;
    rc = moc_auto_run("assert(key.down('#' .. string.rep('0',40) .. '7:225'))", out, sizeof out);
    CHECK(rc==0, out);
    CHECK(strstr(rec,"K #7:225 1\nK #7:225 0\n") != NULL, "tên dài chuẩn hoá + teardown nhả");

    /* 3) key.up gửi lỗi (1 lần) -> nil,err, bản ghi GIỮ -> teardown nhả lại thành công */
    rec[0]=0; g_fail_up = 1;
    rc = moc_auto_run("assert(key.down(7,225)) local ok,e=key.up(7,225) assert(ok==nil and e:find('thất bại',1,true))", out, sizeof out);
    CHECK(rc==0, out);
    CHECK(strcmp(rec,"K #7:225 1\nK #7:225 0\n")==0, "up lỗi -> teardown nhả lại");
    /* 4) key.down gửi lỗi -> nil,err và KHÔNG ghi nhận (teardown không nhả phím chưa từng nhấn) */
    rec[0]=0; g_fail_down = 1;
    rc = moc_auto_run("local ok,e=key.down(7,4) assert(ok==nil and e:find('thất bại',1,true))", out, sizeof out);
    CHECK(rc==0 && rec[0]==0, "down lỗi -> không ghi nhận");

    /* 5) sys.input_text: ASCII -> gõ HID (không đụng clipboard); ngoài ASCII -> kiểm (dry) -> clipboard -> dán native;
          enter -> send_text("\n") (không nhường lượt) */
    rec[0]=0;
    rc = moc_auto_run("assert(not select(2,sys.input_text('abc'))) assert(clipboard.get()=='abc') assert(not select(2,sys.input_text('a\\b\\bXY'))) assert(clipboard.get()=='XY')\n"
                      "assert(not select(2,sys.input_text('Xin chào', true))) assert(clipboard.get()=='Xin chào')", out, sizeof out);
    CHECK(rc==0, out);
    CHECK(strcmp(rec,"PASTE 1\nPASTE 0\nPASTE 1\nPASTE 0\nTXT \b\b\nPASTE 0\nPASTE 1\nPASTE 0\nTXT \n\n")==0, "input_text dán qua bộ nhớ tạm, \\b = xoá lùi");
    /* The pauses of the original: 300 ms before Cmd+V (the application in front has to hear of the new pasteboard first) and after it, 400 ms more before Enter; only backspaces: none. */
    rc = moc_auto_run("local function took(...) local t = sys.mtime() sys.input_text(...) return sys.mtime() - t end\n"
                      "local a, b, c = took('abc'), took('abc', true), took('\\b\\b') assert(a >= 590 and a < 900 and b - a > 350 and c < 100, a .. ' ' .. b .. ' ' .. c)", out, sizeof out);
    CHECK(rc==0, out);
    /* R6-04: phím cần gõ (kể cả RETURN của enter) đang được script giữ -> từ chối TRƯỚC khi gửi / đổi clipboard */
    rec[0]=0;
    rc = moc_auto_run("clipboard.set('giữ') assert(key.down('RETURN'))\n"
                      "local ok,e=sys.input_text('abc', true) assert(ok==nil and e:find('đang giữ phím RETURN',1,true), tostring(e))\n"
                      "ok,e=sys.input_text('đ', true) assert(ok==nil and e:find('RETURN',1,true)) assert(clipboard.get()=='giữ')\n"
                      "assert(not select(2,sys.input_text('abc'))) assert(key.up('RETURN'))\n"
                      "assert(key.down('a')) assert(not select(2,key.send_text('at'))) assert(key.up(7,4))", out, sizeof out);
    CHECK(rc==0, out);
    CHECK(strcmp(rec,"K #7:40 1\nPASTE 1\nPASTE 0\nK #7:40 0\nK #7:4 1\nK #7:4 1\nK #7:4 0\nK #7:23 1\nK #7:23 0\nK #7:4 0\n")==0, "RETURN held: nothing sent; send_text does not look at held keys, like the original");
    /* R5-04: đang giữ Cmd/Shift hoặc V -> từ chối TRƯỚC khi đổi clipboard; không gửi/nhả phím của script */
    rec[0]=0;
    rc = moc_auto_run("clipboard.set('giữ') assert(key.down(7,227))\n"
                      "local ok,e=sys.input_text('đ') assert(ok==nil and e:find('bổ trợ',1,true)) assert(clipboard.get()=='giữ')\n"
                      "assert(key.up(7,227)) assert(key.down('v'))\n"
                      "ok,e=sys.input_text('đ') assert(ok==nil and e:find('phím V',1,true)) assert(clipboard.get()=='giữ')\n"
                      "assert(key.up('V'))", out, sizeof out);
    CHECK(rc==0, out);
    CHECK(strcmp(rec,"K #7:227 1\nK #7:227 0\nK #7:25 1\nK #7:25 0\n")==0, "giữ phím -> không dán, không nhả phím của script");
    /* R5-06: byte 0 / UTF-8 hỏng -> lỗi, không đụng clipboard */
    rec[0]=0;
    rc = moc_auto_run("clipboard.set('giữ') local ok,e=sys.input_text('đ\\0đuôi') assert(ok==nil and e:find('byte 0',1,true))\n"
                      "ok,e=sys.input_text('\\255\\254') assert(ok==nil and e:find('UTF-8',1,true)) assert(clipboard.get()=='giữ')", out, sizeof out);
    CHECK(rc==0 && rec[0]==0, "NUL / UTF-8 hỏng");

    if(fails){ printf("KEYTRACK FAIL (%d)\n", fails); return 1; }
    puts("KEYTRACK OK");
    return 0;
}
