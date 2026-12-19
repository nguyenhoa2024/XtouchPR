# PROGRESS — XtouchPR (vị trí hiện tại để khôi phục)

> Cập nhật liên tục. Nếu phiên gián đoạn, đọc file này + TASK_QUEUE.md để tiếp đúng chỗ.

## Vị trí hiện tại
- Đang làm: **A4** (http put/delete/head + screen.get_color_rgb).
- Kế tiếp: A5 → A7 → A8 → … → B → C → D → E.

## Đã hoàn tất (test + Codex hội tụ)
- A1 file line-ops — commit d6e0dc4 (5 vòng Codex)
- A2 file metadata — commit 8630c1d
- A3 sys POSIX — commit d100446
- Đính chính mẫu số parity (API-PARITY-MATRIX.md) — commit 44783ae
- Đổi tên executable/artefact → XtouchPR (project.yml/package.sh/build-tipa.yml) — commit 44783ae
- #8 kiểm tra PRODUCT_NAME: an toàn

## Parity hiện tại (mẫu số gốc ≥269)
- Phủ **~36% (98/269)** · I&T 53 · I&U 36 · W 9 · MISSING khả thi ~141 · Platform/Private ~30 · device-tested 0.

## Quy ước
- Mỗi module: implement → `bash tests/run-automation.sh` → commit → `tools/codex-watch.sh once` → vá tới 0 finding → cập nhật API-PARITY-MATRIX.md + review doc + PROGRESS/TASK_QUEUE.
- LOCAL ONLY, không push, không TIPA, không sửa Entitlements.plist.
- Môi trường Linux: C engine test thật; Swift chỉ parse; thiết bị = 0 (không tuyên bố READY).
