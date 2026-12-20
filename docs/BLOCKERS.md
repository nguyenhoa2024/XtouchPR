# BLOCKERS — XtouchPR

**Ngày:** 2026-12-20 · Cập nhật theo FINAL FULL AUDIT. Phân loại: 🔴 chặn build · 🟡 chặn tính năng/đầy đủ · ⏸️ chặn xác nhận (cần nền tảng) · ✅ đã giải quyết.

---

## 🔴 Blocker chặn build trên GitHub Actions

### B1 — Workflow build trên GitHub là bản CŨ/HỎNG, không push được (token thiếu `workflow` scope)
- **Hiện trạng remote:** `.github/workflows/build-tipa.yml` còn bản cũ: tìm `Moc.app` (project tạo `XtouchPR.app`) → `test -n "$APP"` FAIL; fallback domain `license.example.invalid`; đóng gói `Moc.tipa`; artifact `Moc-tipa`; thiếu ký `.appex`; chỉ check vi+en localization.
- **Hậu quả:** nếu Run workflow → **lỗi, không ra artifact**.
- **Bản sửa đã có** trong MAIN/TEST (XtouchPR.app, domain guard, ký widget, check 3 lproj) nhưng **không push được**: token hiện tại thiếu `workflow` scope (đã thử thực tế, remote từ chối: *"refusing to allow a Personal Access Token to create or update workflow … without `workflow` scope"*). Codex dùng chung token → cũng không được.
- **CẦN CHỦ DỰ ÁN XỬ LÝ QUYỀN GITHUB:** push 2 file bằng token có `workflow` scope (hoặc sửa trực tiếp trên GitHub web UI). Patch: `/tmp/claude-1000/s/610216542411/scratchpad/workflow-sync.patch` (2 file, +45/−16).
  - `.github/workflows/build-tipa.yml`
  - `.github/workflows/verify-moc.yml`
- **Diff chính:** `name: Build Moc .tipa`→`Build XtouchPR .tipa`; bỏ `license.example.invalid`, thêm OFFICIAL_URL guard; `Moc.app/Moc`→`XtouchPR.app/XtouchPR`; `Moc.tipa`→`XtouchPR.tipa`; `Moc-tipa`→`XtouchPR-tipa`; thêm vòng ký ad-hoc `.appex`; check zh-Hans.

---

## 🟡 Blocker chặn đầy đủ tính năng (không chặn ra TIPA)

### B2 — Build mặc định KHÔNG nhúng OpenCV (CV bị stub)
- `build-tipa.yml` dùng `project.yml` mặc định, không build `opencv2.xcframework`, không dùng `project.native.yml`.
- `iOS/CvBridge.mm` guard `__has_include(<opencv2/opencv.hpp>)` → không OpenCV thì **compile stub, link sạch**, app chạy, thao tác CV trả lỗi runtime.
- Muốn full-CV: thêm bước workflow (chạy `scripts/build-opencv-xcframework.sh` + `xcodegen generate --spec project.native.yml` + ký embedded framework). OpenCV build trên CI ~45 phút → nên để tùy chọn qua `workflow_dispatch` input. **Quyết định của chủ dự án.** (File nguồn + script + sha256 đều đã có trên GitHub.)

### B3 — Lua compat shim có stub/bán-tương-thích
- `lfs.chdir` (unsupported sandbox), `posix.openlog/closelog` (no-op), `posix.access` (chỉ tồn tại), `posix.syslog` (bỏ priority), `lpeg.ptree/pcode` (debug-only).
- Không ảnh hưởng 16 namespace API lõi XtouchPR. Đã ghi rõ trong `docs/NATIVE-LUA-MATRIX.md`. Đây là giới hạn tương thích upstream, **không phải lỗi**.

---

## ⏸️ Blocker chặn xác nhận (cần nền tảng, KHÔNG tự làm)

### B4 — Xcode/macOS build CHƯA kiểm
- Không có macOS/Xcode trong môi trường. Chỉ chứng minh được khi Run workflow Manual-Only trên runner `macos-15` (sau khi B1 xử lý) → cần lệnh **DUYỆT BUILD TIPA**.
- Chưa verify: XcodeGen sinh project, SPM resolve, Swift type-check với SDK, link toàn bộ symbol, OpenCV 4.10.0 build với Xcode của runner.

### B5 — Device test = 0
- Chưa chạy trên iPhone thật: HID event delivery, OpenCV thật (CvBridge.mm), Apple crypto backend (minizip mz_crypt_apple), Vision OCR, widget App Group, hiệu lực entitlement.

### B6 — Quyền Apple chờ cấp
- HID (touch/key), chụp màn hình app khác, App Group widget. Chủ dự án xin Apple + thêm vào `Entitlements.plist` (Claude KHÔNG sửa). Không khẳng định Apple sẽ cấp.

---

## ✅ Đã giải quyết (vòng này & trước)
- Branding XtouchPR, bundle ID, domain chính thức (bỏ `license.example.invalid`), no-fallback — đồng bộ source.
- License Server domain LIVE (healthz/check/activate 200/JSON, TLS hợp lệ).
- Bug `lstat/symlinkattributes` theo symlink → đã fix + retest (commit `da8f844`).
- Sai tài liệu "no stubs" → đã đính chính.
- Sự cố prefix mật khẩu admin lọt doc → đã scrub (HEAD remote sạch); còn trong blob lịch sử `1163b6e` (không force-push) → **khuyến nghị chủ dự án rotate ADMIN_PASSWORD** (đụng production .env + re-seed, cần duyệt).
- App-side GitHub đồng bộ 100% với MAIN (byte-for-byte, trừ 2 workflow B1).
- 0 secret/license-server trên GitHub (tree + toàn history).

---

## Tóm tắt một dòng
**Blocker DUY NHẤT chặn build trên Actions = B1 (token thiếu `workflow` scope).** Sau khi chủ dự án push 2 workflow + Run thủ công trên macOS, repo đủ điều kiện build XtouchPR.tipa (stub-CV); full-CV là tùy chọn (B2). Build/device vẫn phải chạy thực tế mới xác nhận (B4/B5).
