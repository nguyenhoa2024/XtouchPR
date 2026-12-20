# KNOWN-LIMITATIONS — XtouchPR

> Ngày 2026-12-19. Danh sách giới hạn trung thực. Phân biệt: giới hạn **quyền** (chờ cấp) · **nền tảng/môi
> trường** (Linux/iOS version) · **chất lượng** (nên sửa, không chặn) · **phạm vi** (chủ đích không làm).

## 1. Giới hạn do QUYỀN (WAITING AUTHORIZATION)
| # | Giới hạn | Ảnh hưởng | Khi nào gỡ |
|---|---|---|---|
| 1 | touch.* / key.* cần entitlement HID (private) | chạm/phím chưa bơm được | cài qua TrollStore |
| 2 | Chụp **toàn màn hình app khác** (no-sandbox/framebuffer) đã HOÃN (từng crash P0) | screen.snapshot chỉ phủ nội dung app chính | khôi phục entitlement an toàn + TrollStore |
| 3 | App Group chưa bật | widget hiển thị "chưa cấu hình"; không đồng bộ MocStatus | chủ dự án bật ở app+widget |
| 4 | Chạy nền (BGTask) phụ thuộc hệ thống cấp runtime | lịch nền chưa chắc chạy đúng giờ | test thiết bị |

## 2. Giới hạn NỀN TẢNG / MÔI TRƯỜNG
| # | Giới hạn | Chi tiết |
|---|---|---|
| 5 | **Không build/test iOS trên Linux** | cần macOS+Xcode+ldid; ở đây chỉ C regression + swift parse |
| 6 | **0 kiểm thử thiết bị thật** | mọi hành vi iOS runtime chưa xác minh |
| 7 | **iOS 15 chưa hỗ trợ** | deployment 16.0; dùng NavigationStack/.scrollContentBackground (iOS16) ở 4 file. Hạ 15.0 phải bọc guard (BUILD-READINESS §4) |
| 8 | Chưa đo leak/CPU/RAM bằng Instruments | chỉ rà soát tĩnh |

## 3. Giới hạn CHẤT LƯỢNG (nên sửa, không chặn build)
| # | Giới hạn | Ghi chú |
|---|---|---|
| 9 | ~~3 privacy string còn tên cũ "Mộc"~~ | ✅ **ĐÃ SỬA 2026-12-19** → "XtouchPR" (project.yml) |
| 10 | Chưa có **AppIcon/asset catalog** | build được nhưng icon trống |
| 11 | Tên tệp xuất TIPA | ✅ local workflow + package.sh xuất `XtouchPR.tipa` (XtouchPR.app). GitHub remote workflow còn tên `Moc` cũ → chủ dự án cập nhật (token không có scope workflow). |
| 12 | `CFBundleDisplayName` widget = "XtouchPR" (trùng app) | cân nhắc tên riêng |
| 13 | Cảnh báo pedantic `-Wsign-conversion/-Wconversion` ở AutoBridge.c (px/find_image/md5) | trong nhánh đã bounds-check; **không bug**; chuẩn `-Werror` dự án vẫn sạch |
| 14 | Web Control **chưa có TLS** (HTTP LAN) | mật khẩu PBKDF2+token, nhưng kênh chưa mã hóa; chứng chỉ do chủ dự án cấp sau |

## 4. Giới hạn PHẠM VI (chủ đích KHÔNG làm — hợp pháp)
| # | Không làm | Lý do |
|---|---|---|
| 15 | Không tái tạo helper tiêm tiến trình (opainject/fastPathSign/XXTUIService…) | lõi đặc quyền jailbreak, ngoài phạm vi |
| 16 | Không bẻ/ bỏ qua license; không Frida/dịch ngược binary bên thứ ba | ranh giới đạo đức dự án |
| 17 | Không mở io/debug/package/loadlib/thread Lua | sandbox an toàn (xem LUA-STDLIB-ANALYSIS.md) — **không phải UNSUPPORTED của iOS**, mà là lựa chọn |
| 18 | Không tự phục vụ HTTP API 32-route như gốc | Moc đóng vai client điều khiển, không server automation |

## 5. KHÔNG phải giới hạn (đã xác minh hoạt động ở mức logic)
json, utils (crypto/encoding), file (POSIX), color, image(+methods), string, screen tìm màu/ảnh, nút Dừng, trần
RAM — **có bằng chứng regression PASS** (TEST-REPORT.md). Đây là phần lõi chạy được ngay, không phụ thuộc quyền.

## 6. Cập nhật FINAL FULL AUDIT (2026-12-20)
| # | Giới hạn | Ghi chú |
|---|---|---|
| 19 | Lua compat shim có stub/bán-tương-thích | `lfs.chdir`, `posix.openlog/closelog`, `posix.access`, `posix.syslog`, `lpeg.ptree/pcode` — upstream compat, không ảnh hưởng 16 API lõi. Xem `NATIVE-LUA-MATRIX.md` |
| 20 | Build GitHub mặc định stub OpenCV | `__has_include` guard → không OpenCV thì CV trả lỗi runtime (app vẫn build/chạy). Full-CV cần wiring workflow (BLOCKERS B2) |
| 21 | Workflow build trên GitHub là bản cũ | token thiếu `workflow` scope → chủ dự án phải push (BLOCKERS B1) |
| 22 | `thread.*` là coroutine hợp tác | không phải OS thread độc lập; script kỳ vọng thread thật sẽ khác |
| 23 | `cv.put_text` fallback im lặng | trả ảnh gốc nếu render fail (caller không phân biệt được qua kiểu trả về) |
| 24 | Device-test = 0, Xcode build chưa chạy | cần macOS + thiết bị thật + quyền Apple (BLOCKERS B4/B5/B6) |

**Đã verify an toàn bộ nhớ (mới):** ASan + UBSan sạch trên engine C (auto/stress/integchain/stability); 0 `try!`/`as!` trong iOS Swift; license lỗi không crash.
