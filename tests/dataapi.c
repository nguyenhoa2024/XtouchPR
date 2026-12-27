/* Kiểm tra namespace dữ liệu thuần (json/utils/sys mở rộng) trong AutoBridge.c.
   Không cần host hook ảnh/HID — chỉ sys.log. Chạy từ gốc repo qua tests/run-automation.sh. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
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
/* stub decode: path "test://img2x2" → ảnh 2x2 với byte xác định; khác → lỗi. */
int  moc_host_decode(const char*p,size_t max_bytes,int*w,int*h,unsigned char**r){
    if(!p || strcmp(p,"test://img2x2")) return 1;
    if(max_bytes && (size_t)16 > max_bytes) return 1;
    unsigned char *buf = (unsigned char*)malloc(16);
    if(!buf) return 1;
    for(int i=0;i<16;i++) buf[i] = (unsigned char)((i+1)*10);  /* 10,20,...,160 */
    *w=2; *h=2; *r=buf;
    return 0;
}
/* stub decode_data: dữ liệu bắt đầu bằng "I2x2" → ảnh 2x2 (byte 10..160); khác → lỗi. */
int  moc_host_decode_data(const unsigned char*d,size_t len,size_t max_bytes,int*w,int*h,unsigned char**r){
    if(!d || len<4 || memcmp(d,"I2x2",4)) return 1;
    if(max_bytes && (size_t)16 > max_bytes) return 1;
    unsigned char *buf=(unsigned char*)malloc(16); if(!buf) return 1;
    for(int i=0;i<16;i++) buf[i]=(unsigned char)((i+1)*10);
    *w=2; *h=2; *r=buf; return 0;
}
/* stub encode_png: out = "PNG\1" + bản sao RGBA (host malloc); GIẢ, chỉ kiểm marshaling. */
int  moc_host_encode_png(int w,int h,const unsigned char*rgba,unsigned char**out,size_t*outlen,char**err){
    if(w<=0||h<=0||!rgba){ if(err)*err=NULL; return 1; }
    size_t n=(size_t)w*(size_t)h*4u, total=4+n;
    unsigned char *b=(unsigned char*)malloc(total); if(!b){ if(err)*err=NULL; return 1; }
    memcpy(b,"PNG\1",4); memcpy(b+4,rgba,n);
    *out=b; *outlen=total; return 0;
}
/* stub render_text: ảnh (len*6)×(size) tô kín màu rgb, alpha 255. GIẢ, chỉ kiểm marshaling. */
int  moc_host_render_text(const char*utf8,double size,unsigned int rgb,int*w,int*h,unsigned char**r){
    if(!utf8 || size<=0) return 1;
    int tw=(int)strlen(utf8)*6; if(tw<1) tw=1; int th=(int)size; if(th<1) th=1;
    size_t n=(size_t)tw*(size_t)th*4u; unsigned char*b=(unsigned char*)malloc(n); if(!b) return 1;
    for(size_t i=0;i<(size_t)tw*th;i++){ b[i*4]=(rgb>>16)&0xff; b[i*4+1]=(rgb>>8)&0xff; b[i*4+2]=rgb&0xff; b[i*4+3]=255; }
    *w=tw; *h=th; *r=b; return 0;
}

int moc_host_render_styled(const char *txt,double size,unsigned rgb,const char *font,int alpha,
                           unsigned bg,int opacity,int *w,int *h,unsigned char **rgba){
    if(font && (strcmp(font,"Arial") || (size==20 && (alpha!=255 || bg || opacity!=255)) ||
                (size==24 && (alpha!=128 || bg!=0x123456 || opacity!=0)))) return 1;
    return moc_host_render_text(txt,size,rgb,w,h,rgba);
}

int main(void){
    char out[1024];
    /* thư mục tạm cho test io/os (script đọc qua os.getenv) */
    char iodir[] = "/tmp/moc-io-XXXXXX";
    if(!mkdtemp(iodir)){ printf("DATAAPI FAIL mkdtemp\n"); return 1; }
    setenv("MOC_IO_DIR", iodir, 1);
    const char *script =
        /* base64 vector RFC 4648 */
        "assert(utils.base64_encode('Man')=='TWFu')\n"
        "assert(utils.base64_encode('Ma')=='TWE=')\n"
        "assert(utils.base64_encode('M')=='TQ==')\n"
        "assert(utils.base64_decode('TWFu')=='Man')\n"
        /* base64 nhị phân roundtrip (có \\0 và byte cao) */
        "local bin='A'..string.char(0)..'B\\255z'\n"
        "assert(utils.base64_decode(utils.base64_encode(bin))==bin)\n"
        /* hex */
        "assert(utils.hex_encode('Mo')=='4d6f')\n"
        "assert(utils.hex_decode('4d6F')=='Mo')\n"
        "assert(utils.hex_decode(utils.hex_encode(bin))==bin)\n"
        /* url */
        "assert(utils.url_encode('a b&c=1')=='a%20b%26c%3D1')\n"
        "assert(utils.url_decode('a%20b%26c%3D1')=='a b&c=1')\n"
        "assert(utils.url_decode('x+y')=='x y')\n"
        "assert(utils.url_decode(utils.url_encode(bin))==bin)\n"
        /* md5 vector RFC 1321 */
        "assert(utils.md5('')=='d41d8cd98f00b204e9800998ecf8427e')\n"
        "assert(utils.md5('abc')=='900150983cd24fb0d6963f7d28e17f72')\n"
        "assert(utils.md5('The quick brown fox jumps over the lazy dog')=='9e107d9d372bb6826bd81d3542a419d6')\n"
        "assert(#utils.md5(string.rep('a',1000))==32)\n"
        /* sha1 vector RFC 3174 (rỗng, abc, 448-bit đa khối) */
        "assert(utils.sha1('')=='da39a3ee5e6b4b0d3255bfef95601890afd80709')\n"
        "assert(utils.sha1('abc')=='a9993e364706816aba3e25717850c26c9cd0d89d')\n"
        "assert(utils.sha1('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq')=='84983e441c3bd26ebaae4aa1f95129e5e54670f1')\n"
        /* sha256 vector FIPS 180-4 (rỗng, abc, 448-bit đa khối) */
        "assert(utils.sha256('')=='e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855')\n"
        "assert(utils.sha256('abc')=='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad')\n"
        "assert(utils.sha256('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq')=='248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1')\n"
        /* sha nhị phân có \\0 cho đủ 32/64 hex */
        "assert(#utils.sha1(bin)==40 and #utils.sha256(bin)==64)\n"
        /* crc32 vector IEEE/zlib: '123456789'=0xCBF43926, rỗng=0 */
        "assert(utils.crc32('123456789')==3421780262)\n"
        "assert(utils.crc32('')==0)\n"
        "assert(utils.crc32('The quick brown fox jumps over the lazy dog')==1095738169)\n"
        /* json encode nguyên thuỷ */
        "assert(json.encode(true)=='true')\n"
        "assert(json.encode(nil)=='null')\n"
        "assert(json.encode(42)=='42')\n"
        "assert(json.encode('a\"b\\n')=='\"a\\\\\"b\\\\n\"')\n"
        "assert(json.encode({1,2,3})=='[1,2,3]')\n"
        "assert(json.encode({})=='{}' and json.encode(json.decode('[]'))=='[]')\n"
        /* json pretty (arg 2): true->2 space, số->n space; rỗng giữ nén; round-trip giữ dữ liệu */
        "assert(json.encode({1,2},2)=='[\\n  1,\\n  2\\n]')\n"
        "assert(json.encode({a=1},2)=='{\\n  \\\"a\\\": 1\\n}')\n"
        "assert(json.encode({},true)=='{}' and json.encode(json.EMPTY_ARRAY,true)=='[]')\n"
        /* json.null = userdata nhẹ rỗng như LuaCJSON; decode giữ null, decode(s, false) đổi thành nil */
        "assert(type(json.null)=='userdata' and json.decode('null')==json.null and json.decode('null',false)==nil)\n"
        "assert(json.encode(json.null)=='null')\n"
        "assert(json.encode({a=json.null})=='{\\\"a\\\":null}')\n"
        "assert(json.encode({json.null,1})=='[null,1]')\n"
        /* json.EMPTY_ARRAY / EMPTY_OBJECT / array_mt (tên gốc XXTouch) */
        "assert(type(json.EMPTY_ARRAY)=='table' and json.encode(json.EMPTY_ARRAY)=='[]')\n"
        "assert(type(json.EMPTY_OBJECT)=='table' and json.encode(json.EMPTY_OBJECT)=='{}')\n"
        "assert(json.encode({a=json.EMPTY_ARRAY,b=json.EMPTY_OBJECT}):find('%[%]') and json.encode({json.EMPTY_OBJECT})=='[{}]')\n"
        "local am=setmetatable({}, json.array_mt) assert(json.encode(am)=='[]')\n"        /* bảng rỗng + array_mt → [] */
        "local am2=setmetatable({10,20}, json.array_mt) assert(json.encode(am2)=='[10,20]')\n"
        "local jp=json.encode({a=1,b={2,3}}, true) assert(jp:find('\\n') and not json.encode({a=1},false):find('\\n'))\n"
        "local jd=json.decode(jp) assert(jd.a==1 and #jd.b==2 and jd.b[2]==3)\n"
        /* json decode + unicode escape -> UTF-8 */
        "local t=json.decode('{\"a\":1,\"b\":[true,false,null],\"c\":\"x\\\\u00e9\"}')\n"
        "assert(t.a==1 and t.b[1]==true and t.b[2]==false and t.b[3]==json.null)\n"
        "assert(t.c=='x\\xc3\\xa9')\n"
        /* json decode cặp surrogate -> U+1F600 (😀) = F0 9F 98 80 */
        "local e=json.decode('\"\\\\ud83d\\\\ude00\"')\n"
        "assert(e=='\\xf0\\x9f\\x98\\x80')\n"
        /* decode lỗi -> nil,err */
        "local v,er=json.decode('{bad}')\n"
        "assert(v==nil and type(er)=='string')\n"
        "local v2=json.decode('[1,2')\n"
        "assert(v2==nil)\n"
        /* lồng quá sâu bị từ chối (không tràn stack C) */
        "assert(json.decode(string.rep('[',1001)..string.rep(']',1001))==nil and json.decode(string.rep('[',1000)..string.rep(']',1000)))\n"
        /* roundtrip bảng hỗn hợp */
        "local back=json.decode(json.encode({name='moc',nums={10,20,30},flag=true}))\n"
        "assert(back.name=='moc' and back.nums[2]==20 and back.flag==true)\n"
        /* sys.rnd biên */
        "for i=1,1000 do local r=sys.rnd(1,6) assert(math.type(r)=='integer' and r>=0 and r<2^32) end\n"      /* arguments mean nothing, as in the original */
        "local f=sys.rnd() assert(math.type(f)=='integer' and f>=0 and f<2^32)\n"   /* gốc: số nguyên */
        "math.randomseed(sys.rnd())\n"
        /* sys.time / clock */
        "assert(sys.time()>1700000000)\n"
        "assert(type(sys.clock())=='number')\n"
        /* clipboard round-trip (marshaling C<->Lua; stub in-memory) */
        "assert(clipboard.has_text()==false)\n"
        "assert(clipboard.get()==nil)\n"
        "assert(clipboard.set('xin chao 123')==true)\n"
        "assert(clipboard.has_text()==true)\n"
        "assert(clipboard.get()=='xin chao 123')\n"
        "assert(clipboard.set('')==true and clipboard.has_text()==true and clipboard.get()=='')\n"
        "assert(clipboard.clear()==true)\n"
        "assert(clipboard.has_text()==false and clipboard.get()==nil)\n"
        /* device (marshaling theo giá trị stub) */
        "assert(device.name()=='StubPhone')\n"
        "assert(device.model()=='iPhone' and device.system_version()=='17.0')\n"
        "assert(device.idiom()=='phone' and device.battery_state()=='Unplugged')\n"
        "local bl=device.battery_level() assert(bl>0.749 and bl<0.751)\n"
        "assert(device.screen_scale()==3.0)\n"
        "local dw,dh=device.screen_size() assert(dw==390 and dh==844)\n"
        /* đọc công khai mới (host giả) + sys.local_ip (thuần C) */
        "assert(device.brightness()==0.5)\n"
        "assert(device.orientation()=='portrait')\n"
        "assert(device.vendor_id()=='00000000-0000-0000-0000-000000000001')\n"
        "assert(device.volume()==0.6)\n"
        /* device.ifaddrs(): mảng {name, ip} (nội dung tuỳ môi trường; chỉ kiểm cấu trúc) */
        "local tms=sys.times() assert(type(tms)=='table' and type(tms.utime)=='number' and type(tms.elapsed)=='number')\n"
        "local ifs=device.ifaddrs() assert(type(ifs)=='table')\n"
        "for _,v in ipairs(ifs) do assert(type(v)=='table' and type(v[1])=='string' and type(v[2])=='string') end\n"
        "local lip=sys.local_ip() assert(lip==nil or (type(lip)=='string' and lip:find('%d+%.%d+%.%d+%.%d+') and not lip:starts_with('127.')))\n"
        /* device actions (host giả): success + clamp + đường lỗi (nil,err + free err) */
        "assert(select('#',device.set_brightness(0.3))==0)\n"
        "assert(select('#',device.set_brightness(5))==0)\n"       /* clamp ->1 => success, chứng minh clamp chặn lỗi [0,1] */
        "assert(select('#',device.set_brightness(-2))==0)\n"      /* clamp ->0 */
        "assert(device.flash(true)==true and device.flash(false)==true)\n"
        "assert(select('#',device.vibrate())==0 and select('#',device.reset_idle(true))==0)\n"
        "local vn,ve=device.vibrate(-1) assert(vn==false and type(ve)=='string')\n"
        "assert(device.type()=='iPhone14,2' and select('#',device.play_sound(1))==0)\n"
        /* play_sound(tệp) gốc: Linux không có AVAudioPlayer -> nil, lý do (không giả true); stop_sound tương tự */
        "do assert(select('#',device.play_sound('/tmp/khong-co.mp3'))==0)\n"
        "  assert(not pcall(device.play_sound,'/tmp/a.mp3',5000) and not pcall(device.play_sound,'a\\0b'))\n"
        "  local s,e2=device.stop_sound() assert(s==false and type(e2)=='string') end\n"
        "assert(screen.scale_factor()==3.0)\n"
        "local slw,slh=screen.logical() assert(slw==390 and slh==844)\n"
        /* http (stub echo — kiểm marshaling method/body/headers/status) */
        "local gb,gs,gh=http.get('test://echo',{Accept='text/x'})\n"
        "assert(gs==200 and gb=='GET|')\n"
        "assert(gh['X-Status']=='ok' and gh['Accept']=='text/x')\n"
        "local pb,ps,ph=http.post('test://echo','hello',{['X-A']='1'})\n"
        "assert(ps==200 and pb=='POST|hello' and ph['X-A']=='1')\n"
        "local rb,rs=http.request({url='test://echo',method='PUT',body='xy'})\n"
        "assert(rs==200 and rb=='PUT|xy')\n"
        /* dạng XtouchPR cũ (arg2 chuỗi/bảng) vẫn được nhận: body, status, headers */
        "local ub2,us2=http.put('test://echo','pq') assert(us2==200 and ub2=='PUT|pq')\n"
        "local xc,xh,xb=http.delete('test://echo') assert(xc==200 and type(xh)=='string' and xb=='DELETE|')\n"
        "local hc,hh,hb=http.head('test://echo') assert(hc==200 and type(hh)=='string' and type(hb)=='string')\n"
        /* CHỮ KÝ GỐC XXTouch: get(url[,timeout[,headers]]) / post|put(url[,timeout[,headers[,data]]]) -> code, headers, body */
        "local oc,oh,ob=http.get('test://echo',15,{Accept='a/b'}) assert(oc==200 and json.decode(oh)['Accept']=='a/b' and ob=='GET|')\n"
        "local oc2,oh2,ob2=http.get('test://echo') assert(oc2==200 and type(oh2)=='string' and ob2=='GET|')\n"
        "local pc,phh,pbb=http.post('test://echo',10,{['X-A']='2'},'data=1') assert(pc==200 and json.decode(phh)['X-A']=='2' and pbb=='POST|data=1')\n"
        "local pc2,_,pb2=http.post('test://echo',10) assert(pc2==200 and pb2=='POST|')\n"
        "local qc,_,qb=http.put('test://echo',5,nil,'zz') assert(qc==200 and qb=='PUT|zz')\n"
        "local dc,_,db2=http.delete('test://echo',5,{}) assert(dc==200 and db2=='DELETE|')\n"
        "local ec,eh,ebody,emsg=http.get('test://fail',15,{}) assert(ec==-1 and eh=='' and type(ebody)=='string' and emsg==nil)\n"
        "local pfc,_,pfm=http.post('test://fail',5,{},'x') assert(pfc==-1 and type(pfm)=='string')\n"
        "assert(pcall(http.get,'test://echo',15,'khong-phai-bang'))\n"
        "local uf,ue2=http.put('test://fail','x') assert(uf==nil and type(ue2)=='string')\n"
        "local db=http.request({url='test://echo',body='z'})\n"   /* có body → mặc định POST */
        "assert(db=='POST|z')\n"
        "local eb=http.request({url='test://echo'})\n"            /* không body → mặc định GET */
        "assert(eb=='GET|')\n"
        "local fb,fh,fbody,fe=http.get('test://fail')\n"
        "assert(fb==-1 and fh=='' and type(fbody)=='string' and fe==nil)\n"
        /* http.download: xem phần chạy riêng với thư mục mkdtemp ở dưới (process-unique) */
        "assert(pcall(http.download,'test://echo','a\\0b.bin')==false)\n"  /* NUL trong path → argerror */
        "local ub,_,ue=http.get('test://nope')\n"
        "assert(ub==-1 and type(ue)=='string')\n"
        "local mu,me=http.request({method='GET'})\n"              /* thiếu url */
        "assert(mu==nil and type(me)=='string')\n"
        /* header RẤT lớn (vượt buffer nội tuyến Lua) — regression cho P1a (dựng + parse) */
        "local big=string.rep('x',200000)\n"
        "local bb,bs,bh=http.post('test://echo','',{['X-Big']=big})\n"
        "assert(bs==200 and bb=='POST|' and bh['X-Big']==big)\n"
        /* tổng headers vượt trần 1 MiB → nil,err (không cấp phát vô hạn) */
        "local huge=string.rep('y',1100000)\n"
        "local hb,he=http.post('test://echo','',{['X-Huge']=huge})\n"
        "assert(hb==nil and type(he)=='string')\n"
        /* dialog (stub: luôn bấm nút đầu chosen=1, nhập = default) */
        "assert(dialog.alert('t','m',{'A','B','C'})==1)\n"
        "assert(dialog.alert('t')==1)\n"                         /* nút mặc định OK */
        "assert(dialog.input('t','m','xyz')=='xyz')\n"
        "assert(dialog.input('t')=='')\n"                        /* default rỗng */
        "assert(dialog.confirm('t','m')==false)\n"               /* chosen=1 (không phải 2=OK) */
        "local ea,ee=dialog.alert('t','m',{'',''})\n"            /* nhãn rỗng → nil,err (giữ chỉ số) */
        "assert(ea==nil and type(ee)=='string')\n"
        "local na,ne=dialog.alert('t','m',{'A',123})\n"         /* nhãn không-chuỗi → nil,err */
        "assert(na==nil and type(ne)=='string')\n"
        /* app (stub) */
        "assert(app.bundle_id()=='com.xtouchpr.XXTExplorer')\n"
        "assert(app.name()=='XtouchPR' and app.version()=='1.0' and app.build()=='1')\n"
        "assert(app.bundle_path()=='/stub/XtouchPR.app' and app.data_path()=='/stub/Documents')\n"
        "assert(math.abs(app.used_memory()*1048576-12345678)<1 and app.is_front()==true)\n"
        /* app.png_data_for_bid: icon name from Info.plist, @3x first, re-encoded as PNG */
        "do local bp,dir=app.bundle_path,file.currentdir()..'/moc-icon-test' assert(file.mkdir_p(dir)) app.bundle_path=function() return dir end\n"
        "assert(select(2,app.png_data_for_bid(app.bid())):find('biểu tượng')) plist.write(dir..'/Info.plist',{CFBundleIcons={CFBundlePrimaryIcon={CFBundleIconFiles={'A20','A60'}}}})\n"
        "file.writes(dir..'/A60@2x.png','I2x2') file.writes(dir..'/A20@3x.png','hong') local png=app.png_data_for_bid(app.bid()) assert(type(png)=='string' and png:sub(1,3)=='PNG',tostring(png)) app.bundle_path=bp assert(file.remove(dir)) end\n"
        "assert(app.bid()=='com.xtouchpr.XXTExplorer' and app.localized_name(app.bid())=='XtouchPR')\n"
        "assert(sys.language()=='vi' and sys.version()=='17.0' and XTOUCHPR_VERSION=='1.0' and sys.xtversion():find('^1%.3%.8') and sys.osversion()=='17.0')\n"
        "assert(app.can_open('https://x.com')==true)\n"
        "assert(app.can_open('weird://x')==false)\n"
        "assert(app.open_url('http://x.com')==true and app.open_url('weird://x')==false)\n"
        "assert(pcall(app.can_open,'http://x\\0y')==false)\n"    /* URL chứa NUL → lỗi tham số */
        "assert(pcall(app.open_url,'http://x\\0y')==false)\n"
        /* image: load_file (decode stub 2x2) */
        "local im=image.load_file('test://img2x2')\n"
        "local iw,ih=im:size() assert(iw==2 and ih==2)\n"
        "assert(im:width()==2 and im:height()==2)\n"
        "assert(image.is(im)==true and image.is(5)==false and image.is('x')==false and image.is({})==false)\n"
        "local r,g,b,a=im:pixel(1,1) assert(r==10 and g==20 and b==30 and a==40)\n"
        "local r2=select(1,im:pixel(2,2)) assert(r2==130)\n"
        "assert(im:pixel(3,1)==nil and im:pixel(0,1)==nil)\n"    /* ngoài biên → nil */
        /* image.new từ RGBA + crop + compare */
        "local d=string.char(10,20,30,40, 50,60,70,80, 90,100,110,120, 130,140,150,160)\n"
        "local m=image.new(2,2,d)\n"
        "assert(select(1,m:pixel(2,1))==50)\n"
        "assert(image.compare(im,m)==1.0)\n"                     /* giống hệt */
        "local c=m:crop(0,0,0,0)\n"
        "local cw,ch=c:size() assert(cw==1 and ch==1)\n"
        "assert(select(1,c:pixel(1,1))==10)\n"
        "local bn,be=image.new(2,2,'xx') assert(bn==nil and type(be)=='string')\n"  /* sai độ dài → nil,err */
        "local m2=image.new(2,2,string.char(11,20,30,40, 50,60,70,80, 90,100,110,120, 130,140,150,160))\n"
        "assert(image.compare(m,m2)==0.75)\n"                    /* khác 1/4 pixel */
        "assert(image.compare(m,m2,2)==1.0)\n"                   /* dung sai 2 → coi như khớp */
        "assert(select(1,image.compare(m,c))==nil)\n"            /* khác kích thước → nil,err */
        /* crop với số nguyên cực lớn (không tràn/crash) — P1a */
        "for _,v in ipairs{{1,1,9223372036854775807,1},{9223372036854775807,1,1,1},{1,1,3,1},{math.mininteger,1,1,1}} do local w,h=m:crop(table.unpack(v)):size() assert(w==1 and h==1) end\n"      /* clamped, as in the original */
        /* set_pixel + copy (độc lập với bản gốc) */
        "local cp=m:copy() assert(image.compare(m,cp)==1.0)\n"
        "assert(cp:set_pixel(1,1, 1,2,3,4)==true)\n"
        "local pr=select(1,cp:pixel(1,1)) assert(pr==1 and select(1,m:pixel(1,1))==10)\n"  /* copy không ảnh hưởng gốc */
        "assert(select(1,cp:set_pixel(0,0,1,1,1))==nil)\n"       /* ngoài biên → nil,err */
        "do local d=image.new(1,1):set_color(0,0,0) d:draw_image(image.load_data('I2x2')) assert(d:get_color(0,0)==0x0a141e) end\n"
        /* merge: top mờ hoàn toàn (a=0) không đổi base; top đục (a=255) ghi đè */
        "local base=image.new(2,2,string.char(0,0,0,255, 0,0,0,255, 0,0,0,255, 0,0,0,255))\n"
        "local topO=image.new(1,1,string.char(200,100,50,255))\n"
        "assert(base:merge(topO,2,2)==base)\n"                    /* trả về base */
        "local rr=select(1,base:pixel(2,2)) assert(rr==200)\n"   /* ghi đè pixel (2,2) */
        "assert(select(1,base:pixel(1,1))==0)\n"                  /* pixel khác giữ nguyên */
        "local topT=image.new(1,1,string.char(255,255,255,0))\n"
        "base:merge(topT,1,1) assert(select(1,base:pixel(1,1))==0)\n"  /* a=0 → không đổi */
        "local topH=image.new(1,1,string.char(100,100,100,128))\n"  /* alpha ~50% blend */
        "image.merge(base,topH,1,1) local hr=select(1,base:pixel(1,1)) assert(hr>=49 and hr<=51)\n"
        "base:merge(topO,5,5) assert(select(1,base:pixel(2,2))==200)\n"  /* ngoài biên → bỏ qua, không crash */
        /* image.load_data (giải mã từ byte qua host-stub) + img:png (mã hoá qua host-stub) */
        "local ld=image.load_data('I2x2rest') local lw,lh=ld:size() assert(lw==2 and lh==2)\n"
        "local pr,pg,pb,pa=ld:pixel(1,1) assert(pr==64 and pg==128 and pb==191 and pa==40, pr)\n"                                   /* the host returns premultiplied colour (10,20,30,40); scripts see the straight colour */
        "assert(select(1,image.load_data('xxxx'))==nil)\n"       /* dữ liệu sai → nil,err */
        "assert(select(1,image.load_data(''))==nil)\n"           /* rỗng → nil,err */
        "local pb=ld:png() assert(type(pb)=='string' and #pb==4+2*2*4 and pb:sub(1,3)=='PNG')\n"
        /* image.new_text_image (vẽ chữ qua host-stub): dims>0, là ảnh, pixel = màu rgb */
        "do\n"
        "  local txt=image.new_text_image('Hi') assert(txt:height()==20 and txt:get_color(0,0)==0xffffff)\n"
        "  txt=image.new_text_image('Hi',{font='Arial',size=24,color=0x112233,alpha=128,back_color=0x123456,back_alpha=0})\n"
        "  assert(txt:height()==24 and txt:get_color(0,0)==0x112233)\n"
        "  assert(not pcall(image.new_text_image,'Hi',{alpha='256'}))\n"
        "end\n"
        "local ti=image.new_text_image('Hi', 14, 0x112233)\n"
        "assert(image.is(ti)) local tw,th=ti:size() assert(tw>0 and th>0)\n"
        "local tr,tg,tb,ta=ti:pixel(1,1) assert(tr==0x11 and tg==0x22 and tb==0x33 and ta==255)\n"
        "assert(image.new_text_image('x', 0):size()==0 and image.new_text_image(''):size()==0)\n"       /* an empty image, as in the original */
        "assert(select(1,image.new_text_image('x', 14, -1))==nil)\n"  /* rgb ngoài dải → nil,err */
        /* clipboard URL round-trip (host-stub) */
        "assert(clipboard.has_url()==false)\n"
        "assert(clipboard.set_url('https://xtouchpr.test/x')==true)\n"
        "assert(clipboard.has_url()==true and clipboard.get_url()=='https://xtouchpr.test/x')\n"
        /* clipboard ảnh round-trip (host-stub) */
        "assert(clipboard.has_image()==false and clipboard.get_image()==nil)\n"
        "local ci=image.new(2,1,string.char(1,2,3,255, 4,5,6,255))\n"
        "assert(clipboard.set_image(ci)==true and clipboard.has_image()==true)\n"
        "local gi=clipboard.get_image() local gw,gh=gi:size() assert(gw==2 and gh==1)\n"
        "assert(image.compare(ci,gi)==1.0)\n"
        /* pasteboard theo UTI (read/write byte thô; data trước, uti sau — khớp gốc) */
        "assert(pasteboard.read('public.plain-text')=='')\n"       /* chưa có → nil */
        "assert(pasteboard.write('hello\\0x', 'public.plain-text')==true)\n"
        "assert(pasteboard.read('public.plain-text')=='hello\\0x')\n"  /* round-trip, giữ NUL */
        "assert(pasteboard.read('public.png')=='')\n"              /* khác UTI → nil */
        /* dialog helpers thuần Lua (stub: alert→nút 1, input→default) */
        "assert(dialog.ok('t','m')==true)\n"
        "assert(dialog.yesno('t','m')==false)\n"                  /* chosen=1 ≠ 2(OK) → false */
        "local ci2,cl=dialog.choose('t','m',{'A','B'}) assert(ci2==1 and cl=='A')\n"
        "assert(select(1,dialog.choose('t','m',{}))==nil)\n"      /* options rỗng → nil,err */
        "assert(dialog.number('t','m',42)==42)\n"                 /* input trả '42' → 42 */
        "assert(dialog.number('t','m','')==nil)\n"                /* '' → tonumber nil */
        /* sys.alert/input_box/input_text (tên gốc → dialog) */
        "assert(not pcall(sys.alert,'msg','title') and sys.alert('msg')==0)\n"                                   /* gốc: chỉ số 0-based */
        "assert(sys.alert('msg',0,'title','A','B')==0)\n"
        /* tự đóng: stub hết giờ khi timeout ≤ 1,5 s; dài hơn -> chọn nút đầu */
        "do local r,e=sys.alert('msg',1,'title','A','B') assert(r==3,'sys.alert hết giờ = 3') end\n"
        "assert(sys.alert('msg',30,'title','A','B')==0)\n"
        /* R11-09: nút rỗng/nil bị ẩn nhưng chỉ số giữ vị trí gốc (stub chọn nút hiển thị đầu tiên) */
        "assert(sys.alert('msg',0,'title','','Cancel','Delete')==1, 'sys.alert giữ vị trí khi nút 0 rỗng')\n"
        "assert(sys.alert('msg',0,'title',nil,nil,'Delete')==0 and sys.alert('msg',0,'title','',nil,'Delete')==2, 'nút 0 mặc định; nil ở giữa không cắt nút sau')\n"
        /* R11-01/R11-10: nhãn nút có NUL bị từ chối; nhãn tạo động qua __index vẫn chép đúng */
        "do local ok=pcall(dialog.prompt,'t','m','','',{'A\\0B','C'}) assert(not ok, 'prompt từ chối NUL') end\n"
        "do local r,e=dialog.alert('t','m',{'A\\0B'}) assert(r==nil and e:find('NUL'), 'alert từ chối NUL') end\n"
        "do local big=setmetatable({}, {__len=function() return 3 end, __index=function(_,i) return string.rep('x'..i, 4000) end})\n"
        "  local text,i=dialog.prompt('t','m','','d',big) assert(text=='d' and i==3, 'prompt nhãn động') end\n"
        "do local ok=pcall(dialog.prompt,'t','m','','',{1,2}) assert(not ok, 'prompt từ chối nhãn số') end\n"
        "do local r,e=dialog.alert('t','m',{'x'},1) assert(r==nil and e=='timeout') end\n"
        "assert(not pcall(dialog.alert,'t','m',{'x'},-1))\n"
        "assert(not pcall(dialog.alert,'t','m',{'x'},0/0))\n"
        /* sys.input_box gốc: (title,msg,placeholder,default,b0,b1,b2,timeout) -> text, choice 0-based (stub chọn nút cuối) */
        "do local t,c=sys.input_box('t','m','hint','def','','Cancel','Delete',0) assert(t=='def' and c==2, 'input_box gốc') end\n"
        "do local t,c=sys.input_box('t','m','hint','def') assert(t=='def' and c==0, 'input_box mặc định OK') end\n"
        "do local t,c=sys.input_box('t','m','hint','def','A','','C') assert(t=='def' and c==2, 'nút rỗng bị ẩn') end\n"
        "do local t,e=sys.input_box('t','m','h','d','A','B','C',1) assert(t=='' and e==3) end\n"
        "do local t,i=dialog.prompt('t','m','h','x',{'a','b'}) assert(t=='x' and i==2) end\n"
        "assert(not pcall(dialog.prompt,'t','m','h','x',{'a',''}))\n"
        "assert(not pcall(dialog.prompt,'t','m','h','x',{'a'},-5))\n"
        "assert(sys.input_text~=sys.input_box)\n"
        "do local ok,e=sys.input_text('abc') assert(ok==nil and type(e)=='string') end\n"
        /* image.new lưu alpha THẲNG (straight) — a=40 giữ nguyên, không premultiply */
        "assert(select(4,m:pixel(1,1))==40)\n"
        /* utils.gen_uuid / random_bytes (stub ngẫu nhiên xác định) */
        "assert(utils.gen_uuid()=='07264564-83A2-41E0-BF1E-3D5C7B9AB9D8')\n"
        "assert(#utils.gen_uuid()==36)\n"
        "local rb3=utils.random_bytes(4) assert(#rb3==4 and rb3:byte(1)==7 and rb3:byte(4)==100)\n"
        "assert(utils.random_bytes(0)=='')\n"
        "local rbn,rbe=utils.random_bytes(2000000) assert(rbn==nil and type(rbe)=='string')\n"
        "local rbneg,rbne=utils.random_bytes(-1) assert(rbneg==nil and type(rbne)=='string')\n"
        /* sys memory (stub cố định) */
        "assert(sys.total_memory()==2048)\n"
        "assert(sys.available_memory()==100)\n"
        "assert(sys.available_memory() < sys.total_memory())\n"
        /* color (thuần) */
        "assert(color.rgb(255,128,0)==0xFF8000)\n"
        "assert(color.rgb(300,-5,0)==0xFF0000)\n"                /* clamp biên */
        "local cr,cg,cb=color.explode(0xFF8000) assert(cr==255 and cg==128 and cb==0)\n"
        "assert(color.distance(0xFF8000,0xFF8010)==16)\n"
        "assert(color.similar(0xFF8000,0xFF8010,16)==true)\n"
        "assert(color.similar(0xFF8000,0xFF8011,16)==false)\n"
        "assert(color.red(0xFF8000)==255 and color.green(0xFF8000)==128 and color.blue(0xFF8000)==0)\n"
        "assert(color.gray(0xFFFFFF)==255 and color.gray(0x000000)==0 and color.gray(0xFF8000)==151)\n"  /* 0.299*255+0.587*128+0 ≈151 */
        "assert(color.hex(0xFF8000)=='FF8000' and color.hex(0x0000FF)=='0000FF')\n"
        "assert(color.from_hex('FF8000')==0xFF8000 and color.from_hex('#0000ff')==0x0000FF and color.from_hex('0xAABBCC')==0xAABBCC)\n"
        "assert(select(1,color.from_hex('xyz'))==nil and select(1,color.from_hex('FF80'))==nil)\n"
        /* math (thuần libm/VM) */
        "assert(math.floor(3.7)==3 and math.ceil(3.2)==4)\n"
        "assert(math.max(1,5,3)==5 and math.min(1,5,3)==1)\n"
        "assert(math.abs(-4)==4 and math.sqrt(16)==4.0)\n"
        "assert(math.type(3)=='integer' and math.type(3.0)=='float')\n"
        "assert(math.pi>3.14 and math.pi<3.1416)\n"
        "math.randomseed(42) local rr=math.random(1,6) assert(rr>=1 and rr<=6)\n"
        /* coroutine (thuần VM) */
        "local co=coroutine.create(function(a) local b=coroutine.yield(a+1) return b*2 end)\n"
        "local ok1,v1=coroutine.resume(co,10) assert(ok1 and v1==11)\n"
        "local ok2,v2=coroutine.resume(co,5) assert(ok2 and v2==10)\n"
        "assert(coroutine.status(co)=='dead')\n"
        "local w=coroutine.wrap(function() coroutine.yield(7) end) assert(w()==7)\n"
        /* os: giữ hàm đọc-giờ an toàn, GỠ hàm nguy hiểm */
        "assert(os.time()>0 and os.difftime(100,40)==60)\n"
        "assert(type(os.clock())=='number' and os.clock()>=0)\n"
        "assert(type(os.date('%Y'))=='string')\n"
        /* os/io/debug như gốc 5.3 trong phạm vi app: GỠ execute/tmpname/setlocale/io.popen; exit = kết thúc SCRIPT */
        "assert(type(os.execute)=='function' and type(os.setlocale)=='function' and type(os.tmpname)=='function' and type(io.popen)=='function')\n"
        "assert(type(os.remove)=='function' and type(os.rename)=='function' and type(os.getenv)=='function' and type(os.exit)=='function')\n"
        "do local d=os.getenv('MOC_IO_DIR') assert(d, 'MOC_IO_DIR') local p=d..'/io-a.txt'\n"
        "  local f=assert(io.open(p,'w')) f:write('x1\\n','x2\\n') f:close()\n"
        "  local n=0 for l in io.lines(p) do n=n+1 end assert(n==2, 'io.lines')\n"
        "  local g=assert(io.open(p,'r')) assert(g:read('l')=='x1' and g:read('a')=='x2\\n') g:close()\n"
        "  assert(os.rename(p, d..'/io-b.txt')) assert(io.open(p)==nil) assert(os.remove(d..'/io-b.txt'))\n"
        "  assert(select('#', io.open(d..'/none/x.txt','r'))==3, 'io.open lỗi trả nil,msg,code') end\n"
        "assert(type(debug)=='table' and type(debug.traceback)=='function' and type(debug.getinfo)=='function')\n"
        "for _,n in ipairs{'sethook','gethook','setlocal','getlocal','getregistry','getupvalue','setupvalue','getmetatable','setmetatable','upvalueid','upvaluejoin'} do assert(type(debug[n])=='function',n) end\n"
        "assert(debug.getinfo(1,'S').source ~= nil and debug.traceback('t'):find('t'))\n"
        "do local bc=string.dump(function() return 7 end) assert(load(bc)()==7) assert(load(bc..'x')==nil and load('\\27Lua')==nil, 'only bytecode this script made') end\n"
        /* thread (hợp tác trên coroutine) + timer */
        "local tco=thread.create(function(a) local b=coroutine.yield(a+1) return b*2 end)\n"
        "local tk1,tv1=thread.resume(tco,10) assert(tk1 and tv1==11)\n"
        "local tk2,tv2=thread.resume(tco,5) assert(tk2 and tv2==10)\n"
        "assert(thread.status(tco)=='dead')\n"
        "local sco,sok=thread.start(function() return 1 end) assert(sok==true and thread.status(sco)=='dead')\n"
        "local tw=thread.wrap(function() coroutine.yield(9) end) assert(tw()==9)\n"
        "assert(type(timer.tick())=='number')\n"
        "local el=timer.elapsed(function() sys.msleep(0) end) assert(type(el)=='number' and el>=0)\n"
        /* plist: encode/decode round-trip */
        "local pv={name='X', n=3, f=1.5, ok=true, no=false, list={1,2,3}}\n"
        "local pd=plist.decode(plist.encode(pv))\n"
        "assert(pd.name=='X' and pd.n==3 and math.type(pd.n)=='integer')\n"
        "assert(pd.f==1.5 and math.type(pd.f)=='float')\n"
        "assert(pd.ok==true and pd.no==false)\n"
        "assert(#pd.list==3 and pd.list[2]==2)\n"
        /* escaping round-trip: < > & \" ' */
        "local sp='<'..'>'..'&'..string.char(34)..string.char(39)..'x'\n"
        "local rp=plist.decode(plist.encode({v=sp}))\n"
        "assert(rp.v==sp)\n"
        /* <data> decode qua base64 */
        "local b64=utils.base64_encode('hi')\n"
        "assert(plist.decode('<plist version=\\\"1.0\\\"><data>'..b64..'</data></plist>')=='hi')\n"
        /* array/dict rỗng tự đóng */
        "assert(next(plist.decode('<plist version=\\\"1.0\\\"><array/></plist>'))==nil)\n"
        "assert(next(plist.decode('<plist version=\\\"1.0\\\"><dict/></plist>'))==nil)\n"
        /* lỗi: thiếu <plist> -> nil,err ; thiếu giá trị cho khoá -> nil,err */
        "assert(select(1, plist.decode('khong co plist'))==nil)\n"
        "local pe1,pe2=plist.decode('<plist version=\\\"1.0\\\"><dict><key>k</key></dict></plist>')\n"
        "assert(pe1==nil and type(pe2)=='string')\n"
        /* khoá dict không phải chuỗi -> encode nil,err */
        "assert(select(1, plist.encode({[true]='x'}))==nil)\n"
        /* crypto.digest (bằng chứng call-site: digest(algo,data,raw)) */
        "assert(crypto.digest('md5','')=='d41d8cd98f00b204e9800998ecf8427e','md5')\n"
        "assert(crypto.digest('sha1','abc')=='a9993e364706816aba3e25717850c26c9cd0d89d','sha1')\n"
        "assert(crypto.digest('sha256','abc')=='ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad','sha256')\n"
        "assert(#crypto.digest('md5','',true)==16,'digest raw 16 byte')\n"
        "assert(select(1,pcall(crypto.digest,'rot13','x'))==false,'algo lạ phải error')\n"
        /* base64.* ánh xạ utils */
        "assert(base64.encode('Man')=='TWFu' and base64.decode('TWFu')=='Man','base64')\n"
        /* sys.zeversion non-nil (adaptation) */
        "assert(type(sys.zeversion())=='string','zeversion')\n"
        /* require SANDBOXED + lfs + posix.* (luaposix) */
        "assert(type(require)=='function' and type(package.preload)=='table','require/package')\n"
        "local _lfs=require('lfs'); assert(type(_lfs.attributes)=='function','require lfs')\n"
        "local u=require('posix.unistd'); assert(u.getpid()>0,'posix.unistd.getpid')\n"
        "local st=require('posix.sys.stat'); assert(st.S_ISDIR(st.stat('.').st_mode)~=0,'posix stat .')\n"
        "local tm=require('posix.time'); assert(tm.time()>0 and type(require('posix.sys.time').gettimeofday().tv_sec)=='number','posix.time')\n"
        "local P=require('posix'); assert(type(P.getpid)=='function' and type(P.stat)=='function','posix gộp')\n"
        "assert(require('lfs')==_lfs,'require cache (loaded)')\n"
        "assert(type(require('posix.fcntl').open)=='function','posix.fcntl')\n"
        "assert(select(1,pcall(require,'socket'))==false,'module OOS (socket) phải lỗi, không giả lập')\n"
        /* REPL crypto/base64 (subset openssl) thực hoạt động */
        "assert(crypto.digest('sha1','abc')=='a9993e364706816aba3e25717850c26c9cd0d89d','crypto.digest sha1')\n"
        "assert(#crypto.digest('sha1','abc',true)==20,'crypto.digest raw=20 byte')\n"
        "assert(select(1,pcall(crypto.digest,'rc4','x'))==false,'crypto.digest thuật toán không hỗ trợ phải lỗi')\n"
        "assert(base64.decode(base64.encode('Mộc-XtouchPR'))=='Mộc-XtouchPR','base64 roundtrip utf8')\n"
        /* crypto.pbkdf2 (thuần Lua trên hmac) — vector PBKDF2-HMAC-SHA256 chuẩn, chạy được Linux */
        "assert(crypto.pbkdf2('password','salt',1,32)==utils.hex_decode('120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b'),'pbkdf2 c=1')\n"
        "assert(crypto.pbkdf2('password','salt',2,32)==utils.hex_decode('ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43'),'pbkdf2 c=2')\n"
        /* crypto host mở rộng (AES-CBC/ECC) — ĐÃ NỐI Lua; trên Linux không có host nên báo lỗi GỌN (I&U). */
        "assert(type(crypto.aes_cbc_encrypt)=='function' and type(crypto.aes_cbc_decrypt)=='function','aes_cbc đã nối')\n"
        "assert(type(crypto.ecc_sign)=='function' and type(crypto.ecc_verify)=='function','ecc đã nối')\n"
        "assert(select(1,pcall(crypto.aes_cbc_encrypt,'shortkey','x'))==false,'aes_cbc kiểm kích thước khóa')\n"
        "local okc,errc=pcall(crypto.aes_cbc_encrypt, string.rep('k',16), 'hello'); assert(not okc and tostring(errc):find('AES%-CBC'),'aes_cbc báo lỗi gọn Linux')\n"
        "local oke,erre=pcall(crypto.ecc_sign, string.rep('p',32), 'msg'); assert(not oke and tostring(erre):find('P256'),'ecc_sign báo lỗi gọn Linux')\n"
        "assert(select(1,pcall(crypto.ecc_verify, string.rep('q',32), 'm', string.rep('s',64)))==false,'ecc_verify kiểm kích thước khóa công khai')\n"
        "sys.log('DATA OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    printf("rc=%d out=[%s]\nrecords:\n%s", rc, out, rec);
    int ok = (rc == 0) && strstr(rec, "DATA OK");

    /* http.download: thư mục DUY NHẤT theo tiến trình (mkdtemp) → cô lập các lần chạy song song. */
    char dir[] = "/tmp/moc_dl_XXXXXX";
    if(!mkdtemp(dir)){ printf("mkdtemp FAIL\n"); return 1; }
    char dl[3072], dout[1024];
    snprintf(dl, sizeof dl,
        "local okd,st=http.download('test://echo','%s/a.bin') assert(okd==true and st.resource_size==4 and st.start_pos==0 and st.size_download==4 and st.speed_download>0)\n"
        "assert(file.read('%s/a.bin')=='GET|')\n"
        "local p='%s/a.bin' local n=0 local ok,info=http.download('test://echo',p,nil,false,function(t) n=n+1 assert(t.size_download==2) return true end,2)\n"
        "assert(ok==false and info=='Failed writing received data to disk/application' and n==1 and file.read(p)=='GE')\n"      /* a callback that ends it: false and the words of curl, as in the original */
        "local r,e=http.download('test://echo',p,nil,true) assert(r==false and e=='Requested range was not delivered by the server' and file.read(p)=='GE')\n"
        "local sizes={} local ran=false thread.dispatch(function() ran=true end)\n"
        "local a,t=http.download('test://range',p,nil,true,function(x) sizes[#sizes+1]=x.size_download end,2)\n"
        "assert(a and ran and t.start_pos==2 and t.resource_size==5 and t.size_download==3 and file.read(p)=='GET|!' and table.concat(sizes,',')=='2,3')\n"
        "assert(not pcall(http.download,'test://echo',p,10,false,function() error('stop') end,1))\n"
        "local dd,de=http.download('test://fail','%s/f.bin') assert(dd==false and type(de)=='string')\n"
        "assert(file.exists('%s/f.bin')==false)\n"
        "file.write(p,'giữ nguyên') local x,xe=http.download('test://404',p) assert(x==true and type(xe)=='table' and file.read(p)~='giữ nguyên') file.write(p,'giữ nguyên')\n"             /* an error page is saved like any answer, as in the original */
        "x,xe=http.download('test://404',p,nil,true) assert(x==false and file.read(p)=='giữ nguyên')\n"
        "x,xe=http.download('test://broken',p) assert(x==false and xe:find('mất kết nối') and file.read(p)=='giữ nguyên')\n"
        "local l='%s/lk.bin' assert(file.link(p,l,true)) assert(http.download('test://echo',l) and file.read(p)=='GET|') assert(file.remove(l) and file.exists(p))\n"      /* đích là liên kết: thay tệp thật */
        "x,xe=http.download('test://echo','%s') assert(x==false and type(xe)=='string')\n"
        "for _,n in ipairs(file.list('%s')) do assert(not n:find('moctmp'),n) end\n"
        "sys.log('DL OK')\n", dir, dir, dir, dir, dir, dir, dir, dir);
    rec[0]=0;
    int drc = moc_auto_run(dl, dout, sizeof dout);
    printf("download rc=%d out=[%s] rec=[%s]\n", drc, dout, rec);
    int dok = (drc == 0) && strstr(rec, "DL OK");
    /* dọn dẹp */
    char p[1100];
    snprintf(p,sizeof p,"%s/a.bin",dir); remove(p);
    snprintf(p,sizeof p,"%s/f.bin",dir); remove(p);
    rmdir(dir);

    ok = ok && dok;
    rmdir(iodir);
    /* os.exit(): kết thúc SCRIPT bình thường (rc 0, không thông báo lỗi), mã sau không chạy; cả khi gọi trong thread task */
    {
        char eo[256]; rec[0]=0;
        int e1 = moc_auto_run("sys.log('E1') os.exit(3) sys.log('KHONG')", eo, sizeof eo);
        int g1 = (e1 == 0) && strstr(rec,"E1") && !strstr(rec,"KHONG") && eo[0]==0;
        rec[0]=0;
        int e2 = moc_auto_run("local ok = pcall(error, 'x') sys.log('E2') os.exit() error('khong toi')", eo, sizeof eo);
        int g2 = (e2 == 0) && strstr(rec,"E2");
        rec[0]=0;
        int e3 = moc_auto_run("thread.dispatch(function() os.exit() end) sys.msleep(1000) sys.log('SAU')", eo, sizeof eo);
        int g3 = (e3 == 0) && !strstr(rec,"lỗi");
        printf("os.exit rc=%d/%d/%d out=[%s] rec=[%s]\n", e1, e2, e3, eo, rec);
        ok = ok && g1 && g2 && g3;
    }
    printf(ok ? "DATAAPI OK\n" : "DATAAPI FAIL\n");
    return ok ? 0 : 1;
}
