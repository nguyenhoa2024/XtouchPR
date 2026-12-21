/* Kiểm tra namespace file (C thuần POSIX) trong AutoBridge.c.
   Chạy trong thư mục tạm do harness truyền (argv[1]) hoặc mkdtemp.
   Chạy từ gốc repo qua tests/run-automation.sh. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <unistd.h>
#include <sys/stat.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

static char rec[8192];
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ strncat(rec,m,sizeof(rec)-strlen(rec)-1); strncat(rec,"\n",sizeof(rec)-strlen(rec)-1); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;(void)w;(void)h;(void)r;return 1;}

int main(int argc, char **argv){
    char base[1024];
    if(argc>1){ snprintf(base,sizeof base,"%s/fileapi_data",argv[1]); }
    else { char t[]="/tmp/moc-fileapi.XXXXXX"; if(!mkdtemp(t)){ perror("mkdtemp"); return 2; } snprintf(base,sizeof base,"%s",t); }

    if(argc>1 && mkdir(base,0700)){ perror("mkdir"); return 2; }
    char linkpath[1100];
    snprintf(linkpath,sizeof linkpath,"%s/link",base);
    if(symlink("a.txt",linkpath)){ perror("symlink"); return 2; }
    char script[20000];
    snprintf(script,sizeof script,
        "local d=[[%s]]\n"
        "assert(file.mkdir(d..'/sub/deep'))\n"           /* mkdir đệ quy */
        "assert(file.is_dir(d..'/sub/deep'))\n"
        "assert(file.write(d..'/a.txt','hello'))\n"
        "local link=d..'/link'\n"
        "assert(lfs.attributes(link,'mode')=='file')\n"
        "assert(lfs.symlinkattributes(link,'mode')=='link','symlink mode')\n"
        "assert(require('posix').lstat(link).type=='link')\n"
        "assert(file.remove(link))\n"
        "assert(file.exists(d..'/a.txt'))\n"
        "assert(file.read(d..'/a.txt')=='hello')\n"
        "assert(file.append(d..'/a.txt',' world'))\n"
        "assert(file.read(d..'/a.txt')=='hello world')\n"
        "assert(file.size(d..'/a.txt')==11)\n"
        "assert(not file.is_dir(d..'/a.txt'))\n"
        "local bin='x'..string.char(0)..'y'\n"           /* nhị phân có \\0 */
        "assert(file.write(d..'/b.bin',bin))\n"
        "assert(file.read(d..'/b.bin')==bin)\n"
        "local names=file.list(d) local set={}\n"
        "for _,n in ipairs(names) do set[n]=true end\n"
        "assert(set['a.txt'] and set['b.bin'] and set['sub'])\n"
        "assert(file.remove(d..'/a.txt'))\n"
        "assert(not file.exists(d..'/a.txt'))\n"
        "local v,e=file.read(d..'/khong-co')\n"          /* đọc thiếu -> nil,err */
        "assert(v==nil and type(e)=='string')\n"
        /* copy / move */
        "assert(file.write(d..'/c.txt','data'))\n"
        "assert(file.copy(d..'/c.txt', d..'/c2.txt'))\n"
        "assert(file.exists(d..'/c.txt') and file.read(d..'/c2.txt')=='data')\n"
        "assert(file.move(d..'/c2.txt', d..'/c3.txt'))\n"
        "assert(not file.exists(d..'/c2.txt') and file.read(d..'/c3.txt')=='data')\n"
        "local cv,ce=file.copy(d..'/khong-co', d..'/x.txt')\n"  /* nguồn thiếu -> nil,err */
        "assert(cv==nil and type(ce)=='string')\n"
        "assert(not file.exists(d..'/x.txt'))\n"               /* copy lỗi KHÔNG tạo dst rỗng */
        /* copy(path,path) phải an toàn, không cắt cụt nguồn */
        "assert(file.write(d..'/same.txt','keepme'))\n"
        "assert(file.copy(d..'/same.txt', d..'/same.txt'))\n"
        "assert(file.read(d..'/same.txt')=='keepme')\n"
        /* copy lỗi KHÔNG hủy dst đã tồn tại */
        "assert(file.write(d..'/old.txt','OLD'))\n"
        "local ov=file.copy(d..'/khong-co', d..'/old.txt')\n"
        "assert(ov==nil and file.read(d..'/old.txt')=='OLD')\n"
        /* touch: tạo tệp rỗng khi chưa có; giữ nội dung + cập nhật mtime khi đã có */
        "assert(file.touch(d..'/t.txt') and file.exists(d..'/t.txt') and file.size(d..'/t.txt')==0)\n"
        "assert(file.write(d..'/t2.txt','abc') and file.touch(d..'/t2.txt') and file.read(d..'/t2.txt')=='abc')\n"
        /* read_lines: bỏ \\r cuối dòng, không cần newline cuối */
        "assert(file.write(d..'/lines.txt','l1\\nl2\\r\\nl3'))\n"
        "local ln=file.read_lines(d..'/lines.txt')\n"
        "assert(#ln==3 and ln[1]=='l1' and ln[2]=='l2' and ln[3]=='l3')\n"
        "assert(file.write(d..'/lines2.txt','a\\nb\\n'))\n"    /* newline cuối -> không sinh dòng rỗng */
        "local ln2=file.read_lines(d..'/lines2.txt')\n"
        "assert(#ln2==2 and ln2[1]=='a' and ln2[2]=='b')\n"
        "local dv,de=file.read_lines(d)\n"                    /* thư mục -> nil,err */
        "assert(dv==nil and type(de)=='string')\n"
        /* string helpers (PRELUDE) */
        "local t=sys.mtime(); sys.sleep(0.001); assert(sys.mtime()>=t+1)\n"
        "assert(not pcall(sys.sleep,-1) and not pcall(sys.sleep,math.huge))\n"
        "assert(require('posix.unistd').sleep(0)==0)\n"
        "assert(('  hi  '):trim()=='hi')\n"
        "assert(('xxhi'):ltrim()=='xxhi')\n"
        "assert(('a.b.c'):starts_with('a.'))\n"
        "assert(('a.b.c'):ends_with('.c'))\n"
        "assert(('a.b.c'):contains('b'))\n"
        "assert(('a,,b'):explode(',')[2]=='')\n"
        "assert(('abc'):starts('ab') and ('abc'):ends('bc'))\n"
        "assert(('aBC'):capitalize()=='ABC' and (''):capitalize()=='')\n"
        "assert(('  hello   lua 5'):title()=='  Hello   Lua 5' and ('đẹp'):title()=='đẹp')\n"
        "local parts=('a,b,,c'):split(',')\n"
        "assert(#parts==4 and parts[1]=='a' and parts[3]=='' and parts[4]=='c')\n"
        "local chars=('abc'):split('')\n"
        "assert(#chars==3 and chars[2]=='b')\n"
        "local u=('\\xc3\\xa1b'):split('')\n"              /* 'áb' UTF-8: á=2 byte, b=1 -> 2 ký tự */
        "assert(#u==2 and u[1]=='\\xc3\\xa1' and u[2]=='b')\n"
        /* join (đối xứng split) + count */
        "assert(string.join({'a','b','c'},'-')=='a-b-c')\n"
        "assert(string.join({1,2,3})=='1,2,3')\n"               /* ép tostring + sep mặc định */
        "assert(string.join({})=='')\n"
        "assert(string.join(('a,b,,c'):split(','),'|')=='a|b||c')\n"  /* split rồi join khôi phục cấu trúc */
        "assert(('abcabc'):count('bc')==2 and ('aaa'):count('aa')==1 and ('x'):count('')==0)\n"
        /* replace (plain, mọi lần) */
        "assert(('a.b.c'):replace('.','/')=='a/b/c')\n"
        "assert(('aaa'):replace('aa','b')=='ba')\n"         /* không chồng lấn */
        "assert(('xyz'):replace('q','Q')=='xyz')\n"
        "assert(('xyz'):replace('','Q')=='xyz')\n"           /* find rỗng -> giữ nguyên */
        /* pad */
        "assert(('7'):pad_left(3,'0')=='007')\n"
        "assert(('7'):pad_right(3)=='7  ')\n"
        "assert(('toolong'):pad_left(3)=='toolong')\n"       /* đã đủ dài -> giữ nguyên */
        /* pad đếm theo ký tự UTF-8 (tiếng Việt): á=1 ký tự (2 byte) */
        "assert(('\\xc3\\xa1'):pad_left(3,'0')=='00\\xc3\\xa1')\n"
        "assert(('x'):pad_left(3,'\\xc4\\x91')=='\\xc4\\x91\\xc4\\x91x')\n"  /* ch='đ' 1 ký tự UTF-8 */
        /* lines (khớp file.read_lines) */
        "local L1=('a\\nb\\r\\nc'):lines()\n"
        "assert(#L1==3 and L1[1]=='a' and L1[2]=='b' and L1[3]=='c')\n"
        "local L2=('a\\nb\\n'):lines()\n"
        "assert(#L2==2 and L2[1]=='a' and L2[2]=='b')\n"      /* newline cuối không sinh dòng rỗng */
        "local L3=('a\\n\\n'):lines()\n"
        "assert(#L3==2 and L3[1]=='a' and L3[2]=='')\n"       /* dòng rỗng giữa được giữ */
        /* file line-ops (PRELUDE, parity XXTouch) */
        "assert(file.write(d..'/lo.txt','one\\ntwo\\nthree\\n'))\n"
        "assert(file.line_count(d..'/lo.txt')==3)\n"
        "assert(file.get_line(d..'/lo.txt',2)=='two')\n"
        "local gl=file.get_lines(d..'/lo.txt') assert(#gl==3 and gl[3]=='three')\n"
        "assert(file.set_line(d..'/lo.txt',2,'TWO'))\n"
        "assert(file.get_line(d..'/lo.txt',2)=='TWO')\n"
        "assert(file.insert_line(d..'/lo.txt',1,'zero'))\n"
        "assert(file.line_count(d..'/lo.txt')==4 and file.get_line(d..'/lo.txt',1)=='zero')\n"
        "assert(file.insert_line(d..'/lo.txt','APPEND'))\n"          /* dạng (path,text) -> chèn cuối */
        "assert(file.get_line(d..'/lo.txt',5)=='APPEND')\n"
        "assert(file.remove_line(d..'/lo.txt',1))\n"
        "assert(file.get_line(d..'/lo.txt',1)=='one')\n"
        /* set_lines/insert_lines (dạng bó, parity XXTouch) */
        "assert(file.write(d..'/lb.txt','a\\nb\\nc\\nd'))\n"
        "assert(file.set_lines(d..'/lb.txt',2,{'B','C'}))\n"
        "assert(file.get_line(d..'/lb.txt',2)=='B' and file.get_line(d..'/lb.txt',3)=='C' and file.get_line(d..'/lb.txt',4)=='d')\n"
        "assert(file.insert_lines(d..'/lb.txt',2,{'x','y'}))\n"
        "assert(file.line_count(d..'/lb.txt')==6 and file.get_line(d..'/lb.txt',2)=='x' and file.get_line(d..'/lb.txt',3)=='y' and file.get_line(d..'/lb.txt',4)=='B')\n"
        "assert(file.insert_lines(d..'/lb.txt',{'z1','z2'}))\n"       /* dạng (path,lines) -> chèn cuối */
        "assert(file.line_count(d..'/lb.txt')==8 and file.get_line(d..'/lb.txt',8)=='z2')\n"
        "local slv,sle=file.set_lines(d..'/lb.txt',2,'nottable')\n"  /* lines không phải bảng -> nil,err */
        "assert(slv==nil and type(sle)=='string')\n"
        /* NGUYÊN TỬ: set_lines vượt phạm vi -> nil,err VÀ tệp KHÔNG đổi (không ghi dở) */
        "do local before=file.read(d..'/lb.txt')\n"
        "  local ov,oe=file.set_lines(d..'/lb.txt',7,{'X','Y','Z'})\n"  /* 7..9 > 8 dòng -> ngoài phạm vi */
        "  assert(ov==nil and type(oe)=='string')\n"
        "  assert(file.read(d..'/lb.txt')==before) end\n"              /* giữ nguyên */
        "do local tv,te=file.set_lines(d..'/lb.txt',{},{'X'}) assert(tv==nil and type(te)=='string') end\n"  /* n là bảng -> nil,err, không crash */
        "local sv,se=file.set_line(d..'/lo.txt',99,'x')\n"           /* ngoài phạm vi -> nil,err */
        "assert(sv==nil and type(se)=='string')\n"
        "local rv,re=file.remove_line(d..'/khong-co',1)\n"          /* tệp thiếu -> nil,err */
        "assert(rv==nil and type(re)=='string')\n"
        /* GIỮ CRLF khi sửa 1 dòng (không viết lại toàn bộ kiểu xuống dòng) */
        "assert(file.write(d..'/crlf.txt','a\\r\\nb\\r\\nc\\r\\n'))\n"
        "assert(file.set_line(d..'/crlf.txt',2,'B'))\n"
        "assert(file.read(d..'/crlf.txt')=='a\\r\\nB\\r\\nc\\r\\n')\n"
        /* GIỮ trạng thái không-có-newline-cuối */
        "assert(file.write(d..'/noeol.txt','x\\ny'))\n"
        "assert(file.set_line(d..'/noeol.txt',1,'X'))\n"
        "assert(file.read(d..'/noeol.txt')=='X\\ny')\n"
        /* chỉ số KHÔNG nguyên -> nil,err (không ghi bừa) */
        "local iv,ie=file.set_line(d..'/noeol.txt',1.5,'z')\n"
        "assert(iv==nil and type(ie)=='string' and file.read(d..'/noeol.txt')=='X\\ny')\n"
        /* insert vào tệp CHƯA tồn tại -> tạo mới (an toàn, không phá gì) */
        "assert(file.insert_line(d..'/new.txt','first'))\n"
        "assert(file.read(d..'/new.txt')=='first\\n')\n"
        /* GIỮ separator theo TỪNG dòng trong tệp hỗn hợp CRLF/LF (chỉ dòng sửa đổi) */
        "assert(file.write(d..'/mix.txt','a\\r\\nb\\nc'))\n"
        "assert(file.set_line(d..'/mix.txt',1,'A'))\n"
        "assert(file.read(d..'/mix.txt')=='A\\r\\nb\\nc')\n"       /* sep sau b/c không bị đổi */
        /* dòng rỗng cuối: append '' vào 'a' -> đọc lại thành 2 dòng {a,''} (không mất dòng) */
        "assert(file.write(d..'/ef.txt','a'))\n"
        "assert(file.insert_line(d..'/ef.txt',''))\n"
        "local efl=file.get_lines(d..'/ef.txt')\n"
        "assert(#efl==2 and efl[1]=='a' and efl[2]=='')\n"
        /* set dòng duy nhất thành '' -> vẫn 1 dòng rỗng (không thành tệp 0 dòng) */
        "assert(file.write(d..'/one.txt','z'))\n"
        "assert(file.set_line(d..'/one.txt',1,''))\n"
        "assert(file.line_count(d..'/one.txt')==1 and file.get_line(d..'/one.txt',1)=='')\n"
        /* xóa dòng cuối của tệp KHÔNG kết newline -> vẫn không kết newline */
        "assert(file.write(d..'/rm.txt','a\\nb'))\n"
        "assert(file.remove_line(d..'/rm.txt',2))\n"
        "assert(file.read(d..'/rm.txt')=='a')\n"                 /* không thành 'a\\n' */
        "assert(file.write(d..'/rm2.txt','a\\nb\\n'))\n"
        "assert(file.remove_line(d..'/rm2.txt',2))\n"
        "assert(file.read(d..'/rm2.txt')=='a\\n')\n"            /* tệp có newline cuối -> giữ newline cuối */
        /* xóa dòng cuối file HỖN HỢP EOL: dòng sống sót GIỮ sep gốc (\\r\\n), không bị đổi */
        "assert(file.write(d..'/rm3.txt','a\\r\\nb\\n'))\n"
        "assert(file.remove_line(d..'/rm3.txt',2))\n"
        "assert(file.read(d..'/rm3.txt')=='a\\r\\n')\n"
        /* tệp RỖNG sẵn (0 byte) khác tệp MỚI: insert giữ không-newline */
        "assert(file.write(d..'/empty.txt',''))\n"
        "assert(file.insert_line(d..'/empty.txt','first'))\n"
        "assert(file.read(d..'/empty.txt')=='first')\n"         /* tệp rỗng sẵn -> 'first' (không newline) */
        /* find_in_dir: đệ quy theo chuỗi con tên (tiện ích nội bộ) */
        "assert(file.write(d..'/sub/deep/found.log','x'))\n"
        "local fnd=file.find_in_dir(d,'found')\n"
        "local hit=false for _,p in ipairs(fnd) do if p:ends_with('found.log') then hit=true end end\n"
        "assert(hit)\n"
        /* file hash theo tệp (giá trị md5/sha1 chuẩn của 'abc') */
        "assert(file.write(d..'/h.txt','abc'))\n"
        "assert(file.md5(d..'/h.txt')=='900150983cd24fb0d6963f7d28e17f72')\n"
        "assert(file.sha1(d..'/h.txt')=='a9993e364706816aba3e25717850c26c9cd0d89d')\n"
        "assert(file.sha256(d..'/h.txt')=='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad')\n"
        "assert(file.crc32(d..'/h.txt')==utils.crc32('abc'))\n"
        "assert(file.md==file.md5 and file.sha==file.sha1 and file.crc==file.crc32)\n"  /* alias */
        "assert(file.md5(d..'/khong-co')==nil)\n"
        /* đường dẫn (thuần chuỗi) */
        "assert(file.name('/a/b/c.txt')=='c.txt' and file.name('x')=='x' and file.name('/a/')=='a')\n"
        "assert(file.name('/')=='/' and file.name('///')=='/')\n"                      /* root giữ '/' */
        "assert(file.dir('/a/b/c.txt')=='/a/b' and file.dir('x')=='.' and file.dir('/a')=='/')\n"
        "assert(file.dir('/')=='/' and file.dir('///')=='/')\n"
        "assert(file.ext('/a/b/c.txt')=='txt' and file.ext('x')=='' and file.ext('a.tar.gz')=='gz')\n"
        "assert(file.ext('.env')=='' and file.ext('.env.local')=='local')\n"           /* tệp ẩn: '.env' không có đuôi */
        "assert(file.base('/a/b/c.txt')=='c' and file.base('x')=='x' and file.base('a.tar.gz')=='a.tar')\n"
        "assert(file.base('.env')=='.env' and file.base('.env.local')=='.env')\n"
        /* mode / mtime / type */
        "local m=file.mode(d..'/h.txt') assert(type(m)=='number' and m>=0 and m<=511)\n"
        "assert(type(file.mtime(d..'/h.txt'))=='number' and file.mtime(d..'/h.txt')>0)\n"
        "assert(file.type(d..'/h.txt')=='file')\n"
        "assert(file.type(d..'/sub')=='dir')\n"
        "assert(file.type(d..'/khong-co')==nil)\n"
        "local mv,me=file.mode(d..'/khong-co') assert(mv==nil and type(me)=='string')\n"
        /* sys POSIX (không cần quyền) */
        "assert(type(sys.getpid())=='number' and sys.getpid()>0)\n"
        "assert(type(sys.getppid())=='number' and sys.getppid()>=0)\n"
        "local fds=sys.free_disk_space(d) assert(type(fds)=='number' and fds>0)\n"
        "local fv,fe=sys.free_disk_space(d..'/khong-co-xxx') assert(fv==nil and type(fe)=='string')\n"
        "local rp=sys.realpath(d..'/sub') assert(type(rp)=='string' and rp:ends_with('sub'))\n"
        "local rv,re=sys.realpath(d..'/khong-co-xxx') assert(rv==nil and type(re)=='string')\n"
        "local un=sys.utsname() assert(type(un)=='table' and type(un.sysname)=='string' and #un.sysname>0 and type(un.machine)=='string')\n"
        /* file.exist/save alias + file.relative (thuần chuỗi) */
        "assert(file.save(d..'/sv.txt','S') and file.read(d..'/sv.txt')=='S')\n"
        "assert(file.exist==file.exists and file.exist(d..'/sv.txt')=='file' and file.exists(d)=='directory' and file.exist(d..'/khong-co-xxx')==false)\n"
        "assert(file.relative('/a/b','/a/b/c/d')=='c/d')\n"
        "assert(file.relative('/a/b/c','/a/x')=='../../x')\n"
        "assert(file.relative('/a','/a')=='.')\n"
        /* sys.clear_dir: xoá sạch nội dung, giữ thư mục */
        "assert(file.mkdir(d..'/cd/sub'))\n"
        "assert(file.write(d..'/cd/f1','1') and file.write(d..'/cd/sub/f2','2'))\n"
        "assert(sys.clear_dir(d..'/cd'))\n"
        "assert(file.is_dir(d..'/cd') and #file.list(d..'/cd')==0)\n"
        /* json.load/dump tệp */
        "assert(json.dump(d..'/j.json', {k=1, arr={2,3}}))\n"
        "local jl=json.load(d..'/j.json') assert(jl.k==1 and #jl.arr==2 and jl.arr[2]==3)\n"
        "local jln,jle=json.load(d..'/khong-co.json') assert(jln==nil and type(jle)=='string')\n"
        /* alias tên gốc: reads/writes/appends + sys.mkdir_p */
        "assert(file.writes==file.write and file.reads==file.read and file.appends==file.append)\n"
        "assert(file.writes(d..'/al.txt','A') and file.reads(d..'/al.txt')=='A')\n"
        "assert(file.appends(d..'/al.txt','B') and file.reads(d..'/al.txt')=='AB')\n"
        "assert(sys.mkdir_p==file.mkdir and sys.mkdir_p(d..'/mp/x/y'))\n"
        "assert(file.is_dir(d..'/mp/x/y'))\n"
        /* file.find (glob) trong thư mục con riêng để đếm xác định */
        "assert(file.mkdir(d..'/fd'))\n"
        "assert(file.write(d..'/fd/f1.lua','') and file.write(d..'/fd/f2.lua','') and file.write(d..'/fd/g.txt',''))\n"
        "local fl=file.find(d..'/fd/*.lua') assert(type(fl)=='table' and #fl==2)\n"
        "table.sort(fl) assert(fl[1]:ends_with('f1.lua') and fl[2]:ends_with('f2.lua'))\n"
        "assert(#file.find(d..'/fd/khong-khop-*.xyz')==0)\n"   /* không khớp → mảng rỗng */
        /* sys.stat (luaposix shape): tệp thường + thư mục + lỗi */
        "assert(file.write(d..'/st.txt','12345'))\n"
        "local stt=sys.stat(d..'/st.txt') assert(type(stt)=='table' and stt.st_size==5 and stt.type=='regular' and type(stt.st_mtime)=='number')\n"
        "assert(sys.stat(d..'/fd').type=='directory')\n"
        "assert(select(1,sys.stat(d..'/khong-co-xyz'))==nil)\n"
        /* sys.statvfs */
        "local vf=sys.statvfs(d) assert(type(vf)=='table' and vf.bsize>0 and vf.blocks>0)\n"
        /* sys.lchown: đổi về CHÍNH uid/gid hiện tại (được phép kể cả non-root) */
        "assert(sys.lchown(d..'/st.txt', stt.st_uid, stt.st_gid)==true)\n"
        /* sys.lchmod: đặt 0644 rồi kiểm lại mode & 0777 */
        "assert(sys.lchmod(d..'/st.txt', 420)==true)\n"        /* 420 = 0644 */
        "assert((sys.stat(d..'/st.txt').st_mode & 511)==420)\n"  /* 511 = 0777 */
        /* plist.write/read: round-trip ra tệp thật */
        "assert(plist.write(d..'/cfg.plist', {app='XtouchPR', ver=138, on=true, tags={'a','b'}}))\n"
        "local pc=plist.read(d..'/cfg.plist')\n"
        "assert(pc.app=='XtouchPR' and pc.ver==138 and math.type(pc.ver)=='integer' and pc.on==true)\n"
        "assert(#pc.tags==2 and pc.tags[1]=='a' and pc.tags[2]=='b')\n"
        "local pr,pre=plist.read(d..'/khong-co-xxx.plist') assert(pr==nil and type(pre)=='string')\n"
        /* lfs (LuaFileSystem adaptation) */
        "assert(lfs.mkdir(d..'/lfsdir'))\n"
        "assert(lfs.attributes(d..'/lfsdir','mode')=='directory','lfs dir mode')\n"
        "assert(file.write(d..'/lfsdir/f.txt','hi'))\n"
        "local at=lfs.attributes(d..'/lfsdir/f.txt')\n"
        "assert(at.mode=='file' and at.size==2,'lfs file attr')\n"
        "local found=false for name in lfs.dir(d..'/lfsdir') do if name=='f.txt' then found=true end end\n"
        "assert(found,'lfs.dir liệt kê f.txt')\n"
        "assert(type(lfs.currentdir())=='string','lfs.currentdir')\n"
        "sys.log('FILE OK')\n",
        base);

    char out[1024];
    int rc = moc_auto_run(script, out, sizeof out);
    unlink(linkpath);
    printf("rc=%d out=[%s]\nrecords:\n%s", rc, out, rec);
    int ok = (rc==0) && strstr(rec,"FILE OK");
    printf(ok ? "FILEAPI OK\n" : "FILEAPI FAIL\n");
    return ok ? 0 : 1;
}
