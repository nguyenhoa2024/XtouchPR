<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Bảng đối chiếu từng lệnh — bản gốc 1.3.8-20261225 và XtouchPR

Sinh bằng `scripts/api_matrix.py` từ dữ liệu trong `docs/api/`: danh sách tên lấy từ chính hai bản gốc và từ engine của ta, bằng chứng kiểm là **lượt gọi thật** ghi trong lúc chạy bài kiểm trên PC (engine gắn bộ ghi, `tests/apitrace/`), không phải tìm chữ. Riêng nhóm JavaScript và web, cột bài kiểm lấy từ mã của bài kiểm.
“iPhone đạt” là bộ kiểm `tests/device/*` của bản 0.49 (53) ngày 2026-12-28; những gì sửa sau bản đó mới chạy trên PC.

## Số đếm

Mẫu số: **5958 lệnh gọi được của bản gốc mới** (hàm, phương thức, điểm gọi web). Tên cũ và tên riêng của XtouchPR đếm riêng bên dưới.

| Trạng thái | Biến toàn cục | Mô-đun qua require | Phương thức của đối tượng | Môi trường JavaScript (jscore) | Điểm gọi qua web | Tổng / 5958 | Nghĩa |
|---|---:|---:|---:|---:|---:|---:|---|
| FULL-VERIFIED | 182 | 25 | 26 | 0 | 0 | 233 | chạy đúng trên PC và trên iPhone (0.49), có mốc đối chiếu với bản gốc hoặc tài liệu |
| TEST-PASS | 525 | 1795 | 482 | 970 | 53 | 3825 | đã được bài kiểm gọi và chạy đúng ở nơi ghi trong cột kết quả |
| UNVERIFIED | 390 | 315 | 64 | 0 | 0 | 769 | bài kiểm chạy đúng, nhưng chưa có mốc đối chiếu nào với bản gốc hay tài liệu công khai, hoặc tài liệu ghi rõ là chưa đối chiếu |
| MISMATCH | 4 | 10 | 9 | 0 | 0 | 23 | có và chạy, khác bản gốc ở chỗ đã ghi |
| INCOMPLETE | 4 | 8 | 0 | 0 | 0 | 12 | có và chạy, còn một phần chưa làm |
| SOURCE-READY | 89 | 104 | 4 | 0 | 0 | 197 | bài kiểm mới chỉ gọi với đối số sai (kiểm câu lỗi), chưa có lượt gọi đúng |
| DEVICE-TEST-PENDING | 22 | 11 | 2 | 0 | 0 | 35 | trên PC chỉ trả lời “không có iOS”; cần chạy trên máy và chưa có bài kiểm trên máy |
| ENTITLEMENT-PENDING | 0 | 0 | 0 | 0 | 0 | 0 | mã đã có, chờ quyền Apple |
| TEST-SKIP | 60 | 246 | 40 | 320 | 19 | 685 | có mã, chưa bài kiểm nào gọi tới |
| PLATFORM-UNSUPPORTED | 0 | 0 | 0 | 0 | 0 | 0 | iOS không cho làm |
| TEST-FAIL | 0 | 0 | 0 | 0 | 0 | 0 | bài kiểm thất bại |
| MISSING | 10 | 1 | 8 | 160 | 0 | 179 | bản gốc mới có, XtouchPR không có |
| **Tổng** | 1286 | 2515 | 635 | 1450 | 72 | 5958 | |

| Số | Đếm được | Mẫu số |
|---|---:|---:|
| Tên gọi được trong script (toàn cục, mô-đun, đối tượng) | 4436 | 5958 |
| — trong đó số hàm khác nhau (một hàm có thể mang nhiều tên) | 3562 | 4436 |
| — có trong XtouchPR | 4417 | 4436 |
| TEST-PASS của nhóm JavaScript và web: đọc mã bài kiểm, không ghi lượt gọi | 1023 | 3825 |
| — được bài kiểm trên PC gọi và trả kết quả | 3750 | 4436 |
| — được bộ kiểm trên iPhone gọi | 418 | 4436 |
| Mới so với bản gốc cũ (NEW) | 494 | 4436 |
| Đổi hành vi so với bản gốc cũ, có ghi trong tài liệu (CHANGED) | 0 | 4436 |
| Bản gốc mới đã bỏ (REMOVED) | 11 | 3953 |
| Cần quyền Apple | 96 | 4436 |
| Tên riêng của XtouchPR (bản gốc không có) | 901 | 901 |
| Hằng số, bảng và biến của bản gốc mới | 4650 | 4650 |
| — có trong XtouchPR | 4338 | 4650 |
| — số có giá trị trùng bản gốc, đọc trên cùng một máy | 1820 | 1895 |

Bộ kiểm trên iPhone:

| Bộ | Đạt | Lỗi | Bỏ qua | Bản | Máy |
|---|---:|---:|---:|---|---|
| api | 43 | 0 | 0 | 0.49 (53) | cả hai máy |
| ax | 29 | 0 | 0 | 0.49 (53) | cả hai máy |
| ffi | 32 | 0 | 0 | 0.49 (53) | cả hai máy |
| image | 26 | 0 | 0 | 0.49 (53) | cả hai máy |
| input | 45 | 0 | 0 | 0.49 (53) | cả hai máy |
| net | 28 | 0 | 0 | 0.49 (53) | cả hai máy |
| root | 93 | 0 | 0 | 0.49 (53) | cả hai máy |
| rootsys | 27 | 0 | 0 | 0.49 (53) | cả hai máy |
| screen | 34 | 0 | 0 | 0.49 (53) | cả hai máy |
| std | 39 | 0 | 0 | 0.49 (53) | cả hai máy |
| sysmisc | 10 | 0 | 0 | 0.49 (53) | cả hai máy |
| system | 57 | 0 | 0 | 0.49 (53) | cả hai máy |
| ts | 35 | 0 | 0 | 0.49 (53) | cả hai máy |

## MISSING: Còn thiếu (179 / 5958)

| Lệnh | Còn thiếu gì | Mã nguồn |
|---|---|---|
| `XXT_RUNTIME_PREFERENCES_LOCK` | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |  |
| `XXT_RUNTIME_PREFERENCES_UNLOCK` | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |  |
| `XXT_RUNTIME_PREFERENCES_WRITE` | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |  |
| `XXT_RUNTIME_SHARED_LOCK` | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |  |
| `XXT_RUNTIME_SHARED_UNLOCK` | hàm C nội bộ của bản gốc, không có tài liệu, lời gọi nào cũng là lời gọi thật nên không hỏi được (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |  |
| `new_owned_block` | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |  |
| `release_owned_block` | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |  |
| `ts_refresh_if_needed` | hàm nội bộ, không biết nghĩa đối số bằng quan sát an toàn (docs/ORIGINAL-20261225.md “Không làm và lý do”) |  |
| `xxt_encript4` | phần bảo vệ script của bản gốc: để yên, không tìm hiểu, không làm lại (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |  |
| `xxt_inspect4` | phần bảo vệ script của bản gốc: để yên, không tìm hiểu, không làm lại (docs/ORIGINAL-20261225.md “16 hàm nội bộ”) |  |
| `AbortSignal.prototype._abort` | chưa có tên này trong runtime của XtouchPR 0.49 |  |
| `CDefParser.SyntaxError.buildMessage` | chưa có tên này trong runtime của XtouchPR 0.49 |  |
| `__canvas_create_path2d` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__canvas_deregister_all_fonts` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__canvas_register_font` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__canvas_set_image_src` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_buffer_ctor` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_bun_ffi._gc` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_bun_ffi.dlopenEx` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_bun_ffi.wrapId` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_child_process.ChildProcess` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_child_process.exec` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_child_process.execFileSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_child_process.execSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_child_process.spawn` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_child_process.spawnSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.Hash` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.Hmac` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.checkPrime` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.cipher` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.createHash` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.createHmac` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.decryptPrivateKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhComputeSecret` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhCreate` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhDestroy` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhGenerateKeys` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhGetGenerator` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhGetPrime` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhGetPrivateKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhGetPublicKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhGetVerifyError` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhSetPrivateKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.dhSetPublicKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.digest` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.ecConvertKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.ecdhComputeSecret` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.ecdhGenerateKeys` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.generateKeyPairSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.generatePrime` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.getCiphers` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.getHashes` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.getKeyType` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.hkdf` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.hmac` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.jwkToPem` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.pbkdf2` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.pemToJwk` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.privateDecrypt` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.privateEncrypt` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.publicDecrypt` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.publicEncrypt` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.randomBytes` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.randomInt` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.randomUUID` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.scrypt` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.sign` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.timingSafeEqual` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.verify` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x25519ComputeSecret` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509CheckEmail` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509CheckHost` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509CheckIP` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509CheckIssued` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509CheckPrivateKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509Free` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetFingerprint` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetInfoAccess` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetIssuer` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetKeyUsage` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetPem` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetPublicKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetRaw` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetSerialNumber` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetSubject` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetSubjectAltName` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetValidFrom` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509GetValidTo` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509IsCA` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509Parse` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_crypto.x509Verify` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_http_server.IncomingMessage` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_http_server.Server` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_http_server.ServerResponse` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_http_server.createServer` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_key.down` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_key.up` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_log` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.availableParallelism` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.cpus` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.freemem` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.hostname` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.loadavg` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.machine` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.networkInterfaces` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.release` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.totalmem` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.uptime` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.userInfo` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_os.version` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_set_unhandled_rejection_callback` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_touch.down` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_touch.move` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_touch.sendMulti` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_touch.setAccuracy` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_touch.setMode` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_touch.up` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.decrypt` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.deriveBits` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.digest` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.encrypt` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.exportKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.generateKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.getKeyInfo` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.importKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.releaseKey` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.sign` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_webcrypto.verify` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.brotliCompressAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.brotliCompressSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.brotliDecompressAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.brotliDecompressSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.closeStream` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.crc32` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.createStream` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.deflateAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.deflateRawAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.deflateRawSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.deflateSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.finishStream` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.getBytesWritten` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.gunzipAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.gunzipSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.gzipAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.gzipSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.inflateAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.inflateRawAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.inflateRawSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.inflateSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.isStreamFinished` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.paramsStream` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.processStream` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.resetStream` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.unzipAsync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_zlib.unzipSync` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.platformUtils.getPtrSize` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.proxyUtils.makeIndexProxy` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.proxyUtils.ownKeysWithNumericIndexes` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.proxyUtils.parseIndex` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.structLayout.alignTo` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.structLayout.calculateFieldSize` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.structLayout.calculateStructLayout` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.structLayout.calculateStructLayoutFromDesc` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.structLayout.getFieldAlignment` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.structLayout.getOwnKeysInOrder` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__xxt_ffi_shared.structLayout.isPointerField` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `require(crypto).cipher` | chưa có tên này trong runtime của XtouchPR 0.49 |  |
| `require(crypto).dhDestroy` | chưa có tên này trong runtime của XtouchPR 0.49 |  |
| `require(crypto).x509Free` | chưa có tên này trong runtime của XtouchPR 0.49 |  |
| `require.resolve.paths` | chưa có tên này trong runtime của XtouchPR 0.49 |  |
| `require('showUI')` | chờ chủ dự án quyết định; mở giao diện nên không hỏi được bản gốc (docs/ORIGINAL-20261225.md dòng 1260) |  |
| `_LuaCFNotificationCenterCallbackHandle:release` | chưa có |  |
| `_LuaCPDistributedMessagingCenterCallbackHandle:release` | chưa có |  |
| `_LuaHIDEventCallbackHandle:release` | chưa có |  |
| `paddle_ocr_context:destroy` | chưa có |  |
| `paddle_ocr_context:predict` | chưa có |  |
| `paddle_yolov3_object_detector:destroy` | chưa có |  |
| `paddle_yolov3_object_detector:predict` | chưa có |  |
| `struct sockaddr:__tostring` | chưa có |  |

## INCOMPLETE: Chưa đủ (12 / 5958)

| Lệnh | Còn thiếu gì | Mã nguồn |
|---|---|---|
| `ui_element_builtin.find` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `ui_element_builtin.find_all` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `ui_element_builtin.get_ui_snapshot_once` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `ui_element_builtin.snapshot` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |
| `require('image.cv').calib3d.find_homography` | method 'rho' chưa làm, báo lỗi rõ (docs/ORIGINAL-20261225.md “calib3d”) | Lua/compat/image_cv_feat.lua:67 → Lua/compat/image_cv.c:83 |
| `require('image.cv').videoio.open_writer` | trên PC chỉ có MJPG; MP4/MOV do AVFoundation, chỉ có trên iOS (docs/ORIGINAL-20261225.md “videoio”) | Lua/compat/image_cv_video.lua:185 → Lua/compat/image_cv.c:83 |
| `require('lcurl').easy` | không có TLS-SRP (mbedTLS không hỗ trợ) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:106 |
| `require('lcurl.safe').easy` | không có TLS-SRP (mbedTLS không hỗ trợ) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:82 |
| `require('ssl.context').setdane` | báo “DANE is not supported”: mbedTLS không có DANE, bản gốc (OpenSSL) nhận (tests/compat_net/matrix_ssl.lua) | third_party/luasec/luasec_mbedtls.c:267 |
| `require('ui_element').find` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `require('ui_element').find_all` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `require('ui_element').snapshot` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |

## MISMATCH: Khác bản gốc (23 / 5958)

| Lệnh | Còn thiếu gì | Mã nguồn |
|---|---|---|
| `file.insert_lines` | đối số sai: bản gốc báo lỗi sau khi đã làm hỏng tệp, ở đây báo trước (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/std.lua:181 → Lua/handbook/handbook.lua:375 |
| `file.unzip` | tên có dấu giữ dạng trong tệp zip, bản gốc ghi dạng tách NFD (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 |
| `profile.list` | bản gốc trả một bảng cho mỗi hồ sơ, ở đây là chữ (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/system.lua:382 → Lua/compat/system.lua:21 |
| `sys.ctlbyname` | tên không có: bản gốc ném “not enough memory”, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md dòng 1385) | iOS/AutoBridge.c:7484 |
| `require('jscore').context` | hàm Lua đưa sang JavaScript thì chạy được, bản gốc từ chối (mở rộng); thứ tự thuộc tính trong JSON lỗi khác (docs/ORIGINAL-20261225.md “Khác bản gốc trong jscore”) | Lua/compat/ffi_jscore.c:702 |
| `require('jscore').shared_context` | hàm Lua đưa sang JavaScript thì chạy được, bản gốc từ chối (mở rộng); thứ tự thuộc tính trong JSON lỗi khác (docs/ORIGINAL-20261225.md “Khác bản gốc trong jscore”) | Lua/compat/ffi_jscore.c:709 |
| `require('lcurl').version` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:218 |
| `require('lcurl').version_info` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:242 |
| `require('lcurl.safe').version` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:218 |
| `require('lcurl.safe').version_info` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:242 |
| `require('onnxruntime').load_custom_op_library` | iOS chỉ nạp mã ký cùng ứng dụng: từ chối với câu lỗi khác bản gốc (docs/ORIGINAL-20261225.md dòng 911) | Lua/handbook/coreml.lua:995 → Lua/handbook/coreml.lua:997 |
| `require('socket.http').request` | Content-Length không nguyên: bản gốc đọc mãi, ở đây đọc tới khi đóng kết nối (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 |
| `require('ui_element').scroll` | bộ chọn không khớp: bản gốc treo, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |
| `require('ui_element').set_value` | bộ chọn không khớp: bản gốc treo, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |
| `cv.mat:reshape` | bản gốc dùng chung bộ nhớ với ma trận mẹ, ở đây là bản sao (docs/ORIGINAL-20261225.md “Hàm tạo cv.mat”) | Lua/compat/image_cv_more.lua:81 → Lua/compat/image_cv.c:83 |
| `cv.mat:roi` | bản gốc dùng chung bộ nhớ với ma trận mẹ, ở đây là bản sao (docs/ORIGINAL-20261225.md “Hàm tạo cv.mat”) | Lua/compat/image_cv_more.lua:85 → Lua/compat/image_cv.c:83 |
| `image_object:dm_ocr` | trong mảng trắng đặc lớn hơn chữ, số lần khớp khác (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:185 → iOS/AutoBridge.c:4535 |
| `image_object:draw_image` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4226 |
| `image_object:get_color` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4185 |
| `image_object:resize` | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:44 → Lua/compat/image.c:213 |
| `image_object:resize_copy` | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:43 → Lua/compat/image.c:213 |
| `image_object:save_to_png_file` | ghi hỏng: bản gốc không trả gì, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | iOS/AutoBridge.c:4594 |
| `image_object:set_color` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4199 |

## TEST-FAIL: Bài kiểm thất bại (0 / 5958)

Không có.

## ENTITLEMENT-PENDING: Chờ quyền Apple (0 / 5958)

Không có.

## PLATFORM-UNSUPPORTED: iOS không cho làm (0 / 5958)

Không có.

## DEVICE-TEST-PENDING: Chỉ thử được trên máy, chưa có bài kiểm trên máy (35 / 5958)

- **(hàm toàn cục)** (4): `DelAllPhoto`, `bypass_jetsam`, `clearAllPhotos`, `xxtouch_restart`
- **app** (1): `app.set_badge`
- **clear** (1): `clear.all_photos`
- **device** (8): `device.auto_brightness_off`, `device.disconnect_wifi`, `device.lock_orien`, `device.mute_on`, `device.scan_wifi_safe`, `device.scan_wifi_unsafe`, `device.start_scan_wifi`, `device.wifi_mac`
- **string** (1): `string.from_gbk`
- **sys** (4): `sys.autolock_time`, `sys.halt`, `sys.reboot`, `sys.set_locale`
- **utils** (3): `utils.clear_contacts`, `utils.date_to_format`, `utils.remove_all_contacts`
- **alerthelper** (1): `require('alerthelper').setRules`
- **onnxruntime** (4): `require('onnxruntime').configure`, `require('onnxruntime').run_options`, `require('onnxruntime').session`, `require('onnxruntime').session_from_bytes`
- **sz** (6): `require('sz').system.autolock_time`, `require('sz').system.ctlbyname`, `require('sz').system.dismiss_alerts`, `require('sz').system.halt`, `require('sz').system.reboot`, `require('sz').system.set_locale`
- **đối tượng image_object** (2): `image_object:save_to_album`, `image_object:save_to_album_safe`

## SOURCE-READY: Mới kiểm câu lỗi (197 / 5958)

- **accelerometer** (1): `accelerometer.simulate`
- **(hàm toàn cục)** (32): `addContactToAB`, `addDmOcrDict`, `addDmOcrDictEx`, `addTSOcrDict`, `cloudOcrText`, `connectToWifi`, `dispatch_barrier_async`, `dispatch_queue_attr_make_initially_inactive`, `dmOcrText`, `fakeGPS`, `file_manager_move`, `ftpGet`, `ftpPut`, `imageOperMerge`, `kill_all_children`, `localOcrText`, `lua_restart`, `memoryRead`, `memorySearch`, `memoryWrite`, `notifyMessage`, `notifyVoice`, `proc_queue_pop_back`, `root_start`, `saveImageToAlbum`, `saveVideoToAlbum`, `setScreenResolution`, `spin_lock`, `spin_trylock`, `spin_unlock`, `start_cmd_daemon`, `toast_service_start`
- **app** (12): `app.eval`, `app.inject`, `app.install`, `app.mem_base_address`, `app.mem_find`, `app.mem_read`, `app.mem_write`, `app.reinstall`, `app.set_orien`, `app.set_speed_add`, `app.shake`, `app.views_info`
- **debug** (1): `debug.gethook`
- **device** (2): `device.join_wifi_unsafe`, `device.start_join_wifi`
- **ftp** (1): `ftp.cmd`
- **gps** (2): `gps.clear`, `gps.fake`
- **matrix_dict** (1): `matrix_dict.load_file`
- **os** (2): `os.exit`, `os.restart`
- **package** (2): `package.loadlib`, `package.searchpath`
- **profile** (2): `profile.import`, `profile.install`
- **screen** (2): `screen.get_color_rgb`, `screen.is_color`
- **sys** (11): `sys.killall_except_self`, `sys.set_assistive_touch`, `sys.set_autolock_time`, `sys.set_language`, `sys.set_reduce_motion`, `sys.set_reduce_motion_slide`, `sys.setegid`, `sys.seteuid`, `sys.setgid`, `sys.setpgid`, `sys.setuid`
- **thread** (3): `thread.exit`, `thread.set_strict_sleep`, `thread.yield`
- **touch** (2): `touch.set_show_pose`, `touch.show_pose`
- **ui_element_builtin** (3): `ui_element_builtin.clear_text`, `ui_element_builtin.scroll`, `ui_element_builtin.set_value`
- **utils** (3): `utils.add_contacts_start`, `utils.open_code_scanner`, `utils.video_to_album`
- **xpp** (7): `xpp.reload_ui`, `xpp.setup_ui`, `xpp.show_ui`, `xpp.ui_reload`, `xpp.ui_setup`, `xpp.ui_show`, `xpp.xui.setup`
- **alien** (3): `require('alien').byval`, `require('alien').funcptr`, `require('alien').load`
- **alien_c** (2): `require('alien_c').funcptr`, `require('alien_c').load`
- **argchecker** (1): `require('argchecker').bad_arg`
- **captcha_recognizer** (1): `require('captcha_recognizer').new`
- **copas** (3): `require('copas').receivePartial`, `require('copas').receivepartial`, `require('copas.ftp').get`
- **ev** (1): `require('ev').Child.new`
- **image.cv** (5): `require('image.cv').new_paddle_ocr`, `require('image.cv').new_paddle_yolov3`, `require('image.cv').new_paddle_yolov3_object_detector`, `require('image.cv').paddle_ocr`, `require('image.cv').paddle_ocr_init`
- **image.tess_ocr** (1): `require('image.tess_ocr').tess_ocr`
- **lpeg** (2): `require('lpeg').pcode`, `require('lpeg').ptree`
- **lpeglabel** (2): `require('lpeglabel').pcode`, `require('lpeglabel').ptree`
- **lsqlite3** (1): `require('lsqlite3').__newindex`
- **mobdebug** (1): `require('mobdebug').onexit`
- **mqtt** (2): `require('mqtt').run_sync`, `require('mqtt.luasocket_ssl').connect`
- **ncnn** (4): `require('ncnn').mask_iou`, `require('ncnn').proto_masks`, `require('ncnn').reshape_keypoints`, `require('ncnn').rotated_nms`
- **no_os_execute** (1): `require('no_os_execute').run_cmd`
- **openssl** (5): `require('openssl').bio.fd`, `require('openssl').bio.socket`, `require('openssl').lhash_read`, `require('openssl').rand_write`, `require('openssl').ssl.session_read`
- **paddleocr_onnx** (3): `require('paddleocr_onnx').create`, `require('paddleocr_onnx').new`, `require('paddleocr_onnx').open`
- **path** (2): `require('path').touch`, `require('path.module').touch`
- **posix** (13): `require('posix').gethostid`, `require('posix').hostid`, `require('posix').if_nametoindex`, `require('posix').setpid`, `require('posix').tcgetpgrp`, `require('posix').tcsetpgrp`, `require('posix._base').argerror`, `require('posix.deprecated').hostid`, `require('posix.sys.socket').if_nametoindex`, `require('posix.unistd').gethostid`, `require('posix.unistd').setpid`, `require('posix.unistd').tcgetpgrp`, `require('posix.unistd').tcsetpgrp`
- **socket** (14): `require('socket').connect4`, `require('socket').connect6`, `require('socket').dns.getnameinfo`, `require('socket').skip`, `require('socket').sleep`, `require('socket.core').dns.getnameinfo`, `require('socket.core').skip`, `require('socket.core').sleep`, `require('socket.ftp').command`, `require('socket.ftp').get`, `require('socket.ftp').open`, `require('socket.ftp').put`, `require('socket.http').open`, `require('socket.smtp').open`
- **sz** (14): `require('sz').ftp.cmd`, `require('sz').sqlite3.__newindex`, `require('sz').system.input_text`, `require('sz').system.killall_except_self`, `require('sz').system.set_assistive_touch`, `require('sz').system.set_autolock_time`, `require('sz').system.set_language`, `require('sz').system.set_reduce_motion`, `require('sz').system.set_reduce_motion_slide`, `require('sz').system.setegid`, `require('sz').system.seteuid`, `require('sz').system.setgid`, `require('sz').system.setpgid`, `require('sz').system.setuid`
- **ui_element** (1): `require('ui_element').clear_text`
- **unix** (15): `require('unix').chroot`, `require('unix').execl`, `require('unix').execve`, `require('unix').execvp`, `require('unix').exit`, `require('unix').ioctl`, `require('unix').rmdir`, `require('unix').setgid`, `require('unix').setgroups`, `require('unix').setpgid`, `require('unix').setrlimit`, `require('unix').setuid`, `require('unix').tcgetpgrp`, `require('unix').tcgetsid`, `require('unix').tcsetpgrp`
- **websocket** (1): `require('websocket.sync').extend`
- **yolo_backend_common** (3): `require('yolo_backend_common').load_nonempty_lines_from_file`, `require('yolo_backend_common').resolve_image_object`, `require('yolo_backend_common').resolve_label_path`
- **yolo_onnx** (3): `require('yolo_onnx').create`, `require('yolo_onnx').new`, `require('yolo_onnx').open`
- **đối tượng app.xxtouch.ui_element.snapshot** (1): `app.xxtouch.ui_element.snapshot:input_text`
- **đối tượng apple_ocr_request_object** (1): `apple_ocr_request_object:results`
- **đối tượng detect_rectangles_request_object** (1): `detect_rectangles_request_object:results`
- **đối tượng matrix_dict_object** (1): `matrix_dict_object:add_with_dict`

## UNVERIFIED: Chưa có mốc đối chiếu (769 / 5958)

- **(hàm toàn cục)** (229): `Block_release`, `CFAbsoluteTimeGetCurrent`, `CFRelease`, `CFRunLoopAddCommonMode`, `CFRunLoopAddObserver`, `CFRunLoopAddSource`, `CFRunLoopAddTimer`, `CFRunLoopContainsObserver`, `CFRunLoopContainsSource`, `CFRunLoopContainsTimer`, `CFRunLoopGetCurrent`, `CFRunLoopGetMain`, `CFRunLoopGetNextTimerFireDate`, `CFRunLoopIsWaiting`, `CFRunLoopObserverCreateWithHandler`, `CFRunLoopObserverDoesRepeat`, `CFRunLoopObserverGetActivities`, `CFRunLoopObserverGetOrder`, `CFRunLoopObserverInvalidate`, `CFRunLoopObserverIsValid`, `CFRunLoopPerformBlock`, `CFRunLoopRemoveObserver`, `CFRunLoopRemoveSource`, `CFRunLoopRemoveTimer`, `CFRunLoopRun`, `CFRunLoopRunInMode`, `CFRunLoopRunWithAutoreleasePool`, `CFRunLoopSourceCreate`, `CFRunLoopStop`, `CFRunLoopTimerCreateWithHandler`, `CFRunLoopTimerDoesRepeat`, `CFRunLoopTimerGetInterval`, `CFRunLoopTimerGetNextFireDate`, `CFRunLoopTimerGetOrder`, `CFRunLoopTimerInvalidate`, `CFRunLoopTimerIsValid`, `CFRunLoopTimerSetNextFireDate`, `CFRunLoopWakeUp`, `IOHIDEventAppendEvent`, `IOHIDEventCreateDigitizerEvent`, `IOHIDEventCreateDigitizerFingerEventWithQuality`, `IOHIDEventCreateKeyboardEvent`, `IOHIDEventGetAttributeData`, `IOHIDEventGetAttributeDataLength`, `IOHIDEventGetAttributeDataPtr`, `IOHIDEventGetChildren`, `IOHIDEventGetEventFlags`, `IOHIDEventGetFloatValue`, `IOHIDEventGetFloatValueWithOptions`, `IOHIDEventGetIntegerValue`, `IOHIDEventGetIntegerValueWithOptions`, `IOHIDEventGetParent`, `IOHIDEventGetSenderID`, `IOHIDEventGetTimeStamp`, `IOHIDEventGetType`, `IOHIDEventRemoveEvent`, `IOHIDEventSetAttributeData`, `IOHIDEventSetEventFlags`, `IOHIDEventSetFloatValue`, `IOHIDEventSetFloatValueWithOptions`, `IOHIDEventSetIntegerValue`, `IOHIDEventSetIntegerValueWithOptions`, `IOHIDEventSetSenderID`, `IOHIDEventSetTimeStamp`, `IOHIDEventSystemClientCreate`, `IOHIDEventSystemClientDispatchEvent`, `XXTHomeDirectory`, `addTSOcrDictEx`, `appBundlePath`, `appIsRunning`, `appKill`, `appRunning`, `autoreleasepool`, `autoreleasewrap`, `catchTouchPoint`, `checkScriptAuth`, `checkTable`, `clearPasteboard`, `clipText`, `closeApp`, `closeLog`, `copyText`, `cpdistributed_messaging_center_register_callback`, `cpdistributed_messaging_center_run_server`, `cpdistributed_messaging_center_send_message_and_receive_reply`, `cpdistributed_messaging_center_stop_server`, `crc32File`, `deepCopyTable`, `delFile`, `deviceIsAuth`, `deviceIsLock`, `dialogInput`, `dialogRet`, `dispatch_after`, `dispatch_async`, `dispatch_barrier_sync`, `dispatch_get_current_queue`, `dispatch_get_global_queue`, `dispatch_get_main_queue`, `dispatch_get_work_queue`, `dispatch_queue_attr_make_with_autorelease_frequency`, `dispatch_queue_attr_make_with_qos_class`, `dispatch_queue_create`, `dispatch_queue_create_with_target`, `dispatch_sync`, `findColorFuzzy`, `findColorInRegion`, `findColorInRegionFuzzy`, `findMultiColorInRegionFuzzy`, `findMultiColorInRegionFuzzyByTable`, `findMultiColorInRegionFuzzyExt`, `fix_xxt_dirs_permissions`, `frontAppBid`, `getAppName`, `getBacklightLevel`, `getColor`, `getColorRGB`, `getDeviceID`, `getDeviceType`, `getInstalledApps`, `getMemoryInfo`, `getNetIP`, `getNetTime`, `getOSType`, `getOSVer`, `getScreenColorBits`, `getScreenResolution`, `getScreenSize`, `getTSVer`, `getUserApp`, `getVPNStatus`, `getVersion`, `get_call_address`, `get_environ`, `get_exe_dir`, `get_exe_environ`, `get_exe_path`, `hid_event_register_callback`, `hid_recording`, `initLog`, `inputStr`, `inputText`, `int_to_pointer`, `ipaInstall`, `isColor`, `isDay`, `isFileExist`, `isFrontApp`, `jsonDecode`, `keepScreen`, `local_pose`, `local_toast`, `lockDevice`, `luaExitIfCall`, `mach_absolute_ms`, `mach_absolute_nano`, `mach_absolute_time`, `make_ptr_callable`, `make_ptr_readable`, `md5File`, `memory_read_str`, `memory_write_str`, `moveZoomIn`, `moveZoomOut`, `multiColor`, `new_block_to_wrap_funcptr`, `new_fixed_block_8`, `new_fixed_block_x`, `new_fixed_block_x_stret`, `notification_center_post`, `notification_center_register_callback`, `notifyVibrate`, `notify_post`, `objc_autorelease`, `objc_autoreleasePoolPop`, `objc_autoreleasePoolPush`, `objc_choose`, `objc_description`, `objc_getAssociatedObject`, `objc_release`, `objc_removeAssociatedObjects`, `objc_retain`, `objc_setAssociatedObject`, `objc_throw`, `objc_try_catch`, `objc_try_only`, `openURL`, `path_add_component`, `path_add_extension`, `path_by_appending_path_component`, `path_by_deleting_last_path_component`, `path_extension`, `path_last_component`, `path_remove_extension`, `path_remove_last_component`, `playAudio`, `plistRead`, `plistWrite`, `pointer_to_int`, `post_distributed_notification`, `randomTap`, `readFile`, `readFileString`, `readPasteboard`, `release_fixed_block`, `resetIDLETimer`, `rgbToInt`, `runApp`, `sb_ping`, `setAirplaneMode`, `setBacklightLevel`, `setRotationLockEnable`, `setWifiEnable`, `sha1File`, `sha256File`, `sha512File`, `snapAndSave`, `snapshotRegion`, `snapshotScreen`, `strSplit`, `userPath`, `wLog`, `whoAmI`, `writeFile`, `writeFileString`, `writePasteboard`, `x509_verify`, `xui_dialog_show`, `xxtouch_ping`
- **accelerometer** (5): `accelerometer.rotate_home_on_bottom`, `accelerometer.rotate_home_on_left`, `accelerometer.rotate_home_on_right`, `accelerometer.rotate_home_on_top`, `accelerometer.shake`
- **app** (10): `app.bids_for_pid`, `app.entitlements`, `app.idfv`, `app.info_for_pid`, `app.kill`, `app.launch`, `app.now_playing_bid`, `app.state_for_pid`, `app.team_id`, `app.type`
- **async_alert** (1): `async_alert.new`
- **clear** (1): `clear.memory`
- **coreml** (1): `coreml.is_vision_request`
- **debug** (4): `debug.getlocal`, `debug.getupvalue`, `debug.sethook`, `debug.setupvalue`
- **device** (21): `device.airplane_mode_off`, `device.airplane_mode_on`, `device.bluetooth_off`, `device.bluetooth_on`, `device.change_resolution`, `device.data_off`, `device.data_on`, `device.home_double_tap`, `device.home_tap`, `device.is_wifi_on`, `device.join_wifi_safe`, `device.list_scanned_wifi`, `device.reset_resolution`, `device.scan_wifi`, `device.stop_sound`, `device.volume`, `device.vpn_off`, `device.vpn_on`, `device.wifi_off`, `device.wifi_on`, `device.wifi_operation_info`
- **dpopen** (3): `dpopen.close`, `dpopen.isdpopen`, `dpopen.wclose`
- **ethconf** (1): `ethconf.set_config`
- **ffi** (1): `ffi.load`
- **file** (8): `file.crc32`, `file.is_dir`, `file.is_executable`, `file.is_file`, `file.is_readable`, `file.is_symlink`, `file.is_writable`, `file.sha256`
- **http** (26): `http.copy`, `http.copy_stream`, `http.delete_stream`, `http.head_stream`, `http.lock`, `http.lock_stream`, `http.mkcol`, `http.mkcol_stream`, `http.move`, `http.move_stream`, `http.options`, `http.options_stream`, `http.patch`, `http.patch_stream`, `http.post_stream`, `http.propfind`, `http.propfind_stream`, `http.proppatch`, `http.proppatch_stream`, `http.put_stream`, `http.request_stream`, `http.sse`, `http.trace`, `http.trace_stream`, `http.unlock`, `http.unlock_stream`
- **image** (5): `image.load_cgimage`, `image.load_matrix`, `image.load_uiimage`, `image.release_cgimage`, `image.release_uiimage`
- **json** (6): `json.decode_invalid_numbers`, `json.decode_max_depth`, `json.encode_invalid_numbers`, `json.encode_max_depth`, `json.encode_number_precision`, `json.encode_sparse_array`
- **lfs** (1): `lfs.chdir`
- **math** (2): `math.frexp`, `math.ldexp`
- **os** (1): `os.setlocale`
- **pasteboard** (1): `pasteboard.dump`
- **pos** (18): `pos.angleBetween`, `pos.angle_between`, `pos.cmpColor`, `pos.cmpMultiPosColor`, `pos.cmp_color`, `pos.compare_color`, `pos.dbclick`, `pos.distanceBetween`, `pos.distance_between`, `pos.double_click`, `pos.gmatchUI`, `pos.is`, `pos.isNotUI`, `pos.isUI`, `pos.polarProjection`, `pos.polar_projection`, `pos.touchMoveTo`, `pos.unpack`
- **profile** (3): `profile.fetch`, `profile.filter`, `profile.remove`
- **screen** (4): `screen.capture3`, `screen.is_kept`, `screen.set_dev_size`, `screen.surfbytes`
- **simple_http** (2): `simple_http.get`, `simple_http.post`
- **string** (7): `string.crc32`, `string.fromgbk`, `string.lzma`, `string.pad_end`, `string.pad_start`, `string.qr_encode`, `string.unlzma`
- **sys** (12): `sys.dismiss_alerts`, `sys.getegid`, `sys.getgid`, `sys.getpid`, `sys.getppid`, `sys.hide_keyboard`, `sys.remove_all_xattrs`, `sys.set_location_services`, `sys.set_personalized_advertising`, `sys.set_user_tracking`, `sys.sleep`, `sys.task0`
- **table** (1): `table.deep_print`
- **thread** (1): `thread.set_block`
- **touch** (3): `touch.init`, `touch.set_accuracy`, `touch.set_mode`
- **ui_element_builtin** (3): `ui_element_builtin.click`, `ui_element_builtin.expand`, `ui_element_builtin.set_checked`
- **utils** (2): `utils.close_code_scanner`, `utils.net_ip`
- **webview** (1): `webview.rect`
- **wificonf** (1): `wificonf.set_config`
- **xpp** (5): `xpp.dismiss_ui`, `xpp.ui_dismiss`, `xpp.xui.dismiss`, `xpp.xui.reload`, `xpp.xui.show`
- **CPDMsgCenter** (1): `require('CPDMsgCenter')`
- **argchecker** (4): `require('argchecker').check_value`, `require('argchecker').check_value_ex`, `require('argchecker').opt_value`, `require('argchecker').opt_value_ex`
- **cjson** (6): `require('cjson').decode_invalid_numbers`, `require('cjson').decode_max_depth`, `require('cjson').encode_invalid_numbers`, `require('cjson').encode_max_depth`, `require('cjson').encode_number_precision`, `require('cjson').encode_sparse_array`
- **cjson.safe** (6): `require('cjson.safe').decode_invalid_numbers`, `require('cjson.safe').decode_max_depth`, `require('cjson.safe').encode_invalid_numbers`, `require('cjson.safe').encode_max_depth`, `require('cjson.safe').encode_number_precision`, `require('cjson.safe').encode_sparse_array`
- **coxpcall** (1): `require('coxpcall').xpcall`
- **ddddocr** (1): `require('ddddocr').version`
- **ev** (8): `require('ev').Async.new`, `require('ev').IO.new`, `require('ev').Idle.new`, `require('ev').Loop.new`, `require('ev').Signal.new`, `require('ev').Stat.new`, `require('ev').Timer.new`, `require('ev').object_count`
- **image.cv** (1): `require('image.cv').stitch_long`
- **localization** (3): `require('localization').pin_current`, `require('localization').pin_script_current`, `require('localization').set_configured_language`
- **lyaml** (1): `require('lyaml.functional').iscallable`
- **make_print** (1): `require('make_print')`
- **minirsa** (6): `require('minirsa').private_decrypt`, `require('minirsa').private_encrypt`, `require('minirsa').private_sign`, `require('minirsa').public_decrypt`, `require('minirsa').public_encrypt`, `require('minirsa').public_verify`
- **ncnn** (2): `require('ncnn').net`, `require('ncnn').session`
- **no_os_execute** (1): `require('no_os_execute').system`
- **objc** (27): `require('objc').SEL`, `require('objc').addmethodimp`, `require('objc').block`, `require('objc').class_name`, `require('objc').classes`, `require('objc').classname`, `require('objc').dispatch.async`, `require('objc').dispatch.sync`, `require('objc').ipairs`, `require('objc').isa`, `require('objc').ivar`, `require('objc').ivars`, `require('objc').metaclass`, `require('objc').method`, `require('objc').methodimp`, `require('objc').methods`, `require('objc').new_block`, `require('objc').newblock`, `require('objc').newclass`, `require('objc').pairs`, `require('objc').properties`, `require('objc').property`, `require('objc').responds`, `require('objc').setmethodimp`, `require('objc').superclass`, `require('objc').tolua`, `require('objc').toobj`
- **openssl** (110): `require('openssl').FIPS_mode`, `require('openssl').asn1.get_object`, `require('openssl').asn1.new_object`, `require('openssl').asn1.new_string`, `require('openssl').asn1.new_utctime`, `require('openssl').asn1.txt2nid`, `require('openssl').base64`, `require('openssl').bio.accept`, `require('openssl').bio.connect`, `require('openssl').bio.dgram`, `require('openssl').bio.file`, `require('openssl').bio.filter`, `require('openssl').bio.pair`, `require('openssl').bn.__add`, `require('openssl').bn.__div`, `require('openssl').bn.__eq`, `require('openssl').bn.__lt`, `require('openssl').bn.__mod`, `require('openssl').bn.__mul`, `require('openssl').bn.__pow`, `require('openssl').bn.__sub`, `require('openssl').bn.__unm`, `require('openssl').bn.aprime`, `require('openssl').bn.bits`, `require('openssl').bn.divmod`, `require('openssl').bn.gcd`, `require('openssl').bn.invmod`, `require('openssl').bn.isneg`, `require('openssl').bn.isprime`, `require('openssl').bn.mod`, `require('openssl').bn.powmod`, `require('openssl').bn.rmod`, `require('openssl').bn.sub`, `require('openssl').bn.tonumber`, `require('openssl').cipher.cipher`, `require('openssl').cipher.decrypt`, `require('openssl').cipher.decrypt_new`, `require('openssl').cipher.encrypt`, `require('openssl').cipher.encrypt_new`, `require('openssl').cipher.get`, `require('openssl').cipher.list`, `require('openssl').cipher.new`, `require('openssl').clear_error`, `require('openssl').cms.EncryptedData_decrypt`, `require('openssl').cms.EncryptedData_encrypt`, `require('openssl').cms.compress`, `require('openssl').cms.decrypt`, `require('openssl').cms.digest_create`, `require('openssl').cms.digest_verify`, `require('openssl').cms.encrypt`, `require('openssl').cms.export`, `require('openssl').cms.new`, `require('openssl').cms.read`, `require('openssl').cms.sign`, `require('openssl').cms.uncompress`, `require('openssl').cms.verify`, `require('openssl').dh.generate_parameters`, `require('openssl').digest.get`, `require('openssl').digest.list`, `require('openssl').digest.new`, `require('openssl').digest.signInit`, `require('openssl').digest.verifyInit`, `require('openssl').ec.read`, `require('openssl').error`, `require('openssl').errors`, `require('openssl').hmac.hmac`, `require('openssl').hmac.new`, `require('openssl').kdf.derive`, `require('openssl').list`, `require('openssl').ocsp.basicresp_new`, `require('openssl').ocsp.certid_new`, `require('openssl').ocsp.request_new`, `require('openssl').ocsp.request_read`, `require('openssl').pkcs12.export`, `require('openssl').pkcs12.read`, `require('openssl').pkcs7.decrypt`, `require('openssl').pkcs7.encrypt`, `require('openssl').pkcs7.new`, `require('openssl').pkcs7.read`, `require('openssl').pkcs7.sign`, `require('openssl').pkcs7.verify`, `require('openssl').pkey.bits`, `require('openssl').pkey.ctx_new`, `require('openssl').pkey.decrypt`, `require('openssl').pkey.derive`, `require('openssl').pkey.encrypt`, `require('openssl').pkey.export`, `require('openssl').pkey.get_public`, `require('openssl').pkey.is_private`, `require('openssl').pkey.new`, `require('openssl').pkey.open`, `require('openssl').pkey.read`, `require('openssl').pkey.seal`, `require('openssl').pkey.sign`, `require('openssl').pkey.verify`, `require('openssl').rand_status`, `require('openssl').random`, `require('openssl').rsa.decrypt`, `require('openssl').rsa.encrypt`, `require('openssl').rsa.export`, `require('openssl').rsa.parse`, `require('openssl').rsa.read`, `require('openssl').rsa.sign`, `require('openssl').rsa.verify`, `require('openssl').srp.get_default_gN`, `require('openssl').ssl.ctx_new`, `require('openssl').ts.req_new`, `require('openssl').ts.resp_ctx_new`, `require('openssl').x509.new`, `require('openssl').x509.read`
- **paddleocr_ncnn** (6): `require('paddleocr_ncnn').backend_version`, `require('paddleocr_ncnn').create`, `require('paddleocr_ncnn').has_vulkan`, `require('paddleocr_ncnn').new`, `require('paddleocr_ncnn').open`, `require('paddleocr_ncnn').version`
- **path** (2): `require('path.fs').chdir`, `require('path.lfs.fs').chdir`
- **posix** (11): `require('posix').abort`, `require('posix').alarm`, `require('posix').killpg`, `require('posix').raise`, `require('posix.signal').killpg`, `require('posix.signal').raise`, `require('posix.signal').signal`, `require('posix.stdlib').abort`, `require('posix.sys').spawn`, `require('posix.unistd')._exit`, `require('posix.unistd').alarm`
- **re** (5): `require('re').compile`, `require('re').find`, `require('re').gsub`, `require('re').match`, `require('re').updatelocale`
- **relabel** (6): `require('relabel').calcline`, `require('relabel').compile`, `require('relabel').find`, `require('relabel').gsub`, `require('relabel').match`, `require('relabel').updatelocale`
- **spawn** (1): `require('spawn').system`
- **spawn.wait** (1): `require('spawn.wait').waitpid`
- **sz** (71): `require('sz').cjson.decode_invalid_numbers`, `require('sz').cjson.decode_max_depth`, `require('sz').cjson.encode_invalid_numbers`, `require('sz').cjson.encode_max_depth`, `require('sz').cjson.encode_number_precision`, `require('sz').cjson.encode_sparse_array`, `require('sz').cjson_safe.decode_invalid_numbers`, `require('sz').cjson_safe.decode_max_depth`, `require('sz').cjson_safe.encode_invalid_numbers`, `require('sz').cjson_safe.encode_max_depth`, `require('sz').cjson_safe.encode_number_precision`, `require('sz').cjson_safe.encode_sparse_array`, `require('sz').json.decode_invalid_numbers`, `require('sz').json.decode_max_depth`, `require('sz').json.encode_invalid_numbers`, `require('sz').json.encode_max_depth`, `require('sz').json.encode_number_precision`, `require('sz').json.encode_sparse_array`, `require('sz').pos.angleBetween`, `require('sz').pos.angle_between`, `require('sz').pos.cmpColor`, `require('sz').pos.cmpMultiPosColor`, `require('sz').pos.cmp_color`, `require('sz').pos.compare_color`, `require('sz').pos.dbclick`, `require('sz').pos.distanceBetween`, `require('sz').pos.distance_between`, `require('sz').pos.double_click`, `require('sz').pos.gmatchUI`, `require('sz').pos.is`, `require('sz').pos.isNotUI`, `require('sz').pos.isUI`, `require('sz').pos.polarProjection`, `require('sz').pos.polar_projection`, `require('sz').pos.touchMoveTo`, `require('sz').pos.unpack`, `require('sz').system.MGCopyAnswer`, `require('sz').system.available_memory`, `require('sz').system.clear_dir`, `require('sz').system.dlopen`, `require('sz').system.free_disk_space`, `require('sz').system.getegid`, `require('sz').system.getgid`, `require('sz').system.getpid`, `require('sz').system.getppid`, `require('sz').system.hide_keyboard`, `require('sz').system.kill`, `require('sz').system.killall`, `require('sz').system.localwifiaddr`, `require('sz').system.location_services`, `require('sz').system.memory_info`, `require('sz').system.mgcopyanswer`, `require('sz').system.net_time`, `require('sz').system.nohup`, `require('sz').system.personalized_advertising`, `require('sz').system.port`, `require('sz').system.reduce_motion`, `require('sz').system.reduce_motion_slide`, `require('sz').system.remove_all_xattrs`, `require('sz').system.respring`, `require('sz').system.rm_rf`, `require('sz').system.rnd`, `require('sz').system.set_location_services`, `require('sz').system.set_personalized_advertising`, `require('sz').system.set_user_tracking`, `require('sz').system.signal`, `require('sz').system.sleep`, `require('sz').system.task`, `require('sz').system.task0`, `require('sz').system.toast`, `require('sz').system.user_tracking`
- **table_deep** (2): `require('table_deep').deep_print`, `require('table_deep').dump_t`
- **ui_element** (2): `require('ui_element').expand`, `require('ui_element').observe`
- **ui_elerthelper** (2): `require('ui_elerthelper').disable`, `require('ui_elerthelper').enable`
- **unix** (18): `require('unix')._exit`, `require('unix').alarm`, `require('unix').arc4random_buf`, `require('unix').execlp`, `require('unix').fcntl`, `require('unix').fgetc`, `require('unix').fopen`, `require('unix').getc`, `require('unix').getenv`, `require('unix').getprogname`, `require('unix').kill`, `require('unix').mkpath`, `require('unix').open`, `require('unix').raise`, `require('unix').recvfromto`, `require('unix').sigtimedwait`, `require('unix').sigwait`, `require('unix').sleep`
- **yolo_backend_common** (1): `require('yolo_backend_common').load_class_names_from_file`
- **yolo_coreml** (3): `require('yolo_coreml').create`, `require('yolo_coreml').new`, `require('yolo_coreml').open`
- **yolo_ncnn** (1): `require('yolo_ncnn').new`
- **zlib** (4): `require('zlib').adler32`, `require('zlib').crc32`, `require('zlib').deflate`, `require('zlib').inflate`
- **đối tượng XXTNSPipePtrMeta** (3): `XXTNSPipePtrMeta:get_rfd`, `XXTNSPipePtrMeta:get_wfd`, `XXTNSPipePtrMeta:rclose`
- **đối tượng XXTNSTaskPtrMeta** (12): `XXTNSTaskPtrMeta:interrupt`, `XXTNSTaskPtrMeta:set_args`, `XXTNSTaskPtrMeta:set_env`, `XXTNSTaskPtrMeta:set_exe_path`, `XXTNSTaskPtrMeta:set_qos`, `XXTNSTaskPtrMeta:set_stderr`, `XXTNSTaskPtrMeta:set_stdin`, `XXTNSTaskPtrMeta:set_stdout`, `XXTNSTaskPtrMeta:set_work_dir`, `XXTNSTaskPtrMeta:termination_reason`, `XXTNSTaskPtrMeta:termination_status`, `XXTNSTaskPtrMeta:work_dir`
- **đối tượng XXTTask2PtrMeta** (14): `XXTTask2PtrMeta:interrupt`, `XXTTask2PtrMeta:set_args`, `XXTTask2PtrMeta:set_env`, `XXTTask2PtrMeta:set_exe_path`, `XXTTask2PtrMeta:set_gid`, `XXTTask2PtrMeta:set_pgid`, `XXTTask2PtrMeta:set_qos`, `XXTTask2PtrMeta:set_stderr`, `XXTTask2PtrMeta:set_stdin`, `XXTTask2PtrMeta:set_stdout`, `XXTTask2PtrMeta:set_work_dir`, `XXTTask2PtrMeta:termination_reason`, `XXTTask2PtrMeta:termination_status`, `XXTTask2PtrMeta:work_dir`
- **đối tượng async_alert{object}** (1): `async_alert{object}:dismiss`
- **đối tượng cffi_cdata_handle** (1): `cffi_cdata_handle:__eq`
- **đối tượng image_object** (5): `image_object:apple_register_translation`, `image_object:new_cgimage`, `image_object:new_uiimage`, `image_object:paddle_ocr`, `image_object:tess_ocr`
- **đối tượng pos{method}** (5): `pos{method}:__add`, `pos{method}:__concat`, `pos{method}:__len`, `pos{method}:__mod`, `pos{method}:__pow`
- **đối tượng proxy_session_object** (23): `proxy_session_object:copy_stream`, `proxy_session_object:delete_stream`, `proxy_session_object:form_urlencoded_to_table`, `proxy_session_object:head_stream`, `proxy_session_object:lock`, `proxy_session_object:lock_stream`, `proxy_session_object:mkcol`, `proxy_session_object:mkcol_stream`, `proxy_session_object:move_stream`, `proxy_session_object:options_stream`, `proxy_session_object:patch`, `proxy_session_object:patch_stream`, `proxy_session_object:post_stream`, `proxy_session_object:propfind`, `proxy_session_object:propfind_stream`, `proxy_session_object:proppatch`, `proxy_session_object:proppatch_stream`, `proxy_session_object:put_stream`, `proxy_session_object:request_stream`, `proxy_session_object:table_to_form_urlencoded`, `proxy_session_object:trace_stream`, `proxy_session_object:unlock`, `proxy_session_object:unlock_stream`

## TEST-SKIP: Chưa có bài kiểm nào gọi (685 / 5958)

- **(hàm toàn cục)** (35): `answer_call`, `appRun`, `changeSpeed`, `clearCookies`, `clearIDFAV`, `clearKeyChain`, `cloudOcrInit`, `cloudOcrTextEx`, `cpdistributed_messaging_center_run_server_on_current_thread`, `cpdistributed_messaging_center_send_message`, `ipaUninstall`, `logDebug`, `luaExit`, `lua_exit`, `msgtest`, `proc_queue_count_value`, `proc_queue_pop_value`, `reject_call`, `removeAllContactsFromAB`, `setAutoLockTime`, `setBTEnable`, `setCellularDataEnable`, `setDeviceOrient`, `setVPNEnable`, `setVolumeLevel`, `shakeDevice`, `showFloatButton`, `sign_block_copy_helper`, `sign_block_dispose_helper`, `sign_block_invoke`, `sysLog`, `unlockDevice`, `vibrator`, `xui_dialog_dismiss`, `xxtouch_start_watcher`
- **app** (1): `app.set_tcc`
- **clear** (1): `clear.pasteboard`
- **debug** (1): `debug.debug`
- **device** (10): `device.auto_brightness_on`, `device.is_airplane_on`, `device.is_auto_brightness_on`, `device.is_bluetooth_on`, `device.is_mute_on`, `device.is_reduce_motion_slide_on`, `device.mute_off`, `device.reduce_motion_slide_off`, `device.reduce_motion_slide_on`, `device.unlock_orien`
- **dpopen** (1): `dpopen.async_run_write`
- **file** (1): `file.path.find`
- **profile** (1): `profile.clear`
- **thread** (1): `thread.center_loop_set`
- **ui_element_builtin** (6): `ui_element_builtin.decrease`, `ui_element_builtin.increase`, `ui_element_builtin.input_text`, `ui_element_builtin.set_auto_restart_call_count_threshold`, `ui_element_builtin.set_text`, `ui_element_builtin.toggle`
- **utils** (1): `utils.clear_contacts_start`
- **vpnconf** (1): `vpnconf.selected`
- **js** (320): `AbortError`, `AbortSignal.any`, `AbortSignal.prototype.dispatchEvent`, `AbortSignal.prototype.removeEventListener`, `AbortSignal.timeout`, `Blob.prototype.bytes`, `Buffer.prototype.readUint16BE`, `Buffer.prototype.readUint16LE`, `Buffer.prototype.readUint32BE`, `Buffer.prototype.readUint32LE`, `Buffer.prototype.writeInt16BE`, `Buffer.prototype.writeUint16BE`, `Buffer.prototype.writeUint16LE`, `Buffer.prototype.writeUint32BE`, `Buffer.prototype.writeUint32LE`, `Buffer.prototype.writeUint8`, `BunboxStructLite.bool`, `BunboxStructLite.i64`, `BunboxStructLite.ptrAny`, `BunboxStructLite.setupStruct`, `CDefParser.SyntaxError`, `NSLog`, `ReadableByteStreamController`, `ReadableStream.prototype._cancelSteps`, `ReadableStream.prototype._close`, `ReadableStream.prototype.cancel`, `ReadableStreamBYOBReader`, `ReadableStreamBYOBRequest`, `ReadableStreamDefaultController`, `ReadableStreamDefaultReader`, `ReadableStreamDefaultReader.prototype.cancel`, `TransformStreamDefaultController`, `URL.prototype._updateSearchFromParams`, `URLSearchParams.prototype._parseString`, `URLSearchParams.prototype._resetFromString`, `URLSearchParams.prototype._syncToURL`, `WebSocket.Server`, `WritableStreamDefaultController`, `WritableStreamDefaultWriter`, `__jsc_eval_with_source`, `__jsc_native_bun_ffi.FFI_Int64`, `__jsc_native_bun_ffi.FFI_Int64.fromHiLo`, `__jsc_native_bun_ffi.FFI_Int64.prototype.and`, `__jsc_native_bun_ffi.FFI_Int64.prototype.cmp`, `__jsc_native_bun_ffi.FFI_Int64.prototype.gt`, `__jsc_native_bun_ffi.FFI_Int64.prototype.lt`, `__jsc_native_bun_ffi.FFI_Int64.prototype.mul`, `__jsc_native_bun_ffi.FFI_Int64.prototype.neg`, `__jsc_native_bun_ffi.FFI_Int64.prototype.shl`, `__jsc_native_bun_ffi.FFI_Int64.prototype.shr`, `__jsc_native_bun_ffi.FFI_Int64.prototype.toBigInt`, `__jsc_native_bun_ffi.FFI_Int64.prototype.toHex`, `__jsc_native_bun_ffi.FFI_Int64.prototype.xor`, `__jsc_native_bun_ffi.allocArrayBuffer`, `__jsc_native_bun_ffi.freeArrayBuffer`, `__jsc_native_bun_ffi.ptr64`, `__jsc_native_bun_ffi.read.i64`, `__jsc_native_bun_ffi.read.intptr`, `__jsc_native_bun_ffi.read.uint64`, `__jsc_native_bun_ffi.write.i64`, `__jsc_native_bun_ffi.write.intptr`, `__jsc_native_dns.Resolver.prototype.cancel`, `__jsc_native_dns.Resolver.prototype.resolve6`, `__jsc_native_dns.Resolver.prototype.resolveAny`, `__jsc_native_dns.Resolver.prototype.resolveCaa`, `__jsc_native_dns.Resolver.prototype.resolveCname`, `__jsc_native_dns.Resolver.prototype.resolveMx`, `__jsc_native_dns.Resolver.prototype.resolveNaptr`, `__jsc_native_dns.Resolver.prototype.resolveNs`, `__jsc_native_dns.Resolver.prototype.resolvePtr`, `__jsc_native_dns.Resolver.prototype.resolveSoa`, `__jsc_native_dns.Resolver.prototype.resolveSrv`, `__jsc_native_dns.Resolver.prototype.resolveTxt`, `__jsc_native_dns._resolve4WithServers`, `__jsc_native_dns._resolve6WithServers`, `__jsc_native_dns._resolveWithServers`, `__jsc_native_dns._reverseWithServers`, `__jsc_native_dns.promises.resolve6`, `__jsc_native_dns.promises.resolveAny`, `__jsc_native_dns.promises.resolveCaa`, `__jsc_native_dns.promises.resolveCname`, `__jsc_native_dns.promises.resolveMx`, `__jsc_native_dns.promises.resolveNaptr`, `__jsc_native_dns.promises.resolveNs`, `__jsc_native_dns.promises.resolvePtr`, `__jsc_native_dns.promises.resolveSoa`, `__jsc_native_dns.promises.resolveSrv`, `__jsc_native_dns.promises.resolveTxt`, `__jsc_native_dns.resolve6`, `__jsc_native_dns.resolveAny`, `__jsc_native_dns.resolveCaa`, `__jsc_native_dns.resolveCname`, `__jsc_native_dns.resolveMx`, `__jsc_native_dns.resolveNaptr`, `__jsc_native_dns.resolveNs`, `__jsc_native_dns.resolvePtr`, `__jsc_native_dns.resolveSoa`, `__jsc_native_dns.resolveSrv`, `__jsc_native_dns.resolveTxt`, `__jsc_native_fs.FSWatcher`, `__jsc_native_fs.FileHandle`, `__jsc_native_fs.ReadStream`, `__jsc_native_fs.WriteStream`, `__jsc_native_fs.access`, `__jsc_native_fs.appendFile`, `__jsc_native_fs.chmod`, `__jsc_native_fs.chown`, `__jsc_native_fs.chownSync`, `__jsc_native_fs.copyFile`, `__jsc_native_fs.cp`, `__jsc_native_fs.fdatasync`, `__jsc_native_fs.fstat`, `__jsc_native_fs.fsync`, `__jsc_native_fs.ftruncate`, `__jsc_native_fs.lchmod`, `__jsc_native_fs.lchmodSync`, `__jsc_native_fs.lchown`, `__jsc_native_fs.lchownSync`, `__jsc_native_fs.link`, `__jsc_native_fs.lstat`, `__jsc_native_fs.lutimes`, `__jsc_native_fs.lutimesSync`, `__jsc_native_fs.mkdir`, `__jsc_native_fs.mkdtemp`, `__jsc_native_fs.opendir`, `__jsc_native_fs.promises.access`, `__jsc_native_fs.promises.appendFile`, `__jsc_native_fs.promises.chmod`, `__jsc_native_fs.promises.chown`, `__jsc_native_fs.promises.copyFile`, `__jsc_native_fs.promises.lchmod`, `__jsc_native_fs.promises.lchown`, `__jsc_native_fs.promises.link`, `__jsc_native_fs.promises.lstat`, `__jsc_native_fs.promises.lutimes`, `__jsc_native_fs.promises.mkdir`, `__jsc_native_fs.promises.mkdtemp`, `__jsc_native_fs.promises.readdir`, `__jsc_native_fs.promises.readlink`, `__jsc_native_fs.promises.realpath`, `__jsc_native_fs.promises.rename`, `__jsc_native_fs.promises.rm`, `__jsc_native_fs.promises.rmdir`, `__jsc_native_fs.promises.symlink`, `__jsc_native_fs.promises.truncate`, `__jsc_native_fs.promises.unlink`, `__jsc_native_fs.promises.utimes`, `__jsc_native_fs.promises.writeFile`, `__jsc_native_fs.readdir`, `__jsc_native_fs.readlink`, `__jsc_native_fs.realpath`, `__jsc_native_fs.rename`, `__jsc_native_fs.rm`, `__jsc_native_fs.rmdir`, `__jsc_native_fs.symlink`, `__jsc_native_fs.truncate`, `__jsc_native_fs.unlink`, `__jsc_native_fs.utimes`, `__jsc_native_fs.writeFile`, `__jsc_native_http.ClientRequest`, `__jsc_native_http.IncomingMessage`, `__jsc_native_http.Server`, `__jsc_native_http.ServerResponse`, `__jsc_native_net.BlockList.isBlockList`, `__jsc_native_net.Server`, `__jsc_native_net.createConnection`, `__node_internal.defineErrorCode`, `__node_internal.errInvalidArgType`, `__node_internal.errMissingArgs`, `__node_internal.errOutOfRange`, `__node_internal.isThenable`, `__node_internal.received`, `_arrayLikeToArray`, `_createForOfIteratorHelperLoose`, `_defineProperties`, `_toPrimitive`, `_unsupportedIterableToArray`, `assert.AssertionError`, `assert.doesNotReject`, `assert.notDeepEqual`, `assert.rejects`, `assert.strict`, `assert.strict.AssertionError`, `assert.strict.doesNotReject`, `assert.strict.notDeepEqual`, `assert.strict.rejects`, `assert.strict.strict`, `asyncGeneratorStep`, `bun_ffi.FFI_Int64`, `bun_ffi._cleanup`, `bun_ffi.abi`, `bun_ffi.allocArrayBuffer`, `bun_ffi.buffer`, `bun_ffi.freeArrayBuffer`, `bun_ffi.gc`, `bun_ffi.istype`, `bun_ffi.ptr64`, `bun_ffi.tonumber`, `confirm`, `console.count`, `console.countReset`, `console.debug`, `console.dir`, `console.dirxml`, `console.group`, `console.groupCollapsed`, `console.groupEnd`, `console.info`, `console.profile`, `console.profileEnd`, `console.record`, `console.recordEnd`, `console.screenshot`, `console.table`, `console.takeHeapSnapshot`, `console.time`, `console.timeEnd`, `console.timeLog`, `console.timeStamp`, `console.trace`, `console.warn`, `module form-data`, `module node:form-data`, `proc_dict_run`, `proc_queue_count_value`, `proc_queue_pop_back`, `proc_queue_pop_front`, `proc_queue_pop_value`, `proc_queue_push_back`, `proc_queue_push_front`, `proc_queue_read`, `process.exit`, `prompt`, `require(form-data).prototype._ensureStarted`, `require(form-data).prototype._generateBoundary`, `require(form-data).prototype._getContentDisposition`, `require(form-data).prototype._lastBoundary`, `require(form-data).prototype._lengthRetriever`, `require(form-data).prototype._multiPartHeader`, `require(form-data).prototype._pumpQueue`, `require(form-data).prototype._pumpStream`, `require(form-data).prototype._trackLength`, `require(form-data).prototype.getBoundary`, `require(internal/http_lookup).getHostname`, `require(internal/http_lookup).replaceHostInOptions`, `require(internal/http_lookup).replaceHostInUrl`, `require(internal/lookup).defaultLookup`, `require(internal/lookup).resolveHost`, `require(internal/lookup).wrapSend`, `require(internal/net_utils).badPort`, `require(internal/net_utils).copyOwn`, `require(internal/net_utils).invalidArgType`, `require(internal/net_utils).makeRangeError`, `require(internal/net_utils).makeTypeError`, `require(internal/net_utils).missingArgs`, `require(internal/net_utils).normalizeFamily`, `require(internal/net_utils).normalizePort`, `require(internal/net_utils).setErrorCode`, `require(internal/net_utils).typeName`, `require(internal/net_utils).validateFunction`, `require(module).wrap`, `require(os).arch`, `require(os).availableParallelism`, `require(os).cpus`, `require(os).endianness`, `require(os).freemem`, `require(os).getPriority`, `require(os).homedir`, `require(os).hostname`, `require(os).loadavg`, `require(os).machine`, `require(os).networkInterfaces`, `require(os).platform`, `require(os).setPriority`, `require(os).tmpdir`, `require(os).totalmem`, `require(os).userInfo`, `require(stream).Stream`, `require(stream).isDestroyed`, `require(stream).isWritable`, `require(stream).setDefaultHighWaterMark`, `require(stream/web).ReadableByteStreamController`, `require(stream/web).ReadableStreamBYOBReader`, `require(stream/web).ReadableStreamBYOBRequest`, `require(stream/web).ReadableStreamDefaultController`, `require(stream/web).ReadableStreamDefaultReader`, `require(stream/web).TransformStreamDefaultController`, `require(stream/web).WritableStreamDefaultController`, `require(stream/web).WritableStreamDefaultWriter`, `require(tls).Server`, `require(tls).TLSSocket`, `require(tls).createSecureContext`, `require.getBaseDir`, `require.setBaseDir`, `timers.promises.scheduler.yield`, `util.createProxyObject`, `util.deprecate`, `util.formatWithOptions`, `util.isBoolean`, `util.isFunction`, `util.isNull`, `util.isNullOrUndefined`, `util.isNumber`, `util.isObject`, `util.isPrimitive`, `util.isString`, `util.isSymbol`, `util.isUndefined`, `util.types.isBigInt64Array`, `util.types.isBigUint64Array`, `util.types.isFloat32Array`, `util.types.isFloat64Array`, `util.types.isInt16Array`, `util.types.isInt32Array`, `util.types.isInt8Array`, `util.types.isSymbol`, `util.types.isUint16Array`, `util.types.isUint32Array`, `util.types.isUint8ClampedArray`, `util.types.isWeakSet`
- **LuaPanda** (87): `require('LuaPanda').BP`, `require('LuaPanda').IsMeetCondition`, `require('LuaPanda').SendMsgWithStack`, `require('LuaPanda').bindServer`, `require('LuaPanda').breakpointTestInfo`, `require('LuaPanda').changeCoroutineHookState`, `require('LuaPanda').changeCoroutinesHookState`, `require('LuaPanda').changeHookState`, `require('LuaPanda').changePotToSep`, `require('LuaPanda').changeRunState`, `require('LuaPanda').checkCurrentLayerisLua`, `require('LuaPanda').checkHasBreakpoint`, `require('LuaPanda').checkRealHitBreakpoint`, `require('LuaPanda').checkSameNameVar`, `require('LuaPanda').checkfuncHasBreakpoint`, `require('LuaPanda').clearData`, `require('LuaPanda').clearEnv`, `require('LuaPanda').connectSuccess`, `require('LuaPanda').createSetValueRetTable`, `require('LuaPanda').createWatchedVariableInfo`, `require('LuaPanda').dataProcess`, `require('LuaPanda').debug_hook`, `require('LuaPanda').debugger_wait_msg`, `require('LuaPanda').disconnect`, `require('LuaPanda').doctor`, `require('LuaPanda').fakeBreakPointCache`, `require('LuaPanda').fileExists`, `require('LuaPanda').findTableVar`, `require('LuaPanda').formatOpath`, `require('LuaPanda').formatPathCache`, `require('LuaPanda').genUnifiedPath`, `require('LuaPanda').getBaseInfo`, `require('LuaPanda').getBreaks`, `require('LuaPanda').getCacheFormatPath`, `require('LuaPanda').getCallbackId`, `require('LuaPanda').getCurrentFunctionStackLevel`, `require('LuaPanda').getFilenameFromPath`, `require('LuaPanda').getGlobalVariable`, `require('LuaPanda').getInfo`, `require('LuaPanda').getMsgTable`, `require('LuaPanda').getPath`, `require('LuaPanda').getSpecificFunctionStackLevel`, `require('LuaPanda').getStackTable`, `require('LuaPanda').getTableMemberNum`, `require('LuaPanda').getUpValueVariable`, `require('LuaPanda').getVariable`, `require('LuaPanda').getVariableRef`, `require('LuaPanda').getWatchedVariable`, `require('LuaPanda').isHitBreakpoint`, `require('LuaPanda').isInMain`, `require('LuaPanda').printToConsole`, `require('LuaPanda').printToVSCode`, `require('LuaPanda').processExp`, `require('LuaPanda').processWatchedExp`, `require('LuaPanda').reConnect`, `require('LuaPanda').reGetSock`, `require('LuaPanda').real_hook_process`, `require('LuaPanda').receiveMessage`, `require('LuaPanda').replaceCoroutineFuncs`, `require('LuaPanda').revFindString`, `require('LuaPanda').revSubString`, `require('LuaPanda').sendLuaMemory`, `require('LuaPanda').sendMsg`, `require('LuaPanda').serializeTable`, `require('LuaPanda').setCacheFormatPath`, `require('LuaPanda').setCallbackId`, `require('LuaPanda').setGlobal`, `require('LuaPanda').setLocal`, `require('LuaPanda').setUpvalue`, `require('LuaPanda').setVariableValue`, `require('LuaPanda').showEnv`, `require('LuaPanda').sockConnect`, `require('LuaPanda').start`, `require('LuaPanda').startServer`, `require('LuaPanda').stopAttach`, `require('LuaPanda').stringSplit`, `require('LuaPanda').testBreakpoint`, `require('LuaPanda').tools.base64decode`, `require('LuaPanda').tools.base64encode`, `require('LuaPanda').tools.createJson`, `require('LuaPanda').tools.getFileSource`, `require('LuaPanda').tools.printTable`, `require('LuaPanda').tools.serializeTable`, `require('LuaPanda').tools.show`, `require('LuaPanda').trim`, `require('LuaPanda').truncatedPath`, `require('LuaPanda').tryRequireClib`
- **alerthelper** (1): `require('alerthelper').clearRules`
- **cURL** (1): `require('cURL.impl.cURL')`
- **captcha_recognizer** (3): `require('captcha_recognizer').Slider`, `require('captcha_recognizer').providers`, `require('captcha_recognizer').version`
- **copas** (6): `require('copas').debug.socket`, `require('copas').dohandshake`, `require('copas.ftp').command`, `require('copas.ftp').put`, `require('copas.http').open`, `require('copas.smtp').send`
- **dm** (20): `require('dm').FindMatrix`, `require('dm').FindStr`, `require('dm').LoadDict`, `require('dm').Ocr`, `require('dm').SetDict`, `require('dm').SetPath`, `require('dm').UseDict`, `require('dm').findMatrix`, `require('dm').findStr`, `require('dm').find_matrix`, `require('dm').find_str`, `require('dm').loadDict`, `require('dm').load_dict`, `require('dm').ocr`, `require('dm').setDict`, `require('dm').setPath`, `require('dm').set_dict`, `require('dm').set_path`, `require('dm').useDict`, `require('dm').use_dict`
- **image.cv** (7): `require('image.cv').detect_templates`, `require('image.cv').find_polygon`, `require('image.cv').find_shapes`, `require('image.cv').fit_ellipse_ams`, `require('image.cv').fit_ellipse_direct`, `require('image.cv').imgproc.fit_ellipse_ams`, `require('image.cv').imgproc.fit_ellipse_direct`
- **lcurl** (2): `require('lcurl').__getregistry`, `require('lcurl').init`
- **lcurl.safe** (2): `require('lcurl.safe').__getregistry`, `require('lcurl.safe').init`
- **mobdebug** (16): `require('mobdebug').basedir`, `require('mobdebug').connect`, `require('mobdebug').coro`, `require('mobdebug').done`, `require('mobdebug').handle`, `require('mobdebug').listen`, `require('mobdebug').loop`, `require('mobdebug').moai`, `require('mobdebug').off`, `require('mobdebug').on`, `require('mobdebug').output`, `require('mobdebug').pause`, `require('mobdebug').removebreakpoint`, `require('mobdebug').scratchpad`, `require('mobdebug').setbreakpoint`, `require('mobdebug').start`
- **mqtt** (4): `require('mqtt.luasocket_ssl').shutdown`, `require('mqtt.protocol').parse_packet_connect_input`, `require('mqtt.protocol4')._parse_packet_connect_continue`, `require('mqtt.protocol5')._parse_packet_connect_continue`
- **no_os_execute** (1): `require('no_os_execute').respring`
- **objc** (4): `require('objc').throw`, `require('objc').try`, `require('objc').try_catch`, `require('objc').trycatch`
- **onnxruntime** (1): `require('onnxruntime').matmul`
- **openssl** (2): `require('openssl').bn.__gc`, `require('openssl').bn.__tostring`
- **path** (3): `require('path').remove_impl`, `require('path.findfile').load`, `require('path.module').remove_impl`
- **posix** (13): `require('posix').openpty`, `require('posix._base').argscheck`, `require('posix._strict')`, `require('posix.fcntl').fcntl`, `require('posix.fcntl').open`, `require('posix.poll').poll`, `require('posix.sys.msg').msgget`, `require('posix.sys.resource').getrlimit`, `require('posix.sys.resource').setrlimit`, `require('posix.sys.time').gettimeofday`, `require('posix.sys.times').times`, `require('posix.sys.utsname').uname`, `require('posix.util').openpty`
- **secureview** (4): `require('secureview').add_subview`, `require('secureview').create`, `require('secureview').set_ignores_hit`, `require('secureview').set_secure`
- **slaxdom** (6): `require('slaxdom')._call.attribute`, `require('slaxdom')._call.closeElement`, `require('slaxdom')._call.comment`, `require('slaxdom')._call.pi`, `require('slaxdom')._call.startElement`, `require('slaxdom')._call.text`
- **slaxml** (6): `require('slaxml')._call.attribute`, `require('slaxml')._call.closeElement`, `require('slaxml')._call.comment`, `require('slaxml')._call.pi`, `require('slaxml')._call.startElement`, `require('slaxml')._call.text`
- **socket** (13): `require('socket').__unload`, `require('socket').sinkt.close-when-done`, `require('socket').sinkt.default`, `require('socket').sinkt.http-chunked`, `require('socket').sinkt.keep-open`, `require('socket').sourcet.by-length`, `require('socket').sourcet.default`, `require('socket').sourcet.http-chunked`, `require('socket').sourcet.until-closed`, `require('socket.core').__unload`, `require('socket.ftp').genericform`, `require('socket.http').genericform`, `require('socket.serial')`
- **spawn** (1): `require('spawn').start`
- **spawn.posix** (2): `require('spawn.posix').new_attr`, `require('spawn.posix').spawn`
- **ssl** (26): `require('ssl.context').checkkey`, `require('ssl.context').create`, `require('ssl.context').loadcert`, `require('ssl.context').loadkey`, `require('ssl.context').locations`, `require('ssl.context').setalpn`, `require('ssl.context').setalpncb`, `require('ssl.context').setcipher`, `require('ssl.context').setciphersuites`, `require('ssl.context').setclientpskcb`, `require('ssl.context').setcurve`, `require('ssl.context').setcurveslist`, `require('ssl.context').setdepth`, `require('ssl.context').setdhparam`, `require('ssl.context').setmode`, `require('ssl.context').setoptions`, `require('ssl.context').setpskhint`, `require('ssl.context').setserverpskcb`, `require('ssl.context').setverify`, `require('ssl.core').compression`, `require('ssl.core').copyright`, `require('ssl.core').create`, `require('ssl.core').info`, `require('ssl.core').setfd`, `require('ssl.core').setmethod`, `require('ssl.https').tcp`
- **sz** (2): `require('sz').ftp.try_connect`, `require('sz').system.btmac`
- **ui_element** (6): `require('ui_element').decrease`, `require('ui_element').increase`, `require('ui_element').input_text`, `require('ui_element').set_auto_restart_call_count_threshold`, `require('ui_element').set_text`, `require('ui_element').toggle`
- **unix** (1): `require('unix').setsid`
- **websocket** (5): `require('websocket.ev_common').async_send`, `require('websocket.ev_common').message_io`, `require('websocket.server_copas').listen`, `require('websocket.server_ev').listen`, `require('websocket.tools').generate_key`
- **yolo_backend_common** (1): `require('yolo_backend_common').resolve_image_input`
- **đối tượng :sqlite3** (1): `:sqlite3:__tostring`
- **đối tượng :sqlite3:ctx** (1): `:sqlite3:ctx:__tostring`
- **đối tượng :sqlite3:vm** (1): `:sqlite3:vm:__tostring`
- **đối tượng DIR*** (1): `DIR*:rewind`
- **đối tượng FILE*** (1): `FILE*:__tostring`
- **đối tượng SSL:Certificate** (3): `SSL:Certificate:getsignaturename`, `SSL:Certificate:serial`, `SSL:Certificate:setencode`
- **đối tượng app.xxtouch.ui_element.snapshot** (3): `app.xxtouch.ui_element.snapshot:clear_text`, `app.xxtouch.ui_element.snapshot:decrease`, `app.xxtouch.ui_element.snapshot:set_checked`
- **đối tượng cffi_cdata_handle** (18): `cffi_cdata_handle:__band`, `cffi_cdata_handle:__bnot`, `cffi_cdata_handle:__bor`, `cffi_cdata_handle:__bxor`, `cffi_cdata_handle:__concat`, `cffi_cdata_handle:__div`, `cffi_cdata_handle:__idiv`, `cffi_cdata_handle:__le`, `cffi_cdata_handle:__lt`, `cffi_cdata_handle:__mod`, `cffi_cdata_handle:__mul`, `cffi_cdata_handle:__pairs`, `cffi_cdata_handle:__pow`, `cffi_cdata_handle:__shl`, `cffi_cdata_handle:__shr`, `cffi_cdata_handle:__sub`, `cffi_cdata_handle:__tostring`, `cffi_cdata_handle:__unm`
- **đối tượng cffi_lib_handle** (2): `cffi_lib_handle:__newindex`, `cffi_lib_handle:__tostring`
- **đối tượng color{method}** (1): `color{method}:__tostring`
- **đối tượng coreml_model_request_object** (1): `coreml_model_request_object:output_features`
- **đối tượng coreml_vision_request_object** (1): `coreml_vision_request_object:output_features`
- **đối tượng cv.mat** (1): `cv.mat:__tostring`
- **đối tượng matrix_dict_object** (1): `matrix_dict_object:add_with_file`
- **đối tượng pos{method}** (1): `pos{method}:__tostring`
- **đối tượng regex_t** (1): `regex_t:__tostring`
- **đối tượng uimatcher** (2): `uimatcher:__len`, `uimatcher:__tostring`
- **web** (19): `GET /download_encript`, `POST /clear_all`, `POST /close_remote_access`, `POST /encript_file`, `POST /halt`, `POST /reboot2`, `POST /respring`, `POST /restart`, `POST /set_click_volume_down_action`, `POST /set_hold_volume_down_action`, `POST /set_no_low_power_alert_on`, `POST /set_no_need_pushid_alert_off`, `POST /set_no_need_pushid_alert_on`, `POST /set_no_nosim_alert_off`, `POST /set_record_volume_down_off`, `POST /set_record_volume_down_on`, `POST /uicache`, `POST /update_deb`, `UDP broadcast-to-port-46953`

## Bảng đầy đủ

- [Biến toàn cục](api/matrix-global.md): 1600 dòng
- [Mô-đun qua require](api/matrix-module.md): 2674 dòng
- [Phương thức của đối tượng](api/matrix-object.md): 1074 dòng
- [Môi trường JavaScript (jscore)](api/matrix-js.md): 1450 dòng
- [Điểm gọi qua web](api/matrix-web.md): 72 dòng
- [Hằng số, bảng, biến](api/matrix-constants.md): 4650 tên
