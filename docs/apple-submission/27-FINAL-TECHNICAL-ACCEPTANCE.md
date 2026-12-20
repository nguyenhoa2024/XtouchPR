# 27 — Nghiệm thu kỹ thuật cuối

2026-12-20 · XtouchPR · HEAD `build/moc-tipa` · **CHƯA READY để gửi Apple** (chờ xác minh thiết bị thật + chủ dự án duyệt)

Đối chiếu điều kiện bàn giao §10 của directive. Trung thực: đánh dấu DONE chỉ khi đã kiểm chứng trên môi trường hiện có; blocker được ghi rõ.

| # | Điều kiện | Trạng thái | Bằng chứng / ghi chú |
|---|---|---|---|
| 1 | Toàn bộ source khả thi hoàn thành | DONE (khả thi) | API 123/123 khả thi; 17 giới hạn nền tảng (xem [10](10-PLATFORM-LIMITATIONS.md)) |
| 2 | License Server hoàn chỉnh + test local | DONE (local) | `license-server/` **26/26 test** (16 pg-mem + **10 PostgreSQL 19 THẬT**), typecheck sạch, `npm audit` 0 lỗ hổng, boot OK; đua device-limit N=25→đúng 1, 200 verify đồng thời 627ms, index scan xác nhận, backup/restore 3006 license round-trip |
| 3 | UI Admin hoàn chỉnh | DONE | SPA phục vụ mọi route; không icon/CDN; [UI-ROUTE-MAP](../UI-ROUTE-MAP.md) |
| 4 | UI khách hàng hoàn chỉnh | DONE | Khu vực `/client/*`, chỉ dữ liệu của mình |
| 5 | License Client tích hợp trong môi trường test | DONE (logic) | `LicenseVerifier` + test thuần; swiftparse OK; **iPhone thật chưa chạy** |
| 6 | Không còn lỗi memory-safety nghiêm trọng đã biết | DONE | ASan/UBSan sạch; regression 17/17 |
| 7 | Không còn dependency khả thi chưa xử lý | DONE | minizip-ng/LPeg/OpenCV/ZIPFoundation pinned; server deps pinned ([25](25-SERVER-DEPENDENCIES.md)) |
| 8 | Không còn cấu hình build khả thi chưa hoàn thiện | DONE (khả thi) | 9/20 Linux ✓; 9 cần macOS; 2 Apple — xem [19](19-BUILD-READINESS.md) |
| 9 | Regression đầy đủ | DONE | 17/17 PASS; 0 test bị xóa (coverage tăng theo thời gian) |
| 10 | Review chéo hoàn thành | DONE (vòng này) | Claude review tích hợp Codex → bắt 2 lỗi contract/ký đã sửa |
| 11 | Hồ sơ Apple EN/VI cập nhật theo source cuối | DONE | 21–27 + đồng bộ summaries/FINAL-HANDOVER |
| 12 | Danh sách quyền & đường dẫn file chính xác | DONE | [03](03-ENTITLEMENT-REQUIREMENTS.md), [11](11-PERMISSION-FILE-MAP.md), [APPLE-PERMISSION-CONFIGURATION](APPLE-PERMISSION-CONFIGURATION.md) |
| 13 | Blocker bên ngoài xác minh độc lập | DONE | macOS/Xcode không có (sudo cần mật khẩu, không có cmake/Xcode); iPhone không có; Apple entitlement thuộc chủ dự án |

## Blocker còn lại (ngoài tầm kỹ thuật local)
- **macOS/Xcode**: cần để compile native, dựng `opencv2.xcframework`, chạy XCTest, xuất TIPA. Máy hiện tại là Ubuntu, không có Xcode.
- **iPhone thật**: 0/24 bài device test đã chạy (đã chuẩn bị kịch bản — xem [09](09-DEVICE-TEST-PLAN.md)).
- **PostgreSQL**: đã kiểm thử trên **PostgreSQL 19 THẬT** (embedded, userspace) — migration/ràng buộc/transaction/đua device-limit/pool/hiệu năng/index/backup-restore/persistence (10 test PASS). Production khuyến nghị PostgreSQL 16/17 LTS hệ thống; chưa dựng được DB hệ thống ở máy dev vì không có sudo. Xem `docs/LICENSE-SERVER-TEST-REPORT.md` §4.
- **Quyền Apple + DNS + go-live**: thuộc chủ dự án.

## Kết luận
Toàn bộ phần kỹ thuật khả thi trên môi trường hiện có đã hoàn thành và xanh. **Chưa tuyên bố READY**; chưa xuất TIPA; chờ **DUYỆT BUILD TIPA** và xác minh thiết bị/triển khai.
