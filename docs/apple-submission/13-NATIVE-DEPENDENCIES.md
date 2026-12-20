# 13 — Thư viện native và Apple SDK

2026-12-20 · HEAD đối chiếu `b872ef7` · XtouchPR · **CHƯA READY** · Thiết bị 0/24 · Production 0/5

| Thành phần | Phiên bản và giấy phép | Định danh nguồn | Nơi sử dụng |
|---|---|---|---|
| ZIPFoundation | 0.9.21 MIT | Git SHA `e7048f0569f0ba37df26f8357f560b9d25e9a284` | SPM trong project.yml, chỉ DocumentArchive.swift |
| minizip-ng | 4.0.7 zlib | SHA-256 `a87f1f734f97095fe1ef0018217c149d53d0f78438bcb77af38adc21dff2dfbc` | third_party/minizip-ng, ZipBackend.c cho ZIP AES |
| LPeg | 1.1.0 MIT | SHA-256 `4b155d67d2246c1ffa7ad7bc466c1ea899bbc40fef0257cc9c03cecbaed4352a` | Lua/lpeg, liên kết tĩnh vào Lua |
| OpenCV | 4.10.0 Apache-2.0 | SHA-256 `b2171af5be6b26f7a06b1229948bbb2bdaa74fcf5cd097e0af6378fce50a6eb9` | CvBridge.mm, opencv2.xcframework qua project.native.yml |
| Vision, CryptoKit, NaturalLanguage, Security | Apple SDK theo Xcode, điều khoản Apple | Không pin SHA riêng | OCR, mật mã, xử lý ngôn ngữ, nhập danh tính TLS |

SHA-256 áp dụng cho tarball nguồn, không xác thực binary sau build. Đối chiếu [hồ sơ dependency](../deep-audit/DEPENDENCY-SECURITY.md), scripts/opencv.sha256 và revision SPM. Giữ thông báo bản quyền khi đóng gói.
