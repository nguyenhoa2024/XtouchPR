# PROGRESS — XtouchPR (vị trí hiện tại để khôi phục)

> Cập nhật liên tục. Nếu phiên gián đoạn, đọc file này + TASK_QUEUE.md để tiếp đúng chỗ.

## Vị trí hiện tại (đợt 4-5 — song song Claude×Codex)
- Hạ tầng song song: worktree Codex `…/xtouchpr-codexB` (nhánh `codex/groupB`); Claude ở `build/moc-tipa`. Codex chạy qua `codex exec -C <wt> --sandbox workspace-write` (sandbox chặn git → Claude commit hộ + merge `--no-ff`).
- **Trạng thái**: đã triển khai MỌI hàm có bằng chứng tên + khả thi không cần quyền. M còn lại (~77) phần lớn là ƯỚC LƯỢNG thiếu bằng chứng (B-EVID-1) hoặc chờ quyền (HID/chụp màn hình) / private.

## Đã hoàn tất (test + review chéo)  — đợt 4-5
- file.exist/save/relative + sys.clear_dir + json.load/dump/null [Claude]
- image set_pixel/copy/merge + load_data/png (C contract) + new_text_image (C contract) [Claude]
- dialog ok/yesno/choose/number (helper thuần Lua) + device.volume (C contract) [Claude]
- clipboard url/image (C contract) [Claude]
- Host Swift (Codex, review+merge): device.type/logical/play_sound/volume + app.localized_name/language; ImageCodec decode_data/encode_png/render_text; Clipboard url/image (UIPasteboard)
- Phân loại lại trung thực: touch(13)+key(8) M→W (HID). Docs: parity đợt 4/5, APPLE-ENTITLEMENTS 11b-15, BLOCKERS B-EVID-1.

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
- Phủ **~59% (~160/269)** · I&T ~72 · I&U ~65 · W ~23 (gồm touch/key HID) · MISSING ~77 (phần lớn ước lượng, B-EVID-1) · Platform/Private ~30 · **device-tested 0**.

## Quy ước
- Mỗi module: implement → `bash tests/run-automation.sh` → commit → `tools/codex-watch.sh once` → vá tới 0 finding → cập nhật API-PARITY-MATRIX.md + review doc + PROGRESS/TASK_QUEUE.
- LOCAL ONLY, không push, không TIPA, không sửa Entitlements.plist.
- Môi trường Linux: C engine test thật; Swift chỉ parse; thiết bị = 0 (không tuyên bố READY).
