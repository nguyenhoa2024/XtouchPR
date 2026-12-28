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
  Mat mask, M; int how=method=="lmeds"?LMEDS:RANSAC;
  // the command gives nil for fewer pairs than the model needs; the library raises an error
  if((int)a.size()>=(kind=="homography"?4:kind=="affine"?3:2)) M=kind=="homography"?findHomography(a,b,how,thr,mask,iters,conf):kind=="affine"?estimateAffine2D(a,b,mask,how,thr,(size_t)iters,conf,(size_t)refine):estimateAffinePartial2D(a,b,mask,how,thr,(size_t)iters,conf,(size_t)refine);
  if(M.empty()){ printf("nil\n"); return; }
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
int main(int argc, char **argv){
  if(argc<3) return 2; D=std::string(argv[1])+"/"; setNumThreads(1); std::ifstream f((D+argv[2]+".txt").c_str()); std::string l;
  while(std::getline(f,l)){ std::istringstream in(l); std::string name, what; in>>name>>what; printf("== %s\n",name.c_str());
    try { if(what=="robust") robust(in); else if(what=="match") match(in); else { std::string pic, mode, o, m; in>>pic>>mode>>o>>m; feature(what,pic,mode,o,m); } }
    catch(const cv::Exception &e){ std::string w=e.what(); size_t p=w.find("/modules/"); while(!w.empty() && w[w.size()-1]=='\n') w.erase(w.size()-1); printf("ERR %s\n",p==std::string::npos?w.c_str():w.substr(p).c_str()); } }
  return 0;
}
