# docs/apple-submission — Hồ sơ kỹ thuật XtouchPR

> **Viết cho:** bộ phận xét duyệt kỹ thuật / Developer Support của Apple (bản EN) và chủ dự án kiểm tra (bản VI).
> **Trạng thái:** DỰ THẢO KỸ THUẬT. Đây KHÔNG phải cam kết Apple sẽ cấp quyền. Mọi mục entitlement riêng tư đều ghi rõ "chưa có xác nhận chính thức của Apple".

## Mục lục
| File | Nội dung |
|---|---|
| `01-APP-OVERVIEW.md` | Tổng quan ứng dụng, mục đích, đối tượng |
| `02-FEATURE-LIST.md` | Toàn bộ tính năng + trạng thái triển khai (I&T/I&U/W/M/PP) |
| `03-ENTITLEMENT-REQUIREMENTS.md` | Danh mục entitlement cần, target, file khai báo |
| `04-ENTITLEMENT-JUSTIFICATION.md` | Lý do từng quyền, dữ liệu truy cập, bảo vệ riêng tư |
| `05-SYSTEM-ARCHITECTURE.md` | Kiến trúc module, engine Lua, host bridge |
| `06-PRIVACY-AND-SECURITY.md` | Mô hình quyền riêng tư & bảo mật |
| `14-LUA-SDK-COMPATIBILITY.md` | Ma trận tương thích API ⇄ bản gốc (tham chiếu) |
| `08-SIGNING-AND-PROVISIONING.md` | Ký & provisioning (ad-hoc/TrollStore vs App Store) |
| `09-DEVICE-TEST-PLAN.md` | Kế hoạch kiểm thử thiết bị sau khi có quyền |
| `10-PLATFORM-LIMITATIONS.md` | Giới hạn nền tảng & hạng mục chưa kiểm thử |
| `11-PERMISSION-FILE-MAP.md` | Bảng file cấu hình quyền + đường dẫn thực tế (chủ dự án chỉnh sau khi Apple cấp) |
| `APPLE-ENTITLEMENT-REQUEST-EN.md` | Thư yêu cầu chính thức (tiếng Anh) để gửi Apple |
| `APPLE-ENTITLEMENT-REQUEST-VI.md` | Bản dịch tiếng Việt để chủ dự án kiểm tra |
| `APPLE-FINAL-SUBMISSION-EN.md` | **Hồ sơ tổng hợp (EN)** — gộp đủ 11 mục để gửi Apple |
| `APPLE-FINAL-SUBMISSION-VI.md` | Bản tiếng Việt của hồ sơ tổng hợp |

## Nguyên tắc trung thực áp dụng cho toàn bộ hồ sơ
1. **Device-tested = 0.** Chưa mục nào được kiểm thử trên iPhone thật trong môi trường build hiện tại (Linux, không macOS/Xcode). Mọi "PASS" là PASS logic trên Linux harness, nêu rõ.
2. **Không khẳng định Apple sẽ cấp quyền.** Với entitlement riêng tư (HID, chụp toàn màn hình, định danh thiết bị, điều khiển app khác), ghi rõ: "entitlement riêng tư, thường KHÔNG cấp cho app App Store thông thường; đường phân phối thay thế (ad-hoc/TrollStore/Enterprise) có thể cần."
3. **Không tự đặt chữ ký API.** Số liệu tương thích đối chiếu bằng chứng tĩnh (`docs/API-EVIDENCE.md`).
4. Hồ sơ này do AI soạn thảo kỹ thuật; **chủ dự án chịu trách nhiệm nội dung gửi Apple**, ký, provisioning, License Server.
