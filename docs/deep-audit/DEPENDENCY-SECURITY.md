# Dependency Security — XtouchPR (2026-12-20)

> Chính sách + hồ sơ bảo mật cho mọi thư viện bên thứ ba. Chủ dự án cho phép hai AI tự
> tải/tích hợp thư viện mã nguồn mở **nếu đáp ứng toàn bộ checklist** dưới đây (không cần hỏi duyệt từng cái).

## Checklist bắt buộc cho MỖI dependency
1. **Nguồn upstream chính thức** (trang tác giả / repo gốc), không mirror lạ.
2. **Giấy phép tương thích** phát hành App Store (MIT/BSD/Apache-2.0/zlib…); giữ bản quyền + notice.
3. **Phiên bản cố định** (pin): ghi version + **SHA-256** + (lý tưởng) xác minh nguồn thứ 2.
4. **Quét bảo mật**: không `system/popen/exec*/fork/socket/dlopen/fopen/getenv`; `#include` chỉ chuẩn C + Lua.
5. **Không vượt sandbox iOS**: thuần tính toán/bộ nhớ; không I/O ẩn, không tiến trình khác.
6. **Không mã độc**: đọc toàn bộ nguồn trước khi đưa vào build (không nhúng binary dựng sẵn).
7. **Có test** trên Linux (regression + ASan/UBSan) trước khi coi là tích hợp.
8. **Review chéo** Claude × Codex.

## Hồ sơ dependency hiện tại

### LPeg 1.1.0 — ✅ đạt toàn bộ checklist
| Mục | Giá trị |
|---|---|
| Nguồn | https://www.inf.puc-rio.br/~roberto/lpeg/lpeg-1.1.0.tar.gz (Roberto Ierusalimschy, PUC-Rio) |
| SHA-256 | `4b155d67d2246c1ffa7ad7bc466c1ea899bbc40fef0257cc9c03cecbaed4352a` |
| Nguồn thứ 2 | luarocks `lpeg-1.1.0-1.src.rock` → tarball bên trong **khớp 100% SHA-256** |
| Giấy phép | MIT (Lua.org, PUC-Rio) — `Lua/lpeg/LICENSE` |
| Pin | Nguồn vendored trong repo (`Lua/lpeg/`), không SPM/động |
| Quét | Không I/O/mạng/exec; includes: lua.h/lauxlib.h/ctype.h/limits.h/string.h/stdio.h |
| Sandbox | Máy khớp mẫu thuần trên chuỗi in-memory → không chạm sandbox |
| Test | `tests/lpeg.c` (nhóm 3i) — pattern/capture/grammar/UTF-8/re/stress; ASan/UBSan sạch |
| Review chéo | Claude tích hợp · Codex review (re_embed `sizeof` length đúng, preload đúng chỗ) |
| Tích hợp | biên dịch tĩnh; `require('lpeg')`/`require('re')` qua `package.preload` (require sandbox, không nạp đĩa) |

### ZIPFoundation 0.9.21 — ✅ pin
| Mục | Giá trị |
|---|---|
| Nguồn | https://github.com/weichsel/ZIPFoundation.git |
| Pin | revision `e7048f0569f0ba37df26f8357f560b9d25e9a284` (tag 0.9.21) trong `project.yml` packages |
| Giấy phép | MIT |
| Dùng | ZIP archive/extract native (host `iOS/ZipHost.swift`); zip-slip đã chặn + test |
| Lưu ý bảo mật | Chỉ thao tác file trong sandbox app; tên entry lọc NUL + traversal |

### OpenCV (xcframework) — overlay native (M-host)
| Mục | Giá trị |
|---|---|
| Dùng | `project.native.yml` overlay (`Frameworks/opencv2.xcframework`) cho cv.* nâng cao host-routed |
| Trạng thái | Chủ dự án DUYỆT nhúng; build xcframework cần macOS (`scripts/build-opencv-xcframework.sh`) |
| Giấy phép | Apache-2.0 (OpenCV 4.x) |
| Lưu ý | Phần cv.* C THUẦN (resize/warp/erode/dilate/hough…) KHÔNG cần OpenCV; chỉ morphology_ex/canny/match_template host dùng |

## Đánh giá chưa thêm (cân nhắc, CHƯA tích hợp)
- **lpeglabel/relabel**: mở rộng LPeg (labeled failures). KHÔNG thêm: trùng ký hiệu `luaopen_lpeg`-họ với LPeg (xung đột link), và `re` đã phủ phần lớn nhu cầu PEG. Thêm sau nếu có nhu cầu thực + tách ký hiệu.
- socket/ssl/curl/http.lua: **từ chối** (iOS cấm raw socket / RCE) — xem FUNCTIONAL-GAPS.
