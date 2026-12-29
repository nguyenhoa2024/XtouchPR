# GITHUB BUILD READINESS — XtouchPR

**Ngày:** 2026-12-20 · Repo `nguyenhoa2024/XtouchPR` (PRIVATE) · branch `build/moc-tipa` · remote HEAD `cb017fa`
**Mục tiêu:** GitHub có đủ source để build XtouchPR trên GitHub Actions (macOS/Xcode), độc lập với máy Ubuntu.
**Phối hợp:** Claude + Codex rà soát chéo (cả hai đều trên Linux).

> ⚠️ **KHÔNG có macOS/Xcode trong môi trường kiểm tra.** Mọi kết luận dưới đây là **phân tích tĩnh** + regression Lua/C trên Linux. **KHÔNG kết luận Xcode build thành công.** Build Xcode thật chỉ chứng minh được khi chạy workflow Manual-Only trên runner macOS (cần lệnh **DUYỆT BUILD TIPA**).

---

## 1. Kết luận nhanh

| Hạng mục | Kết quả |
|---|---|
| **Source App-side trên GitHub** | **100%** present (byte-identical với MAIN; 43 Swift + 4 C + 2 H + 1 ObjC++ + Lua/LPeg + minizip-ng + Shared + MocWidget + Resources + 3 lproj + Entitlements + project.yml + project.native.yml) |
| **Dependency khai báo & pin** | **100%** (vendored hoặc pinned-official hoặc system SDK; xem §3) |
| **Pipeline build trên GitHub chạy được ngay?** | ❌ **CHƯA** — `build-tipa.yml` trên GitHub là **bản CŨ & HỎNG** (xem §5, BLOCKER #1) |
| **Xcode build thực tế** | ⏸️ **CHƯA KIỂM** (không có macOS; chỉ chạy được qua workflow Manual-Only) |

**Tóm lại:** GitHub đã có **đủ source + dependency** để build. Nhưng **workflow build trên GitHub đang là bản cũ bị hỏng** và **không push được bằng token hiện tại** (thiếu `workflow` scope) → đây là blocker thật duy nhất chặn việc build trên Actions.

---

## 2. Source đầy đủ bao nhiêu %

**100% source App-side** cần để compile/link có mặt trên GitHub (đối chiếu blob-SHA: remote app-side = MAIN app-side, **447/447 khớp byte-for-byte**, chỉ lệch 2 file workflow).

| Thành phần | Trên GitHub | Ghi chú |
|---|---|---|
| iOS Swift (43) | ✅ | gồm License Client `iOS/Moc.swift` (kết nối domain /api/v1/license) |
| Native C (4) + headers (2) | ✅ | `AutoBridge.c`, `ZipBackend.c`, … + `Bridge.h` |
| ObjC++ (1) `iOS/CvBridge.mm` | ✅ | cầu OpenCV (có guard `__has_include`) |
| Lua 5.4 core + LPeg 1.1.0 | ✅ | `Lua/` + `Lua/lpeg/*.c` (biên dịch tĩnh) |
| ZIP backend minizip-ng 4.0.7 | ✅ | `third_party/minizip-ng/` (AES-256, nền CommonCrypto) |
| Shared / MocWidget (extension) | ✅ | widget WidgetKit |
| Resources: Assets.xcassets, PrivacyInfo.xcprivacy (app+widget) | ✅ | |
| i18n: vi/en/zh-Hans `.lproj` | ✅ | |
| project.yml, project.native.yml, Entitlements.plist | ✅ | Info.plist sinh bởi XcodeGen (Generated/, không cần track) |
| build scripts: package.sh, native-build.sh, build-opencv-xcframework.sh, opencv.sha256 | ✅ | |

**Thiếu source để compile/link: KHÔNG.** (Codex xác nhận độc lập — xem §9.)

---

## 3. Dependency đầy đủ bao nhiêu % — ma trận

**100% dependency được khai báo và cố định** (vendored / pinned-official-fetch / system SDK). Không có dep không khai báo.

| Dependency | Trạng thái | Phiên bản / Pin | Quy trình chuẩn bị |
|---|---|---|---|
| **ZIPFoundation** | SPM, pinned | **revision `e7048f05…`** (commit chính xác) | xcodebuild tự resolve khi build (không cần Package.resolved vì đã pin commit) |
| **OpenCV** | build từ nguồn, pinned | **4.10.0** + sha256 `b2171af5…` | `scripts/build-opencv-xcframework.sh` tải official `codeload.github.com/opencv/opencv tag 4.10.0`, verify sha256, dựng `Frameworks/opencv2.xcframework` |
| **minizip-ng** | vendored | 4.0.7 (zlib license) | có sẵn trong repo `third_party/minizip-ng/` |
| **Lua 5.4** | vendored | 5.4 | `Lua/` |
| **LPeg** | vendored | 1.1.0 | `Lua/lpeg/*.c` |
| **Crypto** | system SDK | — | CryptoKit + Security (Apple) + CommonCrypto (minizip `mz_crypt_apple.c`) |
| **OCR** | system SDK | — | Vision.framework (Apple) |
| **NaturalLanguage** | system SDK | — | Apple |

Pin chính thức, nguồn hợp lệ, quy trình rõ ràng. **Không có dependency chỉ tồn tại trên Ubuntu.** Đường dẫn của máy dev chỉ xuất hiện trong `scripts/workspace/*` (công cụ dev MAIN/TEST, **không phải input build**, workflow không gọi).

---

## 4. Frameworks / XCFrameworks

| Framework | Nguồn | Có trên GitHub? |
|---|---|---|
| opencv2.xcframework | dựng từ OpenCV 4.10.0 qua script (pinned) | Script + pin có ✅; **xcframework KHÔNG commit** (dựng khi build — đúng chuẩn) |
| ZIPFoundation | SPM (pinned revision) | fetch khi build ✅ |
| Vision / CryptoKit / Security / NaturalLanguage / WidgetKit | Apple system SDK | có sẵn trong Xcode ✅ |

**Framework thiếu source hoặc thiếu quy trình tải: KHÔNG.** opencv2.xcframework không commit là đúng (binary lớn, dựng lại được từ nguồn pinned).

---

## 5. Workflow còn lỗi (BLOCKER chính)

### 🔴 BLOCKER #1 (HARD) — `build-tipa.yml` trên GitHub là bản CŨ & HỎNG
Bản trên GitHub (`origin`) khác bản chuẩn trong MAIN. Nếu chạy, nó sẽ **lỗi và không ra artifact**:

| Vấn đề trên bản GitHub | Hậu quả |
|---|---|
| `name: Build Moc .tipa` | tên sai |
| `: "${MOC_SERVER_URL:=https://license.example.invalid}"` | **domain dự phòng giả** (vi phạm cấu hình chính thức), **không có** guard chặn |
| tìm `-name 'Moc.app'` | project.yml tạo **`XtouchPR.app`** → `test -n "$APP"` **FAIL** → workflow dừng lỗi |
| đóng gói `Moc.tipa`, artifact `Moc-tipa` | tên sản phẩm sai |
| thiếu bước ký `.appex` (widget) | widget không được ký ad-hoc |

Bản chuẩn (MAIN, đã sửa) có: `Build XtouchPR .tipa`, guard domain chính thức (chặn mọi URL khác), tìm `XtouchPR.app`, đóng gói `XtouchPR.tipa`, artifact `XtouchPR-tipa`, ký ad-hoc widget `.appex`, verify entitlements nhúng == Entitlements.plist.

**→ KHÔNG push được bằng token hiện tại:** token thiếu `workflow` scope (đã thử thực tế: *"refusing to allow a Personal Access Token to create or update workflow … without `workflow` scope"*). Codex cũng dùng chung token này nên **không khắc phục được** từ máy.

**CẦN XỬ LÝ QUYỀN (phía chủ dự án):** push 2 file workflow bằng token có `workflow` scope (hoặc sửa trực tiếp trên GitHub web UI). Patch sẵn sàng: `/tmp/claude-1000/s/610216542411/scratchpad/workflow-sync.patch` (2 file, +45/−16).
- `.github/workflows/build-tipa.yml` — bản chuẩn XtouchPR + domain guard.
- `.github/workflows/verify-moc.yml` — smoke test simulator (+1 dòng).

### 🟡 KNOWN LIMITATION — build mặc định KHÔNG nhúng OpenCV
`build-tipa.yml` (kể cả bản chuẩn) dùng `xcodegen generate` với **project.yml mặc định** (không dùng `project.native.yml`) và **không dựng opencv2.xcframework**. Vì `iOS/CvBridge.mm` có guard `__has_include(<opencv2/opencv.hpp>)`:
- Không có OpenCV → **compile STUB, link sạch** (mọi `cv::` nằm trong `#if MOC_HAVE_OPENCV`). App build & chạy được; thao tác CV trả lỗi runtime.
- Có OpenCV → bản thật.

→ Build hiện tại cho ra **XtouchPR.tipa hợp lệ nhưng TÍNH NĂNG CV bị STUB**. Muốn full-CV: thêm 2 bước vào workflow (chạy `scripts/build-opencv-xcframework.sh` + `xcodegen generate --spec project.native.yml`). Lưu ý dựng OpenCV trên CI rất lâu (~45 phút) → nên để tùy chọn qua `workflow_dispatch` input. **Không phải hard blocker** (app vẫn build/chạy). Quyết định do chủ dự án; không tự đổi.

---

## 6. Yêu cầu Signing & Provisioning

| Yêu cầu | Chi tiết |
|---|---|
| Cơ chế ký | **unsigned build** (`CODE_SIGNING_ALLOWED=NO`) + **ad-hoc `ldid`** nhúng `Entitlements.plist` vào executable chính + mỗi `.appex` |
| Apple Developer account / certificate | **KHÔNG cần** cho artifact CI |
| Provisioning profile | **KHÔNG cần** cho artifact CI |
| Cài đặt lên máy | **sideload** (AltStore/SideStore/TrollStore) — công cụ sideload sẽ re-sign trên máy (bình thường với mô hình phân phối này) |
| App Group (widget) | `com.apple.security.application-groups` do **chủ dự án** thêm vào Entitlements (Claude không sửa Entitlements). Chưa có → widget vẫn chạy, hiển thị "chưa cấu hình" |

Đây là "cơ chế ký hợp lệ" cho phân phối sideload. Verify bước đóng gói còn kiểm: entitlements nhúng == `Entitlements.plist`, có 3 `.lproj`, không lẫn `.ai`.

---

## 7. Cấu hình chính thức (đối chiếu trên GitHub, trừ workflow cũ)

| Hạng mục | Kỳ vọng | Trên GitHub |
|---|---|---|
| App Name / Display | XtouchPR | ✅ `project.yml` PRODUCT_NAME + CFBundleDisplayName = XtouchPR |
| Bundle ID | com.xtouchpr.XXTExplorer | ✅ (+`.widget`, `.XtouchPRTests`) |
| Tên sản phẩm | XtouchPR.tipa | ✅ trong bản chuẩn (⚠️ bản workflow CŨ trên GitHub còn `Moc.tipa` — BLOCKER #1) |
| License URL | https://xtouchpr.purysever.com/ | ✅ `iOS/Moc.swift` enforce `…/api/v1/license`; `package.sh` enforce |
| Domain dự phòng | KHÔNG | ✅ source sạch (⚠️ chỉ bản workflow CŨ còn `license.example.invalid` — BLOCKER #1) |
| GitHub Actions | Manual Only | ✅ cả `build-tipa.yml` và `verify-moc.yml` chỉ `workflow_dispatch` |

---

## 8. Blocker thực tế & GitHub đã sẵn sàng build chưa

### Blocker
1. 🔴 **HARD — workflow build trên GitHub cũ/hỏng, không push được (token thiếu `workflow` scope).** Phải chủ dự án xử lý quyền rồi push `workflow-sync.patch`. **Đây là blocker duy nhất chặn build trên Actions.**
2. 🟡 **Feature — build mặc định stub OpenCV** (tùy chọn bật full-CV, build lâu). Không chặn ra TIPA.
3. ⏸️ **Chưa kiểm — Xcode/macOS build + ký + chạy thiết bị thật.** Chỉ chứng minh được khi chạy workflow Manual-Only trên runner macOS (cần **DUYỆT BUILD TIPA**). **KHÔNG dùng kết quả regression Linux để kết luận Xcode build thành công.**

### GitHub đã sẵn sàng build chưa?
- **Source & dependency: SẴN SÀNG (100%).** Đủ để một runner macOS checkout + xcodegen + xcodebuild + ldid + đóng gói, độc lập với máy Ubuntu, dep pinned.
- **Pipeline trên GitHub: CHƯA SẴN SÀNG** cho tới khi 2 file workflow được cập nhật (BLOCKER #1).
- **Sau khi cập nhật workflow:** repo đủ điều kiện để **thử build** XtouchPR.tipa (stub-CV) trên Actions — nhưng kết quả build Xcode vẫn phải chạy thực tế mới xác nhận (chưa làm; chờ **DUYỆT BUILD TIPA**).

> **KHÔNG báo BUILD SUCCESS** — chưa thực hiện build Xcode thực tế.

---

## 9. Review chéo Codex

Codex phân tích build-readiness độc lập (clone remote riêng, Linux, static). **Kết luận khớp:** *"GitHub chứa cây source ứng dụng gần như đầy đủ, độc lập Ubuntu, nhưng workflow Actions hiện tại CHƯA sẵn sàng đóng gói XtouchPR"* — do WF cũ tìm `Moc.app` (project tạo `XtouchPR.app`) → đóng gói fail. **XCODE BUILD UNVERIFIED (không có macOS).**

Codex xác nhận độc lập:
- Dependency: ZIPFoundation pin revision chính xác; OpenCV 4.10.0 + SHA-256 nguồn official; minizip-ng/Lua 5.4.7/LPeg 1.1.0 vendored; Crypto/OCR/zlib/libc++ = system SDK. **Không dep không khai báo.**
- Path independence: **sạch** cho mọi build input (chỉ docs + `scripts/workspace/*` chứa path local, không phải input build).
- Source compile/link: **không thiếu** file app-side (liệt kê đầy đủ Swift/C/H/mm/Lua/minizip/Shared/Widget/Resources/lproj/License client).
- OpenCV: default build stub link sạch (không undefined `cv::`); full-CV cần wiring workflow (build xcframework + project.native.yml).
- Signing: ad-hoc `ldid` + Entitlements, **không cần** Apple cert/provisioning cho artifact CI.
- Nits bổ sung của Codex (cân nhắc, không chặn): pin version XcodeGen/ldid/Xcode (WF-09 reproducibility); thêm bước SPM resolve tường minh (WF-10); ký embedded framework khi bật full-CV (WF-07).

Codex ước lượng: **source app 100%**, **resource 100%**, **dependency default-build 100%**, **full-CV dependency chuẩn bị 100%** (chỉ chưa wiring workflow). Hai phía (Claude + Codex) **thống nhất**: source & dependency SẴN SÀNG; blocker thật = workflow trên GitHub (token thiếu `workflow` scope); Xcode build **chưa kiểm**.

## Cập nhật 2026-12-20 — sau ORIGINAL FULL FUNCTIONAL PARITY AUDIT
Đợt FIX parity thêm mã vào `iOS/HostExtras.h` (host_vocr_image/obj) + `iOS/AutoBridge.c` (namespace `vocr`, prelude set_lines/insert_lines/memory_info/oper_merge/device-alias). Ảnh hưởng build:
- Engine vẫn biên dịch **strict `-Wall -Wextra -Werror` exit 0** (regression check #4). Không thêm dependency mới, không file Ubuntu-only, không path tuyệt đối.
- `vocr.*` dùng `moc_host_ocr`/`moc_host_ocr_detail` — đã có extern trong engine + host Swift (`Automation.swift`) trên iOS; hoststub cung cấp khi test Linux. Không cần framework/model mới.
- **Build-readiness KHÔNG đổi**: source/dependency vẫn SẴN SÀNG; blocker thật vẫn là workflow token scope; Xcode/full-CV **UNTESTED**. Không có file mới cần fetch khi build.
