// So bản C thuần (iOS/CvFallback.h) với OpenCV THẬT (iOS/CvBridge.mm) trên ảnh ngẫu nhiên: từng byte cho phép biến đổi, từng đỉnh cho đường viền.
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
extern "C" {
#define DECL(n) \
int n##cvt_color(const unsigned char*,int,int,const char*,unsigned char**); \
int n##threshold(const unsigned char*,int,int,double,double,const char*,unsigned char**,double*); \
int n##in_range(const unsigned char*,int,int,const unsigned char*,const unsigned char*,unsigned char**); \
int n##bitwise(const char*,const unsigned char*,const unsigned char*,int,int,unsigned char**); \
int n##morphology(const unsigned char*,int,int,const char*,int,const char*,int,unsigned char**); \
int n##canny(const unsigned char*,int,int,double,double,int,unsigned char**); \
int n##match_template(const unsigned char*,int,int,const unsigned char*,int,int,const char*,double*,int*,int*); \
int n##min_max_loc(const unsigned char*,int,int,double*,int*,int*,double*,int*,int*); \
int n##absdiff(const unsigned char*,const unsigned char*,int,int,unsigned char**); \
int n##find_contours(const unsigned char*,int,int,const char*,const char*,int**,int*);
DECL(moc_host_cv_) DECL(fb_)
#define moc_host_cv_cvt_color fb_cvt_color
#define moc_host_cv_threshold fb_threshold
#define moc_host_cv_in_range fb_in_range
#define moc_host_cv_bitwise fb_bitwise
#define moc_host_cv_morphology fb_morphology
#define moc_host_cv_canny fb_canny
#define moc_host_cv_match_template fb_match_template
#define moc_host_cv_min_max_loc fb_min_max_loc
#define moc_host_cv_absdiff fb_absdiff
#define moc_host_cv_find_contours fb_find_contours
#include "CvFallback.h"
#undef moc_host_cv_cvt_color
#undef moc_host_cv_threshold
#undef moc_host_cv_in_range
#undef moc_host_cv_bitwise
#undef moc_host_cv_morphology
#undef moc_host_cv_canny
#undef moc_host_cv_match_template
#undef moc_host_cv_min_max_loc
#undef moc_host_cv_absdiff
#undef moc_host_cv_find_contours
}
static int fails, checks;
static void bad(const std::string &what){ if(++fails<=20) printf("KHÁC: %s\n", what.c_str()); }
typedef std::vector<unsigned char> Buf;
static int rnd(int n){ return rand()%n; }
static Buf make(int w, int h, int kind){
    Buf b((size_t)w*h*4);
    if(kind==0) for(auto &v : b) v=(unsigned char)rnd(256);                                     // nhiễu
    else if(kind==1){                                                                           // khối màu, có lỗ
        for(size_t i=0;i<b.size();i++) b[i]=(i&3)==3?255:0;
        for(int k=0;k<14;k++){ int x=rnd(w), y=rnd(h), a=1+rnd(w/2+1), c=1+rnd(h/2+1); unsigned char q[3]={(unsigned char)rnd(256),(unsigned char)rnd(256),(unsigned char)rnd(256)}; if(k%3==2) q[0]=q[1]=q[2]=0;
            for(int j=y;j<y+c && j<h;j++) for(int i=x;i<x+a && i<w;i++) memcpy(&b[4*((size_t)j*w+i)],q,3); }
    } else if(kind==2){ for(int y=0;y<h;y++) for(int x=0;x<w;x++){ unsigned char *p=&b[4*((size_t)y*w+x)]; p[0]=(unsigned char)(x*255/(w)); p[1]=(unsigned char)(y*255/h); p[2]=(unsigned char)(127+100*sin(x*.2)*cos(y*.13)); p[3]=255; } }
    else for(size_t i=0;i<b.size();i+=4){ unsigned char v=rnd(100)<35?255:0; b[i]=b[i+1]=b[i+2]=v; b[i+3]=255; }                                                    // chấm thưa: nhiều vùng lồng nhau
    return b;
}
static void same(const std::string &what, int ra, unsigned char *a, int rb, unsigned char *b, size_t n, int tol){
    checks++;
    if(ra!=rb) bad(what+" mã trả về "+std::to_string(ra)+"/"+std::to_string(rb));
    else if(!ra){ size_t d=0; int m=0, at=-1; for(size_t i=0;i<n;i++){ int e=abs(a[i]-b[i]); if(e>tol){ d++; if(at<0) at=(int)i; } if(e>m) m=e; } if(d) bad(what+": "+std::to_string(d)+" byte, lệch tối đa "+std::to_string(m)+", đầu tiên "+std::to_string(at)); }
    if(!ra) free(a);
    if(!rb) free(b);
}
int main(){
    srand(20261222);
    static const int S[][2]={{1,1},{2,3},{7,1},{1,9},{17,13},{64,48},{101,77},{200,150}};
    for(auto &z : S) for(int kind=0;kind<4;kind++){
        int w=z[0], h=z[1]; size_t n=(size_t)w*h*4; Buf A=make(w,h,kind), B=make(w,h,(kind+1)%4); char tag[64]; snprintf(tag,sizeof tag," %dx%d loại %d",w,h,kind);
        unsigned char *p=nullptr, *q=nullptr; int a, b;
        for(const char *m : {"rgb2gray","rgba2gray","bgr2gray","gray2rgb","gray2rgba","rgb2bgr","bgr2rgb","rgb2hsv","rgba2hsv","hsv2rgb","x"}){
            Buf in=A; if(!strcmp(m,"hsv2rgb")) for(size_t i=0;i<n;i+=4) in[i]%=180;
            a=fb_cvt_color(in.data(),w,h,m,&p); b=moc_host_cv_cvt_color(in.data(),w,h,m,&q); same(std::string("cvt_color ")+m+tag,a,p,b,q,n,!strcmp(m,"hsv2rgb")?1:0); }
        for(const char *t : {"binary","binary_inv","trunc","tozero","tozero_inv","otsu","x"}) for(double th : {-3.5,0.0,99.6,128.0,254.0,300.0}){
            double u=-1, v=-1; a=fb_threshold(A.data(),w,h,th,200.5,t,&p,&u); b=moc_host_cv_threshold(A.data(),w,h,th,200.5,t,&q,&v); if(!a && !b && fabs(u-v)>1e-9) bad(std::string("threshold ngưỡng ")+t+tag+" "+std::to_string(u)+"/"+std::to_string(v));
            same(std::string("threshold ")+t+" "+std::to_string(th)+tag,a,p,b,q,n,0); }
        unsigned char lo[4]={20,0,40,0}, hi[4]={200,180,255,255};
        a=fb_in_range(A.data(),w,h,lo,hi,&p); b=moc_host_cv_in_range(A.data(),w,h,lo,hi,&q); same(std::string("in_range")+tag,a,p,b,q,n,0);
        for(const char *o : {"and","or","xor","not","x"}){ a=fb_bitwise(o,A.data(),B.data(),w,h,&p); b=moc_host_cv_bitwise(o,A.data(),B.data(),w,h,&q); same(std::string("bitwise ")+o+tag,a,p,b,q,n,0); }
        a=fb_absdiff(A.data(),B.data(),w,h,&p); b=moc_host_cv_absdiff(A.data(),B.data(),w,h,&q); same(std::string("absdiff")+tag,a,p,b,q,n,0);
        for(const char *o : {"erode","dilate","open","close","gradient","tophat","blackhat","x"}) for(const char *s : {"rect","ellipse","cross","x"}) for(int k : {1,3,5,9,31,99}) for(int t : {1,2}){
            a=fb_morphology(A.data(),w,h,o,k,s,t,&p); b=moc_host_cv_morphology(A.data(),w,h,o,k,s,t,&q); same(std::string("morphology ")+o+" "+s+" "+std::to_string(k)+"x"+std::to_string(t)+tag,a,p,b,q,n,0); }
        for(int ap : {3,5,7}) for(int t=0;t<3;t++){ double l=t==0?100:t==1?30:700, u=t==0?200:t==1?90:1500; if(ap==7){ l*=20; u*=20; }
            a=fb_canny(A.data(),w,h,l,u,ap,&p); b=moc_host_cv_canny(A.data(),w,h,l,u,ap,&q); same(std::string("canny ")+std::to_string(ap)+" "+std::to_string(l)+tag,a,p,b,q,n,0); }
        double m0,m1,m2,m3; int v[8]; a=fb_min_max_loc(A.data(),w,h,&m0,v,v+1,&m1,v+2,v+3); b=moc_host_cv_min_max_loc(A.data(),w,h,&m2,v+4,v+5,&m3,v+6,v+7); checks++;
        if(a!=b || m0!=m2 || m1!=m3 || v[0]!=v[4] || v[1]!=v[5] || v[2]!=v[6] || v[3]!=v[7]) bad(std::string("min_max_loc")+tag);
        for(const char *md : {"external","list","tree","ccomp","x"}) for(const char *me : {"simple","none","x"}){
            int *f=nullptr, *g=nullptr, nf=0, ng=0; a=fb_find_contours(A.data(),w,h,md,me,&f,&nf); b=moc_host_cv_find_contours(A.data(),w,h,md,me,&g,&ng); checks++; std::string id=std::string("find_contours ")+md+" "+me+tag;
            if(a!=b) bad(id+" mã trả về "+std::to_string(a)+"/"+std::to_string(b));
            else if(!a){
                auto split=[](const int *r){ std::vector<std::vector<int>> o; int k=1; for(int i=0;i<r[0];i++){ int c=r[k++]; o.emplace_back(r+k,r+k+2*c); k+=2*c; } return o; };
                auto x=split(f), y=split(g); bool strict=!strcmp(md,"external") || !strcmp(md,"list");
                if(!strict){ auto key=[](std::vector<std::vector<int>> &o){ for(size_t i=0;i<o.size();i++) for(size_t j=i+1;j<o.size();j++) if(o[j]<o[i]) std::swap(o[i],o[j]); }; if(x.size()<1500 && y.size()<1500){ key(x); key(y); } }   // tree/ccomp: chỉ thứ tự khác nhau
                if(x!=y) bad(id+": "+std::to_string(x.size())+"/"+std::to_string(y.size())+" đường");
            }
            if(!a) free(f);
            if(!b) free(g);
        }
    }
    static const int T[][4]={{60,40,9,7},{60,40,60,40},{40,60,1,1},{300,220,41,33},{300,220,120,90},{513,300,130,57}};
    for(auto &z : T) for(int kind=0;kind<4;kind++) for(int from=0;from<3;from++) for(const char *m : {"sqdiff","sqdiff_normed","ccorr","ccorr_normed","ccoeff","ccoeff_normed","x"}){
        int w=z[0], h=z[1], tw=z[2], th=z[3], ox=rnd(w-tw+1), oy=rnd(h-th+1); Buf A=make(w,h,kind), B((size_t)tw*th*4);
        for(int y=0;y<th;y++) for(int x=0;x<tw;x++) memcpy(&B[4*((size_t)y*tw+x)],&A[4*((size_t)(oy+y)*w+ox+x)],4);
        if(from==1) for(auto &v : B) v=(unsigned char)(v*0.7+rnd(30));
        if(from==2) for(auto &v : B) v=77;
        double s=0, t=0; int x0=0, y0=0, x1=0, y1=0, a=fb_match_template(A.data(),w,h,B.data(),tw,th,m,&s,&x0,&y0), b=moc_host_cv_match_template(A.data(),w,h,B.data(),tw,th,m,&t,&x1,&y1); checks++;
        char id[160]; snprintf(id,sizeof id,"match_template %s %dx%d mẫu %dx%d loại %d/%d: %.6f (%d,%d) / %.6f (%d,%d)",m,w,h,tw,th,kind,from,s,x0,y0,t,x1,y1);
        double tol=strstr(m,"normed")?2e-3:fmax(2.0*(double)tw*th*0.02+300,fabs(t)*1e-4);
        if(a!=b || (!a && fabs(s-t)>tol)) bad(id);
        else if(!a && kind==0 && from<2 && !(tw*th==1 && strstr(m,"ccoeff")) && (x0!=x1 || y0!=y1)) bad(std::string(id)+" vị trí");      // ảnh nhiễu: cực trị duy nhất nên vị trí phải trùng (mẫu 1x1 kiểu ccoeff: mọi điểm bằng 0)
    }
    printf("%s: %d phép so, %d khác\n", fails?"CVDIFF HỎNG":"CVDIFF OK", checks, fails); return fails?1:0;
}
