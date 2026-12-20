# XtouchPR — xác nhận độc lập điều kiện 5–7

Codex · codex/groupB · nền 6326658 + thay đổi local · 2026-12-19

## 5. Cấu hình và quyền

Các số dòng tính sau vá. OK xác nhận khai báo tĩnh. Ba tên sản phẩm mặc định suy từ target, chưa lấy build settings từ Xcode.

| Hạng mục | Giá trị thực tế | File:dòng | Trạng thái |
|---|---|---|---|
| HID dispatch | com.apple.private.hid.client.event-dispatch = true, private, chưa chắc Apple cấp | Entitlements.plist:18-19 | CHỜ-CHỦ-DỰ-ÁN |
| HID service | com.apple.private.hid.client.service-protected = true, private, chưa chắc Apple cấp | Entitlements.plist:20-21 | CHỜ-CHỦ-DỰ-ÁN |
| Đối chiếu | Khớp E1 và mục 1. Tổng 2 private, 0 public, 0 thuộc nhóm cần duyệt riêng. Các key trong comment không có hiệu lực | Entitlements.plist:8-22, docs/apple-submission/03-ENTITLEMENT-REQUIREMENTS.md:8-12, APPLE-ENTITLEMENTS-REQUIRED.md:9-13 | OK |
| Moc | com.xtouchpr.XXTExplorer · PRODUCT_NAME XtouchPR · iOS 15.0 · CODE_SIGN_ENTITLEMENTS Entitlements.plist | project.yml:11-14,45-56 | OK |
| MocWidget | com.xtouchpr.XXTExplorer.widget · MocWidget mặc định · iOS 15.0 · không đặt CODE_SIGN_ENTITLEMENTS | project.yml:62-82 | OK |
| XtouchPRTests | com.xtouchpr.XXTExplorer.XtouchPRTests · XtouchPRTests mặc định · iOS 15.0 · không đặt CODE_SIGN_ENTITLEMENTS | project.yml:83-95 | OK |
| XtouchPRUITests | com.xtouchpr.XXTExplorer.XtouchPRUITests · XtouchPRUITests mặc định · iOS 15.0 · không đặt CODE_SIGN_ENTITLEMENTS | project.yml:96-107 | OK |
| App Group | group.com.xtouchpr.XXTExplorer trong Shared, thiếu com.apple.security.application-groups cho cả app và widget. Cần đăng ký và cấu hình hai profile | Shared/MocShared.swift:8-17, project.yml:58-61,82, APPLE-ENTITLEMENTS-REQUIRED.md:13,33 | CHỜ-CHỦ-DỰ-ÁN |
| Info sinh ra | Generated/Info.plist có NSCameraUsageDescription (đèn pin), NSPhotoLibraryAddUsageDescription (lưu), NSPhotoLibraryUsageDescription (đọc), NSLocalNetworkUsageDescription (LAN). Widget khai com.apple.widgetkit-extension | project.yml:24-36,71-76 | OK |
| Nền | UIBackgroundModes fetch, processing. BGTaskSchedulerPermittedIdentifiers com.xtouchpr.XXTExplorer.refresh | project.yml:37-39 | OK |
| Overlay | include project.yml, chỉ thêm framework cho Moc, embed và link bật, codeSign false | project.native.yml:1-8 | OK |
| Ký Apple | Xcode Automatic Release từ spec gốc, TEAM_ID và MOC_URL. codesign chỉ verify, kiểm profile app, tạo IPA. Không strip HID, không kiểm riêng profile widget. Chủ dự án xử lý chứng chỉ, quyền phù hợp profile và phân phối | package.sh:4-17,27-33, docs/apple-submission/08-SIGNING-AND-PROVISIONING.md:14-18,27-28, APPLE-ENTITLEMENTS-REQUIRED.md:29-34 | CHỜ-CHỦ-DỰ-ÁN |
| ldid | Workflow riêng cho app và extension, chưa chạy, chưa có bằng chứng HID hoạt động | .github/workflows/build-tipa.yml:63-80, docs/apple-submission/08-SIGNING-AND-PROVISIONING.md:8-11,16 | CHỜ-CHỦ-DỰ-ÁN |

## 6. Pipeline macOS

| Hạng mục | Sẵn sàng? | Lệnh kiểm | Kết quả | Chờ gì |
|---|---|---|---|---|
| scripts/native-build.sh:4-53 | Tĩnh OK | bash -n scripts/native-build.sh và đọc luồng | PASS. XcodeGen base → resolve SwiftPM → dựng OpenCV nếu thiếu → XcodeGen overlay → Debug iphoneos XtouchPR.app tắt ký → kiểm ID, privacy, asset, icon, 3 locale, linkage, UUID. Không có bước TIPA | macOS XcodeGen và Xcode |
| scripts/build-opencv-xcframework.sh:7-34 | Tĩnh OK | bash -n scripts/build-opencv-xcframework.sh | PASS. Mặc định 4.10.0 dynamic core/imgproc/imgcodecs, iOS 15.0, iphoneos arm64 và simulator arm64,x86_64, kiểm header và lipo | macOS CMake Xcode |
| Dependency | Khai báo OK | python3 /tmp/check56.py | PASS PyYAML. ZIPFoundation e7048f0569f0ba37df26f8357f560b9d25e9a284 tại project.yml:5-8,21-23 và Frameworks/opencv2.xcframework tại project.native.yml:1-8 | Resolve, generate và link trên Mac |
| ZIP | Stub OK | swiftc -parse và swiftc -typecheck iOS/ZipHost.swift | PASS, 7/7 đối chiếu tham số | Biên dịch với ZIPFoundation |
| CV | Stub OK | g++ -std=c++14 -x c++ -fsyntax-only iOS/CvBridge.mm | PASS, 10/10 khớp cả hai nhánh, extern C dòng 30-306 | ObjC++ với OpenCV thật |
| NativeTests | Cấu hình OK | swiftc -parse và PyYAML | PASS project.yml:83-123, Debug gồm unit host XtouchPR.app/XtouchPR và UI target Moc. native-build.sh chỉ build Moc | xcodebuild test scheme NativeTests trên simulator, sau đó thiết bị |
| Ký và resource | Chưa xác nhận sản phẩm | bash -n package.sh và python3 /tmp/check56.py | PASS cú pháp, plistlib đọc Entitlements.plist và Resources/{,Widget/}PrivacyInfo.xcprivacy (3 và 1 nhóm API) | macOS và chủ dự án |

Lệnh parse chung đã chạy thành công

```bash
swiftc -parse iOS/ZipHost.swift tests/native/XtouchPRTests.swift tests/native/XtouchPRUITests.swift
```

## Bằng chứng đối chiếu ABI

Python tạm dùng yaml.safe_load, plistlib.load, so thứ tự kiểu C sau khi bỏ comment và tên tham số ở hai nhánh CV, kiểm hai bộ khai báo Swift giống nhau. Đối chiếu Swift với C thủ công theo thứ tự bên dưới. Tất cả trả int (Swift Int32). Trên arm64 long tương ứng Int, size_t dùng Int cùng độ rộng nhưng khác dấu ở C, chỉ tương thích giá trị không âm trong miền Int. Dấu ? cho phép null.

~~~
AutoBridge.c 163 moc_host_zip_open(const char *path, int flags, void **out_handle)
  ZipHost.swift 47 161 _ path: UnsafePointer<CChar>?, _ flags: Int32, _ out: UnsafeMutablePointer<UnsafeMutableRawPointer?>?
AutoBridge.c 164 moc_host_zip_count(void *h, int *out_count)
  ZipHost.swift 69 164 _ h: UnsafeMutableRawPointer?, _ out: UnsafeMutablePointer<Int32>?
AutoBridge.c 165 moc_host_zip_entry_name(void *h, int idx /*0-based*/, char *out, size_t cap)
  ZipHost.swift 79 166 _ h: UnsafeMutableRawPointer?, _ idx: Int32, _ out: UnsafeMutablePointer<CChar>?, _ cap: Int
AutoBridge.c 166 moc_host_zip_entry_size(void *h, int idx, long *out_size)
  ZipHost.swift 95 169 _ h: UnsafeMutableRawPointer?, _ idx: Int32, _ out: UnsafeMutablePointer<Int>?
AutoBridge.c 168 moc_host_zip_read(void *h, int idx, unsigned char **out, size_t *outlen)
  ZipHost.swift 106 172 _ h: UnsafeMutableRawPointer?, _ idx: Int32, _ out: UnsafeMutablePointer<UnsafeMutablePointer<UInt8>?>?, _ outlen: UnsafeMutablePointer<Int>?
AutoBridge.c 169 moc_host_zip_add(void *h, const char *name, const unsigned char *data, size_t len)
  ZipHost.swift 130 176 _ h: UnsafeMutableRawPointer?, _ name: UnsafePointer<CChar>?, _ data: UnsafePointer<UInt8>?, _ len: Int
AutoBridge.c 171 moc_host_zip_close(void *h, int discard)
  ZipHost.swift 151 179 _ h: UnsafeMutableRawPointer?, _ discard: Int32
~~~
~~~
AutoBridge.c 125 moc_host_cv_cvt_color(const unsigned char *rgba, int w, int h, const char *mode, unsigned char **out)
  CvBridge.mm 50 283 khớp
AutoBridge.c 127 moc_host_cv_threshold(const unsigned char *rgba, int w, int h, double thresh, double maxval, const char *type, unsigned char **out, double *used_thresh)
  CvBridge.mm 81 285 khớp
AutoBridge.c 130 moc_host_cv_in_range(const unsigned char *rgba, int w, int h, const unsigned char *lo /*[4]*/, const unsigned char *hi /*[4]*/, unsigned char **out)
  CvBridge.mm 105 287 khớp
AutoBridge.c 133 moc_host_cv_bitwise(const char *op, const unsigned char *a, const unsigned char *b /*NULL nếu "not"*/, int w, int h, unsigned char **out)
  CvBridge.mm 120 289 khớp
AutoBridge.c 136 moc_host_cv_morphology(const unsigned char *rgba, int w, int h, const char *op, int ksize, const char *shape, int iterations, unsigned char **out)
  CvBridge.mm 142 291 khớp
AutoBridge.c 139 moc_host_cv_canny(const unsigned char *rgba, int w, int h, double lo, double hi, int aperture, unsigned char **out)
  CvBridge.mm 171 293 khớp
AutoBridge.c 141 moc_host_cv_match_template(const unsigned char *img, int iw, int ih, const unsigned char *tpl, int tw, int th, const char *method, double *score, int *x, int *y)
  CvBridge.mm 186 295 khớp
AutoBridge.c 144 moc_host_cv_min_max_loc(const unsigned char *rgba, int w, int h, double *minv, int *minx, int *miny, double *maxv, int *maxx, int *maxy)
  CvBridge.mm 215 297 khớp
AutoBridge.c 147 moc_host_cv_absdiff(const unsigned char *a, const unsigned char *b, int w, int h, unsigned char **out)
  CvBridge.mm 234 299 khớp
AutoBridge.c 151 moc_host_cv_find_contours(const unsigned char *rgba, int w, int h, const char *mode, const char *method, int **out, int *out_count)
  CvBridge.mm 246 301 khớp
~~~

## 7. Ký xác nhận

Đã vá scripts/native-build.sh:17-20 để dựng lại khi binary device thiếu hoặc rỗng dù header và plist còn. Đã sửa APPLE-ENTITLEMENTS-REQUIRED.md về strip HID và tình trạng runtime, tài liệu 03 về tên app, App Group, LAN, camera, Photos và tài liệu 08 về hai đường ký, bằng chứng HID và phiên bản Lua theo Lua/lua.h. bash -n sau vá và git diff --check PASS.

**Codex ký xác nhận review độc lập điều kiện 5 và 6 trên Linux. Cổng cuối chưa đạt.** Parse Swift không chứng minh compile native. Chưa chạy Xcode, ký, đóng gói, XCTest hoặc kiểm thử thiết bị (device = 0). Không commit, push, sửa engine C, Entitlements.plist hay License Server.
