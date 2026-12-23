/* A host that converts only the rows a call needs (moc_host_capture_rows) must give the same answers as whole pictures: random calls of screen.* in every orientation, scale and region, both ways.
   Rows nobody asked for hold rubbish, and AddressSanitizer/valgrind see reads outside. sys.log('!rows 1') switches the partial host on. */
#define _DEFAULT_SOURCE 1
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "Bridge.h"
enum { W = 75, H = 133 };
static int rows_on, asked, whole, changing; static unsigned char now[W*H*4];
void moc_hid_touch(int p,int f,double x,double y){(void)p;(void)f;(void)x;(void)y;}
void moc_hid_key(const char*n,int d){(void)n;(void)d;}
static void draw(unsigned seed){ srand(seed); static const unsigned C[] = {0x000000,0xffffff,0x112233,0x122434,0x804020,0x80ff10}; for(int i=0;i<W*H;i++){ unsigned c = C[rand()%6]; now[4*i]=(unsigned char)(c>>16); now[4*i+1]=(unsigned char)(c>>8); now[4*i+2]=(unsigned char)c; now[4*i+3]=255; } }
void moc_host_log(const char*m){
    if(!strncmp(m,"!rows ",6)) rows_on = atoi(m+6); else if(!strncmp(m,"!draw ",6)) draw((unsigned)atoi(m+6)); else if(!strcmp(m,"!count")){ printf("%d partial pictures, %d whole ones\n",asked,whole); } else printf("%s\n",m); }
void moc_host_toast(const char*m){(void)m;}
int  moc_host_screen_size(double*w,double*h){*w=W;*h=H;return 0;}
int  moc_host_should_stop(void){return 0;}
int  moc_host_capture(int*w,int*h,unsigned char**r){ *w=W; *h=H; if(!(*r=malloc(sizeof now))) return 1; memcpy(*r,now,sizeof now); whole++; return 0; }
int  moc_host_capture_rows(int top,int bottom,int*w,int*h,unsigned char**r){
    if(!rows_on) return 1;
    if(top<0 || bottom>=H || top>bottom){ printf("bad rows %d..%d\n",top,bottom); exit(1); }
    *w=W; *h=H; if(!(*r=malloc(sizeof now))) return 1;
    for(size_t i=0;i<sizeof now;i++) (*r)[i]=(unsigned char)(++changing*37);
    memcpy(*r+top*W*4,now+top*W*4,(size_t)(bottom-top+1)*W*4); asked++; return 0;
}
int  moc_host_ocr(const unsigned char*b,int w,int h,char*o,size_t c){(void)b;(void)w;(void)h;(void)o;(void)c;return 1;}
int  moc_host_decode(const char*p,size_t mb,int*w,int*h,unsigned char**r){(void)p;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_decode_data(const unsigned char*d,size_t l,size_t mb,int*w,int*h,unsigned char**r){(void)d;(void)l;(void)mb;(void)w;(void)h;(void)r;return 1;}
int  moc_host_encode_png(int w,int h,const unsigned char*rg,unsigned char**o,size_t*ol,char**e){(void)w;(void)h;(void)rg;(void)o;(void)ol;if(e)*e=NULL;return 1;}
int  moc_host_render_text(const char*u,double s,unsigned int rgb,int*w,int*h,unsigned char**r){(void)u;(void)s;(void)rgb;(void)w;(void)h;(void)r;return 1;}
static const char SCRIPT[] =
"local R, C = math.random, {0x000000,0xffffff,0x112233,0x122434,0x804020,0x80ff10}\n"
"local function dump(v) if type(v) == 'table' then return json.encode(v) elseif type(v) == 'userdata' then local w, h = v:size() local t = {w, h} for y = 0, h - 1 do for x = 0, w - 1 do t[#t + 1] = v:get_color(x, y) end end return table.concat(t, ' ') end return tostring(v) end\n"
"local function points(n, max, far) local p = {{R(-3, max), R(-3, max), C[R(6)], R(4) == 1 and R(100) or nil}} for i = 2, n do p[i] = {p[1][1] + R(-far, far), p[1][2] + R(-far, far), C[R(6)]} end return p end\n"
"local function lim() return R(-5, 140) end\n"
"for i = 1, 4000 do\n"
"  local kind, f = R(7)\n"
"  local x, y, a, b, c, d, deg, p = lim(), lim(), lim(), lim(), lim(), lim(), R(60, 100), points(R(4), 140, R(8))\n"
"  if R(3) == 1 then p.find_all = true end if R(4) == 1 then p.max_miss = 1 end if R(4) == 1 then p.xy_tolerance = R(4) end\n"
"  if kind == 1 then f = function() return screen.get_color(x, y) end elseif kind == 2 then f = function() return table.pack(screen.get_color_rgb(x, y)) end\n"
"  elseif kind == 3 then f = function() return screen.is_colors(p, deg) end elseif kind == 4 then f = function() return table.pack(screen.find_color(p, deg, a, b, c, d)) end\n"
"  elseif kind == 5 then f = function() return table.pack(screen.find_color(p[1][3], deg, a, b, c, d)) end elseif kind == 6 then f = function() return screen.image(a, b, c, d) end\n"
"  else f = function() return table.pack(screen.find_color(p, deg)) end end\n"
"  screen.init(R(0, 3)) local sx, sy = 1, 1 if R(3) == 1 then sx, sy = R(50, 200) / 100, R(50, 200) / 100 end screen.set_scale(sx, sy) sys.log('!draw ' .. i)\n"
"  local ok1, r1 = pcall(f) sys.log('!rows 1') local ok2, r2 = pcall(f) sys.log('!rows 0')\n"
"  if ok1 ~= ok2 or dump(r1) ~= dump(r2) then error(('%d kind %d: %s / %s'):format(i, kind, dump(r1):sub(1, 200), dump(r2):sub(1, 200))) end\n"
"  if R(20) == 1 then sys.log('!rows 1') local g = screen.get_color(5, 5) screen.keep() sys.log('!draw 0') assert(screen.get_color(5, 5) == g) local full = screen.image() sys.log('!rows 0') assert(dump(full) == dump(screen.image())) screen.unkeep() end\n"
"end sys.log('!count')\n";
int main(void){ char out[4096]; int rc = moc_auto_run(SCRIPT,out,sizeof out); if(rc) printf("FAIL %s\n",out); printf(rc || asked < 4000 ? "SCREENROWS: failed\n" : "SCREENROWS OK\n"); return rc != 0 || asked < 4000; }
