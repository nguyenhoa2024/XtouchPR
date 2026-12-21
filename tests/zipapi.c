/* Kiểm namespace zip.* (object-model) trong AutoBridge.c, dùng host tham chiếu STORE ở hoststub.c.
   Kiểm MARSHALING Lua↔C + LOGIC an toàn tầng C: tạo/đọc/đọc-byte/extract/add_file + CHẶN zip-slip.
   Trên iOS host THẬT = ZIPFoundation (deflate) ở iOS/ZipHost.swift — KHÔNG test ở đây (cần macOS).
   Link cùng tests/hoststub.c. Chạy qua run-automation.sh. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ printf("%s\n", m); }  /* print/sys.log → stdout */
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}

static const char *BODY =
    "local zf = dir..'/a.zip'\n"
    /* 1) tạo archive + add (string) + add_file (từ file thật) */
    "local a = assert(zip.open(zf, zip.CREATE | zip.EXCL))\n"
    "assert(a:add('hello.txt','Hello XtouchPR'))\n"
    "assert(a:add('sub/x.bin', string.char(1,2,3,0,255)))\n"
    "assert(file.writes(dir..'/src.txt','SELFDATA'))\n"
    "assert(a:add_file('self.txt', dir..'/src.txt'))\n"
    "a:close()\n"
    /* 2) mở lại RDONLY (mặc định) → đếm/tên/đọc */
    "local b = assert(zip.open(zf))\n"
    "assert(b:count()==3, 'count='..b:count())\n"
    "assert(b:num_entries()==3,'num_entries sai')\n"
    "local idx={} for i=1,b:count() do idx[b:name(i)]=i end\n"
    "assert(idx['hello.txt'] and idx['sub/x.bin'] and idx['self.txt'],'thiếu tên entry')\n"
    "assert(b:read(idx['hello.txt'])=='Hello XtouchPR','nội dung hello sai')\n"
    "assert(#b:read(idx['sub/x.bin'])==5,'độ dài binary sai')\n"
    "assert(b:read(idx['self.txt'])=='SELFDATA','add_file nội dung sai')\n"
    "assert(b:size(idx['hello.txt'])==14,'size sai='..b:size(idx['hello.txt']))\n"
    /* 3) extract an toàn */
    "local ed = dir..'/out'\n"
    "local n = b:extract(ed)\n"
    "assert(n==3, 'extract n='..tostring(n))\n"
    "assert(file.reads(ed..'/hello.txt')=='Hello XtouchPR','extract hello sai')\n"
    "assert(file.reads(ed..'/sub/x.bin'),'extract sub thiếu')\n"
    "assert(file.reads(ed..'/self.txt')=='SELFDATA','extract self sai')\n"
    "b:close()\n"
    /* 4) CHẶN zip-slip: entry '../evil.txt' phải khiến extract LỖI */
    "local zf2 = dir..'/evil.zip'\n"
    "local c = assert(zip.open(zf2, zip.CREATE))\n"
    "assert(c:add('../evil.txt','pwned'))\n"
    "c:close()\n"
    "local d = assert(zip.open(zf2))\n"
    "local ok, err = pcall(function() d:extract(dir..'/out2') end)\n"
    "assert(not ok, 'zip-slip KHÔNG bị chặn!')\n"
    "assert(tostring(err):find('zip%-slip'), 'lỗi không phải zip-slip: '..tostring(err))\n"
    "d:close()\n"
    /* 4b) phòng thủ 2 TẦNG: ADD chặn absolute '/'+backslash '\\'; EXTRACT (zip_safe_join) chặn '..' */
    /* tầng ADD: absolute + backslash bị từ chối NGAY khi thêm */
    "do local zf3=dir..'/slipadd.zip' local w=assert(zip.open(zf3,zip.CREATE))\n"
    "  assert(w:add('../ok_tai_add','x'))\n"                                  /* '..' tương đối: add CHO PHÉP (extract chặn) */
    "  assert(not pcall(function() w:add('/etc/evil','x') end),'absolute phải bị chặn ở add')\n"
    "  assert(not pcall(function() w:add('a\\\\..\\\\evil','x') end),'backslash phải bị chặn ở add')\n"
    "  w:close() file.remove(zf3) end\n"
    /* tầng EXTRACT: '..' GIỮA path (add cho phép) phải bị zip_safe_join chặn khi giải nén */
    "do local zf3=dir..'/slipext.zip' local w=assert(zip.open(zf3,zip.CREATE))\n"
    "  assert(w:add('a/../../evil','x')) w:close()\n"
    "  local r=assert(zip.open(zf3))\n"
    "  local ok2,e2=pcall(function() r:extract(dir..'/slipout') end)\n"
    "  r:close() file.remove(zf3)\n"
    "  assert(not ok2 and tostring(e2):find('zip%-slip'),'..giữa path không bị chặn khi extract: '..tostring(e2)) end\n"
    /* 5) đóng 2 lần an toàn + thao tác sau close phải lỗi */
    "local e = assert(zip.open(zf)); e:close()\n"
    "assert(not pcall(function() return e:count() end), 'dùng sau close phải lỗi')\n"
    "assert(not file.reads(dir..'/evil.txt'))\n"
    "local raw=assert(file.reads(zf))\n"
    "local function reject(bytes)\n"
    "  local path=dir..'/bad.zip'\n"
    "  assert(file.writes(path,bytes))\n"
    "  assert(not zip.open(path))\n"
    "end\n"
    "reject('bad archive')\n"
    "reject(raw:sub(1,-2))\n"
    "reject((raw:gsub('Hello XtouchPR','Jello XtouchPR',1)))\n"
    "local p=dir..'/unicode.zip'\n"
    "local z=assert(zip.open(p,zip.CREATE))\n"
    "local big=('a'):rep(4194303)\n"
    "assert(z:add('Đà Nẵng/猫.txt',big))\n"
    "assert(z:add('two',big))\n"
    "assert(z:add('three','abc'))\n"
    "assert(not pcall(z.add,z,'over',big..'xx'))\n"
    "z:close()\n"
    "z=assert(zip.open(p))\n"
    "assert(z:name(1)=='Đà Nẵng/猫.txt' and z:read(1)==big)\n"
    "local ok,msg=pcall(z.extract,z,dir..'/budget')\n"
    "assert(not ok and tostring(msg):find('ngân sách tổng'),tostring(msg))\n"
    "assert(not file.reads(dir..'/budget/three'))\n"
    "z:close()\n"
    "assert(type(screen.ocr_detail)=='function' and not pcall(screen.ocr_detail,9))\n"
    "assert(not pcall(crypto.keygen,129))\n"
    "assert(not pcall(crypto.encrypt,'aes-gcm',('k'):rep(16),'','bad'))\n"
    "assert(not pcall(crypto.decrypt,'aes-gcm',('k'):rep(16),'short'))\n"
    "sys.log('ZIPAPI OK')\n";

int main(void){
    char tmpl[] = "/tmp/zipapiXXXXXX";
    char *dir = mkdtemp(tmpl);
    if(!dir){ fprintf(stderr,"mkdtemp thất bại\n"); return 2; }
    char script[8192], out[1024];
    snprintf(script, sizeof script, "local dir=%s%s%s\n%s", "'", dir, "'", BODY);
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc){ fprintf(stderr,"zipapi LỖI: %s\n", out); }
    char cmd[256]; snprintf(cmd,sizeof cmd,"rm -rf '%s'", dir); int _ignored = system(cmd); (void)_ignored;
    return rc ? 1 : 0;
}
