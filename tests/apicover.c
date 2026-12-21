/* Coverage: thread/coroutine · timer · clipboard · pasteboard · dialog(helpers) · plist · device —
   các namespace chưa có test riêng. Dùng host stub ở hoststub.c (clipboard/pb/dialog/device cố định).
   Mục đích: chứng minh API GỌI ĐƯỢC + marshaling đúng + regression. KHÔNG phải test thiết bị. */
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
        "do local ok,e=pcall(screen.image); assert(not ok and e:find('screen.image',1,true)) end\n"
        /* ---- thread (coroutine hợp tác) ---- */
        "local co = thread.create(function(a) local b = thread.yield(a+1) return b*2 end)\n"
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
        "assert(thread.current_id()==0)\n"                                       /* ngoài task = main */
        /* ---- thread lỗi: KHÔNG nuốt + KHÔNG abort scheduler; task tốt vẫn chạy (fix 2026-12-21) ---- */
        "local good=false\n"
        "thread.dispatch(function() error('loi thread co y') end)\n"              /* thread lỗi ngay */
        "thread.dispatch(function() thread.wait(1) good=true end)\n"              /* thread tốt */
        "thread.run_loop(30)\n"                                                   /* không throw ra ngoài */
        "assert(good==true, 'thread tốt phải chạy xong dù thread khác lỗi')\n"
        /* ---- timer ---- */
        "local t0 = timer.tick(); assert(type(t0)=='number')\n"
        "local e = timer.elapsed(function() timer.sleep(1) end); assert(e>=0, 'elapsed='..tostring(e))\n"
        "local tv=0 local ta=timer.after(2,function() tv=tv+1 end); thread.run_loop(20); assert(tv==1, 'after tv='..tv)\n"
        "assert(type(ta)=='number' and timer.cancel(ta)==false)\n"             /* đã chạy xong -> cancel trả false */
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
        "assert(vocr.report_error('loi test')==true)\n"
        "assert(vocr.report_error({code=1})==true)\n"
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
        "do local ok,e=utils.add_contacts('Tên','0900'); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=utils.video_to_album('/x.mov'); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=webview.show('https://x'); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=webview.eval(1,'1+1'); assert(ok==nil and type(e)=='string') end\n"
        "assert(utils.close_code_scanner()==false)\n"             /* không có host -> false */
        /* ---- APPLE/PRIVATE READY-PENDING-PERMISSION: đăng ký tồn tại + trả lỗi rõ (weak NULL trên Linux) ---- */
        "assert(type(key.send_text)=='function' and type(touch.show_pose)=='function')\n"
        "assert(type(accelerometer)=='table' and type(accelerometer.simulate)=='function' and type(accelerometer.shake)=='function')\n"
        "assert(type(accelerometer.rotate_home_on_top)=='function' and type(accelerometer.rotate_home_on_right)=='function')\n"
        "assert(type(screen.init)=='function' and type(screen.keep)=='function' and type(screen.is_keeped)=='function')\n"
        "assert(type(screen.rotate_xy)=='function' and type(screen.init_home_on_top)=='function')\n"
        "do local ok,e=key.send_text('xin chào'); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=touch.show_pose(true); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=accelerometer.simulate(0,0,9.8); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=accelerometer.shake(); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=accelerometer.rotate_home_on_left(); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=screen.keep(); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=screen.is_keeped(); assert(ok==nil and type(e)=='string') end\n"
        "do local ok,e=screen.init_home_on_bottom(); assert(ok==nil and type(e)=='string') end\n"
        /* ---- path.*: quản lý đường dẫn thống nhất (data_path='/stub/Documents' trong hoststub) ---- */
        "assert(type(path)=='table' and type(path.join)=='function' and type(path.remap_legacy)=='function')\n"
        "assert(path.join('/a','b','c')=='/a/b/c', 'join='..tostring(path.join('/a','b','c')))\n"
        "assert(path.join('/a/','/b')=='/a/b', 'join2='..tostring(path.join('/a/','/b')))\n"
        "assert(path.join('/a', nil, 'b')=='/a/b', 'join nil='..tostring(path.join('/a', nil, 'b')))\n"  /* nil bị bỏ, không dừng */
        "assert(path.join('', '/foo')=='/foo', 'join abs='..tostring(path.join('', '/foo')))\n"  /* giữ absolute */
        "assert(path.data()=='/stub/Documents' and path.bundle()=='/stub/XtouchPR.app')\n"
        "assert(path.scripts()=='/stub/Documents/scripts', 'scripts='..tostring(path.scripts()))\n"
        "assert(path.lua()=='/stub/Documents/lua' and path.logs()=='/stub/Documents/logs')\n"
        "assert(path.remap_legacy('/var/mobile/Media/1ferver/lua/x.lua')=='/stub/Documents/lua/x.lua', 'remap='..tostring(path.remap_legacy('/var/mobile/Media/1ferver/lua/x.lua')))\n"
        "assert(path.remap_legacy('/var/jb/var/mobile/Media/1ferver/a')=='/stub/Documents/a')\n"
        "assert(path.remap_legacy('/Documents/keep.lua')=='/Documents/keep.lua')\n"  /* không khớp -> nguyên path */
        "assert(path.remap_legacy('/var/mobile/Media/1ferver')=='/stub/Documents')\n"  /* exact dir -> data_path */
        "do local r,e=path.remap_legacy('/var/mobile/Media/1ferver/../../etc/x'); assert(r==nil and type(e)=='string' and e:find('traversal',1,true)) end\n"  /* chặn .. */
        "do local r,e=path.remap_legacy('/var/mobile/Media/1ferver/a/../b'); assert(r==nil and type(e)=='string') end\n"
        "assert(path.remap_legacy('/var/mobile/Media/1ferverOther/x')=='/var/mobile/Media/1ferverOther/x')\n"  /* ranh giới tiền tố: không khớp nhầm */
        /* ---- PLATFORM-UNSUPPORTED: 54 API gốc gọi được + trả (nil, lỗi rõ 'PLATFORM-UNSUPPORTED'), không crash ---- */
        "assert(type(app.install)=='function' and type(app.quit)=='function' and type(app.mem_read)=='function')\n"
        "assert(type(device.udid)=='function' and type(device.set_volume)=='function' and type(device.turn_on_wifi)=='function')\n"
        "assert(type(clear)=='table' and type(clear.caches)=='function' and type(clear.keychain)=='function')\n"
        "assert(type(gps)=='table' and type(gps.fake)=='function' and type(gps.clear)=='function')\n"
        "do local ok,e=app.install('x'); assert(ok==nil and type(e)=='string' and e:find('PLATFORM-UNSUPPORTED',1,true)) end\n"
        "do local ok,e=device.udid(); assert(ok==nil and type(e)=='string' and e:find('device.udid',1,true)) end\n"
        "do local ok,e=clear.app_data(); assert(ok==nil and type(e)=='string' and e:find('clear.app_data',1,true)) end\n"
        "do local ok,e=gps.fake(1,2); assert(ok==nil and type(e)=='string' and e:find('gps.fake',1,true)) end\n"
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
        "assert(clear.pasteboard()==true); assert(clipboard.has_text()==false)\n"
        /* ---- pasteboard theo UTI ---- */
        "assert(pasteboard.write('dữ liệu UTI','public.text'))\n"  /* (data, uti) — khớp bản gốc */
        "assert(pasteboard.read('public.text')=='dữ liệu UTI', 'pb='..tostring(pasteboard.read('public.text')))\n"
        "assert(pasteboard.read('public.khac')==nil, 'UTI khác phải nil')\n"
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
        "do local r,e=webview.eval(0,'1+1'); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "do local r,e=webview.eval(-1,'x'); assert(r==nil and type(e)=='string' and e:find('hợp lệ',1,true)) end\n"  /* validate id TRƯỚC host */
        "do local r,e=webview.frame(1,0,0,10,10); assert(r==nil and type(e)=='string') end\n"
        "do local r,e=webview.hide(5); assert(r==nil and type(e)=='string') end\n"
        "do local r,e=webview.destroy(5); assert(r==nil and type(e)=='string') end\n"
        "do local r,e=utils.qr_encode('abc',0); assert(r==nil and type(e)=='string' and e:find('scale',1,true)) end\n"  /* validate scale TRƯỚC host */
        "do local r,e=utils.qr_encode('abc',100); assert(r==nil and type(e)=='string' and e:find('scale',1,true)) end\n"
        "do local r,e=utils.qr_encode('abc',4); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"  /* scale hợp lệ -> host NULL */
        "do local r,e=utils.add_contacts('Tên','0900'); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "do local r,e=utils.remove_all_contacts(); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "do local r,e=utils.open_code_scanner(); assert(r==nil and type(e)=='string' and e:find('iOS',1,true)) end\n"
        "assert(utils.close_code_scanner()==false)\n"  /* host NULL -> false, không crash */
        /* video_to_album: chỉ THÊM album -> gate 'photos_add'; stub đặt photos_add=restricted -> perm_gate chặn SỚM */
        "do local r,e=utils.video_to_album('/tmp/x.mp4'); assert(r==nil and type(e)=='string' and e:find('photos_add',1,true) and e:find('restricted',1,true)) end\n"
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
        "assert(clear.keychain()==true)\n"
        /* các clear còn lại VẪN PLATFORM-UNSUPPORTED (không tự làm bản phá dữ liệu) */
        "do local r,e=clear.all_photos(); assert(r==nil and type(e)=='string' and e:find('PLATFORM-UNSUPPORTED',1,true)) end\n"
        "do local r,e=clear.app_data(); assert(r==nil and type(e)=='string' and e:find('PLATFORM-UNSUPPORTED',1,true)) end\n"
        "do local r,e=clear.all_keychain(); assert(r==nil and type(e)=='string' and e:find('PLATFORM-UNSUPPORTED',1,true)) end\n"
        "sys.log('APICOVER OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc) fprintf(stderr,"apicover LỖI: %s\n", out);
    return rc ? 1 : 0;
}
