# PROGRESS — XtouchPR (vị trí hiện tại để khôi phục)

> Cập nhật liên tục. Nếu phiên gián đoạn, đọc file này + TASK_QUEUE.md để tiếp đúng chỗ.

## Vị trí hiện tại (đợt 3 — song song Claude×Codex)
- Hạ tầng song song: worktree Codex `…/xtouchpr-codexB` (nhánh `codex/groupB`); Claude ở `build/moc-tipa`. Codex chạy qua `codex exec --cd <wt> -s workspace-write` (sandbox chặn git → Claude commit hộ + merge `--no-ff`).
- Kế tiếp: Codex → app host công khai (used_memory/is_front…) + Dialog/Clipboard biến thể + D4 UI/UX + D6 build config. Claude → screen host metrics, image variants (cần host decode), json biến thể, OCR (Vision host), tối ưu engine.

## Đã hoàn tất (test + Codex review)  — đợt 3
- A4b thread (coroutine hợp tác) + timer — f8139e9 [Claude]
- A12 plist encode/decode/read/write — 17615e5 [Claude]
- sys.local_ip (thuần C) + device brightness/orientation/vendor_id (C side) — 09cc969 [Claude]
- device actions set_brightness/flash/vibrate/reset_idle (C contract) — ff5f9d1 [Claude]
- string join/count — 9f66538 [Claude] · color red/green/blue/gray/hex/from_hex — ad9a991 [Claude]
- D1 AppIcon (tự thiết kế PIL) — merge 2dfd932 [Codex]
- D3 iOS 15 compat (Compat.swift + MocWidget fix) — merge f1c0034/d6211fd [Codex+Claude]
- D2 HTTPS Web Control (PKCS#12, fail-closed) — merge f1c0034 [Codex]
- D5 rà soát Scheduler/Widget (14 lỗi) — merge [Codex]
- Device host Swift (reads+actions) — merge [Codex]
- Doc theo dõi mới: APPLE-ENTITLEMENTS-REQUIRED / DEVICE-TEST-MATRIX / BLOCKERS — a2e0078

## Đã hoàn tất trước đó (đợt 1-2)
- A1 file line-ops d6e0dc4 · A2 metadata 8630c1d · A3 sys POSIX d100446 · A4 http+screen af18adc
- B1 Platform/Private audit · đính chính mẫu số parity + đổi tên XtouchPR 44783ae · #8 PRODUCT_NAME an toàn

## Parity hiện tại (mẫu số gốc ≥269)
- Phủ **~43% (115/269)** · I- Phủ **~42% (112/269)** · I&T 57 · I&U 46 · W 9 · MISSING khả thi ~127 · Platform/Private ~30 · **device-tested 0**.T 58 · I- Phủ **~42% (112/269)** · I&T 57 · I&U 46 · W 9 · MISSING khả thi ~127 · Platform/Private ~30 · **device-tested 0**.U 48 · W 9 · MISSING khả thi ~124 · Platform/Private ~30 · **device-tested 0**.

## Quy ước
- Mỗi module: implement → `bash tests/run-automation.sh` → commit → `tools/codex-watch.sh once` → vá tới 0 finding → cập nhật API-PARITY-MATRIX.md + review doc + PROGRESS/TASK_QUEUE.
- LOCAL ONLY, không push, không TIPA, không sửa Entitlements.plist.
- Môi trường Linux: C engine test thật; Swift chỉ parse; thiết bị = 0 (không tuyên bố READY).
