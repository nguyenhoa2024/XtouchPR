# XtouchPR — FINAL APPLE DOSSIER INDEX (EN + VI)

> 2026-12-20 · Branch `build/moc-tipa`. All feasible (non-macOS / non-device / non-Apple) technical work complete; cross-reviewed by Claude + Codex.
> **device-tested = 0/24 · production = 0/5 · NOT READY · TIPA NOT exported** (awaiting owner's **DUYỆT BUILD TIPA**).
> Base directory on Ubuntu (note the space in "File deb"): **`/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/`**

**Verified metrics (apidiff.py call-site):** API feasible **123/123** done · total counted **140** · **17 platform-limited (Private/sandbox)** · regression **17/17 PASS** (Linux) · ASan/UBSan clean · build readiness 9/20 Linux ✓ / 9 macOS / 2 Apple. The old "107"/"269"/"86" figures are **void**. Private HID entitlement + App Group + signing are the **project owner's** responsibility; Claude/Codex never edited `Entitlements.plist`.

---
## Dossier — 27 numbered docs (`docs/apple-submission/`)
> Docs 21–27 cover the independent XtouchPR License Server (`xtouchpr.purysever.com`): built in `license-server/`, tested locally (28/28, incl. 12 on real PostgreSQL 19), **not yet public**. Engineering detail in `docs/LICENSE-*.md`, `docs/UBUNTU-DEPLOYMENT.md`, `docs/UI-*.md`.
| # | File | Purpose |
|---|---|---|
| 01 | `01-APP-OVERVIEW.md` | App overview |
| 02 | `02-FEATURE-LIST.md` | Full feature list |
| 03 | `03-ENTITLEMENT-REQUIREMENTS.md` | Per-feature permission audit (14 columns) |
| 04 | `04-ENTITLEMENT-JUSTIFICATION.md` | Per-entitlement justification for Apple |
| 05 | `05-SYSTEM-ARCHITECTURE.md` | Architecture (Lua→bridge→host, OpenCV, zip, 1ferver, widget) |
| 06 | `06-PRIVACY-AND-SECURITY.md` | Privacy & security + threat model |
| 07 | `07-IOS-COMPATIBILITY.md` | iOS 15+ version compatibility (@available, fallbacks) |
| 08 | `08-SIGNING-AND-PROVISIONING.md` | Signing / provisioning (owner acts) |
| 09 | `09-DEVICE-TEST-PLAN.md` | 24-item device test plan (0/24 run) |
| 10 | `10-PLATFORM-LIMITATIONS.md` | 17 Platform/Private-limited APIs |
| 11 | `11-PERMISSION-FILE-MAP.md` | Permission → file map (real paths) |
| 12 | `12-PRIVACY-MANIFEST.md` | Privacy manifest rationale + open items |
| 13 | `13-NATIVE-DEPENDENCIES.md` | ZIPFoundation / minizip-ng / LPeg / OpenCV + SDKs |
| 14 | `14-LUA-SDK-COMPATIBILITY.md` | Lua API matrix (123/140, I&T/I&U/M) |
| 15 | `15-FUNCTIONAL-COMPLETION.md` | Functional completion status |
| 16 | `16-SECURITY-AUDIT.md` | Memory-safety / sandbox / network / crypto audit |
| 17 | `17-TEST-REPORT.md` | Linux test report (regression/ASan/differential) |
| 18 | `18-KNOWN-LIMITATIONS.md` | Known limitations (honest) |
| 19 | `19-BUILD-READINESS.md` | Build readiness triage (9/20/9/2) |
| 20 | `20-POST-APPROVAL-PROCEDURE.md` | Post-Apple-approval procedure |
| 21 | `21-LICENSE-SERVER-ARCHITECTURE.md` | License Server architecture (independent infra) |
| 22 | `22-LICENSE-DATA-FLOW.md` | What flows client↔server, what is stored |
| 23 | `23-LICENSE-SECURITY.md` | License Server security posture |
| 24 | `24-USER-DATA-AND-PRIVACY.md` | Server data collection + App Privacy mapping |
| 25 | `25-SERVER-DEPENDENCIES.md` | Server OSS dependencies + licenses |
| 26 | `26-LICENSE-CLIENT-INTEGRATION.md` | iOS client ↔ server integration (Apple-facing) |
| 27 | `27-FINAL-TECHNICAL-ACCEPTANCE.md` | Final technical acceptance (§10 conditions) |

## Summary & config docs
| File | Purpose |
|---|---|
| `APPLE-FINAL-SUBMISSION-EN.md` | Final technical submission (EN, send to Apple) |
| `APPLE-FINAL-SUBMISSION-VI.md` | Final submission (VI, for owner review) |
| `APPLE-ENTITLEMENT-REQUEST-EN.md` | Entitlement request letter (EN, send to Apple) |
| `APPLE-ENTITLEMENT-REQUEST-VI.md` | Entitlement request letter (VI, for owner review) |
| `APPLE-PERMISSION-CONFIGURATION.md` | Permission-declaration file map (Ubuntu + repo paths) |
| `ACCEPTANCE-CLAUDE.md` / `ACCEPTANCE-CODEX.md` | Independent review sign-offs |

## Supporting evidence (repo)
| File | Purpose |
|---|---|
| `Resources/PrivacyInfo.xcprivacy`, `Resources/Widget/PrivacyInfo.xcprivacy` | Actual privacy manifests |
| `Entitlements.plist` | Entitlements (owner-managed; unchanged — 2 private HID keys) |
| `tests/apidiff.py` | Call-site API denominator (123/140) |
| `docs/PLATFORM-PRIVATE-AUDIT.md` | 17 Platform/Private APIs, Apple-cited |
| `docs/deep-audit/DEPENDENCY-SECURITY.md` | Dependency security profiles |
| `third_party/minizip-ng/README.provenance.md` | minizip-ng provenance (SHA-256, license) |
| `tests/run-automation.sh`, `tests/release-validate.sh`, `tests/swiftparse.sh` | Verification scripts |
| `scripts/native-build.sh`, `scripts/build-opencv-xcframework.sh` | macOS build scripts (no TIPA step) |
| `PROGRESS.md`, `TASK_QUEUE.md`, `BLOCKERS.md`, `docs/HANDOVER.md` | Progress / queue / blockers / handover |

---
## VI — Lấy gì và gửi Apple
- **Số liệu đã xác minh:** API khả thi **123/123** · tổng **140** · **17 giới hạn nền tảng** · regression **17/17 PASS** · ASan/UBSan sạch. Số "107/269/86" cũ đã **vô hiệu**.
- **Gói nộp chính:** 20 doc `01-20` + `APPLE-FINAL-SUBMISSION-EN/VI` + `APPLE-ENTITLEMENT-REQUEST-EN/VI` + `APPLE-PERMISSION-CONFIGURATION` (bảng trên). Mọi đường dẫn tính từ `/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/docs/apple-submission/`.
- **Trạng thái:** device **0/24**, production **0/5** → **CHƯA READY**. TIPA chưa xuất.
- **Việc chỉ chủ dự án làm:** build macOS (`scripts/native-build.sh`), tạo App Group + entitlement widget, gửi hồ sơ xin entitlement HID cho Apple, cấu hình ký, chạy 24 device test (`09-DEVICE-TEST-PLAN.md`), rồi ra lệnh **DUYỆT BUILD TIPA**. Quy trình đầy đủ: `20-POST-APPROVAL-PROCEDURE.md`.
> Đường dẫn có dấu cách ("File deb") — trong terminal đặt trong nháy: `"/home/hoanguyen/QuanLyPort/File deb/xxtouch/Moc/..."`.
