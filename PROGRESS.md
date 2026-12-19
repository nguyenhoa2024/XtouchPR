# PROGRESS — XtouchPR (vị trí hiện tại để khôi phục)

> Cập nhật liên tục. Nếu phiên gián đoạn, đọc file này + TASK_QUEUE.md để tiếp đúng chỗ.

## Vị trí hiện tại
- Đang làm: **A7+ host-key APIs** (các hàm công khai mới xác định ở B1).
- Kế tiếp: app.bundle_path/data_path/used_memory, sys.local_ip, device.brightness/vibrate… (host-key, I&U) → A8 image → D (AppIcon/HTTPS/iOS15) → D4-6 review.

## Đã hoàn tất (test + Codex hội tụ)
- A1 file line-ops — commit d6e0dc4 (5 vòng Codex)
- A2 file metadata — commit 8630c1d
- A3 sys POSIX — commit d100446
- A4 http put/delete/head + screen.get_color_rgb — commit af18adc
- B1 Platform/Private audit — docs/PLATFORM-PRIVATE-AUDIT.md
- Đính chính mẫu số parity (API-PARITY-MATRIX.md) — commit 44783ae
- Đổi tên executable/artefact → XtouchPR (project.yml/package.sh/build-tipa.yml) — commit 44783ae
- #8 kiểm tra PRODUCT_NAME: an toàn

## Parity hiện tại (mẫu số gốc ≥269)
- Phủ **~38% (102/269)** · I&T 54 · I&U 39 · W 9 · MISSING khả thi ~137 · Platform/Private ~30 (trong đó ~10 có đường công khai) · device-tested 0.

## Quy ước
- Mỗi module: implement → `bash tests/run-automation.sh` → commit → `tools/codex-watch.sh once` → vá tới 0 finding → cập nhật API-PARITY-MATRIX.md + review doc + PROGRESS/TASK_QUEUE.
- LOCAL ONLY, không push, không TIPA, không sửa Entitlements.plist.
- Môi trường Linux: C engine test thật; Swift chỉ parse; thiết bị = 0 (không tuyên bố READY).
