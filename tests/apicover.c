/* Coverage: thread/coroutine · timer · clipboard · pasteboard · dialog(helpers) · plist · device —
   các namespace chưa có test riêng. Dùng host stub ở hoststub.c (clipboard/pb/dialog/device cố định).
   Mục đích: chứng minh API GỌI ĐƯỢC + marshaling đúng + regression. KHÔNG phải test thiết bị. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <unistd.h>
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
        "do local ok,e=pcall(screen.image); assert(not ok and e:find('screen.image',1,true)) end\n"
        /* ---- thread (coroutine hợp tác) ---- */
        "local co = thread.create(function(a) local b=coroutine.yield(a+1) return b*2 end)\n"
        "local ok1,v1 = thread.resume(co, 10); assert(ok1 and v1==11, 'yield='..tostring(v1))\n"
        "assert(thread.status(co)=='suspended', 'status='..thread.status(co))\n"
        "local ok2,v2 = thread.resume(co, 5); assert(ok2 and v2==10, 'return='..tostring(v2))\n"
        "assert(thread.status(co)=='dead')\n"
        "local c2,s = thread.start(function() return 1 end); assert(s==true)\n"
        /* ---- thread scheduler hợp tác (dispatch/wait/timer/event/kill) ---- */
        "local order={} \n"
        "thread.dispatch(function() table.insert(order,'a1') thread.wait(5) table.insert(order,'a2') end)\n"
        "local hits=0 thread.timer_start(3,function() hits=hits+1 end,true)\n"   /* lặp mỗi 3ms */
        "local evn=0 local eid=thread.register_event('ping',function(x) evn=evn+x end)\n"
        "assert(thread.emit('ping',2)==1 and evn==2)\n"
        "thread.unregister_event('ping',eid) assert(thread.emit('ping',9)==0 and evn==2)\n"
        "local kid=thread.dispatch(function() while true do thread.wait(1) end end)\n"
        "assert(thread.kill(kid)==true and thread.kill(kid)==false)\n"
        "thread.run_loop(30)\n"                                                  /* bơm 30ms */
        "assert(order[1]=='a1' and order[2]=='a2', 'order='..tostring(order[1])..','..tostring(order[2]))\n"
        "assert(hits>=2, 'timer hits='..hits)\n"                                 /* ít nhất vài lần lặp */
        "assert(thread.current_id()==1)\n"                                       /* ngoài task = main */
        /* ---- tác vụ lỗi: có hàm xử lý -> gọi hàm đó; không có -> cả script dừng (tests/handbook.c); tác vụ tốt vẫn chạy tiếp ---- */
        "local good=false\n"
        "local caught thread.dispatch(function() error('loi thread co y') end, function(e) caught=e end)\n"
        "thread.dispatch(function() sys.msleep(1) good=true end)\n"
        "thread.run_loop(30) assert(caught:find('loi thread co y'))\n"
        "assert(good==true, 'thread tốt phải chạy xong dù thread khác lỗi')\n"
        /* ---- như gốc: luồng chạy trong sys.msleep của luồng chính; task sys.msleep = nhường ---- */
        "do local log={}\n"
        "  local id=thread.dispatch(function() log[#log+1]='t1' sys.msleep(10) log[#log+1]='t2' end)\n"
        "  sys.msleep(1) assert(log[1]=='t1' and log[2]==nil, 'task chạy trong msleep chính, rồi nhường')\n"
        "  assert(thread.wait(id, 2)==true and log[2]=='t2', 'thread.wait(id) chờ task xong')\n"
        "  local slow=thread.dispatch(function() sys.msleep(5000) end)\n"
        "  assert(thread.wait(slow, 0.02)==false, 'hết hạn -> false') assert(thread.kill(slow))\n"
        "  local n=0 local tid=thread.timer_start(1,function() n=n+1 sys.msleep(2) end,true)\n"
        "  sys.msleep(15) thread.timer_stop(tid) assert(n>=2, 'timer chạy trong msleep, msleep trong callback không đệ quy: '..n)\n"
        "  local gen=coroutine.wrap(function() sys.msleep(1) coroutine.yield('g') end)\n"
        "  local inner=thread.dispatch(function() local first=gen() local v,n=first,0 while v==0 and n<500 do n=n+1 sys.msleep(2) v=gen() end log.g=v log.first=first end) thread.wait(inner, 2)\n"
        "  assert(log.first==0 and log.g=='g', 'a sleep in a coroutine of the script gives 0 to its resumer, as in the original: '..tostring(log.first)..' '..tostring(log.g)) end\n"
        /* ---- R2-03/04: timer một lần KHÔNG chạy lại khi callback ngủ/pump lồng; wait trong callback -> lỗi rõ ---- */
        "do local c=0 timer.after(0,function() c=c+1 sys.msleep(1) thread.pump() end) thread.pump() thread.pump() assert(c==1,'one-shot chạy 1 lần: '..c)\n"
        "  local tid=thread.dispatch(function() sys.msleep(10) end) local werr\n"
        "  timer.after(0,function() werr=thread.wait(tid,1) end) thread.run_loop(200)\n"
        "  assert(werr==true,'chờ được tác vụ khác từ callback hẹn giờ') thread.kill(tid)\n"
        "  sys.msleep(1) local base,ids=thread.pump(),{} timer.after(0,function() for i=1,50 do ids[i]=timer.after(1000,function() end) end end) thread.pump()\n"
        "  assert(#ids==50) for _,id in ipairs(ids) do assert(thread.timer_stop(id)) end assert(thread.pump()<=base) end\n"
        /* ---- timer ---- */
        "local t0 = timer.tick(); assert(type(t0)=='number')\n"
        "local e = timer.elapsed(function() timer.sleep(1) end); assert(e>=0, 'elapsed='..tostring(e))\n"
        "local tv=0 local ta=timer.after(2,function() tv=tv+1 end); thread.run_loop(20); assert(tv==1, 'after tv='..tv)\n"
        "assert(type(ta)=='number' and timer.cancel(ta)==true and timer.cancel(ta)==false)\n"             /* đã chạy xong -> cancel trả false */
        /* ---- sys.net_time / parse_http_date (thuần, UTC, không mạng) ---- */
        "assert(sys.parse_http_date('Thu, 01 Jan 1970 00:00:00 GMT')==0, 'epoch0')\n"
        "assert(sys.parse_http_date('Wed, 21 Oct 2026 07:28:00 GMT')==1792567680, 'date2026')\n"
        "assert(sys.parse_http_date('rác')==nil)\n"
        /* ---- cloud_ocr: kiểm soát dữ liệu — chưa cấu hình thì KHÔNG gửi, trả nil,err ---- */
        "local cv,ce=cloud_ocr.ocr('fakebytes'); assert(cv==nil and type(ce)=='string')\n"
        "assert(cloud_ocr.configure('https://ocr.local/api')==true and cloud_ocr.endpoint=='https://ocr.local/api')\n"
        "local cv2,ce2=cloud_ocr.ocr(12345); assert(cv2==nil and type(ce2)=='string')\n"  /* kiểu sai -> nil,err */
        "cloud_ocr.endpoint=nil\n"                                              /* reset trạng thái */
        /* ---- vocr.report_error: log cục bộ, trả true ---- */
        "assert(vocr.report_error('loi test')==nil)\n"
        "assert(vocr.report_error({code=1})==nil)\n"
        /* ---- utils.launch_args / is_launch_via_app (mặc định an toàn khi host chưa đặt) ---- */
        "assert(type(utils.launch_args())=='table' and #utils.launch_args()==0)\n"
        "assert(utils.is_launch_via_app()==false)\n"
        "_MOC_LAUNCH_ARGS={'a','b'} _MOC_LAUNCHED_VIA_APP=true\n"
        "assert(#utils.launch_args()==2 and utils.launch_args()[1]=='a' and utils.is_launch_via_app()==true)\n"
        "_MOC_LAUNCH_ARGS=nil _MOC_LAUNCHED_VIA_APP=nil\n"
        /* ---- ftp: đăng ký tồn tại; harness này KHÔNG link FtpBackend -> trả nil,err gọn (không crash) ---- */
        "assert(type(ftp.download)=='function' and type(ftp.upload)=='function')\n"
        "do local ok,e=ftp.download('127.0.0.1','r','/tmp/x'); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=ftp.download({}); assert(ok==nil and type(e)=='string') end\n"   /* thiếu tham số -> nil,err */
        /* ---- tính năng host iOS: đăng ký tồn tại + degrade gọn trên Linux (weak extern NULL) ---- */
        "assert(type(utils.qr_encode)=='function' and type(utils.add_contacts)=='function')\n"
        "assert(type(utils.open_code_scanner)=='function' and type(utils.video_to_album)=='function')\n"
        "assert(type(webview.show)=='function' and type(webview.eval)=='function' and type(webview.destroy)=='function')\n"
        "do local ok,e=utils.qr_encode('hi'); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=utils.add_contacts{{firstName='Tên',phoneNumbers={'0900'}}}; assert(ok==false and type(e)=='string') end\n"
        "do local ok,e=utils.video_to_album('/x.mov'); assert(ok==false and type(e)=='string') end\n"
        "do local ok,e=webview.show('https://x',false); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=webview.eval(1,'1+1'); assert(ok==nil and type(e)=='string') end\n"
        "assert(utils.close_code_scanner()==false)\n"             /* không có host -> false */
        /* ---- APPLE/PRIVATE READY-PENDING-PERMISSION: đăng ký tồn tại + trả lỗi rõ (weak NULL trên Linux) ---- */
        "assert(type(key.send_text)=='function' and type(touch.show_pose)=='function')\n"
        "assert(type(accelerometer)=='table' and type(accelerometer.simulate)=='function' and type(accelerometer.shake)=='function')\n"
        "assert(type(accelerometer.rotate_home_on_top)=='function' and type(accelerometer.rotate_home_on_right)=='function')\n"
        "assert(type(screen.init)=='function' and type(screen.keep)=='function' and type(screen.is_keeped)=='function')\n"
        "assert(type(screen.rotate_xy)=='function' and type(screen.init_home_on_top)=='function')\n"
        "do local ok,e=key.send_text('xin chào'); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=touch.show_pose(true); assert(not ok and type(e)=='string') end\n"
        "assert(select('#',accelerometer.simulate(0,0,9.8))==0)\n"
        "assert(select('#',accelerometer.shake())==0)\n"
        "assert(select('#',accelerometer.rotate_home_on_left())==0)\n"
        "do local ok,e=screen.keep(); assert(ok==nil and type(e)=='string') end\n"
        "assert(screen.is_keeped()==false)\n"                                   /* keep thất bại -> không giữ */
        "assert(screen.init_home_on_right()==0 and screen.init_home_on_bottom()==1 and screen.init(1)==0 and screen.init(0)==1)\n"
        "assert(screen.init(4)==0 and screen.init(-1)==3 and screen.init(0)==0 and not pcall(screen.init))\n"
        "assert(select('#',screen.unkeep())==0 and screen.is_keeped()==false)\n"
        /* ---- finalizer gọi lại proc_* trên cùng hàng đợi trong lúc dựng bảng (R43-01) ---- */
        "do for r=1,20 do for i=1,300 do proc_queue_push('gcq', ('x'):rep(50)..i) end\n"
        "  for i=1,200 do setmetatable({}, {__gc=function() proc_queue_clear('gcq') proc_queue_push('gcq','moi') end}) end\n"
        "  local t = proc_queue_read('gcq') for _,v in ipairs(t) do assert(type(v)=='string' and #v>0) end\n"
        "  for i=1,200 do setmetatable({}, {__gc=function() proc_queue_pop('gcq') end}) end\n"
        "  t = proc_queue_clear('gcq') for _,v in ipairs(t) do assert(type(v)=='string' and #v>0) end end collectgarbage() proc_queue_clear('gcq') end\n"
        /* ---- bit32: vị trí/bề rộng kiểm trước khi đổi sang 32 bit (R43-18) ---- */
        "for _,a in ipairs{{1,4294967296},{1,-1},{1,32},{1,31,2},{1,0,33},{1,0,0},{1,0,4294967297}} do assert(not pcall(bit32.extract, table.unpack(a)), a[2]) end\n"
        "assert(bit32.extract(0xF0,4,4)==15 and bit32.extract(0x80000000,31)==1 and bit32.extract(5,0,32)==5 and not pcall(bit32.replace,1,1,4294967296))\n"
        /* ---- plist: mảng rỗng giữ loại khi đọc typed (R43-10) ---- */
        "do local s=plist.encode({a=setmetatable({},plist.array_mt),b={}}) assert(s:find('<array/>',1,true) and s:find('<dict/>',5,true)) for _,f in ipairs{'xml','binary'} do\n"
        "  local t=plist.decode(plist.encode(plist.decode(s,{typed=true}),f),{typed=true}) assert(getmetatable(t.a)==plist.array_mt and getmetatable(t.b)==nil and getmetatable(plist.decode(s).a)==nil, f) end end\n"
        /* ---- path.*: quản lý đường dẫn thống nhất (data_path='/stub/Documents' trong hoststub) ---- */
        "assert(type(path)=='table' and type(path.join)=='function' and type(path.remap_legacy)=='function')\n"
        "assert(path.join('/a','b','c')=='/a/b/c', 'join='..tostring(path.join('/a','b','c')))\n"
        "assert(path.join('/a/','/b')=='/a/b', 'join2='..tostring(path.join('/a/','/b')))\n"
        "assert(path.join('/a', nil, 'b')=='/a/b', 'join nil='..tostring(path.join('/a', nil, 'b')))\n"  /* nil bị bỏ, không dừng */
        "assert(path.join('', '/foo')=='/foo', 'join abs='..tostring(path.join('', '/foo')))\n"  /* giữ absolute */
        "assert(path.data()=='/stub/Documents' and path.bundle()=='/stub/XtouchPR.app')\n"
        "assert(path.scripts()=='/stub/Documents/lua/scripts' and path.images()=='/stub/Documents/res', 'scripts='..tostring(path.scripts()))\n"
        "assert(path.lua()=='/stub/Documents/lua' and path.logs()=='/stub/Documents/log')\n"
        "assert(path.remap_legacy('/var/mobile/Media/1ferver/lua/x.lua')=='/stub/Documents/lua/x.lua', 'remap='..tostring(path.remap_legacy('/var/mobile/Media/1ferver/lua/x.lua')))\n"
        "assert(path.remap_legacy('/var/jb/var/mobile/Media/1ferver/a')=='/stub/Documents/a')\n"
        "assert(path.remap_legacy('/Documents/keep.lua')=='/Documents/keep.lua')\n"  /* không khớp -> nguyên path */
        "assert(path.remap_legacy('/var/mobile/Media/1ferver')=='/stub/Documents')\n"  /* exact dir -> data_path */
        "assert(path.remap_legacy('/var/mobile/Media/1ferver/../../etc/x')=='/var/mobile/Media/1ferver/../../etc/x')\n"  /* leads out of the folder: unchanged */
        "assert(path.remap_legacy('/var/mobile/Media/1ferver/a/../b')=='/var/mobile/Media/1ferver/a/../b')\n"
        "assert(path.remap_legacy('/var/mobile/Media/1ferverOther/x')=='/var/mobile/Media/1ferverOther/x')\n"  /* ranh giới tiền tố: không khớp nhầm */
        /* ---- PLATFORM-UNSUPPORTED: 54 API gốc gọi được + trả (nil, lỗi rõ 'PLATFORM-UNSUPPORTED'), không crash ---- */
        "assert(type(app.install)=='function' and type(app.quit)=='function' and type(app.mem_read)=='function')\n"
        "assert(type(device.udid)=='function' and type(device.set_volume)=='function' and type(device.turn_on_wifi)=='function')\n"
        "assert(type(clear)=='table' and type(clear.caches)=='function' and type(clear.keychain)=='function')\n"
        "assert(type(gps)=='table' and type(gps.fake)=='function' and type(gps.clear)=='function')\n"
        "do local ok,e=app.install('x'); assert(ok==false and e=='/x: No such file or directory') end\n"
        "do local ok,e=device.udid(); assert(ok==nil and type(e)=='string' and e:find('device.udid',1,true)) end\n"
        "do local ok,e=pcall(clear.app_data); assert(not ok and e:find('clear.app_data',1,true)) end\n"
        "do local ok,e=pcall(gps.fake,1,2); assert(ok==false and (e=='gps.fake has been removed for policy reasons' or e=='gps.fake đã bị xóa vì lý do chính sách')) end\n"
        /* không ghi đè impl THẬT: device.name/model vẫn là hàm thật, không bị thay bằng unsupported */
        "assert(type(device.name)=='function' and type(app.bundle_id)=='function')\n"
        /* ---- clipboard (host stub trong tiến trình) ---- */
        "clipboard.clear(); assert(clipboard.has_text()==false)\n"
        "assert(clipboard.set('xin chào'))\n"
        "assert(clipboard.has_text()==true)\n"
        "assert(clipboard.get()=='xin chào', 'clip='..tostring(clipboard.get()))\n"
        "assert(clipboard.set_url('https://xtouchpr.local')); assert(clipboard.has_url()==true)\n"
        "assert(clipboard.get_url()=='https://xtouchpr.local')\n"
        /* clear.pasteboard = tương đương CHÍNH THỨC (alias clipboard.clear), KHÔNG còn PLATFORM-UNSUPPORTED */
        "assert(type(clear.pasteboard)=='function')\n"
        "clipboard.set('tạm'); assert(clipboard.has_text()==true)\n"
        "assert(type(clear.pasteboard())=='table'); assert(clipboard.has_text()==false)\n"
        /* ---- pasteboard theo UTI ---- */
        "assert(pasteboard.write('dữ liệu UTI','public.text'))\n"  /* (data, uti) — khớp bản gốc */
        "assert(pasteboard.read('public.text')=='dữ liệu UTI', 'pb='..tostring(pasteboard.read('public.text')))\n"
        "assert(pasteboard.read('public.khac')=='', 'UTI khác: chuỗi rỗng')\n"
        /* ---- dialog (stub: alert→nút 1, input→mặc định) ---- */
        "local btn = dialog.alert('t','m','A\\nB'); assert(btn==1, 'btn='..tostring(btn))\n"
        "assert(dialog.input('t','m','mặc định')=='mặc định')\n"
        /* ---- plist encode/decode round-trip ---- */
        "local p = plist.decode(plist.encode({name='XtouchPR', n=3, arr={1,2,3}, on=true}))\n"
        "assert(p.name=='XtouchPR' and p.n==3 and p.arr[2]==2 and p.on==true, 'plist round-trip sai')\n"
        /* ---- binary plist (bplist00) decode — fixture sinh bằng Python plistlib FMT_BINARY ---- */
        "local bhex = '62706c6973743030da0102030405060708090a0b0c0d0e12131617181955617363696954626c6f6255636f756e74546c697374546e616d65566e6573746564526e6f526f6b55726174696f547768656e5568656c6c6f430001ff102aa30f101110011002100363004d1ed90063d11415516b51760809233ff8000000000000330000000000000000081d23282e33383f42454b50565a5c606264666d70727475767f0000000000000101000000000000001a00000000000000000000000000000088'\n"
        "local bp = plist.decode(utils.hex_decode(bhex))\n"
        "assert(type(bp)=='table','bplist decode ra bảng')\n"
        "assert(bp.name=='Mộc','bplist chuỗi UTF-16 (Mộc): '..tostring(bp.name))\n"
        "assert(bp.ascii=='hello','bplist chuỗi ASCII')\n"
        "assert(bp.count==42 and math.type(bp.count)=='integer','bplist int')\n"
        "assert(math.abs(bp.ratio-1.5)<1e-9,'bplist real')\n"
        "assert(bp.ok==true and bp.no==false,'bplist bool')\n"
        "assert(#bp.list==3 and bp.list[1]==1 and bp.list[3]==3,'bplist array')\n"
        "assert(bp.nested.k=='v','bplist dict lồng')\n"
        "assert(bp.blob==string.char(0,1,255),'bplist data byte thô')\n"
        "assert(bp.when=='2001-01-01T00:00:00Z','bplist date ISO UTC: '..tostring(bp.when))\n"
        "assert(select(1,plist.decode('bplist00'..string.rep('\\0',40)))==nil,'bplist trailer rỗng → nil gọn, không crash')\n"
        "assert(select(1,plist.decode('bplist00short'))==nil,'bplist quá ngắn → nil gọn, không crash')\n"
        "local okbp,ebp = plist.decode('bplist00'..string.rep('\\1',40)); assert(okbp==nil and type(ebp)=='string','bplist trailer rác → nil+thông điệp')\n"
        /* bplist UTF-16 cặp surrogate (ký tự ngoài BMP, emoji U+1F600) → UTF-8 4 byte đúng */
        "local emo = plist.decode(utils.hex_decode('62706c6973743030d101025165640041d83dde000042080b0d0000000000000101000000000000000300000000000000000000000000000016')).e\n"
        "assert(emo == 'A'..utf8.char(0x1F600)..'B','bplist surrogate pair (emoji): '..tostring(emo))\n"
        /* ---- PARTIAL host-backed: nhánh degrade Linux (weak extern NULL) + validate input ----
           Trên Linux host weak = NULL -> binding phải trả (nil,lỗi) gọn, KHÔNG crash, và validate
           tham số TRƯỚC khi gọi host. Xác nhận C-marshaling + guard cho 13 API trước đây chưa phủ. */
        "assert(type(webview)=='table' and type(webview.show)=='function' and type(webview.eval)=='function')\n"
        "do local r,e=webview.show('<b>hi</b>',true); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        /* id chưa do script tạo -> lỗi rõ TRƯỚC host (một bảng id duy nhất, review Codex R3-06) */
        "do local r,e=webview.eval('1+1',0); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "do local r,e=webview.eval('x',-1); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "do local r,e=webview.eval('1+1'); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "do local r=webview.frame(1); assert(r.width==0 and r.level==0) end\n"
        "assert(select('#',webview.hide(5))==0)\n"
        "assert(select('#',webview.destroy(5))==0)\n"
        "do local ok,e=pcall(utils.qr_encode,'abc',0); assert(not ok and e:find('table expected',1,true)) end\n"  /* the original wants a table there */
        "do local ok,e=pcall(utils.qr_encode,'abc',100); assert(not ok and e:find('table expected',1,true)) end\n"
        "do local ok,e=pcall(utils.qr_encode,'abc',{}); assert(not ok and e:find('integer expected',1,true),e) local r r,e=utils.qr_encode('abc',{size=64}); assert(r==nil and type(e)=='string' and e:find('iOS',1,true),e) end\n"  /* no picture from the stand-in of the host */
        "do local r,e=utils.add_contacts{{firstName='Tên',phoneNumbers={'0900'}}}; assert(r==false and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "do local r,e=utils.remove_all_contacts(); assert(r==false and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "do local r,e=utils.open_code_scanner(); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "assert(utils.close_code_scanner()==false)\n"  /* host NULL -> false, không crash */
        /* video_to_album: chỉ THÊM album -> gate 'photos_add'; stub đặt photos_add=restricted -> perm_gate chặn SỚM */
        "do local r,e=utils.video_to_album('/tmp/x.mp4'); assert(r==false and type(e)=='string' and e:find('photos_add',1,true) and e:find('restricted',1,true)) end\n"
        /* ---- Permission Manager: status/kind/request/list (runtime; stub xác định) ---- */
        "assert(type(permission)=='table' and type(permission.status)=='function')\n"
        "assert(permission.status('camera')=='not_determined')\n"
        "assert(permission.status('photos')=='denied')\n"
        "assert(permission.status('photos_add')=='restricted')\n"
        "assert(permission.status('background_refresh')=='granted')\n"
        "assert(permission.status('hid')=='unavailable')\n"
        "assert(permission.status('screen_capture')=='unavailable')\n"
        "do local r,e=permission.status('khong_ton_tai'); assert(r==nil and type(e)=='string' and e:find('lạ',1,true)) end\n"
        "assert(permission.kind('camera')=='user' and permission.kind('hid')=='entitlement')\n"
        "assert(permission.kind('local_network')=='network' and permission.kind('background_refresh')=='system')\n"
        "assert(permission.request('photos')=='denied')\n"                           /* request trả trạng thái, không tự nâng quyền */
        "local pl=permission.list(); assert(type(pl)=='table' and pl.camera.kind=='user' and pl.camera.status=='not_determined')\n"
        "assert(pl.hid.kind=='entitlement' and pl.hid.status=='unavailable')\n"
        /* ---- device (stub cố định) ---- */
        "assert(type(device.name())=='string' and #device.name()>0)\n"
        "assert(type(device.model())=='string')\n"
        /* is_vpn_on: API CÔNG KHAI (getifaddrs) -> boolean, KHÔNG còn PLATFORM-UNSUPPORTED (không ném lỗi) */
        "assert(type(device.is_vpn_on)=='function' and type(device.is_vpn_on())=='boolean')\n"
        /* ---- clear.* OWN-SCOPE (stub trả 0 = thành công); bảo vệ license/config ở host Swift ---- */
        "assert(clear.cookies()==true)\n"
        "assert(clear.caches()==true)\n"
        "assert(not pcall(clear.keychain))\n"
        /* các clear còn lại VẪN PLATFORM-UNSUPPORTED (không tự làm bản phá dữ liệu) */
        /* all_photos: PhotoKit thật trên iOS; stub đặt photos=denied -> perm_gate CHẶN sớm (không còn UNSUPPORTED) */
        "do local r,e=clear.all_photos(); assert(r==nil and type(e)=='string' and e:find('photos',1,true) and e:find('denied',1,true) and not e:find('PLATFORM-UNSUPPORTED',1,true)) end\n"
        "do local r,e=clear.app_data('com.x'); assert(r==false and type(e)=='string') end\n"
        "do local r,e=clear.all_keychain(); assert(r==false and type(e)=='string' and e:find('clear.all_keychain: ',1,true)) end\n"
        /* ---- hành vi GỐC mới (FINAL AUDIT 2026-12-21) ---- */
        "do local d='/tmp/moc_apicover_ls' file.remove(d..'/a/b.txt') file.remove(d..'/top.txt')\n"
        "  assert(file.mkdir(d..'/a')) assert(file.write(d..'/a/b.txt','x')) assert(file.write(d..'/top.txt','y'))\n"
        "  assert(file.exists(d)=='directory' and file.exists(d..'/top.txt')=='file' and file.exists(d..'/khong')==false)\n"
        "  local all=file.list(d,true) local set={} for _,v in ipairs(all) do set[v]=true end\n"
        "  assert(set[d..'/a'] and set[d..'/a/b.txt'] and set[d..'/top.txt'] and #all==4 and all[4]==d and (all[1]==d..'/a/b.txt' or all[2]==d..'/a/b.txt'), #all)\n"
        "  local names=file.list(d) assert(#names==2)\n"
        "  assert(file.list(d..'/top.txt',true)==nil)\n"
        "  file.remove(d..'/a/b.txt') file.remove(d..'/top.txt') end\n"
        "do local im=image.new(3,2) assert(im:width()==3 and im:height()==2) local r,g,b,a=im:pixel(1,1) assert(r==0 and g==0 and b==0 and a==0) end\n"
        "assert(string.atrim(' a b\\tc ')=='abc' and ('abc'):md5()==utils.md5('abc') and string.to_hex('A')==utils.hex_encode('A'))\n"
        "assert(string.from_hex(string.to_hex('xy'))=='xy' and string.base64_decode(string.base64_encode('hi'))=='hi' and string.sha1('a')==utils.sha1('a'))\n"
        "assert(math.type(sys.mtime())=='integer' and sys.mtime()>1700000000000)\n"
        "do local w,h=screen.size() assert(math.type(w)=='integer' and math.type(h)=='integer') end\n"
        "do local r,e=clear.keychain('com.khac.app') assert(r==false and e:find('clear.keychain: ',1,true)) end\n"
        "do local r,e=app.data_path('com.khac.app') assert(r==nil and type(e)=='string') end\n"
        "assert(type(app.data_path(app.bundle_id()))=='string' and type(app.data_path())=='string')\n"
        "assert(clear.keychain(app.bundle_id())=='ok')\n"
        "assert(device.front_orien()==4)\n"
        /* require .lua người dùng (văn bản, cùng sandbox) + chặn bytecode + toán 5.3 + XXT_*_PATH */
        "do local d='/tmp/moc_apicover_req' file.mkdir(d..'/pkg')\n"
        "  assert(file.write(d..'/mymod.lua','local M={} function M.add(a,b) return a+b end return M'))\n"
        "  assert(file.write(d..'/pkg/init.lua','return {name=...}'))\n"
        "  assert(file.write(d..'/bad.lua','return ('))\n"
        "  local old=package.path package.path=d..'/?.lua;'..d..'/?/init.lua'\n"
        "  local m=require('mymod') assert(m.add(2,3)==5 and require('mymod')==m)\n"
        "  assert(require('pkg').name=='pkg')\n"
        "  assert(package.searchpath('mymod', package.path)==d..'/mymod.lua')\n"
        "  assert(not pcall(require,'../etc/passwd') and not pcall(require,'/abs') and not pcall(require,'khong_co_mod'))\n"
        "  assert(not pcall(require,'bad'))\n"
        "  local bc=string.dump(function() return 1 end)\n"
        "  assert(load(bc)()==1) local f,e=load(bc..' ') assert(f==nil and e:find('binary',1,true))\n"
        "  assert(file.write(d..'/bc.out',bc)) assert(loadfile(d..'/bc.out')()==1 and dofile(d..'/bc.out')==1)\n"      /* what string.dump wrote comes back from a file, as in the original; anything else is refused */
        "  file.write(d..'/bc.out',bc:sub(1,-2)..'x') local g,e2=loadfile(d..'/bc.out') assert(g==nil and e2:find('precompiled chunk',1,true) and not pcall(dofile,d..'/bc.out'))\n"
        "  assert(load('return x','c','t',{x=7})()==7 and load('return 1+1')()==2)\n"
        "  package.path=old\n"
        "  for _,f in ipairs({'mymod.lua','pkg/init.lua','bad.lua','bc.out'}) do file.remove(d..'/'..f) end end\n"
        "assert(math.pow(2,10)==1024 and math.ldexp(0.5,3)==4 and math.abs(math.log10(1000)-3)<1e-12)\n"
        "do local m,e=math.frexp(8) assert(m==0.5 and e==4) m,e=math.frexp(-3) assert(m==-0.75 and e==2) assert(math.frexp(0)==0) end\n"
        "do local m,e=math.frexp(0x1p1023) assert(m==0.5 and e==1024) assert(math.ldexp(0.5,1024)==0x1p1023) assert(math.ldexp(1,math.maxinteger)==math.huge) end\n"
        /* require: false không được cache (như Lua chuẩn); preload tự ghi package.loaded được giữ */
        "do local cnt=0 package.preload.f_mod=function() cnt=cnt+1 return false end\n"
        "  assert(require('f_mod')==false and require('f_mod')==false and cnt==2, 'false không cache')\n"
        "  package.preload.ex_mod=function(name) package.loaded[name]={value=42} end\n"
        "  assert(require('ex_mod').value==42)\n"
        "  package.preload.nil_mod=function() end assert(require('nil_mod')==true) end\n"
        "assert(math.abs(math.cosh(0)-1)<1e-12 and math.sinh(0)==0 and math.tanh(100)==1.0 and unpack==table.unpack)\n"
        "assert(XXT_HOME_PATH=='/stub/Documents' and XXT_SCRIPTS_PATH=='/stub/Documents/lua/scripts' and XXT_CONF_FILE_NAME=='/stub/Documents/1ferver.conf')\n"
        "assert(package.path:find('./?.lua;./?/init.lua',1,true)==1 and (XXT_HOME_PATH==nil or package.path:find(';/stub/Documents/lua/?.lua;.*;/stub/Documents/lua/scripts/%?%.lua') or package.path:find('/stub/Documents/lua/?.lua;',1,true)))\n"
        "sys.log('APICOVER OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc){ fprintf(stderr,"apicover LỖI: %s\n", out); return 1; }
    /* moc_auto_run_ex: tham số khởi chạy do host truyền (JSON) + cờ chạy từ app; không rò sang lần chạy sau */
    rc = moc_auto_run_ex("local a=utils.launch_args() assert(a.mode=='x' and a.n==3 and a.list[2]=='b', 'launch_args')\n"
                         "assert(utils.is_launch_via_app()==true)", "{\"mode\":\"x\",\"n\":3,\"list\":[\"a\",\"b\"]}", 1, out, sizeof out);
    if(rc){ fprintf(stderr,"apicover launch_ex LỖI: %s\n", out); return 1; }
    /* JSON tham số hỏng / không phải object|array / lồng quá sâu -> lỗi khởi chạy rõ ràng, script KHÔNG chạy (R4-08) */
    rc = moc_auto_run_ex("error('không được chạy')", "{khong-phai-json", 0, out, sizeof out);
    if(rc != 1 || !strstr(out,"launch_args")){ fprintf(stderr,"apicover launch_ex JSON hỏng rc=%d out=%s\n", rc, out); return 1; }
    rc = moc_auto_run_ex("error('không được chạy')", "\"chuoi\"", 0, out, sizeof out);
    if(rc != 1 || !strstr(out,"launch_args")){ fprintf(stderr,"apicover launch_ex scalar rc=%d out=%s\n", rc, out); return 1; }
    { char deep[2300]; int i = 0; for(; i < 1100; i++) deep[i] = '['; deep[i++] = '1'; for(int j = 0; j < 1100; j++) deep[i++] = ']'; deep[i] = 0;
      rc = moc_auto_run_ex("error('không được chạy')", deep, 0, out, sizeof out);
      if(rc != 1 || !strstr(out,"launch_args")){ fprintf(stderr,"apicover launch_ex sâu rc=%d out=%s\n", rc, out); return 1; } }
    rc = moc_auto_run("local a=utils.launch_args() assert(a.type=='spawn' and a.path=='' and a.spawn_args=='' and next(a.envp)==nil and utils.is_launch_via_app()==false)", out, sizeof out);
    if(rc){ fprintf(stderr,"apicover launch reset LỖI: %s\n", out); return 1; }
    /* proc_*: giá trị cũ, hàng đợi FIFO, sống QUA lần chạy (kho trong tiến trình); print.out; deep_print; nLog */
    rc = moc_auto_run(
        "assert(proc_put('k','v1')=='' and proc_put('k','v2')=='v1' and proc_get('k')=='v2' and proc_get('khong')=='')\n"
        "assert(proc_queue_push('q','a')==1 and proc_queue_push('q','b')==2 and proc_queue_size('q')==2)\n"
        "assert(proc_queue_pop('q')=='a' and proc_queue_size('q')==1)\n"
        "assert(proc_put('',1)=='' and proc_get('')=='' and proc_put(string.rep('k',257),1)=='' and proc_take(string.rep('k',257))=='1')\n"
        "print('dòng 1', 2) print(nil) assert(print.out()=='dòng 1\\t2\\nnil', print.out())\n"
        "local s=table.deep_print({b={1,2},a='x'}) assert(s:find('a = \"x\"',1,true) and s:find('[1] = 1',1,true))\n"
        "local cyc={} cyc.me=cyc assert(table.deep_print(cyc):find('me = \"table: 0x',1,true))\n"
        "assert(select('#', nLog('a',1))==0)\n"
        "assert(#string.aes128_encrypt('x','k')==16)\n"
        "local g1,m2=string.from_gbk('\\xC4\\xE3') assert(g1==nil and type(m2)=='string')\n", out, sizeof out);
    if(rc){ fprintf(stderr,"apicover proc/print LỖI: %s\n", out); return 1; }
    rc = moc_auto_run("assert(proc_get('k')=='v2' and proc_queue_pop('q')=='b' and proc_queue_pop('q')=='')\n"
                      "for i=1,5 do proc_queue_push('q2',i) end local c=proc_queue_clear('q2') assert(#c==5 and c[1]=='1' and c[5]=='5' and proc_queue_size('q2')==0)\n"
                      "assert(print.out()=='', 'bộ đệm print mới mỗi lần chạy')", out, sizeof out);
    if(rc){ fprintf(stderr,"apicover proc persist LỖI: %s\n", out); return 1; }
    rc = moc_auto_run("sys.log('before') os.restart() error('không tới đây')", out, sizeof out);
    if(rc != 3 || strcmp(out,"restart")){ fprintf(stderr,"apicover os.restart rc=%d out=%s\n", rc, out); return 1; }
    /* R3-08: launch args giữ null (json.null) -> mảng không bị cắt, {"v":null} khác khoá vắng */
    rc = moc_auto_run_ex("local a=utils.launch_args() assert(#a==3 and a[1]==1 and a[2]==json.null and a[3]==json.null, 'null: '..#a)",
                         "[1,null,null]", 0, out, sizeof out);
    if(rc){ fprintf(stderr,"apicover launch null LỖI: %s\n", out); return 1; }
    /* R3-01 / R3-09 / R3-07: run_loop lồng trong callback -> lỗi (không treo); thread.wait in a coroutine of the script does not hang;
       merge toạ độ cực trị -> không làm gì (không tràn số có dấu) */
    rc = moc_auto_run(
        "local r1 timer.after(0, function() local ok,e=pcall(thread.run_loop) r1 = (not ok) and tostring(e) end)\n"
        "thread.dispatch(function() end) thread.run_loop() assert(r1 and r1:find('đang chạy',1,true), tostring(r1))\n"
        "local target = thread.dispatch(function() sys.msleep(5) end) local r2\n"
        "thread.dispatch(function() local co=coroutine.create(function() return thread.wait(target) end)\n"
        "  local ok,e=coroutine.resume(co) r2 = ok and e end)\n"
        "thread.run_loop() assert(r2==0, tostring(r2))\n"                      /* waiting in a coroutine of the script gives control and a 0 to its resumer, as in the original */
        "local a, b = image.new(3,3), image.new(3,3,string.rep('\\255\\0\\0\\255', 9))\n"
        "assert(a:merge(b, math.mininteger, 1)==a and a:merge(b, math.maxinteger, 1)==a)\n"
        "assert(image.merge(a, b, 1, math.mininteger)==a and image.merge(a, b, 1, math.maxinteger)==a)\n"
        "assert(a:merge(b, -2, 1)==a and a:merge(b, 4, 1)==a)\n"
        "local r,g = a:pixel(1,1) assert(r==0 and g==0, 'không vẽ gì')\n"
        "assert(a:merge(b, 3, 3)==a) r = a:pixel(3,3) assert(r==255, 'góc chồng 1 điểm')\n", out, sizeof out);
    if(rc){ fprintf(stderr,"apicover R3 LỖI: %s\n", out); return 1; }
    /* R4-01: nhận diện restart KHÔNG gọi metamethod; bảng lỗi thường không giả được restart.
       R13-02 (đổi ngữ nghĩa có chủ đích): pcall chỉ nhận false một lần — yêu cầu restart vẫn giữ, lần chạy kết thúc rc 3. */
    rc = moc_auto_run("error(setmetatable({}, {__index=function() error('phụ') end}), 0)", out, sizeof out);
    if(rc != 1){ fprintf(stderr,"apicover R4-01 metamethod rc=%d out=%s\n", rc, out); return 1; }
    rc = moc_auto_run("error({_moc_restart=true}, 0)", out, sizeof out);
    if(rc != 1){ fprintf(stderr,"apicover R4-01 giả restart rc=%d\n", rc); return 1; }
    rc = moc_auto_run("local ok=pcall(os.restart) assert(ok==false)", out, sizeof out);
    if(rc != 3 || strcmp(out, "restart")){ fprintf(stderr,"apicover R4-01 pcall restart rc=%d out=%s\n", rc, out); return 1; }
    /* R4-05 / R4-10: ngân sách tổng 64 MiB; khoá chỉ có hàng đợi tự gỡ khi rỗng (không chiếm chỗ khoá) */
    rc = moc_auto_run(
        "local v=string.rep('x',1024*1024) local n=0\n"
        "while proc_queue_push('big',v)>0 do n=n+1 assert(n<=64) end\n"
        "assert(n>=60 and n<=64, 'n='..n) assert(proc_queue_size('big')==n) while proc_queue_pop('big')~='' do n=n-1 end assert(n==0)\n"
        "assert(proc_queue_push('big',v)==1 and proc_queue_pop('big')==v and proc_queue_size('big')==0)\n"
        "for i=1,4100 do local k='tmp-'..i proc_queue_push(k,'x') proc_queue_clear(k) end\n"
        "for i=1,4100 do local k='tmq-'..i proc_queue_push(k,'x') assert(proc_queue_pop(k)=='x') end\n"
        "assert(proc_queue_push('new-key','x')==1 and #proc_queue_clear('new-key')==1)\n"
        "assert(not pcall(proc_put,'big2',string.rep('y',1024*1024+1)))\n", out, sizeof out);
    if(rc){ fprintf(stderr,"apicover R4-05/10 LỖI: %s\n", out); return 1; }
    /* R4-07: print.out() không vượt giới hạn (4 MiB như bản gốc, đổi bằng print.limit) (kể cả MỘT dòng quá dài — giữ phần cuối); bỏ dòng cũ O(1) */
    rc = moc_auto_run(
        "assert(print.limit()==4194304) print(string.rep('a',10)..string.rep('x',2*1024*1024)) local o=print.out() assert(#o==2097162 and o:sub(-1)=='x', #o)\n"        /* 4 MiB, as in the original */
        "print.limit(1048576) local t0=os.clock() for i=1,100000 do print('') end print(string.rep('z',1048575)) o=print.out() assert(#o>=1048575 and #o<=1048575+100000, #o)\n"
        "assert(os.clock()-t0 < 20, 'bỏ dòng cũ quá chậm')\n", out, sizeof out);
    if(rc){ fprintf(stderr,"apicover R4-07 LỖI: %s\n", out); return 1; }
    /* R5-08: os.restart() trong task của scheduler -> chuyển tiếp ra ngoài, host nhận rc 3 */
    rc = moc_auto_run("thread.dispatch(function() os.restart() end) thread.run_loop() error('không tới đây')", out, sizeof out);
    if(rc != 3){ fprintf(stderr,"apicover R5-08 rc=%d out=%s\n", rc, out); return 1; }
    /* R5-01: phần tử RỖNG vẫn tính vào ngân sách (không phình RAM ngoài ngân sách); clear trả lại */
    rc = moc_auto_run(
        "local k, full = 0\n"
        "while not full do k = k + 1 local key = 'empty-'..k\n"
        "  for j = 1, 10000 do if proc_queue_push(key, '.') == 0 then full = true break end end end\n"
        "assert(k > 50 and k < 200, 'phần tử nhỏ không được tính: '..k)\n"
        "for i = 1, k do proc_queue_clear('empty-'..i) end\n"
        "assert(proc_queue_push('sau', string.rep('x', 1024*1024))==1 and #proc_queue_clear('sau')==1, 'ngân sách đã trả lại')\n"
        "proc_put('giữ', 'x') for i = 1, 1000 do proc_queue_push('giữ', '.') end for i = 1, 1000 do proc_queue_pop('giữ') end\n"
        "assert(proc_get('giữ')=='x' and proc_queue_size('giữ')==0)\n", out, sizeof out);
    if(rc){ fprintf(stderr,"apicover R5-01 LỖI: %s\n", out); return 1; }
    /* R5-03 / R6-09 / R61A-05: final __gc calling APIs with native buffers WORKS and does not leak (freed after lua_close; checked by LeakSanitizer).
       Finalizer ghi kết quả ra tệp; harness đọc SAU khi script kết thúc (thiếu tệp = finalizer không chạy = FAIL). */
    { char fin[] = "/tmp/moc-apicover-fin-XXXXXX"; int fd = mkstemp(fin); if(fd < 0){ perror("mkstemp"); return 1; } close(fd); remove(fin);
      char code2[1024];
      snprintf(code2, sizeof code2, "proc_put('lớn', string.rep('x', 4096))\n"
               "_G.fin = setmetatable({}, {__gc=function() local ok, e = pcall(function() proc_put('lớn', proc_get('lớn') .. '!') return #proc_get('lớn') end)\n"
               "  file.write('%s', ok and 'THÀNH CÔNG ' .. e or ('HỎNG ' .. tostring(e))) end})", fin);
      rc = moc_auto_run(code2, out, sizeof out);
      char got[256] = {0}; FILE *f = fopen(fin, "rb"); if(f){ size_t r = fread(got, 1, sizeof got - 1, f); got[r] = 0; fclose(f); } remove(fin);
      if(rc || strcmp(got, "THÀNH CÔNG 4097")){
          fprintf(stderr,"apicover R5-03/R6-09 rc=%d finalizer=[%s]\n", rc, got); return 1; } }
    /* FB4: 14 hàm proc_* + proc_take theo handbook công khai (docs/handbook/proc/…): đầy -> bỏ cũ nhất, chuỗi rỗng không thêm được,
       clear/read trả bảng, hai đầu, đếm/bỏ theo giá trị, giao dịch proc_dict_run (môi trường hạn chế, trần lệnh, Dừng vẫn cắt). */
    rc = moc_auto_run(
        "local Q='hai đầu' assert(proc_queue_push_front(Q,'b')==1 and proc_queue_push_front(Q,'a')==2 and proc_queue_push_back(Q,'c')==3 and proc_queue_push(Q,'')==3)\n"
        "assert(table.concat(proc_queue_read(Q))=='abc' and proc_queue_size(Q)==3 and proc_queue_pop_back(Q)=='c' and proc_queue_pop_front(Q)=='a' and proc_queue_pop(Q)=='b')\n"
        "assert(proc_queue_pop_back(Q)=='' and #proc_queue_read(Q)==0 and #proc_queue_clear(Q)==0 and proc_queue_size(Q)==0)\n"
        "for i=1,10005 do local n=proc_queue_push(Q,i) assert(n==math.min(i,10000)) end assert(proc_queue_pop(Q)=='6' and proc_queue_pop_back(Q)=='10005')\n"
        "proc_queue_push(Q,'x') proc_queue_push(Q,'y') for i=1,3 do proc_queue_push_front(Q,'đầu') end assert(proc_queue_size(Q)==10000)\n"
        "assert(proc_queue_count_value(Q,'đầu')==3 and proc_queue_pop_value(Q,'đầu')==3 and proc_queue_count_value(Q,'đầu')==0 and proc_queue_size(Q)==9997 and proc_queue_pop(Q)=='7')\n"
        "proc_queue_clear(Q) for i=1,20 do proc_queue_push(Q, i%2==0 and 'chẵn' or 'lẻ') end assert(proc_queue_pop_value(Q,'lẻ')==10 and table.concat(proc_queue_clear(Q)):find('lẻ')==nil)\n"
        "assert(proc_queue_pop_value('không có','x')==0 and proc_queue_count_value('không có','x')==0)\n"
        /* ngẫu nhiên đối chiếu với mô hình bảng Lua */
        "local m, K = {}, 'mô hình' math.randomseed(7) for i=1,20000 do local r=math.random(6)\n"
        "  if r==1 then m[#m+1]=''..i assert(proc_queue_push_back(K,i)==#m) elseif r==2 then table.insert(m,1,''..i) assert(proc_queue_push_front(K,i)==#m)\n"
        "  elseif r==3 then assert(proc_queue_pop_front(K)==(table.remove(m,1) or '')) elseif r==4 then assert(proc_queue_pop_back(K)==(table.remove(m) or ''))\n"
        "  elseif r==5 and i%50==0 then assert(table.concat(proc_queue_read(K),',')==table.concat(m,',')) elseif i%977==0 then assert(#proc_queue_clear(K)==#m) m={} end end\n"
        "proc_put('t','1') assert(proc_take('t')=='1' and proc_take('t')=='' and proc_get('t')=='')\n"
        /* giao dịch */
        "proc_put('đếm','41') local r,e=proc_dict_run([[local n=tonumber(proc_get('đếm'))+1 proc_put('đếm',n) return n]]) assert(r=='42' and e==nil and proc_get('đếm')=='42')\n"
        "assert(proc_dict_run('return nil')=='' and proc_dict_run('')=='' and proc_dict_run('return true')=='true')\n"
        "r,e=proc_dict_run('error(\"hỏng\")') assert(r==nil and e:find('hỏng',1,true)) r,e=proc_dict_run('return (') assert(r==nil and type(e)=='string')\n"
        "r,e=proc_dict_run('return tostring(require)..tostring(io)..tostring(os.execute)..tostring(sys.log)..type(bit32.band)..type(json.encode)..type(utils.gen_uuid)')\n"
        "assert(r=='nilnilnilnilfunctionfunctionfunction', tostring(r)..tostring(e))\n"
        "string.x=nil proc_dict_run('string.rò=1 rò=1') assert(string['rò']==nil and _G['rò']==nil)\n"
        "r,e=proc_dict_run('while true do end') assert(r==nil and e:find('giới hạn',1,true), tostring(e))\n"
        "r,e=proc_dict_run('while true do pcall(function() while true do end end) end') assert(r==nil and e:find('giới hạn',1,true), tostring(e))\n"
        "assert(proc_put('sau','x')=='' and proc_take('sau')=='x' and _proc_dict_call==nil)\n"
        /* bit32 + compare_version theo ví dụ trong tài liệu */
        "assert(bit32.band(0xff,0x0f)==15 and bit32.band()==0xffffffff and bit32.bor(1,2,4)==7 and bit32.bxor(3,1)==2 and bit32.bnot(0)==0xffffffff and bit32.bnot(-1)==0)\n"
        "assert(bit32.lshift(1,31)==0x80000000 and bit32.lshift(1,32)==0 and bit32.rshift(0x80000000,31)==1 and bit32.lshift(8,-3)==1 and bit32.arshift(0x80000000,31)==0xffffffff and bit32.arshift(-1,40)==0xffffffff)\n"
        "assert(bit32.lrotate(0x80000001,1)==3 and bit32.rrotate(1,1)==0x80000000 and bit32.lrotate(5,0)==5 and bit32.extract(0xabcd,4,8)==0xbc and bit32.replace(0,0xf,4,4)==0xf0 and bit32.btest(1,2)==false)\n"
        "assert(not pcall(bit32.extract,1,30,5) and not pcall(bit32.band,'x'))\n"
        "local v=string.compare_version assert(v('','')==0 and v('1','')==1 and v('1.0','1')==0 and v('1.10.1','1.10')==1 and v('1..2','1-2')==0 and v('1 2','1.3')==-1 and v('1.2x9','1.2')==0)\n",
        out, sizeof out);
    if(rc){ fprintf(stderr,"apicover FB4 proc LỖI: %s\n", out); return 1; }
    { size_t n = 0; char *g;
      if(moc_proc_set("web","giá trị") || !(g = moc_proc_get_copy("web",&n)) || strcmp(g,"giá trị") || n != strlen(g)){ fprintf(stderr,"apicover moc_proc_set/get\n"); return 1; } free(g);
      if(moc_proc_set("web","") || moc_proc_get_copy("web",&n) || moc_proc_get_copy("",&n) || !moc_proc_set("","x")){ fprintf(stderr,"apicover moc_proc rỗng\n"); return 1; }
      if(moc_proc_queue_push("wq","1") != 1 || moc_proc_queue_push("wq","") != 0 || moc_proc_queue_push("wq","2") != 2 || !(g = moc_proc_queue_pop("wq",&n)) || strcmp(g,"1")){ fprintf(stderr,"apicover moc_proc_queue\n"); return 1; } free(g);
      rc = moc_auto_run("assert(proc_queue_pop('wq')=='2')", out, sizeof out);
      if(rc){ fprintf(stderr,"apicover hàng đợi chung với script: %s\n", out); return 1; } }
    puts("APICOVER LAUNCH OK");
    return 0;
}
