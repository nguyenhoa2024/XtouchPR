# Master Inventory (DEEP AUDIT V5) — chỉ mục + tổng số

> 2026-12-19 · Chỉ mục trung tâm cho toàn bộ kiểm toán. Nguồn chi tiết: `docs/1FERVER-INVENTORY.md`, `docs/DYLIB-INVENTORY.md`, `docs/LUA-MODULE-INVENTORY.md`, `docs/RESOURCE-PARITY.md`, `docs/PARITY-AUDIT.md`, `docs/ACCEPTANCE-107-API.md`.

## Tổng số (bằng chứng đo trực tiếp)
| Hạng mục | Số | Nguồn |
|---|---|---|
| File app bản gốc (toàn bộ) | 568 | `find` |
| File trong 1ferver/ | 268 | `1FERVER-INVENTORY.md` |
| Native lib bản gốc (.so/.dylib) | 14 (~57MB) | `DYLIB-INVENTORY.md` |
| Module Lua bản gốc | 113 | `LUA-MODULE-INVENTORY.md` |
| File resource bản gốc (web/models/tessdata/bundles) | 128 | `RESOURCE-PARITY.md` |
| API native bản gốc (16 ns) | 107 | `ACCEPTANCE-107-API.md` |
| — có đối ứng | 86 | " |
| — còn lại (PP15/W2/EV?4/M0 gốc) | 21 | " |
| **Namespace SDK XtouchPR** | **17** | `LUA-SDK-COVERAGE.md` |
| **Hàm C đăng ký (reg)** | **185** | grep `{"x",l_*}` |
| **cv.* (sau V5)** | **33** | `OPENCV-FULL-COVERAGE.md` |
| **crypto.*** | **6** (digest/hmac/random/encrypt/decrypt/keygen) | `CRYPTO-COMPATIBILITY.md` |
| File source iOS (swift/c/h/mm) | xem `BUILD-READINESS.md` | — |
| File test C | 10 (1869 dòng) | `TEST-COVERAGE.md` |
| Nhóm regression PASS | 12 | run-automation.sh |
| Swift swiftparse OK | 42 | swiftparse.sh |

## 10 tầng kiểm toán (directive V5 §2)
| Tầng | Doc |
|---|---|
| 1 Cấu trúc file | `1FERVER-INVENTORY.md` + `RESOURCE-COVERAGE.md` |
| 2 Native binary | `BINARY-COMPATIBILITY.md` + `DYLIB-DEPENDENCIES.md` |
| 3 Lua runtime | `LUA-RUNTIME-AUDIT.md` |
| 4 Lua SDK | `LUA-SDK-COVERAGE.md` |
| 5 Native bridge | `BINARY-COMPATIBILITY.md` (C/Swift/ObjC++/Lua, buffer ownership P2a) |
| 6 Runtime resource | `RESOURCE-COVERAGE.md` + `../OPTIMIZATION-REPORT.md` |
| 7 Functional compat | `FUNCTIONAL-GAPS.md` + `OPENCV-FULL/CRYPTO/OCR-COMPATIBILITY.md` |
| 8 UI/UX | mục UI/UX trong `BUILD-READINESS.md` + `RESOURCE-COVERAGE.md` (màn hình/editor/scheduler/widget/web/error-state) |
| 9 Build | `BUILD-READINESS.md` |
| 10 Stability | `TEST-COVERAGE.md` + `PERFORMANCE-AUDIT.md` |

## Trạng thái tổng
device-tested=0 · 12 nhóm regression PASS · ASan/UBSan sạch · chưa READY. Blocker thực: macOS/Xcode/iPhone/quyền Apple — `FINAL-BLOCKERS.md`.
