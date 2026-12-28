// The oracle: the real OpenCV 3.4.20 on the pictures of the tests, printed as the Lua side prints.
#include <opencv2/core.hpp>
#include <opencv2/imgproc.hpp>
#include <opencv2/objdetect.hpp>
#include <opencv2/aruco.hpp>
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <string>
#include <vector>
#include <fstream>
#include <algorithm>
using namespace cv;
static Mat readpnm(const std::string &p){ std::ifstream f(p, std::ios::binary); std::string magic; int w, h, mx; f >> magic >> w >> h >> mx; f.get(); Mat m(h, w, magic == "P6" ? CV_8UC3 : CV_8UC1); f.read((char*)m.data, (std::streamsize)(m.total() * m.elemSize())); return m; }
int main(int argc, char **argv){
    std::string mode = argv[1];
    static const char *DN[] = {"4x4_50","4x4_100","4x4_250","4x4_1000","5x5_50","5x5_100","5x5_250","5x5_1000","6x6_50","6x6_100","6x6_250","6x6_1000","7x7_50","7x7_100","7x7_250","7x7_1000","aruco_original","apriltag_16h5","apriltag_25h9","apriltag_36h10","apriltag_36h11"};
    if(mode == "argen"){ RNG r(12345); FILE *list = fopen((std::string(argv[2]) + "/ar.txt").c_str(), "w");
        for(int i = 0; i < 120; i++){ int d = r.uniform(0, 21); if(d == 18 || d == 19) d = 0; Ptr<aruco::Dictionary> dict = aruco::getPredefinedDictionary(d);
            int W = r.uniform(60, 400), H = r.uniform(60, 400); Mat img(H, W, CV_8UC1, Scalar(r.uniform(120, 256))); int n = r.uniform(1, 4);
            for(int k = 0; k < n; k++){ int side = r.uniform(16, std::min(W, H)); Mat mk; aruco::drawMarker(dict, r.uniform(0, dict->bytesList.rows), side, mk, 1);
                if(i % 5 == 4){ int e = r.uniform(0, 3); for(int q = 0; q < e; q++){ int cell = side / (dict->markerSize + 2); int cx = r.uniform(1, dict->markerSize + 1), cy = r.uniform(1, dict->markerSize + 1); Mat c = mk(Rect(cx * cell, cy * cell, cell, cell)); c = 255 - c; } }
                int pad = r.uniform(0, 12); Mat padded(side + 2 * pad, side + 2 * pad, CV_8UC1, Scalar(r.uniform(160, 256))); mk.copyTo(padded(Rect(pad, pad, side, side)));
                if(i % 3 == 0){ int x = r.uniform(0, std::max(1, W - padded.cols)), y = r.uniform(0, std::max(1, H - padded.rows)); Rect roi = Rect(x, y, padded.cols, padded.rows) & Rect(0, 0, W, H); padded(Rect(0, 0, roi.width, roi.height)).copyTo(img(roi)); }
                else { Point2f s[4] = {Point2f(0, 0), Point2f((float)padded.cols, 0), Point2f((float)padded.cols, (float)padded.rows), Point2f(0, (float)padded.rows)}, t[4]; double a = r.uniform(0., 6.28), sc = r.uniform(0.5, 1.3); Point2f c((float)r.uniform(W / 4, 3 * W / 4), (float)r.uniform(H / 4, 3 * H / 4));
                    for(int q = 0; q < 4; q++){ Point2f v = s[q] - Point2f(padded.cols / 2.f, padded.rows / 2.f); t[q] = c + Point2f((float)(sc * (v.x * cos(a) - v.y * sin(a))), (float)(sc * (v.x * sin(a) + v.y * cos(a)))) + (i % 3 == 2 ? Point2f((float)r.uniform(-8., 8.), (float)r.uniform(-8., 8.)) : Point2f(0, 0)); }
                    Mat warped, m = getPerspectiveTransform(s, t), cover; warpPerspective(padded, warped, m, img.size(), i % 2 ? INTER_LINEAR : INTER_NEAREST); warpPerspective(Mat(padded.size(), CV_8UC1, Scalar(255)), cover, m, img.size(), INTER_NEAREST); warped.copyTo(img, cover); } }
            if(i % 4 == 1){ Mat noise(img.size(), CV_8UC1); r.fill(noise, RNG::UNIFORM, 0, 30); img = img - noise; } if(i % 7 == 3) GaussianBlur(img, img, Size(3, 3), 0);
            if(i % 11 == 5) img = 255 - img;
            char name[64]; snprintf(name, sizeof name, "ar%03d", i); std::ofstream f(std::string(argv[2]) + "/" + name + ".pgm", std::ios::binary); f << "P5\n" << W << " " << H << "\n255\n"; f.write((char*)img.data, W * H); fprintf(list, "%s %s\n", name, DN[i % 6 == 5 ? r.uniform(0, 18) : d]); }
        fclose(list); return 0; }
    if(mode == "ar"){ std::ifstream f(std::string(argv[2]) + "/ar.txt"); std::string name, dn;
        while(f >> name >> dn){ int d = 0; for(int k = 0; k < 21; k++) if(dn == DN[k]) d = k; Mat img = readpnm(std::string(argv[2]) + "/" + name + ".pgm"); std::vector<std::vector<Point2f> > corners, rej; std::vector<int> ids;
            aruco::detectMarkers(img, aruco::getPredefinedDictionary(d), corners, ids, aruco::DetectorParameters::create(), rej);
            printf("%s %s %d %d\n", name.c_str(), dn.c_str(), (int)ids.size(), (int)rej.size());
            for(size_t k = 0; k < ids.size(); k++){ printf("id %d", ids[k]); for(int q = 0; q < 4; q++) printf(" %.9g,%.9g", corners[k][q].x, corners[k][q].y); printf("\n"); }
            for(size_t k = 0; k < rej.size(); k++){ printf("rej"); for(int q = 0; q < 4; q++) printf(" %.9g,%.9g", rej[k][q].x, rej[k][q].y); printf("\n"); } }
        return 0; }
    if(mode == "cc"){ // cc <cascade dir list file> : lines "cascade.xml image.pgm"
        std::ifstream f(argv[2]); std::string cx, im, last; CascadeClassifier cc;
        while(f >> cx >> im){ if(cx != last){ last = cx; bool ok = false; try { ok = cc.load(cx); } catch(Exception &e){ if(getenv("CCWHY")) printf("%s", e.what()); } if(!ok){ printf("%s noload\n", cx.c_str()); last = ""; continue; } } setUseOptimized(!cc.isOldFormatCascade());       // an old cascade: the plain C++ loops, as on arm64, not the SSE ones
            Mat img = readpnm(im); std::vector<Rect> r; try { cc.detectMultiScale(img, r); } catch(Exception &e){ if(getenv("CCWHY")) printf("%s", e.what()); printf("%s noload\n", cx.c_str()); continue; }
            std::sort(r.begin(), r.end(), [](const Rect &a, const Rect &b){ return a.y != b.y ? a.y < b.y : a.x != b.x ? a.x < b.x : a.width < b.width; });
            printf("%s %s %d:", cx.substr(cx.rfind('/') + 1).c_str(), im.substr(im.rfind('/') + 1).c_str(), (int)r.size()); for(auto &q : r) printf(" %d,%d,%d,%d", q.x, q.y, q.width, q.height); printf("\n"); }
        return 0; }
    if(mode == "hoggen"){ std::string d = std::string(argv[2]) + "/"; RNG r(777);      // model files for the hog test
        { HOGDescriptor h; h.setSVMDetector(HOGDescriptor::getDefaultPeopleDetector()); h.save(d + "hog_d.yml"); h.save(d + "hog_d.xml"); h.save(d + "hog_d.json");
          std::vector<float> v = HOGDescriptor::getDefaultPeopleDetector(); v[3780] += 1.5f; h.setSVMDetector(v); h.save(d + "hog_easy.yml"); HOGDescriptor n; n.save(d + "hog_none.yml"); }
        { HOGDescriptor h(Size(45, 60), Size(15, 15), Size(5, 5), Size(5, 5), 7, 1, 3.3, 0, 0.25, false, 5, true); std::vector<float> v(h.getDescriptorSize() + 1); for(auto &x : v) x = r.uniform(-0.1f, 0.1f); v.back() = 0.2f; h.setSVMDetector(v); h.save(d + "hog_odd.yml"); }
        { HOGDescriptor h(Size(32, 64), Size(16, 16), Size(8, 8), Size(8, 8), 9); std::vector<float> v(h.getDescriptorSize()); for(auto &x : v) x = r.uniform(-0.05f, 0.08f); h.setSVMDetector(v); h.save(d + "hog_half.xml"); }
        { HOGDescriptor h(Size(48, 96), Size(16, 16), Size(8, 8), Size(8, 8), 9, 1, -1, 0, 0.2, true, 3); h.setSVMDetector(HOGDescriptor::getDaimlerPeopleDetector()); h.save(d + "hog_daimler.yml"); }
        return 0; }
    if(mode == "hogerr"){ for(int i = 2; i < argc; i++){ HOGDescriptor h; std::string a = argv[i]; try { bool ok = h.load(a); printf("%s %s %d %d %d %d %d %d %d %d %d %d %d %d %.9g %.9g %d\n", a.substr(a.rfind('/') + 1).c_str(), ok ? "ok" : "false", h.winSize.width, h.winSize.height, h.blockSize.width, h.blockSize.height, h.blockStride.width, h.blockStride.height, h.cellSize.width, h.cellSize.height, h.nbins, h.nlevels, (int)h.gammaCorrection, (int)h.signedGradient, h.winSigma, h.L2HysThreshold, (int)h.svmDetector.size()); } catch(Exception &e){ std::string w = e.what(); size_t q = w.find("/modules/"); printf("%s error %s", a.substr(a.rfind('/') + 1).c_str(), q == std::string::npos ? w.c_str() : w.substr(q).c_str()); } } return 0; }
    if(mode == "hog" || mode == "hogo"){ HOGDescriptor h; std::vector<float> d; h.compute(Mat::zeros(128, 64, CV_8UC1), d); }     // the first object of a process sets the limit of the vector loop for all: the same one in every part
    if(mode == "hogo"){ // hogo <list file>: lines "picture model|- hit_threshold stride_x stride_y scale group_threshold"
        std::ifstream f(argv[2]); std::string im, mo; double hit, sc, gr; int sx, sy;
        while(f >> im >> mo >> hit >> sx >> sy >> sc >> gr){ Mat img = readpnm(im); HOGDescriptor h; if(mo == "-") h.setSVMDetector(HOGDescriptor::getDefaultPeopleDetector()); else h.load(mo);
            std::vector<Rect> r; std::vector<double> w; h.detectMultiScale(img, r, w, hit, Size(sx, sy), Size(), sc, gr);
            printf("%s %s %.17g %d %d %.17g %.17g detect %d:", im.substr(im.rfind('/') + 1).c_str(), mo.substr(mo.rfind('/') + 1).c_str(), hit, sx, sy, sc, gr, (int)r.size()); for(size_t k = 0; k < r.size(); k++) printf(" %d,%d,%d,%d,%.17g", r[k].x, r[k].y, r[k].width, r[k].height, w[k]); printf("\n"); }
        return 0; }
    if(mode == "hog"){ // hog <list file>: lines "picture model|-"
        std::ifstream f(argv[2]); std::string im, mo; bool dump = getenv("HOGDUMP") != NULL;
        while(f >> im >> mo){ Mat img = readpnm(im); HOGDescriptor h; if(mo == "-") h.setSVMDetector(HOGDescriptor::getDefaultPeopleDetector()); else h.load(mo);
            std::string name = im.substr(im.rfind('/') + 1) + " " + mo.substr(mo.rfind('/') + 1);
            if(img.cols < h.winSize.width || img.rows < h.winSize.height){ printf("%s small\n", name.c_str()); continue; }
            std::vector<float> d; h.compute(img, d); unsigned long long hash = 1469598103934665603ULL; for(float x : d){ unsigned u; memcpy(&u, &x, 4); hash = (hash ^ u) * 1099511628211ULL; }
            printf("%s compute %d %016llx", name.c_str(), (int)d.size(), hash); for(size_t k = 0; k < d.size(); k += dump ? 1 : d.size() / 7 + 1) printf(" %.9g", d[k]); printf("\n");
            std::vector<Rect> r; std::vector<double> w; h.detectMultiScale(img, r, w);
            printf("%s detect %d:", name.c_str(), (int)r.size()); for(size_t k = 0; k < r.size(); k++) printf(" %d,%d,%d,%d,%.17g", r[k].x, r[k].y, r[k].width, r[k].height, w[k]); printf("\n"); }
        return 0; }
    if(mode == "gc"){ std::ifstream f(std::string(argv[2]) + "/gc.txt"); std::string name; int x, y, w, h, n;
        while(f >> name >> x >> y >> w >> h >> n){ Mat img = readpnm(std::string(argv[2]) + "/" + name + ".ppm"), mask, bm, fm;
            for(int pass = 0; pass < 2; pass++){
                try { if(pass == 0) grabCut(img, mask, Rect(x, y, w, h), bm, fm, n, GC_INIT_WITH_RECT); else { for(int i = 0; i < (int)mask.total(); i++) if(i % 7 == 0) mask.data[i] = (uchar)((i / 7) % 4); bm = Mat(); fm = Mat(); grabCut(img, mask, Rect(), bm, fm, n, GC_INIT_WITH_MASK); } }
                catch(Exception &e){ printf("%s error %s\n", name.c_str(), e.what()); break; }
                int c[4] = {0, 0, 0, 0}; unsigned long sum = 0; for(int i = 0; i < (int)mask.total(); i++){ c[mask.data[i]]++; sum = sum * 31 + mask.data[i]; sum %= 1000000007UL; }
                printf("%s %d %d %d %d %lu\n", name.c_str(), c[0], c[1], c[2], c[3], sum);
                for(int k = 0; k < 65; k++) printf("%.9g ", bm.at<double>(k)); printf("\n"); for(int k = 0; k < 65; k++) printf("%.9g ", fm.at<double>(k)); printf("\n"); } }
        return 0; }
    for(int i = 2; i < argc; i++){
        if(mode == "lsd"){ Mat m = readpnm(argv[i]); std::vector<Vec4f> lines; try { createLineSegmentDetector()->detect(m, lines); } catch(Exception &e){ printf("%s error\n", argv[i]); continue; }
            printf("%s %d\n", argv[i], (int)lines.size()); for(auto &l : lines) printf("%.9g %.9g %.9g %.9g\n", l[0], l[1], l[2], l[3]); }
    }
    return 0;
}
