/* zipaes.c — Kiểm thử ZIP MẬT KHẨU / AES-256 THẬT qua backend minizip-ng (iOS/ZipBackend.c).
 * Tự chứa host stub (KHÔNG dùng tests/hoststub.c, dùng ZipBackend.c cho moc_host_zip_*).
 * Phủ: tạo/giải nén ZIP mật khẩu · AES · mật khẩu SAI · archive tiêu chuẩn · Unicode filename ·
 * CRC (sai pw → lỗi) · chống ZIP-slip (engine) · entry lớn (RAM). An toàn: engine giữ zip-slip/bomb. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <signal.h>
#include <sys/resource.h>
#include "Bridge.h"

/* Các host stub cơ bản do file này cấp; phần còn lại (random/device/clip/dialog/http/cfversion...)
 * lấy từ tests/hoststub.c (biên dịch với -DMOC_NO_HOSTSTUB_ZIP để BỎ zarc, dùng ZipBackend.c THẬT). */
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
/* moc_host_zip_* đến từ iOS/ZipBackend.c (minizip-ng THẬT). */

static const char *BODY =
    /* ===== 1) Tạo ZIP AES có mật khẩu (Unicode filename + entry lớn) ===== */
    "local pw='Mật-khẩu#2024'\n"
    "local z = assert(zip.open(D..'/aes.zip', zip.CREATE | zip.EXCL, pw))\n"   /* aes mặc định=true */
    "assert(z:add('Mộc/tài liệu.txt', 'Xin chào — AES 🔐'))\n"
    "local big = string.rep('ABCDabcd0123', 200000)\n"                          /* ~2.3 MiB */
    "assert(z:add('data/big.bin', big))\n"
    "assert(z:add('ascii.txt', 'plain ascii'))\n"
    "z:close()\n"
    /* ===== 2) Mở lại + mật khẩu ĐÚNG → đọc, kiểm Unicode + nội dung + entry lớn ===== */
    "local r = assert(zip.open(D..'/aes.zip', zip.RDONLY, pw))\n"
    "assert(r:count()==3, 'count='..r:count())\n"
    "local byname={} for i=1,r:count() do byname[r:name(i)]=i end\n"
    "assert(byname['Mộc/tài liệu.txt'], 'Unicode filename mất: '..table.concat((function() local t={} for i=1,r:count() do t[i]=r:name(i) end return t end)(),'|'))\n"
    "assert(r:read(byname['Mộc/tài liệu.txt'])=='Xin chào — AES 🔐', 'nội dung Unicode sai')\n"
    "assert(r:read(byname['data/big.bin'])==big, 'entry lớn (AES+deflate) round-trip sai')\n"
    "assert(r:size(byname['data/big.bin'])==#big, 'size entry lớn sai')\n"
    "assert(r:read(byname['ascii.txt'])=='plain ascii', 'ascii sai')\n"
    "r:close()\n"
    /* ===== 3) Mật khẩu SAI → đọc LỖI gọn (CRC), không crash ===== */
    "local rw = assert(zip.open(D..'/aes.zip', zip.RDONLY, 'SAI-password'))\n"
    "assert(rw:count()==3, 'count vẫn đọc được từ central dir')\n"
    "local ok,err = pcall(function() return rw:read(1) end)\n"
    "assert(not ok and tostring(err):find('zip:read giải nén thất bại',1,true), 'mật khẩu SAI phải khiến read lỗi (CRC/auth)')\n"
    "rw:close()\n"
    /* ===== 4) KHÔNG mật khẩu trên archive mã hoá → đọc LỖI ===== */
    "local rn = assert(zip.open(D..'/aes.zip', zip.RDONLY))\n"
    "ok,err=pcall(function() return rn:read(1) end) assert(not ok and tostring(err):find('zip:read giải nén thất bại',1,true), 'thiếu mật khẩu phải lỗi')\n"
    "rn:close()\n"
    /* ===== 5) Archive TIÊU CHUẨN (không mã hoá) vẫn đọc/ghi bình thường ===== */
    "local s = assert(zip.open(D..'/std.zip', zip.CREATE | zip.EXCL))\n"       /* không mật khẩu */
    "assert(s:add('a.txt','hello')) assert(s:add('b/c.txt','world')) s:close()\n"
    "local s2 = assert(zip.open(D..'/std.zip'))\n"
    "assert(s2:count()==2 and s2:read(1)=='hello' and s2:read(2)=='world', 'std zip đọc')\n"
    "local ed=D..'/stdout' assert(s2:extract(ed)==2, 'extract std') s2:close()\n"
    "assert(file.read(ed..'/a.txt')=='hello', 'extract nội dung std')\n"
    /* ===== 6) Chống ZIP-SLIP (engine) trên backend THẬT ===== */
    "local ev = assert(zip.open(D..'/evil.zip', zip.CREATE | zip.EXCL))\n"
    "assert(ev:add('../evil.txt','pwned')) ev:close()\n"
    "local evr = assert(zip.open(D..'/evil.zip'))\n"
    "local sok, serr = pcall(function() return evr:extract(D..'/evout') end)\n"
    "assert(not sok and tostring(serr):find('zip%-slip'), 'zip-slip KHÔNG bị chặn: '..tostring(serr))\n"
    "evr:close()\n"
    "assert(not file.exists(D..'/evil.txt'), 'file thoát sandbox đã bị ghi!')\n"
    /* ===== 7) AES + extract đúng (giải nén file mã hoá ra đĩa) ===== */
    "local ax = assert(zip.open(D..'/aes.zip', zip.RDONLY, 'Mật-khẩu#2024'))\n"
    "local ae = D..'/aesout' assert(ax:extract(ae)==3, 'extract aes') ax:close()\n"
    "assert(file.read(ae..'/ascii.txt')=='plain ascii', 'extract aes nội dung')\n"

    "assert(zip.open(D..'/std.zip',zip.CREATE | zip.EXCL)==nil)\n"
    "local m=assert(zip.open(D..'/many.zip',zip.CREATE | zip.EXCL))\n"
    "for i=1,33 do assert(m:add('f'..i,i==17 and '' or tostring(i))) end assert(m:close())\n"
    "m=assert(zip.open(D..'/many.zip')) assert(m:count()==33)\n"
    "for i=33,1,-1 do local v=i==17 and '' or tostring(i) assert(m:name(i)=='f'..i and m:size(i)==#v and m:read(i)==v) end assert(m:close())\n"
    /* ===== 8) file.unzip: password first, nothing written; a file cut off is an error; names are made relative ===== */
    "assert(file.write(D..'/t.txt','T')) assert(file.zip(D..'/pw.zip', D..'/t.txt', 'pw') and file.zip(D..'/no.zip', { D..'/t.txt', { D..'/t.txt', 'sub/u.txt' } }))\n"
    "local ok, e = file.unzip(D..'/pw.zip', D..'/p1') assert(ok==false and e=='File is password protected' and not file.exists(D..'/p1'), e)\n"
    "ok, e = file.unzip(D..'/pw.zip', D..'/p1', 'xx') assert(ok==false and e=='Invalid password' and not file.exists(D..'/p1'), e)\n"
    "assert(file.unzip(D..'/pw.zip', D..'/p1', 'pw') and file.read(D..'/p1/t.txt')=='T' and file.unzip(D..'/no.zip', D..'/p2', 'xx') and file.read(D..'/p2/sub/u.txt')=='T')\n"
    "local whole = file.read(D..'/no.zip') for _, n in ipairs{10, 40, #whole//2, #whole-1} do assert(file.write(D..'/cut.zip', whole:sub(1,n))) ok, e = file.unzip(D..'/cut.zip', D..'/p3') assert(ok==false and e:find('failed to open zip file') and not file.exists(D..'/p3'), n..tostring(e)) assert(zip.open(D..'/cut.zip')==nil) end\n"
    "assert(file.unzip(D..'/evil.zip', D..'/p4') and file.read(D..'/p4/evil.txt')=='pwned' and not file.exists(D..'/evil.txt'))\n"
    /* no limit on the size of a file, of all files or on their number; rights, dates and links (24 Dec 2026: the first versions stopped at 64 MB, 256 MB and 20,000) */
    "do local S = D..'/big' file.mkdir_p(S) local f = io.open(S..'/f', 'wb') for i = 1, 70 do f:write(('\\0'):rep(1048576)) end f:close() lfs.touch(S..'/f', 1500000000, 1600000000) sys.lchmod(S..'/f', 384)\n"
    "  assert(file.zip(S..'/a.zip', { { S..'/f', 'one' }, { S..'/f', 'two' }, { S..'/f', 'three' }, { S..'/f', 'four' } })) assert(file.unzip(S..'/a.zip', S..'/o'))\n"
    "  for _, n in ipairs { 'one', 'two', 'three', 'four' } do assert(file.size(S..'/o/'..n) == 70 << 20 and lfs.attributes(S..'/o/'..n, 'modification') == 1600000000, n) end file.remove(S..'/o') file.remove(S..'/f')\n"
    "  assert(file.write(S..'/s', 'x')) local l = {} for i = 1, 21000 do l[i] = { S..'/s', ('%d/%d'):format(i % 100, i) } end assert(file.zip(S..'/m.zip', l) and file.unzip(S..'/m.zip', S..'/m') and file.read(S..'/m/0/21000') == 'x' and file.read(S..'/m/99/99') == 'x')\n"
    "  local z = file.read(S..'/a.zip') local i = z:find('PK\\1\\2', 1, true) local made, need, flag, how = string.unpack('<I2I2I2I2', z, i + 4) assert(made == 19 << 8 and need == 45 and flag == 2058 and how == 8 and string.unpack('<I4', z, i + 38) == 0x81800000)\n"
    "  assert(file.zip(S..'/p.zip', S..'/s', 'pw')) z = file.read(S..'/p.zip') assert(string.unpack('<I2I2', z, z:find('PK\\1\\2', 1, true) + 8) == 2059 and select(2, string.unpack('<I2I2', z, z:find('PK\\1\\2', 1, true) + 8)) == 8, 'the classic encryption') assert(string.unpack('<I2', z, z:find('PK\\1\\2', 1, true) + 30) == 20, 'sizes only, no digest') end\n"
    /* archives of other programs, observed 24 Dec 2026: names of DOS and Windows, links and folders that are in the way, folders of the target behind a link */
    "do local S = D..'/names' file.mkdir_p(S) local function make(p, list) local a, c, off = {}, {}, 0 for _, e in ipairs(list) do local n, d, k = e[1], e[2], utils.crc32(e[2]) if type(k) == 'string' then k = tonumber(k, 16) end\n"
    "    local h = string.pack('<c4I2I2I2I2I2I4I4I4I2I2', 'PK\\3\\4', 20, 0, 0, 0x6000, 0x5261, k, #d, #d, #n, 0)..n..d a[#a + 1] = h c[#c + 1] = string.pack('<c4I2I2I2I2I2I2I4I4I4I2I2I2I2I2I4I4', 'PK\\1\\2', e.by or 0x0314, 20, 0, 0, 0x6000, 0x5261, k, #d, #d, #n, 0, 0, 0, 0, (e.mode or 0x81A4) << 16, off)..n off = off + #h end\n"
    "    local z = table.concat(c) assert(file.write(p, table.concat(a)..z..string.pack('<c4I2I2I2I2I4I4I2', 'PK\\5\\6', 0, 0, #list, #list, #z, off, 0))) end\n"
    "  make(S..'/dos.zip', { { 'caf\\130', '1', by = 20 }, { '\\129\\154x', '2', by = 20 }, { 'plain', '3', by = 20 }, { 't\\225\\187\\135p', '4' }, { 'x\\214\\208', '5' } }) assert(file.unzip(S..'/dos.zip', S..'/dos'))\n"
    "  for n, v in pairs { ['caf\\195\\169'] = '1', ['\\195\\188\\195\\156x'] = '2', plain = '3', ['t\\225\\187\\135p'] = '4', ['78d6d0'] = '5' } do assert(file.read(S..'/dos/'..n) == v, n) end\n"
    "  make(S..'/l.zip', { { 'f', 'eff' }, { 'ln', 'f', mode = 0xA1ED }, { 'd/x', 'xx' }, { 'last', 'l' } }) for i, before in ipairs { function(o) lfs.link('nowhere', o..'/ln', true) end, function(o) file.write(o..'/ln', 'was') end, function(o) file.mkdir_p(o..'/ln/in') end } do\n"
    "    local o = S..'/l'..i file.mkdir_p(o) before(o) assert(file.unzip(S..'/l.zip', o)) assert(lfs.symlinkattributes(o..'/ln', 'target') == 'f' and file.read(o..'/last') == 'l') end\n"
    "  make(S..'/no.zip', { { 'none', '', mode = 0xA1ED }, { 'long', ('x'):rep(5000), mode = 0xA1ED }, { 'last', 'l' } }) file.mkdir_p(S..'/no/long') file.write(S..'/no/none', 'kept') file.write(S..'/no/long/in', 'kept') assert(file.unzip(S..'/no.zip', S..'/no'))\n"
    "  assert(file.read(S..'/no/none') == 'kept' and file.read(S..'/no/long/in') == 'kept' and file.read(S..'/no/last') == 'l', 'a link that cannot be made takes nothing away') for _, n in ipairs(file.list(S..'/no')) do assert(not n:find('moctmp'), n) end\n"
    "  file.mkdir_p(S..'/real') lfs.link('real', S..'/way', true) assert(file.unzip(S..'/l.zip', S..'/way')) assert(lfs.attributes(S..'/real/f', 'permissions') == 'rwxr-xr-x' and lfs.symlinkattributes(S..'/way', 'mode') == 'link')\n"
    "  file.mkdir_p(S..'/busy/f') assert(file.unzip(S..'/l.zip', S..'/busy')) assert(lfs.attributes(S..'/busy/f', 'mode') == 'directory' and file.read(S..'/busy/last') == 'l')\n"
    "  file.write(S..'/z1', 'x') lfs.link('later.zip', S..'/k.zip', true) assert(file.zip(S..'/k.zip', S..'/z1')) assert(lfs.symlinkattributes(S..'/k.zip', 'mode') == 'link' and file.exists(S..'/later.zip') == 'file') assert(file.zip(S..'/k.zip', S..'/z1') and lfs.symlinkattributes(S..'/k.zip', 'mode') == 'link') end\n"
    "sys.log('first part done')\n";

int main(void){
    char tmpl[]="/tmp/moc-zipaes.XXXXXX";
    char *dir = mkdtemp(tmpl);
    if(!dir){ fprintf(stderr,"zipaes: mkdtemp\n"); return 2; }
    char header[128]; snprintf(header,sizeof header,"local D = '%s'\n", dir);
    size_t need=strlen(header)+strlen(BODY)+1;
    char *script=(char*)malloc(need);
    if(!script){ return 2; }
    memcpy(script,header,strlen(header)); memcpy(script+strlen(header),BODY,strlen(BODY)+1);
    char out[2048];
    int rc = moc_auto_run(script, out, sizeof out);
    free(script);
    if(rc) fprintf(stderr,"zipaes LỖI: %s\n", out);
    /* A disk that is full just when the last buffer is written: the new archive is no archive, the old one has to stay. The limit of the file size plays the full disk. */
    for(int size = 21000; !rc && size <= 200000; size += 15500){
        char full[1600]; snprintf(full,sizeof full,"local D, size = '%s', %d local p = D..'/full.zip'\n"
            "local ok = file.zip(p, D..'/noise'..size) assert(ok == false, 'reported as done') assert(file.read(p) == 'the old one', 'the old archive is gone') assert(not file.exists(p..'.moc-tmp')) assert(file.write(D..'/w', ('x'):rep(size)) == false and file.append(D..'/w', ('x'):rep(size)) == false, 'a short write')\n", dir, size);
        char make[400]; snprintf(make,sizeof make,"local D, size = '%s', %d math.randomseed(7) local d = {} for i = 1, size do d[i] = string.char(math.random(0, 255)) end assert(file.write(D..'/noise'..size, table.concat(d)) and file.write(D..'/full.zip', 'the old one'))", dir, size);
        if((rc = moc_auto_run(make, out, sizeof out))){ fprintf(stderr,"zipaes LỖI: %s\n", out); break; }
        struct rlimit was, now; getrlimit(RLIMIT_FSIZE,&was); now = was; now.rlim_cur = (rlim_t)size - 500; signal(SIGXFSZ,SIG_IGN); setrlimit(RLIMIT_FSIZE,&now);
        rc = moc_auto_run(full, out, sizeof out); setrlimit(RLIMIT_FSIZE,&was);
        if(rc) fprintf(stderr,"zipaes LỖI: full disk, %d bytes: %s\n", size, out); else if(size + 15500 > 200000) puts("ZIPAES OK");
    }
    char cmd[256]; snprintf(cmd,sizeof cmd,"rm -rf '%s'", dir); if(system(cmd)){}
    return rc?1:0;
}
