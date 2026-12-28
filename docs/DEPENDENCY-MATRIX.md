# Dependency Matrix — XtouchPR

> 2026-12-19 · Hợp nhất phụ thuộc native + Lua + resource. Trạng thái: I&T=impl+test-logic-Linux, I&U=impl+chưa device, W=chờ entitlement, PP=platform/private, EV?=thiếu bằng chứng, M=thiếu-khả-thi. **device-tested=0.**

## A0. Pin phiên bản & checksum (cập nhật 2026-12-20 — build reproducibility)
| Dependency | Phiên bản cố định | Cơ chế pin | Nguồn official | Checksum |
|---|---|---|---|---|
| ZIPFoundation | commit `e7048f0569f0ba37df26f8357f560b9d25e9a284` | `project.yml` `packages.ZIPFoundation.revision` | github.com/weichsel/ZIPFoundation | pin bằng revision (không cần Package.resolved) |
| OpenCV | `4.10.0` | `scripts/opencv.sha256` + script | codeload.github.com/opencv/opencv tag 4.10.0 | **SHA-256 `b2171af5…6eb9`** verify trước giải nén |
| minizip-ng | `4.0.7` | vendored `third_party/minizip-ng/` | — (trong repo) | — |
| web-streams-polyfill | `4.5.1` (MIT) | vendored `third_party/web-streams-polyfill/` (`ponyfill.js` nguyên tệp, nhúng vào `Lua/compat/jsnode_embed.c` bằng `tests/compat_embed.sh`) | registry.npmjs.org `web-streams-polyfill-4.5.1.tgz` | SHA-1 tarball `30db3e05432082c26427af6697c9545a841ca75f`; SHA-256 của tệp trong `README.provenance.md` |
| PaddleOCR (từ điển) | `PP-OCRv5` (Apache-2.0) | vendored `third_party/paddleocr/ppocrv5_dict.txt` nguyên tệp, nhúng vào `Lua/compat/image_ppdict_embed.c` bằng `tests/compat_embed.sh` | github.com/PaddlePaddle/PaddleOCR `ppocr/utils/dict/` | SHA-256 `d1979e9f…af1b` (`third_party/paddleocr/README.provenance.md`) |
| quirc | `1.2` (ISC) | vendored `third_party/quirc/` (chỉ `lib/`; biên dịch qua `Lua/compat/image_cv_qr.h`, không thêm vào `project.yml`) | github.com/dlbeer/quirc tag v1.2 | SHA-256 tarball `73c12ea3…64c5` (`third_party/quirc/README.provenance.md`) |
| Brotli | `1.2.0` (MIT) | vendored `third_party/brotli/` (chỉ `c/common`, `c/dec`, `c/enc`, `c/include`; biên dịch qua `Lua/compat/brotli_dec.c`, `brotli_enc1.c`, `brotli_enc2.c`, `brotli_enc3.c`, không thêm vào `project.yml`) | github.com/google/brotli tag v1.2.0 | SHA-256 tarball `816c96e8…dfec` (`third_party/brotli/README.provenance.md`) |
| libwebp | `1.3.2` (BSD-3-Clause) | vendored `third_party/libwebp/` (bộ mã hoá, giải mã, dsp, utils, sharpyuv; biên dịch qua `Lua/compat/webp_1.c` tới `webp_5.c`, không thêm vào `project.yml`); dùng cho `cv.imgcodecs` | github.com/webmproject/libwebp tag v1.3.2 | SHA-256 tarball `2a499607…09b4` (`third_party/libwebp/README.provenance.md`) |
| OpenCV features2d (bản chuyển sang C) | `3.4.20` (BSD-3-Clause) | `Lua/compat/image_cv_feat2.c`, `image_cv_orb.h`, `image_cv_orb_tab.h` (không tệp gốc nào được biên dịch; giấy phép ở `third_party/opencv-features2d/`) | github.com/opencv/opencv tag 3.4.20 | SHA-256 tarball `b9eda448…80cd` (`third_party/opencv-features2d/README.provenance.md`) |
| ncnn | `20260526` (BSD-3-Clause) | vendored `third_party/ncnn/` (phần `src/` mà bản dựng CPU arm64 đọc; target `MocNcnn` trong `project.yml`) | github.com/Tencent/ncnn tag 20260526 | SHA-256 tarball `da1ade82…bc04` (`third_party/ncnn/README.provenance.md`) |
| OpenCV `video` (chuyển sang C) | `3.4.20` (BSD-3) | không lưu mã OpenCV; `Lua/compat/image_cv_video.c` viết lại thuật toán của `modules/video` (và phần `imgproc`/`core` nó gọi); giấy phép + danh sách tệp gốc ở `third_party/opencv-video/` | github.com/opencv/opencv tag 3.4.20 | SHA-256 tarball `b9eda448…80cd` (`third_party/opencv-video/README.provenance.md`) |
| OpenCV 3.4 (một phần; ghi công chung trong mục OpenCV của app) | `3.4.20` (BSD-3-Clause) | `third_party/opencv/` chỉ có bảng từ điển ArUco (`aruco_dictionaries.h`, sinh từ opencv_contrib) + giấy phép; mã LSD, grabCut, cascade, aruco viết lại bằng C theo nguồn OpenCV trong `Lua/compat/image_cv_obj.c` (không thêm vào `project.yml`) | github.com/opencv/opencv và opencv_contrib tag 3.4.20 | SHA-256 tarball `b9eda448…80cd` (opencv), `b0bb3fa7…d5dc` (contrib) (`third_party/opencv/README.provenance.md`) |
| OpenCV features2d (bản chuyển sang C) | `3.4.20` (BSD-3-Clause) | `Lua/compat/image_cv_feat2.c`, `image_cv_orb.h`, `image_cv_orb_tab.h`, `image_cv_brisk.h`, `image_cv_brisk_tab.h` (không tệp gốc nào được biên dịch; giấy phép ở `third_party/opencv-features2d/`) | github.com/opencv/opencv tag 3.4.20 | SHA-256 tarball `b9eda448…80cd` (`third_party/opencv-features2d/README.provenance.md`) |
| OpenCV features2d (bản chuyển sang C) | `3.4.20` (BSD-3-Clause) | `Lua/compat/image_cv_feat2.c`, `image_cv_orb.h`, `image_cv_orb_tab.h`, `image_cv_sift.h`, `image_cv_sift_tab.h` (không tệp gốc nào được biên dịch; giấy phép ở `third_party/opencv-features2d/`) | github.com/opencv/opencv tag 3.4.20 | SHA-256 tarball `b9eda448…80cd` (`third_party/opencv-features2d/README.provenance.md`) |
| OpenCV features2d (bản chuyển sang C) | `3.4.20` (BSD-3-Clause) | `Lua/compat/image_cv_feat2.c`, `image_cv_orb.h`, `image_cv_orb_tab.h`, `image_cv_akaze.h`, `image_cv_akaze_tab.h` (không tệp gốc nào được biên dịch; giấy phép ở `third_party/opencv-features2d/`) | github.com/opencv/opencv tag 3.4.20 | SHA-256 tarball `b9eda448…80cd` (`third_party/opencv-features2d/README.provenance.md`) |
| OpenCV 3.4 (một phần; ghi công chung trong mục OpenCV của app) | `3.4.20` (BSD-3-Clause) | `third_party/opencv/` chỉ có bảng từ điển ArUco (`aruco_dictionaries.h`, sinh từ opencv_contrib), bảng 3781 hệ số dò người của HOG (`hog_people_detector.h`, sinh từ `hog.cpp`) + giấy phép; mã LSD, grabCut, cascade (cả kiểu cũ `haar.cpp`), HOG, aruco viết lại bằng C theo nguồn OpenCV trong `Lua/compat/image_cv_obj.c` (không thêm vào `project.yml`) | github.com/opencv/opencv và opencv_contrib tag 3.4.20 | SHA-256 tarball `b9eda448…80cd` (opencv), `b0bb3fa7…d5dc` (contrib) (`third_party/opencv/README.provenance.md`) |
| OpenCV contrib `xfeatures2d` — SURF (chuyển sang C) | `3.4.20` (BSD-3-Clause) | không lưu mã OpenCV; `Lua/compat/image_cv_surf.h` viết lại `modules/xfeatures2d/src/surf.cpp`; hai giấy phép ở `third_party/opencv-xfeatures2d/`. **LƯU Ý BẰNG SÁNG CHẾ cho chủ dự án:** phương pháp SURF nằm trong US 8,165,401 B2; giấy phép BSD chỉ cho quyền dùng mã, không cho quyền với bằng sáng chế (OpenCV vì vậy để nó trong nhóm `nonfree`). Google Patents ngày 2026-12-26: bằng Mỹ còn hiệu lực, dự kiến hết hạn 2029-04-13; bằng châu Âu EP 1850270 B1 đã hết hạn (không phải kết luận pháp lý). Chủ dự án quyết định đưa vào ngày 2026-12-26 và tự xử lý phần bằng sáng chế; cách gỡ ra ghi trong tệp nguồn gốc | github.com/opencv/opencv_contrib tag 3.4.20 | SHA-256 tarball `b0bb3fa7…d5dc` (`third_party/opencv-xfeatures2d/README.provenance.md`) |
| Lua | `5.4.7` | vendored `Lua/` | — | — |
| LPeg | `1.1.0` | vendored `Lua/lpeg/` | — | — |
| LPegLabel | `1.6.1` | vendored `Lua/lpeglabel/` (ký hiệu `lpl_*`) | — | — |
| Apple SDK (Vision/CryptoKit/Security/NaturalLanguage/WidgetKit/zlib/libc++) | theo Xcode runner `macos-15` | system | Apple | — |
| XcodeGen / ldid | (chưa pin — `brew install`) | 🟡 reproducibility nit | Homebrew | — |

> **Verify thực tế (2026-12-20):** ASan+UBSan sạch trên engine C (auto/stress/integchain/stability); ZIP AES minizip-ng test THẬT PASS; không dependency không khai báo; không path local trong build input. Xem `docs/GITHUB-BUILD-READINESS.md`.

## A. Phụ thuộc đã chủ động nhúng / viết (hợp lệ, cần cho phạm vi)
| Dependency | Nguồn | Dùng cho | Khai báo build | Trạng thái | Giấy phép |
|---|---|---|---|---|---|
| Lua 5.4 | nguồn mở, biên dịch vào target | runtime engine | `project.yml` (source trong iOS/) | I&T | MIT |
| OpenCV (opencv2.xcframework) | build từ nguồn `scripts/build-opencv-xcframework.sh` | `cv.*` | `project.native.yml` (overlay) | source I&T / build pending macOS | Apache-2/BSD |
| ZIPFoundation | SwiftPM/nguồn | `zip.*` host | `project.yml` link | source I&T / build pending | MIT |
| Apple Vision | framework hệ thống | OCR (`screen.ocr`) | linked | I&U | Apple |
| CryptoKit / Security | framework hệ thống | TLS/PBKDF WebControl | linked | I&U | Apple |
| Combine | framework hệ thống | `XXTouchClient` ObservableObject | linked (fix import) | I&U | Apple |
| libc++ (C++14) | toolchain | CvBridge.mm | `project.yml` build settings | cấu hình | — |

## B. Phụ thuộc bản gốc KHÔNG dùng lại (lý do)
| Dependency gốc | Lý do không dùng | Phương án |
|---|---|---|
| libxxtouch.so | bản quyền + là binary gốc | tự viết native 107 API |
| libXUI.dylib | bản quyền + overlay cần tweak | SwiftUI + dialog.* |
| openssl.so | nặng, trùng năng lực hệ thống | CryptoKit/Security |
| ev.so (libev) | async kiểu Unix | GCD/DispatchQueue |
| tess_ocr.so + tessdata (7.6M) | nặng, trùng Vision | Apple Vision OCR |
| lpeg/lpeglabel.so | đã nhúng: LPeg 1.1.0 (`Lua/lpeg/`) + LPegLabel 1.6.1 (`Lua/lpeglabel/`) | — |
| alien.lua (FFI) | vượt sandbox | TỪ CHỐI |
| socket/ssl/websocket/mqtt/copas/cURL (Lua) | hạ tầng remote-control (RCE) | TỪ CHỐI / WebControl cục bộ |

## C. Phụ thuộc phụ thuộc QUYỀN APPLE (W/PP) — chủ dự án xử lý
| Năng lực | Entitlement/điều kiện | Trạng thái |
|---|---|---|
| HID touch injection | private entitlement (HID) | W — chờ Apple; `APPLE-ENTITLEMENTS-REQUIRED.md` |
| Screen capture (`screen.*`) | ReplayKit/entitlement | W/PP — device-untested |
| Overlay HUD (toast/pose) | window/entitlement | W |
| Tweak/inject (1feaks, redirect) | — | PP — không khả thi App Store, không nhân bản |
| License guard | — | TỪ CHỐI |

## Số lượng
- Dependency hợp lệ đã nhúng/viết: **7** (A)
- Dependency gốc loại bỏ có lý do: **9 nhóm** (B)
- Dependency phụ thuộc quyền Apple/PP/từ chối: **5** (C)
- Dependency "thiếu khả thi" (M): **0** — không có thư viện hợp lệ, trong phạm vi, mà app còn thiếu.
