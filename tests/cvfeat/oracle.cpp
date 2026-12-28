// oracle <folder> <group>: the cases of <group>.txt (gen.py) with the real OpenCV 3.4.20, printed as cases.lua prints what the engine answers
#include <opencv2/core.hpp>
#include <opencv2/imgproc.hpp>
#include <opencv2/features2d.hpp>
#include <opencv2/xfeatures2d.hpp>
#include <opencv2/calib3d.hpp>
#include <algorithm>
#include <cstdio>
#include <cstring>
#include <fstream>
#include <map>
#include <sstream>
#include <string>
using namespace cv;
static std::string D;
static Mat readpgm(const std::string &n){ FILE *f=fopen((D+n).c_str(),"rb"); int w,h,m; if(!f || fscanf(f,"P5 %d %d %d",&w,&h,&m)!=3) exit(3); fgetc(f); Mat r(h,w,CV_8U); if(fread(r.data,1,(size_t)w*h,f)!=(size_t)w*h) exit(3); fclose(f); return r; }
static Mat readmat(const std::string &n){ FILE *f=fopen((D+n).c_str(),"rb"); int r,c; char k; if(!f || fscanf(f,"%d %d %c",&r,&c,&k)!=3) exit(3); fgetc(f); Mat m(r,c,k=='u'?CV_8U:CV_32F); size_t z=m.total()*m.elemSize(); if(fread(m.data,1,z,f)!=z) exit(3); fclose(f); return m; }
static std::vector<double> numbers(std::string s){ std::replace(s.begin(),s.end(),',',' '); std::istringstream i(s); std::vector<double> v; double d; while(i>>d) v.push_back(d); return v; }
static void feature(const std::string &algo, const std::string &pic, const std::string &mode, std::string opts, const std::string &mask){
  Mat img=readpgm(pic), m, d; std::map<std::string,double> o; std::replace(opts.begin(),opts.end(),',',' '); { std::istringstream i(opts); std::string t; while(i>>t){ size_t e=t.find('='); if(e!=std::string::npos) o[t.substr(0,e)]=atof(t.c_str()+e+1); } }
  auto G=[&](const char *k, double v){ return o.count(k)?o[k]:v; };
  if(mask!="-"){ std::vector<double> q=numbers(mask); m=Mat::zeros(img.size(),CV_8U); m(Rect((int)q[0],(int)q[1],(int)(q[2]-q[0]),(int)(q[3]-q[1])))=255; }
  Ptr<Feature2D> f; std::vector<KeyPoint> k;
  if(algo=="orb") f=ORB::create((int)G("max_features",500),(float)G("scale_factor",1.2),(int)G("levels",8),31,0,2,ORB::HARRIS_SCORE,31,(int)G("fast_threshold",20));
  else if(algo=="brisk") f=BRISK::create((int)G("thresh",30),(int)G("octaves",3),(float)G("pattern_scale",1));
  else if(algo=="akaze") f=AKAZE::create(AKAZE::DESCRIPTOR_MLDB,0,3,(float)G("threshold",0.001f),(int)G("octaves",4),(int)G("octave_layers",4),KAZE::DIFF_PM_G2);
  else if(algo=="sift") f=SIFT::create((int)G("max_features",0),(int)G("octave_layers",3),G("contrast_threshold",0.04),G("edge_threshold",10),G("sigma",1.6));
  else if(algo=="surf") f=xfeatures2d::SURF::create(G("hessian_threshold",100),(int)G("octaves",4),(int)G("octave_layers",3),G("extended",0)!=0,G("upright",0)!=0);
  else { SimpleBlobDetector::Params p; p.minThreshold=(float)G("min_threshold",50); p.maxThreshold=(float)G("max_threshold",220); p.thresholdStep=(float)G("threshold_step",10); p.minDistBetweenBlobs=(float)G("min_distance",10);
    p.filterByColor=G("filter_by_color",1)!=0; p.blobColor=(uchar)G("blob_color",0); p.filterByArea=G("filter_by_area",1)!=0; p.minArea=(float)G("min_area",25); p.maxArea=(float)G("max_area",5000);
    p.filterByCircularity=G("filter_by_circularity",0)!=0; p.minCircularity=(float)G("min_circularity",0.8f); p.filterByInertia=G("filter_by_inertia",1)!=0; p.minInertiaRatio=(float)G("min_inertia_ratio",0.1f);
    p.filterByConvexity=G("filter_by_convexity",1)!=0; p.minConvexity=(float)G("min_convexity",0.95f); f=SimpleBlobDetector::create(p); }
  if(mode=="detect") f->detect(img,k,m);
  else if(mode=="dac") f->detectAndCompute(img,m,k,d);
  else {
    if(mode=="grid"){ int n=0; for(int y=2;y<img.rows;y+=9) for(int x=2;x<img.cols;x+=11){ k.push_back(KeyPoint((float)x+0.25f*(n%4),(float)y+0.5f*(n%2),(float)(5+n%56),(float)(n%360),(float)n,o.count("every0")?0:n%5,n)); n++; } }
    else { f->detect(img,k,m); std::vector<KeyPoint> r; for(size_t i=k.size();i-->0;){ KeyPoint p=k[i]; if(o.count("every3")){ if(i%3==0){ p.size=0; p.angle=5; } if(i%7==0) p.pt.x+=0.37f; } r.push_back(p); } k=r; }
    for(auto &p: k){ if(o.count("cid")) p.class_id=(int)o["cid"]; if(o.count("oct")) p.octave=(int)o["oct"]; if(o.count("ang")) p.angle=(float)o["ang"]; if(o.count("shift")){ p.pt.x+=(float)o["shift"]; p.pt.y-=(float)o["shift"]; } }
    f->compute(img,k,d); }
  printf("%d",(int)k.size()); for(auto &p: k) printf(" %.9g,%.9g,%.9g,%.9g,%.9g,%d,%d",p.pt.x,p.pt.y,p.size,p.angle,p.response,p.octave,p.class_id); printf("\n");
  if(mode!="detect" && d.rows){ printf("%dx%d %s\n",d.cols,d.rows,d.depth()==CV_8U?"uint8":"float32");
    for(int y=0;y<d.rows;y++){ for(int x=0;x<d.cols;x++){ if(d.depth()==CV_8U) printf("%02x",d.at<uchar>(y,x)); else printf("%.9g ",d.at<float>(y,x)); } printf("\n"); } }
}
static void robust(std::istringstream &in){
  std::string kind, method, file; double thr, conf; int iters, refine; in>>kind>>method>>thr>>iters>>conf>>refine>>file; std::ifstream f((D+file).c_str()); std::vector<Point2f> a, b; double x, y, u, v; while(f>>x>>y>>u>>v){ a.push_back(Point2f((float)x,(float)y)); b.push_back(Point2f((float)u,(float)v)); }
  Mat mask, M; int how=method=="lmeds"?LMEDS:method=="rho"?RHO:RANSAC;
  // the command gives nil for fewer pairs than the model needs; the library raises an error
  if((int)a.size()>=(kind=="homography"?4:kind=="affine"?3:2)) M=kind=="homography"?findHomography(a,b,how,thr,mask,iters,conf):kind=="affine"?estimateAffine2D(a,b,mask,how,thr,(size_t)iters,conf,(size_t)refine):estimateAffinePartial2D(a,b,mask,how,thr,(size_t)iters,conf,(size_t)refine);
  if(M.empty()){ printf("nil\n"); return; }
  // The original gives the marks of the refined model for ransac and rho (asked 28 Dec 2026), the library those it had before the refinement; run.sh says whether the engine does so too.
  if(getenv("MOC_CV_LATE_MARKS") && how!=LMEDS && (int)a.size()>(kind=="homography"?4:kind=="affine"?3:2)){ const double *F=M.ptr<double>(); float H[8]; for(int i=0;i<8;i++) H[i]=i<(int)M.total()?(float)F[i]:0;
    for(size_t i=0;i<a.size();i++){ Point2f p=a[i], q=b[i]; float e;
      if(kind=="homography"){ float w=1.f/(H[6]*p.x+H[7]*p.y+1.f), dx=(H[0]*p.x+H[1]*p.y+H[2])*w-q.x, dy=(H[3]*p.x+H[4]*p.y+H[5])*w-q.y; e=dx*dx+dy*dy; }
      else { float dx=H[0]*p.x+H[1]*p.y+H[2]-q.x, dy=H[3]*p.x+H[4]*p.y+H[5]-q.y; e=dx*dx+dy*dy; }
      mask.data[i]=e<=(float)(thr*thr); } }
  for(int i=0;i<(int)M.total();i++) printf("%.17g ",M.at<double>(i/3,i%3)); printf("|"); for(int i=0;i<(int)mask.total();i++) printf("%d",mask.data[i]?1:0); printf("\n");
}
static void match(std::istringstream &in){
  std::string norm, qf, tf; int cross, k; in>>norm>>cross>>k>>qf>>tf; Mat q=readmat(qf), t=readmat(tf); std::vector<std::vector<DMatch> > r;
  if(norm=="kdtree" || norm=="lsh"){ if(norm=="lsh") BFMatcher(NORM_HAMMING).knnMatch(q,t,r,k); else FlannBasedMatcher().knnMatch(q,t,r,k);       // "lsh" of the engine finds the true neighbours, the library's not always
    for(auto &l: r){ std::vector<float> d; for(auto &m: l) d.push_back(m.distance); std::sort(d.begin(),d.end()); for(float v: d) printf("%.9g ",v); printf("\n"); } return; }
  BFMatcher bf(norm=="l1"?NORM_L1:norm=="hamming"?NORM_HAMMING:norm=="hamming2"?NORM_HAMMING2:NORM_L2,cross!=0);
  if(k==0){ std::vector<DMatch> l; bf.match(q,t,l); for(auto &m: l) printf("%d:%d:%.9g ",m.queryIdx+1,m.trainIdx+1,m.distance); printf("\n"); return; }
  bf.knnMatch(q,t,r,k); for(auto &l: r){ for(auto &m: l) printf("%d:%d:%.9g ",m.queryIdx+1,m.trainIdx+1,m.distance); printf("\n"); }
}
// a picture both sides can compute: picture() of cases.lua
static Mat picture(int w, int h, int cn, const std::string &kind, int seed){
  static const char *const N[]={"uint8","int8","uint16","int16","int32","float32","float64"}; int d=0; while(kind!=N[d]) d++; Mat m(h,w,CV_MAKETYPE(d,cn));
  for(int y=0;y<h;y++) for(int x=0;x<w;x++) for(int c=0;c<cn;c++){ long long v=((long long)x*x*31+y*y*17+x*y*7+c*90+seed*13+x*37+y*11)%251; int i=x*cn+c;
    switch(d){ case 0: m.ptr<uchar>(y)[i]=(uchar)(v>125?255-v%7:v); break; case 1: m.ptr<schar>(y)[i]=(schar)(v-125); break; case 2: m.ptr<ushort>(y)[i]=(ushort)(v*261); break; case 3: m.ptr<short>(y)[i]=(short)(v*261-32500); break;
      case 4: m.ptr<int>(y)[i]=(int)(v*8000001-1000000000); break; case 5: m.ptr<float>(y)[i]=(float)(v/8.0-3); break; default: m.ptr<double>(y)[i]=v/8.0-3; } }
  return m;
}
static void show(const Mat &m){ Mat d; if(m.depth()==CV_32S){ d.create(m.size(),CV_MAKETYPE(CV_64F,m.channels())); for(int y=0;y<m.rows;y++) for(int i=0;i<m.cols*m.channels();i++) d.ptr<double>(y)[i]=m.ptr<int>(y)[i]; } /* convertTo goes through float */ else m.convertTo(d,CV_64F); printf("%dx%dx%d",m.cols,m.rows,m.channels()); for(int y=0;y<d.rows;y++) for(int i=0;i<d.cols*d.channels();i++) printf(" %.17g",d.ptr<double>(y)[i]); printf("\n"); }
static void imgproc(std::istringstream &in){
  int w, h, cn, seed; std::string kind, op; in>>w>>h>>cn>>kind>>seed>>op; Mat a=picture(w,h,cn,kind,seed), o;
  if(op=="erode" || op=="dilate" || op=="hit"){ int kw, kh, n; std::string s; in>>kw>>kh>>n>>s; Mat k(kh,kw,CV_8U), k8(kh,kw,CV_8S); for(int i=0;i<kw*kh;i++){ k.data[i]=s[i]=='1'; ((schar*)k8.data)[i]=s[i]=='1'?1:s[i]=='-'?-1:0; }
    if(op=="hit"){ a=a>125; morphologyEx(a,o,MORPH_HITMISS,k8,Point(-1,-1),n); } else if(op=="erode") erode(a,o,k,Point(-1,-1),n); else dilate(a,o,k,Point(-1,-1),n); }
  else if(op=="resize"){ int dw, dh, how; in>>dw>>dh>>how; resize(a,o,Size(dw,dh),0,0,how); }
  else if(op=="exact"){ int dw, dh; in>>dw>>dh; resize(a,o,Size(dw,dh),0,0,INTER_LINEAR_EXACT); }
  else { int n=op=="affine"?6:op=="perspective"?9:0, dw, dh, how, b; double m[9]; for(int i=0;i<n;i++) in>>m[i]; in>>dw>>dh>>how>>b; o=Mat::zeros(dh,dw,a.type()); Scalar v=Scalar::all(7);
    if(n==6) warpAffine(a,o,Mat(2,3,CV_64F,m),Size(dw,dh),how,b,v); else if(n==9) warpPerspective(a,o,Mat(3,3,CV_64F,m),Size(dw,dh),how,b,v);
    else { Mat X(dh,dw,CV_32F), Y(dh,dw,CV_32F); for(int y=0;y<dh;y++) for(int x=0;x<dw;x++){ X.at<float>(y,x)=(float)(x*0.83+y*0.21-2.5); Y.at<float>(y,x)=(float)(y*0.77-x*0.13+1.25); } remap(a,o,X,Y,how,b,v); } }
  show(o);
}
int main(int argc, char **argv){
  if(argc<3) return 2; D=std::string(argv[1])+"/"; setNumThreads(1); std::ifstream f((D+argv[2]+".txt").c_str()); std::string l;
  while(std::getline(f,l)){ std::istringstream in(l); std::string name, what; in>>name>>what; printf("== %s\n",name.c_str());
    try { if(what=="robust") robust(in); else if(what=="img") imgproc(in); else if(what=="match") match(in); else { std::string pic, mode, o, m; in>>pic>>mode>>o>>m; feature(what,pic,mode,o,m); } }
    catch(const cv::Exception &e){ std::string w=e.what(); size_t p=w.find("/modules/"); while(!w.empty() && w[w.size()-1]=='\n') w.erase(w.size()-1); printf("ERR %s\n",p==std::string::npos?w.c_str():w.substr(p).c_str()); } }
  return 0;
}
