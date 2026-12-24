/* Kiểm tra engine automation (AutoBridge.c) trên Linux bằng stub.
   Không bơm HID/chụp màn hình thật; stub cấp khung ảnh tổng hợp để test thuật toán
   touch/key marshaling + screen color/find_color/is_colors/find_image/ocr. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "Bridge.h"

static char rec[16384];
static void add(const char *b){ strncat(rec, b, sizeof(rec)-strlen(rec)-1); }

void moc_hid_touch(int phase,int finger,double x,double y){ char b[128]; snprintf(b,sizeof b,"T%d f%d %.0f,%.0f\n",phase,finger,x,y); add(b); }
void moc_hid_key(const char *n,int d){ char b[128]; snprintf(b,sizeof b,"K %s %d\n",n,d); add(b); }
/* touch.show_pose: engine báo cùng điểm chạm (pixel vật lý) cho overlay host */
void moc_host_pose_touch(int phase,int finger,double x,double y){ char b[128]; snprintf(b,sizeof b,"P%d f%d %.0f,%.0f\n",phase,finger,x,y); add(b); }
void moc_host_log(const char *m){ char b[512]; snprintf(b,sizeof b,"L %s\n",m); add(b); }
void moc_host_toast(const char *m){ char b[512]; snprintf(b,sizeof b,"O %s\n",m); add(b); }
int  moc_host_screen_size(double *w,double *h){ *w=8; *h=6; return 0; }
int  moc_host_should_stop(void){ return 0; }

/* Khung 8x6: nền đen; (3,2)=(10,20,30); khối đỏ 2x2 tại (5,1). */
int moc_host_capture(int *w,int *h,unsigned char **rgba){
    int W=8,H=6; unsigned char *buf=(unsigned char*)calloc((size_t)W*H*4,1);
    if(!buf) return 1;
    for(int i=0;i<W*H;i++) buf[i*4+3]=255;            /* alpha */
    unsigned char *p=buf+((size_t)2*W+3)*4; p[0]=10;p[1]=20;p[2]=30;
    int rb[4][2]={{5,1},{6,1},{5,2},{6,2}};
    for(int i=0;i<4;i++){ unsigned char *q=buf+((size_t)rb[i][1]*W+rb[i][0])*4; q[0]=255;q[1]=0;q[2]=0; }
    *w=W; *h=H; *rgba=buf; return 0;
}
int moc_host_ocr(const unsigned char *rgba,int w,int h,char *out,size_t cap){ (void)rgba;(void)w;(void)h; snprintf(out,cap,"MOC-OCR"); return 0; }
/* ảnh mẫu 2x2 toàn đỏ -> khớp khối đỏ ở (5,1) */
int moc_host_decode(const char *path,size_t max_bytes,int *w,int *h,unsigned char **rgba){
    (void)path;(void)max_bytes; unsigned char *buf=(unsigned char*)malloc(2*2*4); if(!buf) return 1;
    for(int i=0;i<4;i++){ buf[i*4]=255;buf[i*4+1]=0;buf[i*4+2]=0;buf[i*4+3]=255; }
    *w=2;*h=2;*rgba=buf; return 0;
}
int moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int moc_host_render_text(const char*u,double s,unsigned int c,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)c;(void)w;(void)h;(void)r;return 1;}

int main(void){
    char out[4096];
    const char *script =
        "sys.toast('hi')\n"
        "touch.tap(100,200)\n"
        "touch.swipe(0,0,100,100,40,2)\n"
        "key.press('HOME')\n"
        "print('done', 42)\n"
        "assert(math.type(sys.cfversion())=='float' and sys.cfversion()==0)\n"
        "do local im=screen.image(); assert(im:width()==8 and im:height()==6)\n"
        "local box=screen.image(0,0,1,1); assert(box:width()==2 and box:height()==2)\n"
        "local part=screen.image(2,1,3,2); local r,g,b,a=part:pixel(2,2)\n"
        "assert(r==10 and g==20 and b==30 and a==255)\n"
        "assert(part:set_pixel(2,2,0,0,0) and screen.get_color(3,2)==0x0A141E)\n"
        "assert(screen.image(7,5,7,5):width()==1)\n"
        "for _,v in ipairs{{8,6},{2,6,1,-5,0,9},{8,6,0,0,8,6},{8,2,0,0,math.maxinteger,1},{3,3,5,4,3,2},{1,1,9,9,20,20}} do "      /* clamped and put in order, as in the original */
        "local w,h=screen.image(table.unpack(v,3)):size() assert(w==v[1] and h==v[2],w..'x'..h) end assert(not pcall(screen.image,0,0,1,1.5)) end\n"
        "local w,h = screen.snapshot() sys.log('snap '..w..'x'..h)\n"
        "local r,g,b = screen.color(3,2) sys.log('px '..r..','..g..','..b)\n"
        "do local r2,g2,b2=screen.get_color_rgb(3,2) assert(r2==r and g2==g and b2==b) end\n"  /* alias = screen.color */
        "assert(screen.get_color(3,2)==0x0A141E)\n"
        "assert(screen.width()==8 and screen.height()==6)\n"
        "do local cr,cg,cb=color.explode(screen.get_color(3,2)) assert(cr==10 and cg==20 and cb==30) end\n"
        "local fx,fy = screen.find_color(0x0a141e) sys.log('fc '..fx..','..fy)\n"
        "sys.log('ic '..tostring(screen.is_colors({{3,2,0x0a141e}})))\n"
        "sys.log('icf '..tostring(screen.is_colors({{0,0,0xffffff}})))\n"
        "local ix,iy = screen.find_image('pat.png') sys.log('fi '..ix..','..iy)\n"
        /* R2-02: tham số vùng sai -> lỗi TRƯỚC khi giải mã ảnh (ASan detect_leaks bắt rò nếu sai) */
        "assert(not pcall(screen.find_image,'pat.png',100,'sai'))\n"
        "sys.log('ocr '..screen.ocr())\n"
        "do local im=screen.image(); sys.log('vocr '..vocr.ocr_image(im)) end\n"  /* OCR object ảnh */
        "assert(vocr.ocr_screen==screen.ocr)\n"                                    /* alias toàn màn hình */
        "assert(select(2, pcall(image.oper_merge, {}, 'x.jpg',0,1)) == \"bad argument #1 to 'imageOperMerge' (no image)\")\n"                                  /* tên gốc oper_merge */
        "do local mi=sys.memory_info() assert(type(mi)=='table' and mi.total and mi.available) end\n"
        "assert(device.vibrator==device.vibrate and device.front_orien~=nil and math.type(device.front_orien())=='integer')\n"  /* alias tên gốc */
        "assert(type(device.flash_on)=='function' and type(device.flash_off)=='function')\n"
        "local wx,wy = screen.wait_color(10,20,30,0,1000) sys.log('wc '..tostring(wx)..','..tostring(wy))\n"
        "sys.log('wcn '..tostring(screen.wait_color(1,2,3,0,80)))\n"
        "sys.log('tc '..tostring(screen.tap_color(10,20,30)))\n"
        "assert(select('#', device.lock_screen()) == 0, 'lock_screen')\n"
        "touch.move(7, 333, 444)\n";   /* move ngón 7 KHÔNG down: HID vẫn nhận, overlay KHÔNG (R9-06) */   /* nhấn LOCK qua HID (stub ghi K LOCK 1/0) */
    int rc = moc_auto_run(script, out, sizeof out);
    printf("rc=%d out=[%s]\n--- records ---\n%s", rc, out, rec);

    int ok = (rc == 0)
        && strstr(rec,"T0 f1 7,5") && strstr(rec,"T2 f1 7,5")          /* tap at 100, 200: the edge of this screen of 8 x 6 */
        && strstr(rec,"P0 f1 7,5") && strstr(rec,"P2 f1 7,5")  /* overlay show_pose nhận cùng điểm */
        && strstr(rec,"O hi")
        && strstr(rec,"K HOME 1") && strstr(rec,"K HOME 0")            /* key */
        && strstr(rec,"K LOCK 1") && strstr(rec,"K LOCK 0")            /* device.lock_screen */
        && strstr(rec,"T0 f7 7,5\nP0 f7 7,5\nT1 f7 7,5\nP1 f7 7,5")     /* a move of a finger that is not down lands it there and moves it, as the original does */
        && strstr(rec,"L done\t42")                                    /* print */
        && strstr(rec,"L snap 8x6")                                    /* snapshot */
        && strstr(rec,"L px 10,20,30")                                 /* color */
        && strstr(rec,"L fc 3,2")                                      /* find_color */
        && strstr(rec,"L ic true")                                     /* is_colors khớp */
        && strstr(rec,"L icf false")                                   /* is_colors sai */
        && strstr(rec,"L fi 5,1")                                      /* find_image */
        && strstr(rec,"L ocr MOC-OCR")                                 /* ocr */
        && strstr(rec,"L vocr MOC-OCR")                                /* vocr.ocr_image object ảnh */
        && strstr(rec,"L wc 3,2")                                      /* wait_color thấy */
        && strstr(rec,"L wcn nil")                                     /* wait_color timeout */
        && strstr(rec,"L tc true")                                     /* tap_color */
        && strstr(rec,"T0 f1 3,2");                                    /* tap_color có chạm (3,2) */
    printf(ok ? "AUTO OK\n" : "AUTO FAIL\n");
    return ok ? 0 : 1;
}
