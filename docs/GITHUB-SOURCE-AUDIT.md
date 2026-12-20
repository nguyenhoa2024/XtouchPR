# GITHUB SOURCE AUDIT — XtouchPR

**Ngày:** 2026-12-20 · **Chế độ:** chỉ kiểm tra & báo cáo (report-only). Không push, không merge, không force push, không sửa MAIN, không sửa `Entitlements.plist`, không build/xuất TIPA. GitHub Actions giữ Manual Only.
**Phối hợp:** Claude 50% + Codex 50%, review chéo. Repo GitHub: `nguyenhoa2024/XtouchPR` (PRIVATE), branch `build/moc-tipa`.

---

## 1. Ba nguồn — HEAD & số file

| Nguồn | HEAD | File tracked | Ghi chú |
|---|---|---:|---|
| **GitHub remote** `origin/build/moc-tipa` | `07e6b95` | **438** | Chỉ app-side; **0** file `license-server/`. Snapshot tiền-branding/tiền-domain-fix. |
| **MAIN** `/home/hoanguyen/Documents/XtouchPR` | `878277e` | 475 | Sau TEST đúng 8 commit (xem §6). |
| **TEST** `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc` (git root) | `c9b98c3` | **484** | Working tree sạch. Nguồn chuẩn hiện tại. |

- TEST = 484 tracked = **448 app-side** + **36 `license-server/`** (cố ý không đưa lên GitHub).
- TEST đi trước GitHub **276 commit** (lịch sử app-only của remote đã phân nhánh).
- Cả hai repo local có lịch sử Git đầy đủ (non-shallow).

---

## 2. Tỷ lệ đồng bộ (phạm vi App-side)

> `license-server/` (36 file) **cố ý loại khỏi GitHub theo thiết kế** → không tính là "thiếu". Mẫu số là 448 file app-side.

| Chỉ số | Số file | Ghi chú |
|---|---:|---|
| App-side trong TEST | **448** | mẫu số |
| Đã đồng bộ y hệt trên GitHub | **423** | giống hệt byte-for-byte |
| **THIẾU** trên GitHub (chưa có) | **10** | mục §3 |
| **KHÁC phiên bản** (remote cũ hơn) | **15** | mục §3 |
| Bị XÓA (có ở remote, mất ở TEST) | **0** | — |
| **Tỷ lệ đồng bộ app-side hiện tại** | **423/448 = 94.42%** | |
| Sau khi add 10 + update 15 | **448/448 = 100%** app-side | cần DUYỆT |

---

## 3. 25 file chưa đồng bộ (danh sách để DUYỆT đồng bộ)

### 3a. 10 file THIẾU trên GitHub (cần ADD)
```
A  docs/BRANDING-AUDIT.md
A  docs/MIGRATION-REPORT.md
A  docs/WORKSPACE-ARCHITECTURE.md
A  scripts/workspace/_common.sh
A  scripts/workspace/backup-main.sh
A  scripts/workspace/rollback-main.sh
A  scripts/workspace/update-main.sh
A  scripts/workspace/verify-main.sh
A  scripts/workspace/workspace-diff.sh
A  scripts/workspace/workspace-status.sh
```
→ 3 báo cáo mới + 7 script quản lý workspace MAIN/TEST. Không ảnh hưởng build app.

### 3b. 15 file KHÁC phiên bản (remote cũ — cần UPDATE)
```
M  .github/workflows/build-tipa.yml          (+60/-… tên TIPA Moc→XtouchPR + domain guard + Manual)
M  .github/workflows/verify-moc.yml          (+1)
M  README.md                                 (branding)
M  admin.html                                (Mộc→XtouchPR)
M  docs/CAPABILITY-CHECKLIST.md              (branding)
M  docs/CRASH-P0.md                          (branding)
M  docs/KNOWN-LIMITATIONS.md                 (branding)
M  docs/LICENSE-CLIENT-INTEGRATION.md        (domain)
M  docs/apple-final/11-KNOWN-LIMITATIONS.md  (branding)
M  iOS/Moc.swift                             (xóa license.example.invalid + enforce domain chính thức)
M  iOS/RemoteControl.swift                   (branding)
M  iOS/en.lproj/Localizable.strings          (branding)
M  iOS/vi.lproj/Localizable.strings          (branding)
M  iOS/zh-Hans.lproj/Localizable.strings     (branding)
M  package.sh                                (XtouchPR.app/.ipa + enforce domain)
```
**Tổng diff:** 15 file, **+81 / −46**. Patch sẵn sàng: `/tmp/claude-1000/s/610216542411/scratchpad/github-sync.patch` (60K); danh sách: `…/github-sync-filelist.txt` (25 dòng).

> ⚠️ **Cảnh báo token:** 2 file trong `.github/workflows/` (`build-tipa.yml`, `verify-moc.yml`) cần **token có `workflow` scope** để push. Token hiện tại **thiếu** scope này → phần còn lại (23 file) push được, 2 workflow file phải push bằng token có `workflow` scope hoặc commit tay.

---

## 4. Cấu hình chính thức — đối chiếu trên REMOTE

| Hạng mục | Kỳ vọng | REMOTE `07e6b95` | Trạng thái |
|---|---|---|---|
| App/Display Name | XtouchPR | `project.yml` CFBundleDisplayName = XtouchPR | ✅ đã đúng |
| Bundle ID | com.xtouchpr.XXTExplorer | `project.yml` = com.xtouchpr.XXTExplorer(+.widget/.Tests) | ✅ đã đúng |
| Target/scheme nội bộ | Moc / MocWidget (GIỮ) | PRODUCT_NAME XtouchPR, target Moc | ✅ đúng thiết kế |
| Tên TIPA | **XtouchPR.tipa** | `build-tipa.yml` còn **"Build Moc .tipa" → Moc.tipa** | ❌ **CŨ** (fix nằm ở TEST, chưa push) |
| Domain chính thức | `https://xtouchpr.purysever.com/` | `iOS/Moc.swift` còn **`license.example.invalid`** (3 chỗ) | ❌ **CŨ** (fix ở TEST, chưa push) |
| Không domain dự phòng | bỏ hẳn placeholder | remote còn placeholder trong Moc.swift | ❌ **CŨ** |
| Cơ chế ký build | unsigned + ad-hoc ldid Entitlements (CODE_SIGNING_ALLOWED=NO) | build-tipa.yml remote dùng cơ chế cũ, tên Moc | ⚠️ hợp lệ nhưng tên cũ |
| GitHub Actions Manual Only | chỉ `workflow_dispatch` | build-tipa.yml ✅ · verify-moc.yml ✅ (không push trigger) | ✅ |

**Kết luận §4:** `project.yml`/bundle/Manual-Only trên remote **đã đạt**; nhưng **tên TIPA và domain trên remote vẫn là bản cũ** — chính là lý do cần đồng bộ 2 file `build-tipa.yml` + `iOS/Moc.swift` (nằm trong 15 file §3b). Chưa đồng bộ thì **không thể báo remote đạt cấu hình chính thức 100%**.

---

## 5. Tình trạng theo subsystem trên GitHub (remote `07e6b95`)

> Vì chỉ có **25 file** app-side lệch (10 thiếu + 15 cũ) và **0 file bị xóa**, mọi file khác (**423**) **giống hệt** TEST. Codex đã `git archive` remote ra `/tmp/claude-1000/s/610216542411/gh-clone` và chạy regression để xác minh thực tế.

| Subsystem | Trên GitHub | Trạng thái |
|---|---|---|
| iOS Swift (43 file) | có | ✅ (trừ `Moc.swift`,`RemoteControl.swift` bản cũ) |
| Native C (4 `.c` + 2 `.h`) | có | ✅ |
| Lua engine (vendored `Lua/`) | có | ✅ biên dịch OK |
| LPeg | có | ✅ test PASS |
| ZIP backend (`third_party/minizip-ng/`) | có | ✅ AES test PASS |
| OpenCV (script `build-opencv-xcframework.sh` + `opencv.sha256`) | có | ✅ (xcframework fetch khi build — đúng) |
| Resources / Assets.xcassets | có | ✅ |
| PrivacyInfo.xcprivacy (app + widget) | có | ✅ |
| i18n (en/vi/zh-Hans) | có | ✅ (3 `.strings` bản cũ branding) |
| MocWidget / Shared / extras | có | ✅ |
| project.yml / project.native.yml | có | ✅ |
| Entitlements.plist | có | ✅ **không đổi** (đồng nhất remote/TEST/MAIN) |
| Build scripts (`package.sh`, `native-build.sh`) | có | ✅ (`package.sh` bản cũ) |
| GitHub Actions (build-tipa, verify-moc) | có | ⚠️ bản cũ, Manual Only |
| tests/ + `run-automation.sh` | có | ✅ **chạy PASS trong clone** (xem §7) |
| SBOM / hồ sơ Apple (`docs/apple-*`) | có | ✅ (vài doc branding cũ) |
| Báo cáo workspace (3 doc) + script workspace (7) | **chưa có** | ⬆️ cần ADD (§3a) |
| **License Server** (36 file) | **không có** | ✅ **cố ý giữ local** — không đưa lên GitHub |

---

## 6. 8 commit TEST mới hơn MAIN (chuẩn bị UPDATE MAIN)

MAIN `878277e` là tổ tiên trực tiếp của TEST `c9b98c3`, sau **8 commit** (fast-forward được). Không commit nào đụng `Entitlements.plist` ✅.

| # | Commit | Nội dung | Hợp lệ |
|---|---|---|---|
| 1 | `c2d5dc2` | chore(workspace): MAIN/TEST migration tooling + reports | ✅ |
| 2 | `f08ad74` | harden(codex): workspace tooling safety fixes | ✅ |
| 3 | `7983ffc` | merge(codex/groupB): workspace tooling safety hardening | ✅ |
| 4 | `f6a636f` | harden(workspace): rollback archive validation + stronger verify-main | ✅ |
| 5 | `69f0fe5` | fix(license-server): ship schema.sql in build + never log configured admin password | ✅ |
| 6 | `eedcc63` | fix(domain): remove placeholder license.example.invalid; single official domain | ✅ |
| 7 | `72240b4` | harden(domain,codex): enforce the single official URL on all paths | ✅ |
| 8 | `c9b98c3` | merge(codex/groupB): enforce single official license domain | ✅ |

→ Tất cả thuộc 3 nhóm việc đã duyệt (workspace tooling, license-server schema/seed fix, domain fix). **MAIN sẵn sàng UPDATE** bằng `scripts/workspace/update-main.sh --confirm` khi có lệnh **UPDATE MAIN** (có backup + regression gate + Entitlements fail-closed).

---

## 7. Bảo mật — quét secret trên toàn Git history + cây hiện tại

**SECRET TRÊN GITHUB: KHÔNG CÓ (NONE).** Quét mọi ref (gồm `origin/build/moc-tipa`) + working tree TEST & MAIN, gồm cả file bị gitignore.

| Kiểm tra | Kết quả |
|---|---|
| `.env` giá trị thật trong history/remote | ✅ không |
| `ADMIN_PASSWORD` production (giá trị trong MAIN `.env`) trong toàn history | ✅ **0 lần** |
| `APP_SECRET` thật (MAIN `.env`) trong history | ✅ không |
| `DATABASE_URL` kèm mật khẩu | ✅ không |
| Cloudflare `cert.pem` / tunnel credentials JSON | ✅ không |
| Private key PEM / `.p12` / `.mobileprovision` / `.cer` / `.key` / `id_rsa` | ✅ không (tracked) |
| Dữ liệu khách hàng / `license.sqlite` | ✅ không tracked |
| `license-server/` ở bất kỳ đâu trong history remote | ✅ **0 lần** |
| Secret file tracked ở TEST / REMOTE | ✅ 0 / 0 |

**Rủi ro local-only (KHÔNG lên GitHub — đúng thiết kế, cần tiếp tục loại trừ):**
- MAIN `license-server/.env` — admin password + APP_SECRET thật, **git-ignored**, không reachable từ origin.
- TEST `.ai/mktouch/extracted/…` — private-key PEM nằm trong **binary gốc XXTouch giải nén** (phân tích tĩnh); `.ai/` bị gitignore → không lên GitHub.
- TEST `.ai/temp/**/license.sqlite` ×17 — DB test local, không commit.
- **INFO (reachable từ origin):** `docs/LICENSE-SERVER-DEMO.md` chứa **placeholder dev** (`ADMIN_PASSWORD=LocalDevAdmin12345`, `APP_SECRET=local-dev-secret-…`) — **không trùng** secret thật. Không phải rò rỉ; là ví dụ dev.

`.gitignore` hợp lý: bỏ qua file sinh tự động (`*.xcodeproj/`, `Generated/`, `build/`, `*.tipa`, `*.ipa`, `moc.sqlite`), dữ liệu phối hợp (`.ai/`, `.codex-watch/`), `output/`. **Không bỏ sót source cần thiết.**

---

## 8. Tái tạo source từ clone độc lập (Codex, thực tế)

Codex `git archive origin/build/moc-tipa | tar -x` ra thư mục sạch rồi chạy `bash tests/run-automation.sh` **bên trong bản GitHub**:

| Kiểm tra | Kết quả |
|---|---|
| Lua/C compilation | ✅ PASS |
| Automation engine regression | ✅ PASS |
| JSON / Base64 / system API | ✅ PASS |
| File / string API | ✅ PASS |
| Computer vision (OpenCV ops) | ✅ PASS |
| Ổn định 2.000 lần chạy | ✅ PASS |
| LPeg | ✅ PASS |
| ZIP AES + archive | ✅ PASS |
| C strict `-Werror` | ✅ PASS |
| Lua on-device syntax | ✅ PASS |
| Exit code | **0 — ALL AUTOMATION TESTS PASSED** |

Thiếu-nhưng-hợp-lệ (upstream, fetch khi build): ZIPFoundation (SPM), `opencv2.xcframework` (script dựng), `node_modules/`, Xcode project sinh bởi XcodeGen, Info.plist sinh theo spec. **Không có missing-source blocker.**

**Giới hạn:** chứng minh được engine native (Lua/C) tự chứa & tái tạo trên GitHub. Biên dịch macOS/Xcode, resolve dependency upstream, ký, và chạy trên thiết bị thật **chưa** kiểm trong audit này (cần máy Mac + thiết bị).

---

## 9. Kết luận & khả năng tái tạo

1. **GitHub có đủ source app-side để tái tạo** phần chuẩn bị build iOS + regression native (exit 0), **ngoại trừ License Server cố ý giữ local**. ✅
2. **Chưa 100% app-side:** còn **25 file** lệch (10 thiếu + 15 cũ) = **94.42%**. Sau khi add 10 + update 15 → **100% app-side**.
3. **Cấu hình chính thức trên remote CHƯA đạt** đến khi đồng bộ: remote còn **`Moc.tipa`** và **`license.example.invalid`** (fix đã có ở TEST).
4. **Bảo mật:** 0 secret trên GitHub, 0 file license-server trong history remote. ✅
5. **8 commit TEST** hợp lệ, không đụng Entitlements → MAIN sẵn sàng UPDATE khi có lệnh.
6. **License Server (36 file) giữ local** theo thiết kế — **không** đưa lên GitHub.

### Cần DUYỆT (2 việc riêng biệt)
- **DUYỆT ĐỒNG BỘ GITHUB:** add 10 + update 15 (patch `github-sync.patch` sẵn sàng). Lưu ý: 2 workflow file cần token `workflow` scope.
- **UPDATE MAIN:** fast-forward MAIN `878277e` → `c9b98c3` (8 commit) qua `update-main.sh --confirm`.

> Báo cáo trung thực: **không** khẳng định 100% khi remote còn 25 file lệch. Các con số trên là đối chiếu thực tế (tree-diff + `git archive` + regression chạy thật), không phải cấu hình "đã sẵn sàng".
