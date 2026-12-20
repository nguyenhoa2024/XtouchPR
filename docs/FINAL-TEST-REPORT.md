# FINAL TEST REPORT — XtouchPR

**Ngày:** 2026-12-20 · TEST HEAD `78a1e86` · MAIN `78a1e86` · GitHub `cb017fa`
**Môi trường kiểm thử:** Ubuntu Linux (không có macOS/Xcode). swiftc 6.4.4, clang 21, gcc 11.4, cmake 3.22, python3.10, Node 20 (license-server).
**Phối hợp:** Claude (battery động + Swift/License/resource/security) + Codex (deep audit engine C + Lua API). Review chéo.

> **Phân biệt mức độ:** ✅ **TEST-PASS** = test host/tĩnh đã chạy thật. ⏸️ **BUILD-SUCCESS** / **DEVICE-TEST** = CHƯA (cần macOS/Xcode + thiết bị thật; chỉ chạy khi có **DUYỆT BUILD TIPA**). **Không** dùng kết quả Linux để kết luận Xcode build thành công.

---

## 1. Tổng hợp kết quả

| Hạng mục test | Công cụ | Kết quả |
|---|---|---|
| Native regression (automation engine) | `tests/run-automation.sh` | ✅ **21/21 PASS** (exit 0, "ALL AUTOMATION TESTS PASSED") |
| Memory safety — ASan + UBSan | clang `-fsanitize=address,undefined` | ✅ **CLEAN** (auto, integchain, stability, stress — 0 leak/UB) |
| Strict compiler warnings | `cc -Wall -Wextra -Werror` | ✅ PASS (AutoBridge.c) |
| Lua API compatibility | harness C + Lua 5.4 differential | ✅ PASS (xem §3 + API-COMPATIBILITY-MATRIX) |
| Swift syntax validation | `swiftc -parse` (48 file) | ✅ PASS (syntax; **không** phải type-check SDK) |
| Dependency validation | pin/checksum (xem DEPENDENCY-MATRIX) | ✅ PASS |
| Resource validation | plist lint + lproj parse + asset | ✅ PASS |
| YAML / workflow validation | `yaml.safe_load` | ✅ PASS (project.yml, project.native.yml, 2 workflow) |
| License API integration (LIVE) | curl domain chính thức | ✅ PASS (/healthz 200; /check,/activate JSON có cấu trúc) |
| License Server tests | `npm run test:all` | ✅ 28/28 (pg-mem + PostgreSQL thật) |
| Security checks | secret scan tree + history | ✅ 0 secret trên GitHub |
| **iOS Xcode build** | — | ⏸️ **CHƯA KIỂM** (không macOS) |
| **Device test (thiết bị thật)** | — | ⏸️ **CHƯA KIỂM** |

---

## 2. Native regression — 21 kiểm tra PASS

```
engine tap/swipe/key/screen/sys + find_color/is_colors/find_image/ocr/wait_color/tap_color
stop flag ngắt vòng lặp vô hạn
trần RAM từ chối phình bộ nhớ, không crash
codec: 310 JSON, 11 invalid JSON, 257 Base64, 1000 fuzz
Lua 5.4 standard string/table differential
2000 mutations including 9 overflows and 92 lone surrogates
json encode/decode + base64 + sys.rnd/time/clock
file read/write/append/exists/size/list/mkdir/remove + string ops
cv cvt_color/threshold/in_range/bitwise/morphology/canny/match_template/min_max_loc/rectangle/set_to/put_text
zip open/add/add_file/count/name/size/read/extract + CHẶN zip-slip
stress biên cv/zip/image/json/base64 (không crash)
stability (2000 vòng)
coverage thread/timer/clipboard/pasteboard/dialog/plist/device
cv mở rộng (resize/crop/flip/rotate/blur/gaussian/median/normalize/histogram/warp_affine/hough_lines) + crypto.hmac/random
lpeg require/match/capture/grammar/UTF-8 + module re
plist binary/XML encode+decode round-trip + differential plistlib
string.encode_uri_component/compare_version/random + table.deep_copy/deep_dump/load_string/show
integration chain (file/json/plist/zip/crypto/base64/http/image/cv/timer/coroutine/lpeg)
ZIP AES/mật khẩu THẬT (minizip-ng: tạo/giải/sai-pw/thiếu-pw/Unicode/CRC/zip-slip/entry-lớn)
strict compile (-Wall -Wextra -Werror)
cú pháp script on-device
```

---

## 3. Memory safety — ASan/UBSan (mới bổ sung lần này)

Build lại engine C với `clang -fsanitize=address,undefined -fno-omit-frame-pointer -O1`, chạy 4 harness nặng nhất:

| Harness | Nội dung | ASan/UBSan |
|---|---|---|
| `auto` | automation engine đầy đủ | ✅ CLEAN (exit 0) |
| `integchain` | chuỗi tích hợp file/json/zip/crypto/http/cv/timer/coroutine/lpeg | ✅ CLEAN |
| `stability` | 2000 vòng ổn định | ✅ CLEAN |
| `stress` | biên cv/zip/image/json | ✅ CLEAN ("STRESS OK") |

Không có heap-overflow, use-after-free, leak hay undefined-behavior nào được báo. *(Codex bổ sung audit tĩnh sâu từng hàm — xem §6.)*

---

## 4. License API integration (LIVE — domain chính thức)

| Endpoint | Kết quả |
|---|---|
| `GET /healthz` | HTTP 200, TLS hợp lệ (ssl_verify=0) |
| `POST /api/v1/license/check` (key sai) | `{"valid":false,"reason":"invalid","expires":null}` (HTTP 400) |
| `POST /api/v1/license/activate` (key sai) | `{"valid":false,"reason":"invalid","expires":null}` (HTTP 400) |

**Client ↔ Server tương thích:** `iOS/LicenseVerifier.swift::LicenseReply {valid, expires?, reason?, signature?, kid?, perpetual?}` decode đúng payload. **Xử lý lỗi không crash:** `do/catch` bọc toàn bộ; 5xx→unavailable, chỉ nhận 200/400, decode `try`, network fail→"Mất kết nối" + preserve policy, VaultError→message riêng. Không force-unwrap trên đường lỗi. Chữ ký Ed25519 verify qua `LicenseKeys.lookup(kid)`.

---

## 5. Swift / YAML / Resource / Dependency / Security

- **Swift syntax:** 48 file (`iOS` 43 + `Shared` + `MocWidget` + `tests`) `swiftc -parse` sạch. *(Lưu ý: parse ≠ type-check; type-check cần iOS SDK trên macOS.)*
- **YAML:** `project.yml`, `project.native.yml`, `build-tipa.yml`, `verify-moc.yml` đều `safe_load` hợp lệ.
- **Resource:** `Resources/PrivacyInfo.xcprivacy` + `Entitlements.plist` hợp lệ plist; 3 `.lproj` Localizable.strings parse; `AppIcon.appiconset/Contents.json` có.
- **Dependency:** pin/checksum đầy đủ (xem `DEPENDENCY-MATRIX.md`).
- **Security:** 0 secret file tracked; không hardcoded password/token trong `iOS`/`Shared`; `127.0.0.1:8080` **chỉ** trong nhánh `#if targetEnvironment(simulator)` (device dùng MocServerURL official, không fallback).

---

## 6. Nửa Codex — deep audit engine C + Lua API (+ review chéo)

Codex audit tĩnh sâu `AutoBridge.c`, `Bridge.c`, `HID.c`, `ZipBackend.c`, `CvBridge.mm`, `Lua/` + chạy regression (×2) + ASan/UBSan độc lập.

**Lỗi tìm & FIX (Codex, Claude review+retest):**
| File | Lỗi | Fix | Retest |
|---|---|---|---|
| `AutoBridge.c` lstat/symlink | `lfs.symlinkattributes` + posix `lstat` **theo** symlink (alias stat) → báo metadata của target thay vì link | tách `push_stat(follow)`, thêm `sys.lstat`, nối symlinkattributes→lstat | ✅ regression symlink mới PASS; ASan/UBSan clean (commit `da8f844`) |

**Phân loại trung thực (không fake hoàn thành):** `lfs.chdir` (unsupported sandbox), `posix.openlog/closelog` (no-op stub), `posix.access` (chỉ kiểm tồn tại), `posix.syslog` (bỏ priority), `lpeg.ptree/pcode` (debug-only), `cv.put_text` (trả ảnh gốc nếu render fail), `thread.*` (coroutine hợp tác, không phải OS thread), `cv.to_image` (identity), `sys.xtversion/zeversion` (alias version). Đã đính chính `docs/LUA-API-AUDIT.md` + lập `docs/NATIVE-LUA-MATRIX.md` (466 tên callable).

**Resource ownership / execution model (Codex):** AutoBridge dùng state cấp process + serial queue host + finalizer cho image/zip userdata; Bridge.c Lua state riêng + đóng trên mọi đường lỗi; HID.c client bền + CFRelease; ZipBackend sở hữu reader/writer + đóng dọn. Concurrent independent engine calls / Apple crypto backend / HID delivery / OpenCV thật: **chưa verify** (cần iOS/device).

**Codex regression & sanitizer (độc lập):** run-automation.sh exit 0 (×2, trước+sau vá); ASan/UBSan auto/stress/integchain/stability exit 0, 0 diagnostic; stability "2000 runs RSS 3100→3100 delta +0" (không leak).

**Review chéo Claude ← Codex (vùng Swift Codex gắn cờ):**
| Vùng | Kết quả review tĩnh |
|---|---|
| License client (Moc.swift) | ✅ do/catch bọc; timeout 12s; 5xx→unavailable; decode try; network→preserve policy; no force-unwrap |
| HttpHost | ✅ malloc/URL/timeout guard; vòng chờ ngắt được + deadline + stop; cancel đúng; off-main |
| Scheduler | ✅ serial queue `storage`; loading gate + whenLoaded pending; write `.atomic` + guard unreadable |
| Explorer (file ops) | ✅ 18 do/catch; move/copy/remove bọc try→set error, không crash |
| Automation | ✅ 1 serial queue `vn.moc.automation`; run()→main→queue.async→completion |
| iOS force-unwrap | ✅ **0** `try!`/`as!` trong toàn `iOS/*.swift` |
| HID / CvBridge thật | ⏸️ chỉ verify được trên thiết bị/Apple target |

---

## 7. Kết luận test

- ✅ **TEST-PASS** toàn bộ test host/tĩnh khả thi trên Linux (regression 21/21, ASan/UBSan clean, swift-parse, YAML, resource, dependency, License API live, license-server 28/28, security).
- ⏸️ **BUILD-SUCCESS (Xcode) & DEVICE-TEST: CHƯA** — chỉ xác nhận được khi chạy workflow Manual-Only trên runner macOS (cần **DUYỆT BUILD TIPA**) và cài lên thiết bị thật.
- **Không báo BUILD SUCCESS khi chưa build thực tế.**

## 8. Cập nhật 2026-12-20 — ORIGINAL FULL FUNCTIONAL PARITY AUDIT
Đối chiếu toàn bộ chức năng với bản gốc (`app.mktouch.ios_1.3.8`), FIX các API khả thi còn thiếu:
- **Thêm & test (Claude):** `vocr.ocr_image`/`vocr.ocr_obj` (OCR object ảnh bất kỳ qua Vision host — chức năng THẬT), `vocr.ocr_screen` (alias), `file.set_lines`/`file.insert_lines` (bó, NGUYÊN TỬ), `image.oper_merge`, `sys.memory_info`, `device.{vibrator,front_orien,flash_on,flash_off}` (alias tên gốc).
- **Review chéo (Codex):** phát hiện lỗi THẬT — `file.set_lines/insert_lines` bản đầu ghi dở khi một dòng ngoài phạm vi + `n` kiểu bảng gây lua-error thô. **ĐÃ FIX**: kiểm kiểu+phạm vi trước, sửa in-memory, ghi 1 lần; thêm test NGUYÊN TỬ (vượt phạm vi → tệp không đổi) + test `n` là bảng.
- **Kết quả test lại:** regression **17/17 PASS** (gồm strict `-Wall -Wextra -Werror` cho engine), `auto`/`fileapi` PASS, **ASan+UBSan sạch (0 lỗi)** trên auto+fileapi.
- Mẫu số parity: **176 API native gốc**, khớp **78/176 (44%)**; 98 thiếu = 54 PLATFORM-LIMIT + 23 APPLE + 21 SCOPE. Chi tiết: FULL-FUNCTIONAL-PARITY.md, LUA-API-PARITY.md, MISSING-FUNCTIONS.md.
