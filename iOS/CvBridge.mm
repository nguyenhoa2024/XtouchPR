//  CvBridge.mm — hiện thực host OpenCV cho namespace cv.* (gọi từ iOS/AutoBridge.c).
//
//  TRẠNG THÁI TRUNG THỰC:
//   - Cần `opencv2.xcframework` (tự build bằng platforms/apple/build_xcframework.py, iOS ≥ 15) do
//     CHỦ DỰ ÁN thả vào + khai báo trong project.yml (xem docs/OPENCV-INTEGRATION.md).
//   - Guard `__has_include(<opencv2/opencv.hpp>)`: CÓ OpenCV → bản thật; KHÔNG → stub trả lỗi
//     (cv.* trả nil,err "capability_unavailable"), app vẫn build/chạy bình thường.
//   - Hợp đồng (khớp extern trong AutoBridge.c): trả 0 nếu OK + *out = buffer RGBA8888 (w*h*4) do
//     malloc() (ENGINE tự free()); trả !=0 nếu lỗi (KHÔNG cấp *out). Ảnh vào là RGBA8888 (w*h*4).
//   - CHƯA biên dịch/CHƯA test trên env hiện tại (Linux, không macOS/Xcode/OpenCV). Kiểm thử thiết bị:
//     docs/apple-submission/09-DEVICE-TEST-PLAN.md §3 (so khớp oracle opencv-python).
//
//  LƯU Ý CHỮ KÝ: cv.* của XtouchPR là ADAPTATION thao tác trên ảnh RGBA (Img), KHÔNG tuyên bố trùng
//  khít chữ ký "mat" của bản gốc (chưa đủ bằng chứng). Chữ ký chính thức: docs/OPENCV-INTEGRATION.md.

#include <stdlib.h>
#include <string.h>

#if __has_include(<opencv2/opencv.hpp>)
#define MOC_HAVE_OPENCV 1
#import <opencv2/opencv.hpp>
#include <string>
#include <climits>
#include <cmath>
#include <vector>
#else
#define MOC_HAVE_OPENCV 0
#endif

extern "C" {

// Phiên bản OpenCV đã liên kết ("4.10.0"), hoặc NULL nếu bản build dùng stub (không có OpenCV).
const char *moc_cv_version(void) {
#if MOC_HAVE_OPENCV
    return CV_VERSION;
#else
    return NULL;
#endif
}

#if MOC_HAVE_OPENCV

// Sao Mat CV_8UC4 (RGBA) → buffer malloc(w*h*4). Trả NULL nếu lỗi/kích thước sai.
static unsigned char *moc_cv_dump_rgba(const cv::Mat &m) {
    if (m.empty() || m.dims != 2 || m.type() != CV_8UC4) return nullptr;
    size_t w = (size_t)m.cols, h = (size_t)m.rows;
    unsigned char *out = (unsigned char *)malloc(w * h * 4u);
    if (!out) return nullptr;
    for (size_t y = 0; y < h; y++)
        memcpy(out + y * w * 4u, m.ptr<unsigned char>((int)y), w * 4u);
    return out;
}

// Bọc buffer RGBA (chỉ đọc) thành Mat CV_8UC4 (không sở hữu dữ liệu).
static cv::Mat moc_cv_wrap(const unsigned char *rgba, int w, int h) {
    return cv::Mat(h, w, CV_8UC4, (void *)rgba);
}

int moc_host_cv_cvt_color(const unsigned char *rgba, int w, int h,
                          const char *mode, unsigned char **out) {
    if (!rgba || !out || w <= 0 || h <= 0 || !mode) return 1;
    try {
        cv::Mat src = moc_cv_wrap(rgba, w, h);
        std::string m(mode);
        cv::Mat dst;
        if (m == "rgb2gray" || m == "rgba2gray" || m == "bgr2gray") {
            cv::Mat g; cv::cvtColor(src, g, cv::COLOR_RGBA2GRAY);
            cv::cvtColor(g, dst, cv::COLOR_GRAY2RGBA);
        } else if (m == "gray2rgb" || m == "gray2rgba") {
            dst = src.clone();                 // đầu vào đã lưu xám trong RGBA
        } else if (m == "rgb2bgr" || m == "bgr2rgb") {
            cv::cvtColor(src, dst, cv::COLOR_RGBA2BGRA);
        } else if (m == "rgb2hsv" || m == "rgba2hsv") {
            cv::Mat rgb, hsv; cv::cvtColor(src, rgb, cv::COLOR_RGBA2RGB);
            cv::cvtColor(rgb, hsv, cv::COLOR_RGB2HSV);
            cv::cvtColor(hsv, dst, cv::COLOR_RGB2RGBA);   // đóng gói HSV vào 3 kênh + alpha 255
        } else if (m == "hsv2rgb") {
            cv::Mat hsv3, rgb; cv::cvtColor(src, hsv3, cv::COLOR_RGBA2RGB);
            cv::cvtColor(hsv3, rgb, cv::COLOR_HSV2RGB);
            cv::cvtColor(rgb, dst, cv::COLOR_RGB2RGBA);
        } else {
            return 1;
        }
        unsigned char *o = moc_cv_dump_rgba(dst);
        if (!o) return 1;
        *out = o; return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_threshold(const unsigned char *rgba, int w, int h,
                          double thresh, double maxval, const char *type,
                          unsigned char **out, double *used_thresh) {
    if (!rgba || !out || w <= 0 || h <= 0 || !type) return 1;
    try {
        cv::Mat src = moc_cv_wrap(rgba, w, h), gray;
        cv::cvtColor(src, gray, cv::COLOR_RGBA2GRAY);
        std::string t(type);
        int ttype = cv::THRESH_BINARY;
        if (t == "binary_inv") ttype = cv::THRESH_BINARY_INV;
        else if (t == "trunc") ttype = cv::THRESH_TRUNC;
        else if (t == "tozero") ttype = cv::THRESH_TOZERO;
        else if (t == "tozero_inv") ttype = cv::THRESH_TOZERO_INV;
        else if (t == "otsu") ttype = cv::THRESH_BINARY | cv::THRESH_OTSU;
        else if (t != "binary") return 1;
        if (!std::isfinite(thresh) || !std::isfinite(maxval)) return 1;
        cv::Mat bin; double used = cv::threshold(gray, bin, thresh, maxval, ttype);
        cv::Mat dst; cv::cvtColor(bin, dst, cv::COLOR_GRAY2RGBA);
        unsigned char *o = moc_cv_dump_rgba(dst);
        if (!o) return 1;
        *out = o; if (used_thresh) *used_thresh = used; return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_in_range(const unsigned char *rgba, int w, int h,
                         const unsigned char *lo, const unsigned char *hi,
                         unsigned char **out) {
    if (!rgba || !out || !lo || !hi || w <= 0 || h <= 0) return 1;
    try {
        cv::Mat src = moc_cv_wrap(rgba, w, h), mask, dst;
        cv::inRange(src, cv::Scalar(lo[0], lo[1], lo[2], lo[3]),
                         cv::Scalar(hi[0], hi[1], hi[2], hi[3]), mask); // mask 8UC1
        cv::cvtColor(mask, dst, cv::COLOR_GRAY2RGBA);
        unsigned char *o = moc_cv_dump_rgba(dst);
        if (!o) return 1;
        *out = o; return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_bitwise(const char *op, const unsigned char *a,
                        const unsigned char *b, int w, int h, unsigned char **out) {
    if (!op || !a || !out || w <= 0 || h <= 0) return 1;
    try {
        cv::Mat ma = moc_cv_wrap(a, w, h), dst;
        std::string o(op);
        if (o == "not") {
            cv::bitwise_not(ma, dst);
        } else {
            if (!b) return 1;
            cv::Mat mb = moc_cv_wrap(b, w, h);
            if (o == "and") cv::bitwise_and(ma, mb, dst);
            else if (o == "or") cv::bitwise_or(ma, mb, dst);
            else if (o == "xor") cv::bitwise_xor(ma, mb, dst);
            else return 1;
        }
        unsigned char *oo = moc_cv_dump_rgba(dst);
        if (!oo) return 1;
        *out = oo; return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_morphology(const unsigned char *rgba, int w, int h,
                           const char *op, int ksize, const char *shape,
                           int iterations, unsigned char **out) {
    if (!rgba || !op || !out || w <= 0 || h <= 0 || ksize < 1) return 1;
    try {
        std::string o(op), s(shape ? shape : "rect");
        int mop;
        if (o == "erode") mop = cv::MORPH_ERODE;
        else if (o == "dilate") mop = cv::MORPH_DILATE;
        else if (o == "open") mop = cv::MORPH_OPEN;
        else if (o == "close") mop = cv::MORPH_CLOSE;
        else if (o == "gradient") mop = cv::MORPH_GRADIENT;
        else if (o == "tophat") mop = cv::MORPH_TOPHAT;
        else if (o == "blackhat") mop = cv::MORPH_BLACKHAT;
        else return 1;
        int mshape = cv::MORPH_RECT;
        if (s == "ellipse") mshape = cv::MORPH_ELLIPSE;
        else if (s == "cross") mshape = cv::MORPH_CROSS;
        else if (s != "rect") return 1;
        cv::Mat kernel = cv::getStructuringElement(mshape, cv::Size(ksize, ksize));
        cv::Mat src = moc_cv_wrap(rgba, w, h), dst;
        cv::morphologyEx(src, dst, mop, kernel, cv::Point(-1, -1),
                         iterations < 1 ? 1 : iterations);
        unsigned char *oo = moc_cv_dump_rgba(dst);
        if (!oo) return 1;
        *out = oo; return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_canny(const unsigned char *rgba, int w, int h,
                      double lo, double hi, int aperture, unsigned char **out) {
    if (!rgba || !out || w <= 0 || h <= 0) return 1;
    try {
        if (!std::isfinite(lo) || !std::isfinite(hi)) return 1;
        cv::Mat src = moc_cv_wrap(rgba, w, h), gray, edges, dst;
        cv::cvtColor(src, gray, cv::COLOR_RGBA2GRAY);
        cv::Canny(gray, edges, lo, hi, (aperture == 5 || aperture == 7) ? aperture : 3);
        cv::cvtColor(edges, dst, cv::COLOR_GRAY2RGBA);
        unsigned char *oo = moc_cv_dump_rgba(dst);
        if (!oo) return 1;
        *out = oo; return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_match_template(const unsigned char *img, int iw, int ih,
                               const unsigned char *tpl, int tw, int th,
                               const char *method, double *score, int *x, int *y) {
    if (!img || !tpl || iw <= 0 || ih <= 0 || tw <= 0 || th <= 0 || tw > iw || th > ih) return 1;
    try {
        cv::Mat ig = moc_cv_wrap(img, iw, ih), tg = moc_cv_wrap(tpl, tw, th);
        cv::Mat ig3, tg3;
        cv::cvtColor(ig, ig3, cv::COLOR_RGBA2RGB);
        cv::cvtColor(tg, tg3, cv::COLOR_RGBA2RGB);
        std::string m(method ? method : "ccoeff_normed");
        int mm = cv::TM_CCOEFF_NORMED;
        bool useMin = false;
        if (m == "sqdiff") { mm = cv::TM_SQDIFF; useMin = true; }
        else if (m == "sqdiff_normed") { mm = cv::TM_SQDIFF_NORMED; useMin = true; }
        else if (m == "ccorr") mm = cv::TM_CCORR;
        else if (m == "ccorr_normed") mm = cv::TM_CCORR_NORMED;
        else if (m == "ccoeff") mm = cv::TM_CCOEFF;
        else if (m != "ccoeff_normed") return 1;
        cv::Mat res; cv::matchTemplate(ig3, tg3, res, mm);
        double mn, mx; cv::Point mnl, mxl;
        cv::minMaxLoc(res, &mn, &mx, &mnl, &mxl);
        cv::Point best = useMin ? mnl : mxl;
        if (score) *score = useMin ? mn : mx;
        if (x) *x = best.x;
        if (y) *y = best.y;
        return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_min_max_loc(const unsigned char *rgba, int w, int h,
                            double *minv, int *minx, int *miny,
                            double *maxv, int *maxx, int *maxy) {
    if (!rgba || w <= 0 || h <= 0) return 1;
    try {
        cv::Mat src = moc_cv_wrap(rgba, w, h), gray;
        cv::cvtColor(src, gray, cv::COLOR_RGBA2GRAY);
        double mn, mx; cv::Point mnl, mxl;
        cv::minMaxLoc(gray, &mn, &mx, &mnl, &mxl);
        if (minv) *minv = mn;
        if (maxv) *maxv = mx;
        if (minx) *minx = mnl.x;
        if (miny) *miny = mnl.y;
        if (maxx) *maxx = mxl.x;
        if (maxy) *maxy = mxl.y;
        return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_absdiff(const unsigned char *a, const unsigned char *b,
                        int w, int h, unsigned char **out) {
    if (!a || !b || !out || w <= 0 || h <= 0) return 1;
    try {
        cv::Mat ma = moc_cv_wrap(a, w, h), mb = moc_cv_wrap(b, w, h), dst;
        cv::absdiff(ma, mb, dst);
        unsigned char *o = moc_cv_dump_rgba(dst);
        if (!o) return 1;
        *out = o; return 0;
    } catch (...) { return 1; }
}

int moc_host_cv_find_contours(const unsigned char *rgba, int w, int h,
                              const char *mode, const char *method,
                              int **out, int *out_count) {
    if (!rgba || !out || !out_count || w <= 0 || h <= 0) return 1;
    try {
        cv::Mat src = moc_cv_wrap(rgba, w, h), gray, bin;
        cv::cvtColor(src, gray, cv::COLOR_RGBA2GRAY);
        cv::threshold(gray, bin, 0, 255, cv::THRESH_BINARY);
        std::string md(mode ? mode : "external"), me(method ? method : "simple");
        int rmode = cv::RETR_EXTERNAL;
        if (md == "list") rmode = cv::RETR_LIST;
        else if (md == "tree") rmode = cv::RETR_TREE;
        else if (md == "ccomp") rmode = cv::RETR_CCOMP;
        else if (md != "external") return 1;
        if (me != "none" && me != "simple") return 1;
        int cmethod = (me == "none") ? cv::CHAIN_APPROX_NONE : cv::CHAIN_APPROX_SIMPLE;
        std::vector<std::vector<cv::Point>> contours;
        cv::findContours(bin, contours, rmode, cmethod);
        // Mảng phẳng: [N, len0, x,y..., len1, ...]
        size_t total = 1;
        for (const auto &c : contours) {
            if (total >= INT_MAX || c.size() > (INT_MAX - total - 1) / 2) return 1;
            total += 1 + c.size() * 2;
        }
        int *res = (int *)malloc(total * sizeof(int));
        if (!res) return 1;
        int idx = 0; res[idx++] = (int)contours.size();
        for (auto &c : contours) {
            res[idx++] = (int)c.size();
            for (auto &p : c) { res[idx++] = p.x; res[idx++] = p.y; }
        }
        *out = res; *out_count = idx; return 0;
    } catch (...) { return 1; }
}

#else  // ====== Không có OpenCV: stub trả lỗi (cv.* → nil,"thất bại") ======

int moc_host_cv_cvt_color(const unsigned char *a, int w, int h, const char *m, unsigned char **o) {
    (void)a;(void)w;(void)h;(void)m;(void)o; return 1; }
int moc_host_cv_threshold(const unsigned char *a, int w, int h, double t, double mv, const char *ty, unsigned char **o, double *u) {
    (void)a;(void)w;(void)h;(void)t;(void)mv;(void)ty;(void)o;(void)u; return 1; }
int moc_host_cv_in_range(const unsigned char *a, int w, int h, const unsigned char *lo, const unsigned char *hi, unsigned char **o) {
    (void)a;(void)w;(void)h;(void)lo;(void)hi;(void)o; return 1; }
int moc_host_cv_bitwise(const char *op, const unsigned char *a, const unsigned char *b, int w, int h, unsigned char **o) {
    (void)op;(void)a;(void)b;(void)w;(void)h;(void)o; return 1; }
int moc_host_cv_morphology(const unsigned char *a, int w, int h, const char *op, int k, const char *s, int it, unsigned char **o) {
    (void)a;(void)w;(void)h;(void)op;(void)k;(void)s;(void)it;(void)o; return 1; }
int moc_host_cv_canny(const unsigned char *a, int w, int h, double lo, double hi, int ap, unsigned char **o) {
    (void)a;(void)w;(void)h;(void)lo;(void)hi;(void)ap;(void)o; return 1; }
int moc_host_cv_match_template(const unsigned char *a, int iw, int ih, const unsigned char *t, int tw, int th, const char *m, double *s, int *x, int *y) {
    (void)a;(void)iw;(void)ih;(void)t;(void)tw;(void)th;(void)m;(void)s;(void)x;(void)y; return 1; }
int moc_host_cv_min_max_loc(const unsigned char *a, int w, int h, double *n, int *nx, int *ny, double *mx, int *xx, int *xy) {
    (void)a;(void)w;(void)h;(void)n;(void)nx;(void)ny;(void)mx;(void)xx;(void)xy; return 1; }
int moc_host_cv_absdiff(const unsigned char *a, const unsigned char *b, int w, int h, unsigned char **o) {
    (void)a;(void)b;(void)w;(void)h;(void)o; return 1; }
int moc_host_cv_find_contours(const unsigned char *a, int w, int h, const char *md, const char *me, int **o, int *c) {
    (void)a;(void)w;(void)h;(void)md;(void)me;(void)o;(void)c; return 1; }

#endif

} // extern "C"
