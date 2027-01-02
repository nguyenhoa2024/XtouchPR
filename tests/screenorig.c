/* screenorig.c — ngữ nghĩa GỐC của screen.* / touch.* / key.* (logic C, không cần thiết bị):
 *  - chụp MỚI mỗi lần đọc; screen.keep() giữ khung; unkeep/is_keeped
 *  - screen.init(o)/init_home_on_*: khung xoay về hệ logic, touch.* ánh xạ logic -> vật lý
 *  - find_color gốc: bảng đa điểm + độ tương đồng % + vùng, không thấy -> -1,-1; dạng 1 màu
 *  - is_colors gốc: {x,y,0xRRGGBB[,độ giống]} + %
 *  - touch.down/move/up(finger,x,y), touch.up(finger) dùng toạ độ cuối; dạng cũ (x,y)
 *  - HID không khả dụng -> (nil, err) thay vì im lặng; phím lạ -> (nil, err)
 *  - screen.rotate_xy
 * Khung tổng hợp 6x4; pixel (0,0) đổi theo số lần chụp để phát hiện cache. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <unistd.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

static char rec[8192];
static void add(const char *s){ size_t l=strlen(rec); snprintf(rec+l, sizeof rec - l, "%s", s); }
static int g_captures = 0, g_hid = 1;

void moc_hid_touch(int p,int f,double x,double y){ char b[96]; snprintf(b,sizeof b,"T%d f%d %.0f,%.0f\n",p,f,x,y); add(b); }
void moc_hid_key(const char*n,int d){ char b[96]; snprintf(b,sizeof b,"K %s %d\n",n,d); add(b); }
int  moc_hid_available(void){ return g_hid; }
int  moc_hid_key_known(const char *n){ return strcmp(n,"BADKEY")!=0; }
void moc_host_log(const char*m){ printf("%s\n", m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){ *w=6; *h=4; return 0; }
int  moc_host_should_stop(void){ return 0; }
static void put(unsigned char *buf,int W,int x,int y,unsigned c){ unsigned char *p=buf+((size_t)y*W+x)*4; p[0]=(c>>16)&255; p[1]=(c>>8)&255; p[2]=c&255; p[3]=255; }
int  moc_host_capture(int*w,int*h,unsigned char**r){
    int W=6,H=4; unsigned char *b=*r && *w==W && *h==H ? *r : malloc((size_t)W*H*4); if(!b) return 1;      /* the one handed in is filled again, as on iOS */
    memset(b,0,(size_t)W*H*4);
    for(int i=0;i<W*H;i++) b[i*4+3]=255;
    g_captures++;
    put(b,W,0,0,(unsigned)(g_captures & 255) << 16);   /* đỏ = số lần chụp */
    put(b,W,4,1,0x112233); put(b,W,5,1,0x445566); put(b,W,4,2,0x778899);
    put(b,W,1,3,0x0000FF);
    *w=W; *h=H; *r=b; return 0;
}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){
    /* ghi kích thước + màu góc trên-trái vùng để kiểm cắt vùng đúng */
    snprintf(o,c,"OCR %dx%d %02X%02X%02X",w,h,b[0],b[1],b[2]); return 0; }
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){
    if(l!=5 || memcmp(d,"PNG\0x",5) || mb<4) return 1;
    *w=*h=1; *r=malloc(4); if(!*r) return 1;
    memcpy(*r,"\0\0\377\377",4); return 0;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
/* webview host giả: ghi op/id/khung; id tăng dần; id không tồn tại -> lỗi (như HostFeatures.swift) */
static int g_wv_next = 0, g_wv_alive[16];
int moc_host_webview(int op,int id,const char*s,int html,double a,double b,double c,double d,char*o,size_t oc,char*e,size_t ec){
    char line[160];
    if(op==1){ int nid=++g_wv_next; if(nid<16) g_wv_alive[nid]=1;
        snprintf(line,sizeof line,"W1 #%d %s %d %.0f,%.0f,%.0f,%.0f\n",nid,s?s:"",html,a,b,c,d); add(line); return nid; }
    if(id<=0 || id>=16 || !g_wv_alive[id]){ snprintf(e,ec,"webview id không tồn tại"); return 1; }
    static char config[16][1024];
    if(op==3 && s){
        snprintf(config[id],sizeof config[id],"%s",s);
        if(id==7 && strstr(s,"1111")){
            const char *flags[]={"\"alpha\":0.7","\"rotate\":90","\"corner_radius\":9","\"animation_duration\":0.5","\"opaque\":false","\"ignores_hit\":false","\"can_drag\":true"};
            for(int i=0;i<7;i++) if(!strstr(s,flags[i])){ puts(s); return 1; }
        }
        if(id==8 && !strstr(s,"\"ignores_hit\":true")) return 1;
        if(id==4 && !strstr(s,"T1")) return 1;
    }
    if(op==7){ snprintf(o,oc,"%s",config[id]); return 0; }
    if(op==2){ if(!strcmp(s,"1+1")) usleep(30000); snprintf(o,oc,"js:%s",s?s:""); }
    if(op==6) g_wv_alive[id]=0;
    snprintf(line,sizeof line,"W%d #%d %.0f,%.0f,%.0f,%.0f\n",op,id,a,b,c,d); add(line); return 0;
}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}

int main(void){
    char out[2048];
    const char *script =
        /* chụp mới mỗi lần đọc */
        "local a=screen.get_color(0,0) local b=screen.get_color(0,0)\n"
        "assert(a~=b, 'khung phải được chụp mới mỗi lần đọc')\n"
        /* the pixels of a destroyed picture are used for the next one; those of a living one never */
        "do local function at(i) return i:get_color(0,0) end local a=screen.image() local va=at(a) local b=screen.image() local vb=at(b) assert(va~=vb and at(a)==va)\n"
        "  a:destroy() local c=screen.image() local vc=at(c) assert(vc~=vb and at(b)==vb and not pcall(a.width,a)) c:destroy() b:destroy() for i=1,20 do local x=screen.image() local v=at(x) local y=screen.image() assert(at(x)==v and at(y)~=v) x:destroy() end for i=1,12 do screen.init(i%4) local x=screen.image() assert(x:width()==(i%4%3==0 and 6 or 4)) x:destroy() end screen.init(0) collectgarbage() assert(screen.image():width()==6) end\n"
        /* keep giữ khung */
        "assert(select('#',screen.keep())==0 and screen.is_keeped()==true and not pcall(screen.keep,1))\n"
        "local k1=screen.get_color(0,0) local k2=screen.get_color(0,0) assert(k1==k2, 'keep phải giữ khung')\n"
        "do\n"
        "  local frame=screen.image()\n"
        "  for _,o in ipairs{1,2,3,0} do\n"
        "    local old=screen.init(o)\n"
        "    local u,v=screen.rotate_xy(0,0,o)\n"
        "    assert(screen.is_keeped() and screen.image():get_color(u,v)==k1 and screen.get_color(u,v)==k1)\n"
        "  end\n"
        "  for _,find in ipairs{screen.find_color,function(...) return frame:find_color(...) end} do\n"
        "    for order,want in ipairs(find==screen.find_color and {'123456'} or {'142536','123456','321654','362514','635241','654321','456123','415263'}) do\n"
        "      local hits=find({find_order=order,find_all=true,{0,0,0}},100,1,0,3,1)\n"
        "      local seq='' for _,p in ipairs(hits) do seq=seq..(p[1]+3*p[2]) end assert(seq==want,seq)\n"
        "    end\n"
        "    assert(find({{0,0,{0x112234,1}},{1,0,{0,0xff000001}}},4,1,5,1)==4)\n"
        "    assert(find({{0,0,{0x112233}}},0,0,3,3)==-1)\n"
        "    assert(find({{0,0,{0x112233,0xff000001}}},4,1,4,1)==4)\n"
        "    assert(find({{0,0,0x112233},{1,0,0x445566,-100}},100)==-1)\n"
        "    assert(find({{0,0,0x112233},{1,0,0,-90}},100)==4)\n"
        "    assert(find({{0,0,0x112233},{1,0,0x545566,94}},100)==4 and find({{0,0,0x112233},{1,0,0x545566,95}},100)==-1)\n"
        "    assert(find({max_miss=1,{0,0,0x112233},{1,0,0}},100,4,1,5,1)==4 and find({max_miss=1,{0,0,0x112233},{1,0,0}},100,4,1,4,1)==-1)\n"
        "    assert(#find({find_all=true,max_results=-1,{0,0,0}})==1)\n"
        "  end\n"
        "  for _,check in ipairs{screen.is_colors,function(...) return frame:is_colors(...) end} do\n"
        "    assert(check({xy_tolerance=1,max_miss=1,{3,1,0x112233},{5,1,0}},100))\n"
        "    assert(not check({{1,0,0x300000}},90))\n"
        "    assert(check({csim_algorithm=1,{1,0,0x300000}},90)==(check~=screen.is_colors))\n"
        "    assert(not check({csim_algorithm=2,{1,0,0x300000}},90))\n"
        "  end\n"
        "end\n"
        "assert(select('#',screen.unkeep())==0 and screen.is_keeped()==false)\n"
        /* values and texts seen on the original; the screen here is 6 x 4 */
        "do local function err(want,f,...) local ok,e=pcall(f,...) assert(not ok and e==want,tostring(e)) end\n"
        "  err(\"bad argument #1(x) to 'screen.get_color' (number expected, got no value)\",screen.get_color) err(\"bad argument #1(x) to 'screen.get_color_rgb' (number expected, got string)\",screen.get_color_rgb,'a',1)\n"
        "  err(\"bad argument #1(colors) to 'screen.is_colors' (table expected, got integer)\",screen.is_colors,1) err(\"bad argument #1(colors) to 'screen.is_colors' (table as {{x:integer, y:integer, color:integer}, ...} expected, got {})\",screen.is_colors,{})\n"
        "  err(\"bad argument #1(color) to 'screen.find_color' (integer.table expected, got no value)\",screen.find_color) err(\"bad argument #1(image) to 'screen.find_image' (string.image expected, got table)\",screen.find_image,{})\n"
        "  err(\"bad argument #1(keep) to 'screen.keep' (opt.boolean expected, got integer)\",screen.keep,1) err(\"bad argument #1(orien) to 'screen.init' (number expected, got no value)\",screen.init)\n"
        "  err(\"bad argument #3(orien) to 'screen.rotate_xy' (integer expected, got no value)\",screen.rotate_xy,1,2) err(\"bad argument #3(orien) to 'screen.unrotate_xy' (integer expected, got no value)\",screen.unrotate_xy,1,2)\n"
        "  err(\"bad argument #1(x_scale) to 'screen.set_scale' (number expected, got no value)\",screen.set_scale) err(\"bad argument #1(dev_width) to 'screen.set_dev_size' (integer expected, got no value)\",screen.set_dev_size)\n"
        "  assert(screen.get_color(6,0)==0 and screen.get_color(-1,2)==0 and screen.get_color('4',1.9)==0x112233 and select('#',screen.get_color_rgb(99,99))==3)\n"
        "  for o=0,3 do assert(screen.init(o)==(o==0 and 0 or o-1) and screen.orientation()==o and screen.current_init_orien()==o and screen.width()==6 and screen.image():width()==(o%3==0 and 6 or 4)) end\n"
        "  assert(screen.init(9)==3 and screen.init(-1)==3 and screen.init(0)==0 and not screen.is_kept() and screen.is_window_surface_fallback()==false)\n"
        "  assert(select('#',screen.surfbytes())==1) local s,w,h=screen.surfbytes(),6,4 local row=#s//h assert(#s==row*h and w==6 and h==4 and row==64 and s:byte(row+17)==0x33 and s:byte(row+19)==0x11) local p=image.load_pixels_data(s,w,h,row) assert(p:get_color(4,1)==0x112233)\n"
        "  local c,at=screen.compile({{{4,1,0x112233},{5,1,0x445566,90}},{{1,2}}}) assert(#c==1 and at==2 and c:match()==1 and #screen.compile({})==0 and not pcall(screen.is_colors,c))\n"
        "  screen.set_dev_size(12,8) assert(screen.get_color(8,2)==0x112233 and screen.is_colors({{8,2,0x112233},{10,2,0x445566}})) local x,y=screen.find_color(0x778899) assert(x==4 and y==2) assert(screen.image(8,2,11,5):width()==2) screen.set_scale(1,1) assert(screen.get_color(4,1)==0x112233) end\n"
        "assert(screen.get_color(0,0)~=k1)\n"
        /* find_color gốc: đa điểm (toạ độ tuyệt đối, điểm đầu là gốc) */
        "local x,y=screen.find_color({{4,1,0x112233},{5,1,0x445566},{4,2,0x778899}},100)\n"
        "assert(x==4 and y==1, 'đa điểm '..x..','..y)\n"
        /* dạng độ lệch tương đối như bản gốc cũng tìm được */
        "x,y=screen.find_color({{0,0,0x112233},{1,0,0x445566},{0,1,0x778899}},100)\n"
        "assert(x==4 and y==1)\n"
        /* vùng không chứa -> -1,-1 */
        "x,y=screen.find_color({{4,1,0x112233},{5,1,0x445566}},100,0,0,3,3) assert(x==-1 and y==-1)\n"
        /* màu lệch nhẹ: 100% không thấy, 90% thấy */
        "x,y=screen.find_color({{4,1,0x182838}},100) assert(x==-1)\n"
        "x,y=screen.find_color({{4,1,0x182838}},94) assert(x==4 and y==1) assert(screen.find_color({{4,1,0x182838}},95)==-1)\n"
        /* phần tử thứ 4 là độ giống, không phải độ lệch */
        "x,y=screen.find_color({{4,1,0x182838,94}},100) assert(x==4 and y==1) assert(screen.find_color({{4,1,0x182838,0x101010}},100)==screen.find_color({{4,1,0x182838,16}},100))\n"
        /* dạng 1 màu gốc */
        "x,y=screen.find_color(0x0000FF,100) assert(x==1 and y==3)\n"
        "x,y=screen.find_color(0x0000FF,100,2,0,5,3) assert(x==-1 and y==-1)\n"
        /* đa kết quả (snippet gốc): {find_all=true, max_results=N, điểm...} -> {{x,y},...} theo thứ tự quét hàng */
        "do local r=screen.find_color({find_all=true, max_results=1000, {0,0,0x000000}},100,1,0,3,1)\n"
        "  assert(#r==6 and r[1][1]==1 and r[1][2]==0 and r[3][1]==3 and r[4][1]==1 and r[4][2]==1 and r[6][1]==3, 'find_all '..#r)\n"
        "  r=screen.find_color({find_all=true, max_results=4, {0,0,0x000000}},100,1,0,3,1) assert(#r==4)\n"
        "  r=screen.find_color({find_all=true, {4,1,0x112233},{5,1,0x445566}},100) assert(#r==1 and r[1][1]==4 and r[1][2]==1)\n"
        "  r=screen.find_color({find_all=true, {0,0,0x123456}},100) assert(type(r)=='table' and #r==0)\n"
        "  assert(not pcall(screen.find_color,{find_all=true, max_results=0, {0,0}},100))\n"
        "  r=screen.find_color({find_all=true, max_results=1.5, {0,0,0}},100) assert(#r==1 and r[1].detail[1].color==0 and r[1].detail[1].sim==100) end\n"
        /* is_colors gốc + dạng cũ */
        "assert(screen.is_colors({{4,1,0x112233},{5,1,0x445566}},100)==true)\n"
        "assert(screen.is_colors({{4,1,0x112235}},100)==true and screen.is_colors({{4,1,0x112236}},100)==false)\n"
        "assert(screen.is_colors({{4,1,0x112234}},99)==true)\n"
        "assert(screen.is_colors({{9,9,0}})==true and screen.is_colors({{9,9,0xffffff}})==false)\n"      /* outside the screen: black */
        "assert(not pcall(screen.is_colors,{5}))\n"
        "do local r=screen.find_image('PNG\\0x',{find_all=true,confidence_threshold=100}) assert(#r==1 and r[1].x==1 and r[1].y==3 and r[1].confidence==100) end\n"
        /* find_image gốc: object ảnh + % + vùng; không thấy -> -1,-1 */
        "do local pat=image.new(2,2)\n"
        "  pat:set_color(0,0,0x112233) pat:set_color(1,0,0x445566) pat:set_color(0,1,0x778899)\n"
        "  pat:set_color(1,1,0x010203)\n"
        "  local fx,fy=screen.find_image(pat,100) assert(fx==-1 and fy==-1, 'màn hình (5,2) là 000000 -> 100% không khớp')\n"
        "  pat:set_color(1,1,0x000000) fx,fy=screen.find_image(pat,100) assert(fx==4 and fy==1, 'mẫu dựng bằng set_color')\n"
        "end\n"
        "do local cap=screen.image() local pat=cap:crop(4,1,5,2)\n"   /* biên tính từ 0 */
        "  local fx,fy=screen.find_image(pat) assert(fx==4 and fy==1, 'object ảnh '..tostring(fx)..','..tostring(fy))\n"
        "  fx,fy=screen.find_image(pat,100,0,0,3,3) assert(fx==-1 and fy==-1, 'vùng không chứa trọn mẫu')\n"
        "  assert(screen.find_image(pat,100,4,1,4,1)==-1) fx,fy=screen.image():find_image(pat,100,4,1,4,1) assert(fx==-1, 'pictures: not over the region either, as in 1.3.8-20261225')\n"
        "  fx,fy=screen.find_image(pat,100,4,1,5,2) assert(fx==4 and fy==1, 'vùng vừa khít')\n"
        "  local blue=image.new(1,1) blue:set_color(0,0,0x0000F0)\n"
        "  fx,fy=screen.find_image(blue,100) assert(fx==-1)\n"
        "  fx,fy=screen.find_image(blue,90) assert(fx==1 and fy==3, 'độ tương tự 90%')\n"
        "  assert(screen.find_image(blue,300)==-1 and screen.find_image(blue,101)==-1, 'above 100: nothing, as in the original')\n"
        "  assert(not pcall(screen.find_image, 'khong-co.png'))\n"
        "end\n"
        /* R2-01: vùng với left/top cực lớn hoặc mẫu lớn hơn vùng -> -1,-1, không tràn */
        "do local p=image.new(2,2) p:set_color(0,0,0xFFFFFF)\n"
        "  local fx,fy=screen.find_image(p,100,math.maxinteger,0) assert(fx==-1 and fy==-1)\n"
        "  fx,fy=screen.find_image(p,100,0,math.maxinteger) assert(fx==-1)\n"
        "  fx,fy=screen.find_image(p,100,0,0,0,0) assert(fx==-1, 'mẫu 2x2 > vùng 1x1')\n"
        "  fx,fy=screen.find_image(p,100,5,3,1,1) assert(fx==-1, 'vùng rỗng')\n"
        "  assert(not pcall(screen.find_image,p,100,'x')) end\n"
        /* R2-06: draw_image straight-alpha lên nền trong suốt giữ màu; R2-07: tự vẽ chồng lấn đúng */
        "do local dst=image.new(1,1) local src=image.new(1,1) src:set_color(0,0,0x800000,128)\n"
        "  dst:draw_image(src) assert(dst:get_color(0,0)==0x800000 and dst:pixel(1,1)==255, string.format('%06X',dst:get_color(0,0)))\n"
        "  assert(select(4,dst:pixel(1,1))==128)\n"
        "  local op=image.new(1,1) op:set_color(0,0,0x0000FF) op:draw_image(src)\n"
        "  local r,g,b,a=op:pixel(1,1) assert(a==255 and r==128 and b==127, r..','..b)\n"
        "  local im=image.new(3,1) im:set_color(0,0,0xFF0000) im:set_color(1,0,0x00FF00) im:set_color(2,0,0x0000FF)\n"
        "  im:draw_image(im,1,0) assert(im:get_color(1,0)==0xFF0000 and im:get_color(2,0)==0xFF0000, 'tự vẽ chồng lấn') end\n"
        /* > 256 cặp màu: cặp cuối vẫn dùng */
        "assert(image.new(1,1):set_color(0,0,0xff0000):binaryzation(string.rep('000000-000000,',256)..'FF0000-000000'):get_color(0,0)==0xffffff)\n"
        /* R2-10: ksize/iterations khổng lồ không bị thu hẹp thành hợp lệ */
        "do local a,e=cv.morphology_ex(image.new(3,3),'erode',{ksize=4294967299}) assert(a==nil and type(e)=='string')\n"
        "  a,e=cv.morphology_ex(image.new(3,3),'erode',3,'rect',4294967297) assert(a==nil and type(e)=='string') end\n"
        /* phương thức object ảnh gốc (0-based) */
        "do local im=screen.image()\n"
        "  assert(im:get_color(4,1)==0x112233 and im:get_color(1,3)==0x0000FF)\n"
        "  local c,a=im:get_color(6,0) assert(c==0 and a==0)\n"
        "  local fx,fy=im:find_color({{4,1,0x112233},{5,1,0x445566}},100) assert(fx==4 and fy==1)\n"
        "  fx,fy=im:find_color(0x0000FF,100,2,0,5,3) assert(fx==-1 and fy==-1)\n"
        "  assert(im:is_colors({{4,1,0x112233},{4,2,0x778899}},100) and not im:is_colors({{4,1,0x112236}},100))\n"
        "  assert(im:set_color(0,0,0xABCDEF)==im and im:get_color(0,0)==0xABCDEF)\n"
        /* turn: 6x4 -> trái 4x6: (x,y) -> (y, W-1-x) */
        "  local t=im:copy() assert(t:turn_left()==t) local tw,th=t:size() assert(tw==4 and th==6)\n"
        "  assert(t:get_color(1,6-1-4)==0x112233, 'turn_left')\n"
        "  t:turn_right() assert(t:get_color(4,1)==0x112233, 'trái rồi phải = gốc')\n"
        "  t:turn_right() assert(t:get_color(4-1-1,4)==0x112233, 'turn_right: (x,y)->(H-1-y, x)')\n"
        "  local u=im:copy() u:turn_upondown() assert(u:get_color(6-1-4,4-1-1)==0x112233)\n"
        /* replace_color: nền trong suốt -> trắng đục (như ddddocr gốc) */
        "  local c=image.new(3,2) assert(c:replace_color(0x00000000,0xFFFFFFFF)==c)\n"
        "  assert(c:get_color(2,1)==0xFFFFFF and select(4,c:pixel(3,2))==255)\n"
        "  c:replace_color(0xFFFFFFFF,0xFF727272) assert(c:get_color(0,0)==0x727272)\n"
        /* draw_image {left,top} 0-based, alpha-blend */
        "  local dot=image.new(1,1) dot:set_color(0,0,0xFF0000)\n"
        "  assert(c:draw_image(dot,{left=2,top=1})==c and c:get_color(2,1)==0xFF0000 and c:get_color(1,1)==0x727272)\n"
        "  c:draw_image(image.new(2,2)) assert(c:get_color(0,0)==0x727272, 'điểm trong suốt không vẽ')\n"
        /* binaryzation: khớp -> trắng, còn lại -> đen */
        "  local bz=im:copy():binaryzation({{0x112233,0x000000},{0x0000F0,0x00000F}})\n"
        "  assert(bz:get_color(4,1)==0xFFFFFF and bz:get_color(1,3)==0xFFFFFF and bz:get_color(5,1)==0)\n"
        "  local bz2=im:copy():binaryzation('112233-000000,0000F0-00000F') assert(bz2:get_color(4,1)==0xFFFFFF and bz2:get_color(1,3)==0xFFFFFF)\n"
        "  local none=im:copy():binaryzation('zz') assert(none:find_color(0xffffff)==-1)\n"
        /* resize_copy */
        "  local r=im:resize_copy(3,2) local rw,rh=r:size() assert(rw==3 and rh==2)\n"
        "  local one=image.new(1,1) one:set_color(0,0,0x336699) local big=one:resize_copy(4,4) assert(big:get_color(3,3)==0x336699)\n"
        "  assert(im:png_data()==nil or type(im:png_data())=='string')\n"
        "  local d=im:copy() d:destroy() assert(not pcall(d.get_color, d, 0, 0))\n"
        "end\n"
        "do\n"
        "  local txt,rows=screen.ocr_text(0,0,0,0,'eng')\n"
        "  assert(txt:find('6x4') and type(rows)=='table')\n"
        "  assert(screen.ocr_text(4,1,5,1,'chi_sim','112233-000000')=='OCR 2x1 FFFFFF')\n"
        "  assert(screen.ocr_text(4,1,5,1,'en-US',128)=='OCR 2x1 000000')\n"
        "  assert(screen.ocr_text(4,1,5,1,'eng',{{0x112233,0}})=='OCR 2x1 FFFFFF')\n"
        "  local old,log,n=vocr.ocr_obj,sys.log,0 sys.log=function(msg) assert(msg:find('Vision')) n=n+1 end\n"
        "  vocr.ocr_obj=function(pic,o,lang) assert(lang=='eng,chi_sim') return {{x=0,y=0,w=1,h=1,text='ok',confidence=1}} end\n"
        "  for _,name in ipairs{'apple','tesseract'} do\n"
        "    local s,info=screen.ocr_text(4,1,5,1,{engine=name,lang={'eng','chi_sim'}})\n"
        "    assert(s=='ok' and info[1].x==4 and info[1].y==1 and info[1].confidence==100)\n"
        "  end\n"
        "  local ok,e=pcall(screen.ocr_text,4,1,5,1,{engine='paddle',lang={'eng'}}) assert(not ok and e:find('paddle engine `lang` must be a string',1,true))\n"
        "  assert(n==0) vocr.ocr_obj,sys.log=old,log\n"
        "end\n"
        /* screen.ocr_text(rect) — cắt đúng vùng (gồm biên) trước khi OCR */
        "assert(screen.ocr_text(4,1,5,2)=='OCR 2x2 112233', screen.ocr_text(4,1,5,2))\n"
        "assert(screen.ocr_text(1,3,1,3)=='OCR 1x1 0000FF')\n"
        "assert(screen.ocr_text(0,0,0,0):sub(1,7)=='OCR 6x4')\n"
        "for got,a in pairs{table={{1,3,1,3}},['no value']={},['nil']={nil,n=1}} do local ok,e=pcall(screen.ocr_text,table.unpack(a,1,a.n or #a)) assert(not ok and e:find(\"bad argument #1(start_x) to 'screen.ocr_text' (number expected, got \"..got..')',1,true),e) end\n"
        "assert(screen.ocr_text(-5,-5,99,99):sub(1,7)=='OCR 6x4')\n"
        "assert(screen.ocr_text(5,2,4,1)=='OCR 2x2 112233')\n"                        /* corners in any order */
        "do local a,e=screen.ocr_text(50,30,60,40) assert(a=='' and #e==0 and e.text=='') end\n"
        /* webview dạng bảng gốc (showUI.lua): pixel -> point (scale 3 ở hoststub), id mặc định, ẩn khi 0 */
        "do assert(select('#',webview.show{x=300,y=600,width=0,height=0,alpha=0})==0)\n"                 /* chưa có view: chỉ khung -> no-op */
        "  assert(select('#',webview.show{html='<b>x</b>',x=30,y=60,width=300,height=600,alpha=1})==0)\n"  /* tạo #1 */
        "  local ran=false thread.dispatch(function() ran=true end) assert(webview.eval('1+1')=='js:1+1' and ran)\n"
        "  assert(select('#',webview.show{x=0,y=0,width=0,height=0,alpha=0})==0)\n"                    /* ẩn */
        "  assert(select('#',webview.show{x=3,y=6,width=30,height=60})==0)\n"                           /* khung + hiện lại */
        "  assert(select('#',webview.show{html='<i>y</i>',width=3,height=3})==0)\n"                       /* thay #1 bằng #2 */
        "  assert(select('#',webview.destroy())==0 and select('#',webview.destroy())==0)\n"
        "  assert(webview.eval('z')=='js:z' and webview.destroy()==nil)\n"                      /* like the original: asking for a view makes it */
        "  local hid=webview.show('legacy',false,1,2,3,4) assert(hid==3 and webview.eval(hid,'q')=='js:q' and webview.destroy(hid)==nil) end\n"
        /* R3-06: MỘT bảng id cho cả 2 dạng — dạng bảng id=h thay view dạng cũ h; eval(h,js) và eval(js,h) cùng một view;
           dạng cũ có id host trùng khoá dạng bảng -> nhận khoá rảnh kế tiếp; id lạ -> nil,err */
        "do local h=webview.show('L1',false,0,0,1,1) assert(h==4)\n"
        "  assert(select('#',webview.show{id=h, html='T1', width=3, height=3})==0)\n"
        "  assert(webview.eval(h,'a')=='js:a' and webview.eval('a',h)=='js:a')\n"
        "  assert(select('#',webview.show{id=5, html='T7', width=3, height=3})==0)\n"
        "  local k=webview.show('L2',false,0,0,1,1) assert(k==6, 'khoá rảnh: '..tostring(k))\n"
        "  for _,v in ipairs{k,5,h} do assert(select('#',webview.destroy(v))==0) end\n"
        "  assert(not webview.destroy(99) and select('#',webview.hide(99))==0) local f=webview.frame(99) assert(f.x==0 and f.width==0 and f.level==0) end\n"
        "do for _,i in ipairs{1.2,'a'} do assert(not pcall(webview.show,{id=i}) and not pcall(webview.eval,'1',i) and not pcall(webview.hide,i) and not pcall(webview.destroy,i) and not pcall(webview.frame,i)) end\n"
        "  assert(select('#',webview.show{is_secure=true})==0 and select('#',webview.hide(1))==0 and select('#',webview.show{})==0)\n"       /* frame: points (scale 3) */
        "  local r=webview.frame() assert(r.x==0 and r.y==0 and r.width==2 and math.abs(r.height-4/3)<1e-9 and r.level==1100)\n"
        "  assert(select('#',webview.show{id=1,rotate=90,corner_radius=9,alpha=0.7,level=1111,animation_duration=0.5,opaque=false,ignores_hit=true,can_drag=true})==0)\n"
        "  assert(webview.frame(1).level==1111 and webview.frame(1,0,0,1,2))\n"
        "  assert(screen.init(1) and select('#',webview.show{x=1,y=2,width=2,height=3})==0) local f=webview.frame()\n"
        "  assert(math.abs(f.x-1/3)<1e-9 and math.abs(f.y-2/3)<1e-9 and math.abs(f.width-2/3)<1e-9 and f.height==1 and f.level==1100)\n"
        "  assert(screen.init(0))\n"
        "  assert(select('#',webview.destroy(1))==0 and select('#',webview.show{id=1000,ignores_hit=true})==0 and select('#',webview.show{id=1000})==0 and select('#',webview.destroy(1000))==0) end\n"
        /* touch chữ ký gốc (finger,x,y) */
        "assert(touch.down(3,10,20)==3 and touch.move(3,11,21)==3 and touch.up(3)==3)\n"
        /* dạng cũ (x,y) -> ngón 1 */
        "assert(select('#',touch.tap(5,6))==1 and touch.tap(5,6)==nil)\n"
        /* ngón lớn (WHEEL_FINGER=29) */
        "assert(touch.down(29,1,1) and touch.up(29,1,1))\n"
        /* mã ngón ngoài 0..31 -> lỗi (không gộp modulo vào ngón khác) */
        "assert(not pcall(touch.down,32,1,1) and not pcall(touch.down,-1,1,1) and not pcall(touch.up,33))\n"
        /* toạ độ điểm màu cực lớn / kênh cũ ngoài 0..255 -> lỗi rõ, không tràn số */
        "assert(not pcall(screen.find_color,{{math.maxinteger,0,0},{math.mininteger,0,0}},100))\n"
        "assert(not pcall(screen.is_colors,{{1,1}}) and not pcall(screen.is_colors,{{1,1,'x'}}))\n"
        /* R2-05: touch.on không cướp ngón đang giữ bởi touch.down(finger,...); tap dạng cũ không cướp ngón của object */
        "do assert(touch.down(1,100,100)) local o=touch.on(300,300) assert(o._id==2, 'tránh ngón 1 đang giữ: '..o._id)\n"
        "  assert(not select(2,touch.tap(7,7))) assert(o:move(301,301)==o) o:off() assert(touch.up(1)) end\n"
        /* R2-08: giữ quá 16 phím -> từ chối TRƯỚC khi gửi; giữ lại cùng phím không tốn chỗ */
        "do for i=1,16 do assert(key.down(7,3+i)) end assert(key.down(7,4), 'cùng phím không tốn chỗ')\n"
        "  local ok,e=key.down(7,225) assert(ok==nil and e:find('tối đa',1,true))\n"
        "  for i=1,16 do assert(key.up(7,3+i)) end end\n"
        /* touch.on object: tự cấp ngón, nội suy theo step_len, off nhả; chuỗi gọi như snippet gốc */
        "do local o=touch.on(0,0) assert(o:step_len(5):step_delay(0)==o)\n"
        "  assert(o:move(10,0)==o and o:off()==o and o:off()==o)\n"
        "  local a=touch.on(1,1) local b=touch.on(2,2) assert(a._id~=b._id, 'hai object khác ngón')\n"
        "  a:press(0):msleep(0):off(3,3) b:off()\n"
        "  local c=touch.on(7,7) assert(c._id==1, 'ngón được thu hồi sau off') c:off() end\n"
        /* hướng: home phải (1) — khung xoay 4x6, (lx,ly)=(1,4) <=> vật lý (x,y)=(6-1-4,1)=(1,1) */
        "assert(screen.init(1)==0)\n"
        "local w=0 do local im=screen.image() w=im:width() assert(im:width()==4 and im:height()==6) end\n"
        "do local sw,sh=screen.size() assert(sw==6 and sh==4 and screen.width()==6 and screen.height()==4, 'size, width, height: vật lý, không theo screen.init')\n"
        "  assert(screen.get_color(screen.width()-1,screen.height()-1)~=nil) end\n"
        "assert(screen.get_color(1,1)==0x112233 and screen.get_color(1,0)==0x445566, string.format('%06X',screen.get_color(1,1)))\n"   /* vật lý (4,1) */
        "x,y=screen.find_color(0x0000FF,100) assert(x==3 and y==4, x..','..y)\n"                    /* vật lý (1,3) */
        "assert(touch.down(1,3,4)==1 and touch.up(1)==1)\n"                                  /* -> vật lý 1,3 */
        "local rx,ry=screen.rotate_xy(1,3,1) assert(rx==3 and ry==4)\n"
        /* turned coordinates: of several places the one that comes first on the upright screen, row by row (recorded on the original); kept pictures and pictures of one call */
        "for _,keep in ipairs{false,true,'before'} do screen.init(0) if keep=='before' then screen.keep(true) end for o=0,3 do\n"
        "  screen.init(o) if keep==true then screen.keep(false) screen.keep(true) end local im=screen.image() local w,h=im:size() local list={}\n"
        "  for y=0,h-1 do for x=0,w-1 do local px,py=x,y if o==1 then px,py=h-1-y,x elseif o==2 then px,py=y,w-1-x elseif o==3 then px,py=w-1-x,h-1-y end list[#list+1]={x,y,px=px,py=py,c=im:get_color(x,y)&0xffffff} end end\n"
        "  table.sort(list,function(a,b) if a.py~=b.py then return a.py<b.py end return a.px<b.px end) local seen={}\n"
        "  local function first(c,l,t,r,b) for _,p in ipairs(list) do if p.c==c and p[1]>=l and p[1]<=r and p[2]>=t and p[2]<=b then return p[1],p[2] end end return -1,-1 end\n"
        "  for _,p in ipairs(list) do if not seen[p.c] and (keep or p.px+p.py>0) then seen[p.c]=true for l=0,w-1 do for t=0,h-1 do for r=math.max(l,1),w-1,2 do local X,Y=first(p.c,l,t,r,h-1)\n"
        "    for i,f in ipairs{function(...) return screen.find_color(p.c,100,...) end,function(...) return screen.find_color({p.c,0},...) end,function(...) return screen.find_color({{0,0,p.c}},100,...) end} do local x,y=f(l,t,r,h-1) assert(x==X and y==Y,('%d %d: %06x %d,%d want %d,%d'):format(o,i,p.c,x,y,X,Y)) end end end end\n"
        "    local all=screen.find_color({{0,0,p.c},find_all=true},100) local k=0 for _,q in ipairs(list) do if q.c==p.c then k=k+1 assert(all[k][1]==q[1] and all[k][2]==q[2] and all[k].detail[1].color==p.c) end end assert(#all==k) end end\n"
        "  if keep==true then screen.keep(false) end end screen.keep(false) end screen.init(0) screen.init(1)\n"
        "assert(screen.init_home_on_bottom()==1)\n"
        "do local sw,sh=screen.size() assert(sw==6 and sh==4) end\n"
        "assert(screen.get_color(4,1)==0x112233)\n"
        /* key: phím lạ -> nil,err (không gửi sự kiện) */
        "do local ok,e=pcall(key.down,'BADKEY') assert(not ok and e:find(\"invalid keycode 'BADKEY'\",1,true)) end\n"
        "assert(key.press('HOME'))\n"
        "assert(key.press(0x0C,64) and key.down('HOMEBUTTON') and key.up('HOMEBUTTON'))\n"
        "assert(not pcall(key.down,0x10000,1))\n"
        "sys.log('PHASE1 OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\nrec:\n%s", rc, out, rec); puts("SCREENORIG FAIL"); return 1; }
    int ok = strstr(rec,"T0 f3 5,3\nT1 f3 5,3\nT2 f3 5,3")          /* what lies outside of the 6 x 4 pixels goes to the edge, as in the original */
          && strstr(rec,"T0 f1 5,3\nT2 f1 5,3")
          && strstr(rec,"T0 f29 1,1")
          && strstr(rec,"T0 f2 5,3\nT0 f3 5,3\nT2 f3 5,3") && !strstr(rec,"K #7:225 1")
          && strstr(rec,"W1 #1 <b>x</b> 1 10,20,100,200\nW3 #1 10,20,100,200\nW2 #1")
          && strstr(rec,"W3 #1 0,0,0,0\nW3 #1 1,2,10,20\nW3 #1 0,0,1,1\nW6 #1")
          && strstr(rec,"W1 #3 legacy 0 1,2,3,4")
          && strstr(rec,"W1 #4 L1 0 0,0,1,1\nW3 #4 0,0,1,1\nW3 #4 0,0,1,1\nW2 #4 0,0,0,0\nW2 #4 0,0,0,0\n"
                        "W1 #5 T7 1 0,0,1,1\nW3 #5 0,0,1,1\nW1 #6 L2 0 0,0,1,1\nW3 #6 0,0,1,1\nW6 #6 0,0,0,0\nW6 #5 0,0,0,0\nW6 #4 0,0,0,0\n")
          && strstr(rec,"T0 f1 0,0\nT1 f1 0,0\nT1 f1 5,0\nT1 f1 5,0\nT1 f1 5,0\nT2 f1 5,0")      /* the place itself, two steps, the target */
          && strstr(rec,"T1 f1 1,1\nT2 f1 3,3") && strstr(rec,"T0 f2 2,2") && strstr(rec,"T2 f2 2,2")
          && strstr(rec,"T0 f1 1,3") && strstr(rec,"T2 f1 1,3")
          && strstr(rec,"K HOME 1") && strstr(rec,"K HOME 0") && !strstr(rec,"BADKEY")
          && strstr(rec,"K #12:64 1") && strstr(rec,"K #12:64 0") && strstr(rec,"K HOMEBUTTON 1");
    if(!ok){ printf("rec:\n%s", rec); puts("SCREENORIG FAIL (records)"); return 1; }

    /* Pha 2: HID không khả dụng -> touch/key trả nil,err, KHÔNG gửi sự kiện */
    g_hid = 0; rec[0] = 0;
    const char *s2 =
        "do local ok,e=touch.down(1,5,5) assert(ok==nil and e:find('HID',1,true)) end\n"
        "do local ok,e=touch.tap(5,5) assert(ok==nil and e:find('HID',1,true)) end\n"
        "do local ok,e=key.press('HOME') assert(ok==nil and e:find('HID',1,true)) end\n"
        "do local ok,e=pcall(touch.on,1,1) assert(not ok and e:find('HID',1,true)) end\n"
        /* tap_color: thấy màu nhưng HID lỗi -> nil,err (không báo true giả); không thấy -> false */
        "do local ok,e=screen.tap_color(0x11,0x22,0x33) assert(ok==nil and e:find('HID',1,true)) end\n"
        "assert(screen.tap_color(1,2,3)==false)\n"
        "assert(screen.is_keeped()==false)\n";   /* trạng thái keep/hướng reset mỗi lần chạy */
    rc = moc_auto_run(s2, out, sizeof out);
    if(rc || rec[0]){ printf("rc=%d out=[%s]\nrec:\n%s", rc, out, rec); puts("SCREENORIG FAIL (HID)"); return 1; }
    g_hid = 1;

    /* R3-05: webview do script tạo bị huỷ khi script kết thúc (kể cả lỗi); lần chạy sau không còn view mồ côi */
    rec[0] = 0;
    rc = moc_auto_run("webview.show{html='E',width=3,height=3} webview.show('L',false,0,0,1,1) error('boom')", out, sizeof out);
    if(rc != 1 || !strstr(rec,"W1 #9 E 1 0,0,1,1\nW3 #9 0,0,1,1\nW1 #10 L 0 0,0,1,1\nW3 #10 0,0,1,1\nW6 #9 0,0,0,0\nW6 #10 0,0,0,0\n")){
        printf("rc=%d out=[%s]\nrec:\n%s", rc, out, rec); puts("SCREENORIG FAIL (webview teardown)"); return 1; }
    rec[0] = 0;
    rc = moc_auto_run("assert(webview.destroy()==nil) local a=webview.show('M',false,0,0,1,1) assert(select('#',webview.destroy(a))==0)", out, sizeof out);
    if(rc || strcmp(rec,"W1 #11 M 0 0,0,1,1\nW3 #11 0,0,1,1\nW6 #11 0,0,0,0\n")){
        printf("rc=%d out=[%s]\nrec:\n%s", rc, out, rec); puts("SCREENORIG FAIL (webview teardown 2)"); return 1; }

    /* R4-04: __gc chạy trong lua_close KHÔNG tạo được webview/chạm/phím mới (không còn tài nguyên sau khi script xong) */
    rec[0] = 0;
    rc = moc_auto_run("_G.keep = setmetatable({}, {__gc=function() webview.show{html='late',width=3,height=3}\n"
                      "  webview.show('late2',false,0,0,1,1) touch.down(5,1,1) key.down('HOME') end})", out, sizeof out);
    if(rc || strstr(rec,"late") || strstr(rec,"T0 f5") || strstr(rec,"K HOME 1")){
        printf("rc=%d out=[%s]\nrec:\n%s", rc, out, rec); puts("SCREENORIG FAIL (finalizer)"); return 1; }

    /* R5-02: __gc lúc đóng KHÔNG chụp được khung mới (không giữ khung native sau khi script xong) */
    { int before = g_captures;
      rc = moc_auto_run("_G.late = setmetatable({}, {__gc=function() screen.keep() end})", out, sizeof out);
      if(rc || g_captures != before){ printf("rc=%d out=[%s] captures %d->%d\n", rc, out, before, g_captures); puts("SCREENORIG FAIL (frame finalizer)"); return 1; } }

    /* R3-02: tap/swipe giữ ngón riêng suốt cử chỉ — timer chạy tap khác trong lúc ngủ không làm lệch ngón */
    rec[0] = 0;
    rc = moc_auto_run("timer.after(0, function() assert(not select(2,touch.tap(3,2,10))) end) assert(not select(2,touch.tap(1,1,100)))\n"
                      "timer.after(0, function() assert(not select(2,touch.tap(5,3,1))) end) assert(touch.swipe(0,0,4,0,40,2))", out, sizeof out);
    if(rc || strcmp(rec,"T0 f1 1,1\nT0 f2 3,2\nT2 f2 3,2\nT2 f1 1,1\n"
                        "T0 f1 0,0\nT1 f1 2,0\nT0 f2 5,3\nT2 f2 5,3\nT1 f1 4,0\nT2 f1 4,0\n")){
        printf("rc=%d out=[%s]\nrec:\n%s", rc, out, rec); puts("SCREENORIG FAIL (gesture finger)"); return 1; }
    /* asked of the original on 27 Dec 2026: a degree below 0 is as 1 (black passes for grey 199, not for 200), 0 lets everything pass */
    rc = moc_auto_run("for _,d in ipairs{-1,-3,-100,-1000,-0.5} do assert(screen.is_colors({{-5,-5,0xc7c7c7}},d) and not screen.is_colors({{-5,-5,0xc8c8c8}},d),d) end assert(screen.is_colors({{-5,-5,0xffffff}},0) and not pcall(screen.is_colors,{{-5,-5,0}},0.5))\n", out, sizeof out);
    if(rc){ printf("rc=%d out=[%s]\n", rc, out); puts("SCREENORIG FAIL (degree below 0)"); return 1; }
    puts("SCREENORIG OK");
    return 0;
}
