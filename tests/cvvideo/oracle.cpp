// The same calls as gen.lua with OpenCV 3.4.20 -> theirs.txt
#include <opencv2/core.hpp>
#include <opencv2/imgproc.hpp>
#include <opencv2/video.hpp>
#include <cstdio>
#include <string>
#include <vector>
using namespace cv;
static FILE *out; static std::string H;
static Mat load(const std::string &n, int h, int w, int cn){ FILE *f=fopen((H+n).c_str(),"rb"); Mat m(h,w,CV_8UC(cn)); if(!f || fread(m.data,1,(size_t)h*w*cn,f)!=(size_t)h*w*cn){ fprintf(stderr,"no %s\n",n.c_str()); exit(1); } fclose(f); return m; }
static void line(const std::string &n, const std::vector<double> &v){ fprintf(out,"%s",n.c_str()); for(double x: v) fprintf(out," %.9g",x); fprintf(out,"\n"); }
static std::vector<double> list(const Mat &m){ std::vector<double> v; Mat c=m.isContinuous()?m:m.clone(); size_t n=c.total()*c.channels(); if(c.depth()==CV_8U) for(size_t i=0;i<n;i++) v.push_back(c.data[i]); else for(size_t i=0;i<n;i++) v.push_back(((float*)c.data)[i]); return v; }
int main(int argc, char **argv){
    H=std::string(argv[1])+"/"; out=fopen((H+"theirs.txt").c_str(),"w"); setNumThreads(1);
    struct { const char *n; int W, Hh; } cs[]={{"a",64,48},{"b",160,120},{"c",200,150}};
    for(auto &c: cs){
        std::string n=c.n; Mat a=load(n+"0.raw",c.Hh,c.W,1), b=load(n+"1.raw",c.Hh,c.W,1);
        std::vector<Point2f> pts; for(int i=1;i<=12;i++) pts.push_back(Point2f((float)((i*37%c.W)+i*0.25),(float)((i*53%c.Hh)+i*0.125))); pts.push_back(Point2f(-30,5)); pts.push_back(Point2f(c.W-1,c.Hh-1)); pts.push_back(Point2f(0,0));
        struct { const char *n; Size win; int lvl; TermCriteria crit; int flags; } lk[]={ {"lk",Size(21,21),3,TermCriteria(3,30,0.01),0}, {"lk0",Size(21,21),0,TermCriteria(3,30,0.01),0}, {"lk9",Size(9,9),2,TermCriteria(3,10,0.03),0}, {"lkr",Size(15,11),3,TermCriteria(3,30,0.01),8} };
        for(auto &o: lk){ std::vector<Point2f> q; std::vector<uchar> st; std::vector<float> er; calcOpticalFlowPyrLK(a,b,pts,q,st,er,o.win,o.lvl,o.crit,o.flags,1e-4); std::vector<double> t; for(size_t i=0;i<q.size();i++){ t.push_back(q[i].x); t.push_back(q[i].y); t.push_back(st[i]); t.push_back(st[i]||o.flags?er[i]:0); } line(n+"_"+o.n,t); }
        struct { const char *n; int motion; TermCriteria crit; int gs; } ec[]={ {"affine",MOTION_AFFINE,TermCriteria(3,50,0.001),5}, {"translation",MOTION_TRANSLATION,TermCriteria(3,50,0.001),5}, {"euclidean",MOTION_EUCLIDEAN,TermCriteria(3,50,0.001),5}, {"homography",MOTION_HOMOGRAPHY,TermCriteria(3,50,0.001),5}, {"aff20",MOTION_AFFINE,TermCriteria(3,20,1e-7),3} };
        for(auto &o: ec){ Mat w; try { double rho=findTransformECC(a,b,w,o.motion,o.crit,noArray(),o.gs); std::vector<double> t=list(w); t.insert(t.begin(),rho); line(n+"_ecc_"+o.n,t); } catch(const Exception &e){ line(n+"_ecc_"+o.n+"_FAILED",{}); fprintf(stderr,"%s",e.what()); } }
        Mat f; calcOpticalFlowFarneback(a,b,f,0.5,3,15,3,5,1.2,0); line(n+"_fb",list(f));
        Mat g; calcOpticalFlowFarneback(a,b,g,0.6,2,9,2,7,1.5,256); line(n+"_fbg",list(g));
        Mat h; calcOpticalFlowFarneback(a,b,h,0.5,0,5,1,5,1.2,0); line(n+"_fb1",list(h));
    }
    for(int cn: {1,3}){
        Ptr<BackgroundSubtractorMOG2> mog=createBackgroundSubtractorMOG2(), mog2=createBackgroundSubtractorMOG2(5,9,false); Ptr<BackgroundSubtractorKNN> knn=createBackgroundSubtractorKNN(), knn2=createBackgroundSubtractorKNN(3,200,false);
        for(int i=0;i<12;i++){ char nm[64]; snprintf(nm,sizeof nm,"bg%d_%02d.raw",cn,i); Mat m=load(nm,40,48,cn), k;
#define L(tag, expr) expr; snprintf(nm,sizeof nm,"bg%d_" tag "_%02d",cn,i); line(nm,list(k));
            L("mog",mog->apply(m,k)) L("knn",knn->apply(m,k)) L("mog2",mog2->apply(m,k,i>3?0.2:-1)) L("knn2",knn2->apply(m,k,i>3?0.3:-1)) L("mogbg",mog->getBackgroundImage(k)) L("knnbg",knn->getBackgroundImage(k))
        }
    }
    fclose(out); return 0;
}
