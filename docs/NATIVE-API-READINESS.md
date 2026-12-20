# NATIVE-API-READINESS — XtouchPR (trạng thái sẵn sàng theo module)

> ⚠️ **ĐÍNH CHÍNH MẪU SỐ (2026-12-19):** Con số **269 là SAI** (không phải số API, không phải số tệp — tệp `.lua` thật = 141). Mọi tỷ lệ parity dựa trên 269 trong tài liệu này **đã bị vô hiệu**. Mẫu số chuẩn = **107 API native có bằng chứng call-site (16 namespace)**; XtouchPR phủ **86/107 ≈ 80%** theo tên (≈93,5% nếu trừ 15 hàm loại-trừ-có-chủ-đích PP). Xem **`docs/PARITY-AUDIT.md`** (bản chuẩn). Không tuyên bố 100%. device-tested=0.

> Ngày 2026-12-19. Từ vựng trạng thái (mục IX chỉ thị):
> **READY** (đã test môi trường mục tiêu = iOS thật) · **SOURCE READY** (impl thật, chưa test iOS) ·
> **BUILD READY** (đã xác minh compile/link) · **WAITING AUTHORIZATION** · **IMPLEMENTATION MISSING** ·
> **BUILD ERROR** · **RUNTIME ERROR** · **UNSUPPORTED**. Không đánh đồng SOURCE READY/WAITING với READY.

## 1. Bảng trạng thái module
| Module | Impl | Compile/link | Test | Trạng thái |
|---|---|---|---|---|
| Native C Engine (`moc_auto_run`) | thật | ✅ C compile + `-Werror`; iOS link chưa | ✅ regression PASS | **SOURCE READY + BUILD READY (C)** |
| Lua Engine 5.4.7 | thật (28 .c) | ✅ C compile | ✅ chạy trong regression | **SOURCE READY + BUILD READY (C)** |
| AutomationHost (`Automation.swift`) | thật | 🟡 parse OK | marshaling (stub) | **SOURCE READY** |
| Host Hooks (@_cdecl) | thật | 🟡 parse OK | marshaling | **SOURCE READY** (hành vi thiết bị chưa test) |
| Scheduler | thật | 🟡 parse OK | logic (đường code); Codex 0 finding | **SOURCE READY** |
| BackgroundScheduler (BGTask) | thật | 🟡 parse OK | Codex 0 finding sau 6 vòng | **SOURCE READY + WAITING** (UIBackgroundModes runtime) |
| WebControlServer (NWListener) | thật | 🟡 parse OK | epoch/lock logic rà soát | **SOURCE READY** |
| OCR Engine (Vision host) | thật | 🟡 parse OK | marshaling (stub) | **SOURCE READY** |
| Image Engine (pixel C) | thật | ✅ C | ✅ test | **SOURCE READY + BUILD READY (C)** |
| Color Engine | thật | ✅ C | ✅ test | **SOURCE READY + BUILD READY (C)** |
| HTTP Module (URLSession) | thật | 🟡 parse OK | marshaling | **SOURCE READY** (cần Local Network runtime) |
| Device / App / Dialog / Clipboard | thật | 🟡 parse OK | marshaling | **SOURCE READY** (API công khai) |
| File / JSON Module | thật | ✅ C | ✅ test | **SOURCE READY + BUILD READY (C)** |
| License Client (`XXTouchClient`/`LicensePolicy`) | thật | 🟡 parse OK | — | **SOURCE READY** |
| MocShared (App Group) | thật | 🟡 parse OK | — | **SOURCE READY + WAITING** (App Group entitlement) |
| MocWidget (WidgetKit) | thật | 🟡 parse OK | — | **SOURCE READY + WAITING** (App Group) |
| touch.* / key.* (HID) | thật | 🟡 parse OK | marshaling | **WAITING AUTHORIZATION** (entitlement HID) |
| screen chụp toàn màn hình app khác | source giữ | — | — | **WAITING AUTHORIZATION** (no-sandbox/framebuffer, HOÃN) |

## 2. Đếm theo tiêu chí bàn giao (mục XII) — ĐO THEO MẪU SỐ GỐC ≥269
> ⚠️ ĐÍNH CHÍNH: báo cáo trước ghi "100% implementation / 0 MISSING" là **SAI** (lấy phạm vi riêng XtouchPR làm
> mẫu số). Đo theo danh sách bản gốc (sàn ≥269) — xem **API-PARITY-MATRIX.md**:

| Câu hỏi | Trả lời (mẫu số gốc ≥269) |
|---|---|
| XtouchPR có bao nhiêu API? | 86 C-native + 17 PRELUDE = 103 (số của XtouchPR — **KHÔNG dùng làm mẫu số**) |
| Phủ bao nhiêu / ≥269 gốc? | **79 có đối ứng ≈ 29% (sàn)** |
| Đã test logic (Linux) I&T? | **34** |
| Có impl, chưa test thiết bị I&U? | **36** |
| Chờ quyền W? | **9** (touch/key HID + chụp toàn m.hình) + App Group (widget), nền BGTask |
| MISSING khả thi? | **~160** — **KHÔNG phải 0** (file line-ops, screen phụ, sys version, dialog/http/image biến thể, plist, thread/timer…) |
| Platform/Private (chờ xác minh tài liệu)? | **~30** (toggle thiết bị, định danh, mem_read/write app khác) — chưa kết luận Apple từ chối |
| API đã test iPhone thật (READY)? | **0** |
| Source sẵn sàng build? | Engine C: BUILD READY. Swift: parse OK, **cần macOS xác nhận link** |
| Lỗi compile/link còn lại? | Engine C: **0** (bằng chứng). Swift: chưa link được trên Linux → **không tuyên bố sạch** |

## 3. Không có BUILD ERROR / RUNTIME ERROR nào được biết (trong phạm vi test được)
- BUILD ERROR: 0 ở engine C (có bằng chứng). Swift chưa link → **chưa kết luận**.
- RUNTIME ERROR: 0 trong regression; iOS runtime chưa chạy → **chưa kết luận**.
- **Còn ~160 API MISSING khả thi** → sẽ bổ sung theo vòng Implement→Test→Commit→Codex (API-PARITY-MATRIX §4).
