/* Kiểm namespace cv.* (OpenCV adaptation) trong AutoBridge.c, dùng bản tham chiếu C ở hoststub.c.
   Kiểm MARSHALING Lua↔C + logic tầng C. Trên iOS các op nặng chạy OpenCV thật (CvBridge.mm).
   Link cùng tests/hoststub.c (cung cấp moc_host_cv_* + clipboard/device/app). Chạy qua run-automation.sh. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include "Bridge.h"

void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
void moc_host_log(const char*m){ printf("%s\n", m); }  /* print → sys.log → đây → stdout */
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=1;*h=1;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){(void)w;(void)h;(void)r;return 1;}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
/* render_text: tô khối (len*6)×(size) màu rgb, alpha 255 — đủ cho cv.put_text merge. */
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

        /* 1) cvt_color rgb2gray */
        "local g=cv.cvt_color(newimg(2,1,{0,0,0,255, 255,255,255,255}),'rgb2gray')\n"
        "assert(g,'cvt_color nil'); local r=g:pixel(1,1); assert(r==0,'gray p1='..tostring(r))\n"
        "local r2=g:pixel(2,1); assert(r2==255,'gray p2='..tostring(r2))\n"

        /* 2) threshold binary */
        "local th,used=cv.threshold(newimg(2,1,{50,50,50,255, 200,200,200,255}),100,255,'binary')\n"
        "assert(th,'threshold nil'); assert(used==100,'used='..tostring(used))\n"
        "assert(th:pixel(1,1)==0,'thr p1'); assert(th:pixel(2,1)==255,'thr p2')\n"

        /* 3) in_range */
        "local m=cv.in_range(newimg(2,1,{100,150,200,255, 10,10,10,255}),{50,100,150,0},{150,200,250,255})\n"
        "assert(m,'in_range nil'); assert(m:pixel(1,1)==255,'inr p1'); assert(m:pixel(2,1)==0,'inr p2')\n"

        /* 4) bitwise */
        "local A=newimg(1,1,{0xF0,0x0F,0xFF,0xFF}); local B=newimg(1,1,{0x0F,0xFF,0x0F,0xFF})\n"      /* bitwise operations only touch the colour channels, opacity comes from the first image */
        "local x; x=cv.bitwise_and(A,B); local a,b,c,d=x:pixel(1,1); assert(a==0x00 and b==0x0F and c==0x0F and d==0xFF,'and')\n"
        "x=cv.bitwise_or(A,B); a,b,c,d=x:pixel(1,1); assert(a==0xFF and b==0xFF and c==0xFF and d==0xFF,'or')\n"
        "x=cv.bitwise_xor(A,B); a,b,c,d=x:pixel(1,1); assert(a==0xFF and b==0xF0 and c==0xF0 and d==0xFF,'xor')\n"
        "x=cv.bitwise_not(A); a,b,c,d=x:pixel(1,1); assert(a==0x0F and b==0xF0 and c==0x00 and d==0xFF,'not')\n"

        /* 5) morphology erode/dilate 3x3 (tâm trắng) */
        "local function cross3() return newimg(3,3,{0,0,0,255,0,0,0,255,0,0,0,255, 0,0,0,255,255,255,255,255,0,0,0,255, 0,0,0,255,0,0,0,255,0,0,0,255}) end\n"
        "local er=cv.morphology_ex(cross3(),'erode',3); assert(er,'erode nil'); assert(er:pixel(2,2)==0,'erode center')\n"
        "local di=cv.morphology_ex(cross3(),'dilate',3); assert(di,'dilate nil'); assert(di:pixel(1,1)==255,'dilate corner')\n"

        /* 6) canny smoke */
        "local cn=cv.canny(cross3(),50,150); assert(cn,'canny nil'); assert(cn:width()==3 and cn:height()==3,'canny size')\n"

        /* 7) match_template: mẫu 2x2 duy nhất trong ảnh 5x5 nền xám */
        "local function img5()\n"
        "  local t={} local function set(x,y,r,g,bl) local i=((y-1)*5+(x-1))*4 t[i+1]=r t[i+2]=g t[i+3]=bl t[i+4]=255 end\n"
        "  for y=1,5 do for x=1,5 do set(x,y,50,50,50) end end\n"
        "  set(3,3,200,10,10) set(4,3,10,200,10) set(3,4,10,10,200) set(4,4,200,200,10)\n"
        "  return newimg(5,5,t) end\n"
        "local tpl=newimg(2,2,{200,10,10,255, 10,200,10,255, 10,10,200,255, 200,200,10,255})\n"
        "local mx,my,sc=cv.match_template(img5(),tpl)\n"
        "assert(mx==3 and my==3,'match loc '..tostring(mx)..','..tostring(my)); assert(sc>0.99,'match score '..tostring(sc))\n"

        /* 8) min_max_loc */
        "local mm=newimg(2,2,{10,10,10,255, 20,20,20,255, 30,30,30,255, 40,40,40,255})\n"
        "local mn,mxv,mnl,mxl=cv.min_max_loc(mm)\n"
        "assert(mn==10 and mxv==40,'mmloc val '..tostring(mn)..'/'..tostring(mxv))\n"
        "assert(mnl[1]==1 and mnl[2]==1,'min loc'); assert(mxl[1]==2 and mxl[2]==2,'max loc')\n"

        /* 9) rectangle (tô đầy) */
        "local rc=cv.set_to(newimg(5,5,(function() local t={} for i=1,5*5*4 do t[i]=0 end return t end)()),{0,0,0,255})\n"
        "cv.rectangle(rc,2,2,4,4,{255,0,0,255},0)\n"
        "local pr=rc:pixel(3,3); assert(pr==255,'rect center '..tostring(pr)); assert(rc:pixel(1,1)==0,'rect bg')\n"

        /* 10) set_to */
        "local st=cv.set_to(newimg(1,1,{9,9,9,9}),{1,2,3,4})\n"
        "local sa,sb,scc,sd=st:pixel(1,1); assert(sa==1 and sb==2 and scc==3 and sd==4,'set_to')\n"

        /* cv.version: ref-C/stub -> nil, lý do (không giả "4.10.0"); cv-real-opencv.sh (OpenCV thật) -> "x.y.z" */
        "do local v,e=cv.version() assert((v==nil and type(e)=='string') or (type(v)=='string' and v:match('^%d+%.%d+')),'cv.version trung thực') end\n"
        /* 11) get_structuring_element */
        "local se=cv.get_structuring_element('ellipse',5); assert(se.shape=='ellipse' and se.ksize==5,'se')\n"
        /* kernel từ get_structuring_element dùng được cho morphology_ex (kiểu OpenCV) = dạng tham số rời */
        "do local k=cv.get_structuring_element('rect',3)\n"
        "  local a=cv.morphology_ex(cross3(),'erode',k) local b=cv.morphology_ex(cross3(),'erode',3,'rect')\n"
        "  assert(a and b and a:pixel(2,2)==b:pixel(2,2) and a:pixel(1,1)==b:pixel(1,1),'kernel bảng')\n"
        "  local c=cv.morphology_ex(cross3(),'dilate',k,2) assert(c and c:pixel(1,1)==255,'kernel + iterations')\n"
        "  local e1,e2=cv.morphology_ex(cross3(),'erode',{ksize=4}) assert(e1==nil and type(e2)=='string','ksize chẵn bị từ chối') end\n"

        /* 12) put_text smoke (merge trả base, giữ kích thước) */
        "local base=newimg(20,20,(function() local t={} for i=1,20*20*4 do t[i]=0 end return t end)())\n"
        "local pt=cv.put_text(base,'Hi',2,2,5,0xFFFFFF); assert(pt and pt:width()==20,'put_text')\n"

        /* 13) from_image (bản sao độc lập) + to_image (đồng nhất) */
        "local orig=newimg(1,1,{7,7,7,255}); local cp=cv.from_image(orig); cv.set_to(cp,{1,1,1,255})\n"
        "assert(orig:pixel(1,1)==7,'from_image phải là bản sao'); assert(cp:pixel(1,1)==1,'copy set')\n"
        "assert(cv.to_image(orig):pixel(1,1)==7,'to_image')\n"

        /* 14) absdiff */
        "local ad=cv.absdiff(newimg(1,1,{10,20,30,255}), newimg(1,1,{40,20,10,255}))\n"
        "local da,db,dc,dd=ad:pixel(1,1); assert(da==30 and db==0 and dc==20 and dd==255,'absdiff')\n"

        /* 15) find_contours + bounding_rect + contour_area: khối trắng 2x2 tại (2,2) trong ảnh 5x5 đen */
        "local function blk()\n"
        "  local t={} for i=1,5*5*4 do t[i]=0 end\n"
        "  local function W(x,y) local i=((y-1)*5+(x-1))*4 t[i+1]=255 t[i+2]=255 t[i+3]=255 t[i+4]=255 end\n"
        "  W(2,2) W(3,2) W(2,3) W(3,3)\n"
        "  return newimg(5,5,t) end\n"
        "local cs=cv.find_contours(blk()); assert(cs and #cs==1,'contours #='..tostring(cs and #cs))\n"
        "assert(#cs[1]==4,'contour pts='..tostring(#cs[1]))\n"
        "local br=cv.bounding_rect(cs[1]); assert(br.x==2 and br.y==2 and br.w==2 and br.h==2,'brect '..br.x..','..br.y..','..br.w..','..br.h)\n"
        "local ar=cv.contour_area(cs[1]); assert(ar==1,'carea='..tostring(ar))\n"

        "print('CVAPI OK')\n";
    int rc = moc_auto_run(script, out, sizeof out);
    if(rc!=0){ printf("CVAPI FAIL rc=%d [%s]\n", rc, out); return 1; }
    return 0;
}
