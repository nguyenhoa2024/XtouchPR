/* Kiểm các phép xử lý ảnh C THUẦN mới (V5): resize/crop/flip/rotate/blur/gaussian_blur/
   median_blur/normalize/histogram/warp_affine/warp_perspective/hough_lines/hough_circles/
   erode/dilate/match_template_map + crypto.hmac/random/pbkdf2.
   Chạy hoàn toàn trên Linux (không cần OpenCV host). Link tests/hoststub.c (cho min_max_loc + random).
   Chạy qua run-automation.sh + bản ASan/UBSan. */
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
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){
    if(!u||s<=0) return 1; int tw=(int)strlen(u)*6; if(tw<1)tw=1; int th=(int)s; if(th<1)th=1;
    size_t n=(size_t)tw*(size_t)th*4u; unsigned char*b=(unsigned char*)malloc(n); if(!b) return 1;
    for(size_t i=0;i<(size_t)tw*th;i++){ b[i*4]=(rgb>>16)&0xff; b[i*4+1]=(rgb>>8)&0xff; b[i*4+2]=rgb&0xff; b[i*4+3]=255; }
    *w=tw; *h=th; *r=b; return 0;
}

int main(void){
    char out[1024];
    const char *script =
        "local function S(t) local b={} for i=1,#t do b[i]=string.char(t[i]) end return table.concat(b) end\n"
        "local function newimg(w,h,t) local im=image.new(w,h,S(t)) assert(im,'image.new nil') return im end\n"

        /* resize 2x2 -> 4x4 nearest: góc giữ màu */
        "local a=newimg(2,2,{10,10,10,255, 20,20,20,255, 30,30,30,255, 40,40,40,255})\n"
        "local r=cv.resize(a,4,4,'nearest'); assert(r:width()==4 and r:height()==4,'resize dims')\n"
        "local p1=select(1,r:pixel(1,1)); assert(p1==10,'resize tl='..p1)\n"
        "local rb=cv.resize(a,1,1,'bilinear'); assert(rb:width()==1,'resize bilinear dims')\n"

        /* crop 3x3 lấy tâm */
        "local c3=newimg(3,3,{0,0,0,255, 0,0,0,255, 0,0,0,255,  0,0,0,255, 99,99,99,255, 0,0,0,255,  0,0,0,255,0,0,0,255,0,0,0,255})\n"
        "local cc=cv.crop(c3,2,2,1,1); assert(cc:width()==1 and select(1,cc:pixel(1,1))==99,'crop center')\n"
        "assert(not cv.crop(c3,3,3,2,2),'crop ngoài biên phải nil')\n"

        /* flip ngang/dọc */
        "local f=newimg(2,1,{5,5,5,255, 250,250,250,255})\n"
        "local fh=cv.flip(f,'h'); assert(select(1,fh:pixel(1,1))==250 and select(1,fh:pixel(2,1))==5,'flip h')\n"
        "local fv=cv.flip(newimg(1,2,{7,7,7,255, 200,200,200,255}),'v'); assert(select(1,fv:pixel(1,1))==200,'flip v')\n"

        /* rotate 90/180/270 + 45 (bội số chính xác; góc bất kỳ không sập) */
        "local g=newimg(2,3,{1,1,1,255, 2,2,2,255, 3,3,3,255, 4,4,4,255, 5,5,5,255, 6,6,6,255})\n"
        "local r90=cv.rotate(g,90); assert(r90:width()==3 and r90:height()==2,'rot90 dims')\n"
        "local r180=cv.rotate(g,180); assert(r180:width()==2 and r180:height()==3,'rot180 dims')\n"
        "assert(select(1,r180:pixel(1,1))==select(1,g:pixel(2,3)),'rot180 góc')\n"
        "local r45=cv.rotate(g,45); assert(r45:width()>=3 and r45:height()>=3,'rot45 mở rộng')\n"

        /* blur/gaussian/median trên ảnh đồng nhất → giữ nguyên */
        "local u=newimg(5,5,(function() local t={} for i=1,25 do t[#t+1]=100;t[#t+1]=100;t[#t+1]=100;t[#t+1]=255 end return t end)())\n"
        "assert(select(1,cv.blur(u,3):pixel(3,3))==100,'blur đồng nhất')\n"
        "assert(select(1,cv.gaussian_blur(u,3):pixel(3,3))==100,'gauss đồng nhất')\n"
        "assert(select(1,cv.median_blur(u,3):pixel(3,3))==100,'median đồng nhất')\n"

        /* normalize: dải [10..20] → min 0, max 255 */
        "local nz=newimg(2,1,{10,10,10,255, 20,20,20,255})\n"
        "local nn=cv.normalize(nz); assert(select(1,nn:pixel(1,1))==0 and select(1,nn:pixel(2,1))==255,'normalize')\n"

        /* histogram tổng == số pixel */
        "local h=cv.histogram(newimg(2,2,{0,0,0,255, 0,0,0,255, 255,255,255,255, 255,255,255,255}),'gray')\n"
        "local sum=0; for i=1,256 do sum=sum+h[i] end; assert(sum==4,'hist tổng='..sum)\n"
        "assert(h[1]==2 and h[256]==2,'hist phân bố')\n"

        /* warp_affine identity + tịnh tiến tx=1 */
        "local w3=newimg(3,1,{11,11,11,255, 22,22,22,255, 33,33,33,255})\n"
        "local wi=cv.warp_affine(w3,{1,0,0,0,1,0},3,1); assert(select(1,wi:pixel(2,1))==22,'warp identity')\n"
        "local wt=cv.warp_affine(w3,{1,0,1,0,1,0},3,1); assert(select(1,wt:pixel(2,1))==11,'warp tịnh tiến')\n"
        "assert(not cv.warp_affine(w3,{0,0,0,0,0,0},3,1),'warp ma trận suy biến phải nil')\n"

        /* hough_lines: hàng sáng ngang → có đường theta≈pi/2 */
        "local hl=newimg(5,3,(function() local t={} for y=1,3 do for x=1,5 do local v=(y==2) and 255 or 0; t[#t+1]=v;t[#t+1]=v;t[#t+1]=v;t[#t+1]=255 end end return t end)())\n"
        "local lines=cv.hough_lines(hl,5); assert(#lines>=1,'hough tìm đường')\n"
        "local okh=false; for _,ln in ipairs(lines) do if math.abs(ln.theta-math.pi/2)<0.2 then okh=true end end; assert(okh,'hough theta ngang')\n"

        /* match_template_map + min_max_loc: tìm patch HOA VĂN 2x2 (NCC cần mẫu không hằng số) tại (3,3) trong 4x4 */
        "local base=newimg(4,4,(function() local t={} for i=1,16 do t[#t+1]=0;t[#t+1]=0;t[#t+1]=0;t[#t+1]=255 end return t end)())\n"
        "base:set_pixel(3,3,200,200,200,255); base:set_pixel(4,3,50,50,50,255); base:set_pixel(3,4,50,50,50,255); base:set_pixel(4,4,200,200,200,255)\n"
        "local tpl=newimg(2,2,{200,200,200,255, 50,50,50,255, 50,50,50,255, 200,200,200,255})\n"
        "local mp=cv.match_template_map(base,tpl); assert(mp:width()==3 and mp:height()==3,'map dims')\n"
        "local _,_,_,mxl=cv.min_max_loc(mp); assert(mxl[1]==3 and mxl[2]==3,'map đỉnh tại (3,3) được ('..mxl[1]..','..mxl[2]..')')\n"

        /* crypto.hmac vector RFC + crypto.random */
        "assert(crypto.hmac('sha256','key','The quick brown fox jumps over the lazy dog')=='f7bc83f430538424b13298e6aa6fb143ef4d59a14946175997479dbc2d1a3cd8','hmac-sha256')\n"
        "assert(crypto.hmac('sha1','key','The quick brown fox jumps over the lazy dog')=='de7c9b85b8b78aa6bc8a7a36f70a90701c9db4d9','hmac-sha1')\n"
        "assert(#crypto.hmac('sha256','k','m',true)==32,'hmac raw 32B')\n"
        /* crypto.random: kiểm độ dài + đi đúng đường engine→utils.random_bytes→host. Stub Linux XÁC ĐỊNH (entropy thật = SecRandomCopyBytes trên thiết bị), nên không assert khác-nhau ở đây. */
        "local r1=crypto.random(16); assert(#r1==16 and r1==utils.random_bytes(16),'crypto.random=utils.random_bytes len16')\n"
        "assert(crypto.random(0)=='','random(0) rỗng')\n"

        /* warp_perspective: identity + tịnh tiến (3x3) + suy biến */
        "local wp=newimg(3,1,{11,11,11,255, 22,22,22,255, 33,33,33,255})\n"
        "local wpi=cv.warp_perspective(wp,{1,0,0, 0,1,0, 0,0,1},3,1); assert(select(1,wpi:pixel(2,1))==22,'perspective identity')\n"
        "local wpt=cv.warp_perspective(wp,{1,0,1, 0,1,0, 0,0,1},3,1); assert(select(1,wpt:pixel(2,1))==11,'perspective tịnh tiến')\n"
        "assert(not cv.warp_perspective(wp,{0,0,0,0,0,0,0,0,0},3,1),'perspective suy biến phải nil')\n"

        /* erode/dilate: ảnh đồng nhất giữ nguyên; tâm lan ra (dilate) / tâm hút vào (erode) */
        "local function blk(w,h) return image.new(w,h,string.rep(string.char(0,0,0,255),w*h)) end\n"
        "local du=newimg(2,2,{50,50,50,255, 50,50,50,255, 50,50,50,255, 50,50,50,255})\n"
        "assert(select(1,cv.dilate(du,3):pixel(1,1))==50 and select(1,cv.erode(du,3):pixel(1,1))==50,'morph đồng nhất giữ nguyên')\n"
        "local dd=blk(3,3); dd:set_pixel(2,2,200,200,200,255)\n"
        "local dl=cv.dilate(dd,3); assert(select(1,dl:pixel(1,1))==200 and select(1,dl:pixel(2,2))==200,'dilate lan tâm')\n"
        "local ee=newimg(3,3,(function() local t={} for i=1,9 do t[#t+1]=200;t[#t+1]=200;t[#t+1]=200;t[#t+1]=255 end return t end)()); ee:set_pixel(2,2,10,10,10,255)\n"
        "local er=cv.erode(ee,3); assert(select(1,er:pixel(1,1))==10,'erode hút tâm')\n"
        "assert(not cv.dilate(du,2),'dilate ksize chẵn phải nil')\n"

        /* hough_circles: vẽ vòng tròn bán kính 7 tâm (11,11) → phát hiện tâm+bán kính */
        "local cim=image.new(21,21,string.rep(string.char(0,0,0,255),21*21))\n"
        "for t=0,359 do local th=t*math.pi/180; local x=math.floor(11+7*math.cos(th)+0.5); local y=math.floor(11+7*math.sin(th)+0.5)\n"
        "  if x>=1 and x<=21 and y>=1 and y<=21 then cim:set_pixel(x,y,255,255,255,255) end end\n"
        "local circ=cv.hough_circles(cim,6,8,5); assert(#circ>=1,'hough_circles tìm được')\n"
        "local bv,bx,by,br=-1,0,0,0; for _,c in ipairs(circ) do if c.votes>bv then bv=c.votes;bx=c.x;by=c.y;br=c.r end end\n"
        "assert(math.abs(bx-11)<=2 and math.abs(by-11)<=2,'hough_circles tâm ('..bx..','..by..')')\n"
        "assert(br==7,'hough_circles bán kính='..br)\n"
        "assert(not cv.hough_circles(cim,0,8,5),'hough_circles bán kính min<1 phải nil')\n"

        /* crypto.pbkdf2: vector PBKDF2-HMAC-SHA256 chuẩn + đa khối + độ dài */
        "assert(crypto.pbkdf2('password','salt',1,32)==utils.hex_decode('120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b'),'pbkdf2 c=1')\n"
        "assert(crypto.pbkdf2('password','salt',2,32)==utils.hex_decode('ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43'),'pbkdf2 c=2')\n"
        "local pbig=crypto.pbkdf2('password','salt',1,64); assert(#pbig==64 and pbig:sub(1,32)==utils.hex_decode('120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b'),'pbkdf2 đa khối')\n"
        "assert(#crypto.pbkdf2('p','s',10,16)==16,'pbkdf2 dklen16')\n"

        "sys.log('IMGOPS OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    fprintf(stderr, "rc=%d out=[%s]\n", rc, out);
    return (rc==0) ? 0 : 1;
}
