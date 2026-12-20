# FINAL HANDOVER — XtouchPR

**Ngày:** 2026-12-20 · Bàn giao trạng thái sau **FINAL FULL AUDIT & GITHUB BUILD READINESS** (Claude 50% + Codex 50%, review chéo).

> **Viết cho:** chủ dự án XtouchPR. Phân biệt mức độ: **SOURCE-READY** ✅ · **TEST-PASS** ✅ · **BUILD-SUCCESS** ⏸️ CHƯA (cần macOS + DUYỆT BUILD TIPA) · **DEVICE-TEST** ⏸️ CHƯA (=0).

---

## 1. Định danh chính thức
| | |
|---|---|
| App Name / Display | **XtouchPR** |
| Bundle ID | **com.xtouchpr.XXTExplorer** (+`.widget`, `.XtouchPRTests`) |
| Tên sản phẩm | **XtouchPR.tipa** (ad-hoc, sideload) |
| License Server | **https://xtouchpr.purysever.com/** (client path `/api/v1/license`) — LIVE, chạy riêng trên Ubuntu |
| Xcode project/scheme/target | `Moc` / `MocWidget` (tên nội bộ, GIỮ) |
| Repo | `nguyenhoa2024/XtouchPR` (PRIVATE), branch `build/moc-tipa` |

## 2. HEAD các nguồn (2026-12-20, sau đồng bộ cuối)
- **MAIN** `/home/hoanguyen/Documents/XtouchPR/` = **`dcdab2f`**
- **TEST** `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/` = **`dcdab2f`** (MAIN = TEST)
- **GitHub** `origin/build/moc-tipa`: lịch sử app-only riêng (không có license-server); **cây app-side KHỚP byte-for-byte với MAIN** (453/453, trừ 2 file workflow bị token chặn). Đã kiểm bằng clone độc lập + regression 21/21 PASS.

## 3. Tình trạng tổng
| Hạng mục | Trạng thái |
|---|---|
| Source App-side trên GitHub | ✅ **100%** (byte-for-byte = MAIN, trừ 2 workflow bị token chặn) |
| Dependency khai báo & pin & checksum | ✅ **100%** (DEPENDENCY-MATRIX §A0) |
| Test host/tĩnh | ✅ regression 21/21, ASan/UBSan clean, swift-parse 48, YAML 4, license-server 28/28, License API live |
| Lỗi final: phát hiện/fix | 2 / 2 (lstat symlink + "no stubs" doc) |
| Memory/thread safety | ✅ ASan/UBSan clean, 0 force-unwrap iOS, serial queue |
| Secret trên GitHub | ✅ 0 (tree + toàn history) |
| **Xcode build / TIPA** | ⏸️ CHƯA (chờ DUYỆT BUILD TIPA + macOS) |
| **Device test** | ⏸️ 0 |

## 4. Việc chủ dự án cần làm
1. **Cập nhật 2 workflow trên GitHub** (token hiện tại thiếu `workflow` scope): push bằng token có `workflow` scope hoặc sửa trên GitHub web UI. Patch: `/tmp/claude-1000/s/610216542411/scratchpad/workflow-sync.patch`. → BLOCKERS **B1**.
2. **(Tùy chọn) Bật full-CV** trong workflow nếu muốn OpenCV thật (build ~45′). → B2.
3. **Xin & thêm quyền Apple** vào `Entitlements.plist` (Claude KHÔNG sửa): HID (touch/key), App Group widget, chụp màn hình app khác. → B6.
4. **(Khuyến nghị bảo mật)** rotate `ADMIN_PASSWORD` License Server: prefix 6 ký tự từng lọt vào blob lịch sử `1163b6e` (đã scrub ở HEAD; không force-push). Đụng production `.env` + re-seed → cần duyệt.
5. **Khi muốn build:** vào GitHub Actions → Run workflow thủ công (sau B1). Claude/Codex **không** tự chạy, **không** tự build/xuất TIPA cho tới lệnh **DUYỆT BUILD TIPA**.

## 5. GitHub Actions — Manual Only (đã xác minh)
Cả `build-tipa.yml` và `verify-moc.yml` chỉ `workflow_dispatch`: không build khi push/commit/merge/lịch; không tự gọi từ script/API; không tự tạo release/TIPA.

## 6. License Server
Chạy riêng trên Ubuntu (userspace PG 54332 + Node 8600 + Cloudflare tunnel → domain). **KHÔNG** đưa server/database/.env/private key/password/Cloudflare creds lên GitHub. GitHub chỉ có **License Client** (`iOS/Moc.swift` + `LicenseVerifier.swift` + `LicensePolicy.swift`). Client↔Server: tương thích, xử lý lỗi không crash (FINAL-TEST §4).

## 7. Tài liệu liên quan
`GITHUB-BUILD-READINESS.md` · `FINAL-AUDIT-REPORT.md` · `FINAL-TEST-REPORT.md` · `DEPENDENCY-MATRIX.md` · `API-COMPATIBILITY-MATRIX.md` · `NATIVE-LUA-MATRIX.md` · `KNOWN-LIMITATIONS.md` · `BLOCKERS.md` · hồ sơ Apple `docs/apple-final/*` + `docs/apple-submission/*`.

## 8. Nguyên tắc đã giữ
Không tự build/TIPA · không tự chạy Actions · không tự tạo release/artifact · không sửa Entitlements.plist · không force push · không upload secret/license-server · không ảnh hưởng server khác · không báo BUILD SUCCESS khi chưa build · không mock/stub để báo hoàn thành.
