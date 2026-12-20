# 19 — Mức sẵn sàng build

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

Theo [kiểm tra chi tiết](../deep-audit/BUILD-READINESS.md) và [kế hoạch build](../BUILD-READINESS.md), **9/20** mục đã kiểm trên Linux, **9** chờ macOS và **2** chờ quyền Apple.

| Phạm vi | Bằng chứng hoặc công việc còn thiếu |
|---|---|
| 1–9 Linux | Kiểm tra tĩnh source và cấu hình. Theo kết quả dự án tại HEAD, regression 17/17 exit 0, ASan/UBSan sạch. swiftparse chỉ kiểm cú pháp |
| 10–13 macOS | Xcode, SDK, XcodeGen, resolve ZIPFoundation. Dùng scripts/build-opencv-xcframework.sh, kiểm slice và loại dynamic trước khi dùng project.native.yml |
| 14–18 macOS | Compile Moc, MocWidget, XtouchPRTests, XtouchPRUITests. Kiểm minizip-ng và ZipBackend.c được link, ZipHost.swift bị loại. Kiểm CvBridge.mm chạy nhánh thật, embed và ký framework, bundle tài nguyên, extension và native tests |
| 19–20 Apple | Kiểm profile và chữ ký, xác minh App Group trên thiết bị |

Cấu hình đích iOS 15.0+, Swift 5.0, C gnu11, C++14 libc++. Cần compiler hỗ trợ cú pháp optional binding rút gọn. Chưa có kết quả build SDK.
