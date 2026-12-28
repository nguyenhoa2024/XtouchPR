<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Bảng đối chiếu từng lệnh — bản gốc 1.3.8-20261225 và XtouchPR

Sinh bằng `scripts/api_matrix.py` từ dữ liệu trong `docs/api/`: danh sách tên lấy từ chính hai bản gốc và từ engine của ta, bằng chứng kiểm là **lượt gọi thật** ghi trong lúc chạy bài kiểm trên PC (engine gắn bộ ghi, `tests/apitrace/`), không phải tìm chữ. Riêng nhóm JavaScript và web, cột bài kiểm lấy từ mã của bài kiểm.
“iPhone đạt” là bộ kiểm `tests/device/*` của bản 0.49 (53) ngày 2026-12-28; những gì sửa sau bản đó mới chạy trên PC.

## Số đếm

Mẫu số: **5958 lệnh gọi được của bản gốc mới** (hàm, phương thức, điểm gọi web). Tên cũ và tên riêng của XtouchPR đếm riêng bên dưới.

| Trạng thái | Biến toàn cục | Mô-đun qua require | Phương thức của đối tượng | Môi trường JavaScript (jscore) | Điểm gọi qua web | Tổng / 5958 | Nghĩa |
|---|---:|---:|---:|---:|---:|---:|---|
| FULL-VERIFIED | 273 | 33 | 27 | 0 | 0 | 333 | chạy đúng trên PC và trên iPhone (0.49), có mốc đối chiếu với bản gốc hoặc tài liệu |
| TEST-PASS | 787 | 2194 | 571 | 1248 | 69 | 4869 | đã được bài kiểm gọi và chạy đúng ở nơi ghi trong cột kết quả |
| UNVERIFIED | 115 | 21 | 4 | 0 | 0 | 140 | bài kiểm chạy đúng, nhưng chưa có mốc đối chiếu nào với bản gốc hay tài liệu công khai, hoặc tài liệu ghi rõ là chưa đối chiếu |
| MISMATCH | 3 | 13 | 7 | 0 | 0 | 23 | có và chạy, khác bản gốc ở chỗ đã ghi |
| INCOMPLETE | 5 | 7 | 0 | 3 | 0 | 15 | có và chạy, còn một phần chưa làm |
| SOURCE-READY | 63 | 65 | 5 | 0 | 0 | 133 | bài kiểm mới chỉ gọi với đối số sai (kiểm câu lỗi), chưa có lượt gọi đúng |
| DEVICE-TEST-PENDING | 15 | 6 | 4 | 0 | 0 | 25 | trên PC chỉ trả lời “không có iOS”; cần chạy trên máy và chưa có bài kiểm trên máy |
| ENTITLEMENT-PENDING | 0 | 0 | 0 | 0 | 0 | 0 | mã đã có, chờ quyền Apple |
| TEST-SKIP | 15 | 175 | 17 | 56 | 3 | 266 | có mã, chưa bài kiểm nào gọi tới |
| PLATFORM-UNSUPPORTED | 0 | 0 | 0 | 0 | 0 | 0 | iOS không cho làm |
| TEST-FAIL | 0 | 0 | 0 | 0 | 0 | 0 | bài kiểm thất bại |
| MISSING | 10 | 1 | 0 | 143 | 0 | 154 | bản gốc mới có, XtouchPR không có |
| **Tổng** | 1286 | 2515 | 635 | 1450 | 72 | 5958 | |

| Số | Đếm được | Mẫu số |
|---|---:|---:|
| Tên gọi được trong script (toàn cục, mô-đun, đối tượng) | 4436 | 5958 |
| — trong đó số hàm khác nhau (một hàm có thể mang nhiều tên) | 3561 | 4436 |
| — có trong XtouchPR | 4425 | 4436 |
| TEST-PASS của nhóm JavaScript và web: đọc mã bài kiểm, không ghi lượt gọi | 1317 | 4869 |
| — được bài kiểm trên PC gọi và trả kết quả | 3975 | 4436 |
| — được bộ kiểm trên iPhone gọi | 431 | 4436 |
| Mới so với bản gốc cũ (NEW) | 494 | 4436 |
| Đổi hành vi so với bản gốc cũ, có ghi trong tài liệu (CHANGED) | 0 | 4436 |
| Bản gốc mới đã bỏ (REMOVED) | 11 | 3953 |
| Cần quyền Apple | 96 | 4436 |
| Tên riêng của XtouchPR (bản gốc không có) | 942 | 942 |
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
| matrix | 8 | 0 | 0 | 0.49 (53) | máy thử thứ hai |
| net | 28 | 0 | 0 | 0.49 (53) | cả hai máy |
| root | 93 | 0 | 0 | 0.49 (53) | cả hai máy |
| rootsys | 27 | 0 | 0 | 0.49 (53) | cả hai máy |
| screen | 34 | 0 | 0 | 0.49 (53) | cả hai máy |
| std | 39 | 0 | 0 | 0.49 (53) | cả hai máy |
| sysmisc | 10 | 0 | 0 | 0.49 (53) | cả hai máy |
| system | 57 | 0 | 0 | 0.49 (53) | cả hai máy |
| ts | 35 | 0 | 0 | 0.49 (53) | cả hai máy |

## MISSING: Còn thiếu (154 / 5958)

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
| `__jsc_native_key.down` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_key.up` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
| `__jsc_native_log` | nửa trong của runtime bản gốc; mô-đun công khai cùng việc đã có (docs/ORIGINAL-20261225.md “jscore: Chưa làm”) |  |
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
| `require('showUI')` | chờ chủ dự án quyết định; mở giao diện nên không hỏi được bản gốc (docs/ORIGINAL-20261225.md dòng 1260) |  |

## INCOMPLETE: Chưa đủ (15 / 5958)

| Lệnh | Còn thiếu gì | Mã nguồn |
|---|---|---|
| `msgtest` | lời gọi đúng trả nil và lý do; bản gốc trả true mà không có tài liệu nói nó làm gì (tests/compat/matrix_more.lua) | Lua/compat/ffi_system.c:704 |
| `ui_element_builtin.find` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `ui_element_builtin.find_all` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `ui_element_builtin.get_ui_snapshot_once` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `ui_element_builtin.snapshot` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |
| `require(form-data).prototype._ensureStarted` | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) | Lua/compat/jsnode, Lua/compat/ffi_js*.c |
| `require(form-data).prototype._pumpQueue` | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) | Lua/compat/jsnode, Lua/compat/ffi_js*.c |
| `require(form-data).prototype._pumpStream` | nửa trong của luồng gửi: gọi thẳng thì báo lỗi rõ; append, pipe, submit, getBuffer không cần chúng (Lua/compat/jsnode/form-data.js) | Lua/compat/jsnode, Lua/compat/ffi_js*.c |
| `require('image.cv').videoio.open_writer` | trên PC chỉ có MJPG; MP4/MOV do AVFoundation, chỉ có trên iOS (docs/ORIGINAL-20261225.md “videoio”) | Lua/compat/image_cv_video.lua:185 → Lua/compat/image_cv.c:106 |
| `require('lcurl').easy` | không có TLS-SRP (mbedTLS không hỗ trợ) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:106 |
| `require('lcurl.safe').easy` | không có TLS-SRP (mbedTLS không hỗ trợ) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:82 |
| `require('ssl.context').setdane` | báo “DANE is not supported”: mbedTLS không có DANE, bản gốc (OpenSSL) nhận (tests/compat_net/matrix_ssl.lua) | third_party/luasec/luasec_mbedtls.c:291 |
| `require('ui_element').find` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `require('ui_element').find_all` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:442 → Lua/compat/input.lua:40 |
| `require('ui_element').snapshot` | chưa trả minValue, maxValue của thanh trượt (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |

## MISMATCH: Khác bản gốc (23 / 5958)

| Lệnh | Còn thiếu gì | Mã nguồn |
|---|---|---|
| `file.insert_lines` | đối số sai: bản gốc báo lỗi sau khi đã làm hỏng tệp, ở đây báo trước (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/std.lua:181 → Lua/handbook/handbook.lua:375 |
| `file.unzip` | tên có dấu giữ dạng trong tệp zip, bản gốc ghi dạng tách NFD (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 |
| `sys.ctlbyname` | tên không có: bản gốc ném “not enough memory”, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md dòng 1385) | iOS/AutoBridge.c:7500 |
| `require('image.cv').stitch_long` | ghép khác bản gốc: hai trang 110 và 130 dòng chung 40 dòng, bản gốc ra 190 dòng, ở đây đúng 200; hai trang y hệt: 214 và 200; khác bề rộng: bản gốc vẫn ghép, ở đây nil và lý do (tests/compat/observed_stitchlong.lua) | Lua/compat/image_cv.lua:358 → Lua/compat/image_cv.c:106 |
| `require('jscore').context` | hàm Lua đưa sang JavaScript thì chạy được, bản gốc từ chối (mở rộng); thứ tự thuộc tính trong JSON lỗi khác (docs/ORIGINAL-20261225.md “Khác bản gốc trong jscore”) | Lua/compat/ffi_jscore.c:753 |
| `require('jscore').shared_context` | hàm Lua đưa sang JavaScript thì chạy được, bản gốc từ chối (mở rộng); thứ tự thuộc tính trong JSON lỗi khác (docs/ORIGINAL-20261225.md “Khác bản gốc trong jscore”) | Lua/compat/ffi_jscore.c:760 |
| `require('lcurl').version` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:218 |
| `require('lcurl').version_info` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:242 |
| `require('lcurl.safe').version` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:218 |
| `require('lcurl.safe').version_info` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:242 |
| `require('objc').ivars` | tên lớp dạng chữ: ở đây nhận, bản gốc từ chối (mở rộng) (docs/ORIGINAL-20261225.md “objc”) | Lua/compat/ffi_objc.lua:154 → Lua/compat/ffi_objc.lua:40 |
| `require('objc').tolua` | đổi được cả NSDate, NSData và giữ chữ có byte 0; bản gốc từ chối NSDate, cắt chữ ở byte 0 (cố ý) (docs/ORIGINAL-20261225.md “objc”) | Lua/compat/ffi_objc.lua:184 → Lua/compat/ffi.c:32 |
| `require('onnxruntime').load_custom_op_library` | iOS chỉ nạp mã ký cùng ứng dụng: từ chối với câu lỗi khác bản gốc (docs/ORIGINAL-20261225.md dòng 911) | Lua/handbook/coreml.lua:996 → Lua/handbook/coreml.lua:998 |
| `require('socket.http').request` | Content-Length không nguyên: bản gốc đọc mãi, ở đây đọc tới khi đóng kết nối (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 |
| `require('ui_element').scroll` | bộ chọn không khớp: bản gốc treo, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |
| `require('ui_element').set_value` | bộ chọn không khớp: bản gốc treo, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |
| `image_object:dm_ocr` | trong mảng trắng đặc lớn hơn chữ, số lần khớp khác (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:185 → iOS/AutoBridge.c:4544 |
| `image_object:draw_image` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4235 |
| `image_object:get_color` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4194 |
| `image_object:resize` | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:44 → Lua/compat/image.c:213 |
| `image_object:resize_copy` | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:43 → Lua/compat/image.c:213 |
| `image_object:save_to_png_file` | ghi hỏng: bản gốc không trả gì, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | iOS/AutoBridge.c:4603 |
| `image_object:set_color` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4208 |

## TEST-FAIL: Bài kiểm thất bại (0 / 5958)

Không có.

## ENTITLEMENT-PENDING: Chờ quyền Apple (0 / 5958)

Không có.

## PLATFORM-UNSUPPORTED: iOS không cho làm (0 / 5958)

Không có.

## DEVICE-TEST-PENDING: Chỉ thử được trên máy, chưa có bài kiểm trên máy (25 / 5958)

- **(hàm toàn cục)** (5): `DelAllPhoto`, `bypass_jetsam`, `clearAllPhotos`, `removeAllContactsFromAB`, `xxtouch_restart`
- **app** (1): `app.set_tcc`
- **clear** (1): `clear.all_photos`
- **device** (4): `device.auto_brightness_off`, `device.auto_brightness_on`, `device.disconnect_wifi`, `device.reset_resolution`
- **sys** (1): `sys.set_locale`
- **utils** (3): `utils.clear_contacts`, `utils.remove_all_contacts`, `utils.video_to_album`
- **alerthelper** (1): `require('alerthelper').setRules`
- **sz** (5): `require('sz').system.autolock_time`, `require('sz').system.ctlbyname`, `require('sz').system.dismiss_alerts`, `require('sz').system.input_text`, `require('sz').system.set_locale`
- **đối tượng _LuaCFNotificationCenterCallbackHandle** (1): `_LuaCFNotificationCenterCallbackHandle:release`
- **đối tượng _LuaCPDistributedMessagingCenterCallbackHandle** (1): `_LuaCPDistributedMessagingCenterCallbackHandle:release`
- **đối tượng image_object** (2): `image_object:save_to_album`, `image_object:save_to_album_safe`

## SOURCE-READY: Mới kiểm câu lỗi (133 / 5958)

- **accelerometer** (1): `accelerometer.simulate`
- **(hàm toàn cục)** (27): `addContactToAB`, `addDmOcrDict`, `addDmOcrDictEx`, `addTSOcrDict`, `clearIDFAV`, `clearKeyChain`, `cloudOcrInit`, `cloudOcrText`, `cloudOcrTextEx`, `connectToWifi`, `dmOcrText`, `ftpGet`, `ftpPut`, `imageOperMerge`, `kill_all_children`, `localOcrText`, `notifyMessage`, `notifyVoice`, `root_start`, `saveImageToAlbum`, `saveVideoToAlbum`, `setScreenResolution`, `spin_lock`, `spin_trylock`, `spin_unlock`, `start_cmd_daemon`, `toast_service_start`
- **app** (2): `app.install`, `app.reinstall`
- **device** (2): `device.join_wifi_unsafe`, `device.start_join_wifi`
- **ftp** (1): `ftp.cmd`
- **matrix_dict** (1): `matrix_dict.load_file`
- **package** (1): `package.loadlib`
- **profile** (1): `profile.import`
- **screen** (2): `screen.get_color_rgb`, `screen.is_color`
- **sys** (7): `sys.halt`, `sys.killall_except_self`, `sys.reboot`, `sys.set_assistive_touch`, `sys.set_reduce_motion`, `sys.set_reduce_motion_slide`, `sys.setpgid`
- **touch** (2): `touch.set_show_pose`, `touch.show_pose`
- **ui_element_builtin** (8): `ui_element_builtin.clear_text`, `ui_element_builtin.decrease`, `ui_element_builtin.increase`, `ui_element_builtin.input_text`, `ui_element_builtin.scroll`, `ui_element_builtin.set_text`, `ui_element_builtin.set_value`, `ui_element_builtin.toggle`
- **utils** (1): `utils.add_contacts_start`
- **xpp** (7): `xpp.reload_ui`, `xpp.setup_ui`, `xpp.show_ui`, `xpp.ui_reload`, `xpp.ui_setup`, `xpp.ui_show`, `xpp.xui.setup`
- **alien** (1): `require('alien').byval`
- **captcha_recognizer** (2): `require('captcha_recognizer').Slider`, `require('captcha_recognizer').new`
- **copas** (3): `require('copas').dohandshake`, `require('copas').receivePartial`, `require('copas').receivepartial`
- **image.cv** (5): `require('image.cv').find_shapes`, `require('image.cv').new_paddle_yolov3`, `require('image.cv').new_paddle_yolov3_object_detector`, `require('image.cv').paddle_ocr`, `require('image.cv').paddle_ocr_init`
- **image.tess_ocr** (1): `require('image.tess_ocr').tess_ocr`
- **lsqlite3** (1): `require('lsqlite3').__newindex`
- **mobdebug** (1): `require('mobdebug').onexit`
- **mqtt** (3): `require('mqtt').run_sync`, `require('mqtt.luasocket_ssl').connect`, `require('mqtt.protocol').parse_packet_connect_input`
- **ncnn** (3): `require('ncnn').net`, `require('ncnn').proto_masks`, `require('ncnn').session`
- **openssl** (2): `require('openssl').bio.socket`, `require('openssl').ssl.session_read`
- **paddleocr_ncnn** (3): `require('paddleocr_ncnn').create`, `require('paddleocr_ncnn').new`, `require('paddleocr_ncnn').open`
- **paddleocr_onnx** (3): `require('paddleocr_onnx').create`, `require('paddleocr_onnx').new`, `require('paddleocr_onnx').open`
- **posix** (4): `require('posix').tcgetpgrp`, `require('posix').tcsetpgrp`, `require('posix.unistd').tcgetpgrp`, `require('posix.unistd').tcsetpgrp`
- **socket** (3): `require('socket.ftp').command`, `require('socket.ftp').get`, `require('socket.ftp').put`
- **ssl** (1): `require('ssl.core').compression`
- **sz** (9): `require('sz').ftp.cmd`, `require('sz').sqlite3.__newindex`, `require('sz').system.halt`, `require('sz').system.killall_except_self`, `require('sz').system.reboot`, `require('sz').system.set_assistive_touch`, `require('sz').system.set_reduce_motion`, `require('sz').system.set_reduce_motion_slide`, `require('sz').system.setpgid`
- **ui_element** (6): `require('ui_element').clear_text`, `require('ui_element').decrease`, `require('ui_element').increase`, `require('ui_element').input_text`, `require('ui_element').set_text`, `require('ui_element').toggle`
- **unix** (7): `require('unix').chroot`, `require('unix').ioctl`, `require('unix').setgroups`, `require('unix').setpgid`, `require('unix').tcgetpgrp`, `require('unix').tcgetsid`, `require('unix').tcsetpgrp`
- **websocket** (1): `require('websocket.server_ev').listen`
- **yolo_backend_common** (2): `require('yolo_backend_common').resolve_image_input`, `require('yolo_backend_common').resolve_label_path`
- **yolo_ncnn** (1): `require('yolo_ncnn').new`
- **yolo_onnx** (3): `require('yolo_onnx').create`, `require('yolo_onnx').new`, `require('yolo_onnx').open`
- **đối tượng app.xxtouch.ui_element.snapshot** (1): `app.xxtouch.ui_element.snapshot:input_text`
- **đối tượng apple_ocr_request_object** (1): `apple_ocr_request_object:results`
- **đối tượng cffi_cdata_handle** (1): `cffi_cdata_handle:__concat`
- **đối tượng detect_rectangles_request_object** (1): `detect_rectangles_request_object:results`
- **đối tượng struct sockaddr** (1): `struct sockaddr:__tostring`

## UNVERIFIED: Chưa có mốc đối chiếu (140 / 5958)

- **accelerometer** (5): `accelerometer.rotate_home_on_bottom`, `accelerometer.rotate_home_on_left`, `accelerometer.rotate_home_on_right`, `accelerometer.rotate_home_on_top`, `accelerometer.shake`
- **(hàm toàn cục)** (56): `addTSOcrDictEx`, `answer_call`, `appKill`, `catchTouchPoint`, `checkScriptAuth`, `clearCookies`, `clearPasteboard`, `closeApp`, `closeLog`, `copyText`, `deviceIsAuth`, `dialogInput`, `dialogRet`, `fix_xxt_dirs_permissions`, `getNetIP`, `getNetTime`, `getScreenResolution`, `getVPNStatus`, `initLog`, `inputStr`, `inputText`, `ipaInstall`, `keepScreen`, `local_pose`, `local_toast`, `lockDevice`, `lua_restart`, `notifyVibrate`, `openURL`, `playAudio`, `randomTap`, `readPasteboard`, `reject_call`, `resetIDLETimer`, `runApp`, `setAirplaneMode`, `setAutoLockTime`, `setBTEnable`, `setBacklightLevel`, `setCellularDataEnable`, `setRotationLockEnable`, `setVPNEnable`, `setVolumeLevel`, `setWifiEnable`, `shakeDevice`, `showFloatButton`, `snapAndSave`, `snapshotRegion`, `unlockDevice`, `vibrator`, `wLog`, `writePasteboard`, `x509_verify`, `xui_dialog_dismiss`, `xui_dialog_show`, `xxtouch_ping`
- **app** (3): `app.kill`, `app.mem_base_address`, `app.views_info`
- **async_alert** (1): `async_alert.new`
- **clear** (2): `clear.memory`, `clear.pasteboard`
- **coreml** (1): `coreml.is_vision_request`
- **device** (23): `device.airplane_mode_off`, `device.airplane_mode_on`, `device.bluetooth_off`, `device.bluetooth_on`, `device.change_resolution`, `device.data_off`, `device.data_on`, `device.home_double_tap`, `device.home_tap`, `device.join_wifi_safe`, `device.mute_off`, `device.mute_on`, `device.reduce_motion_slide_off`, `device.reduce_motion_slide_on`, `device.scan_wifi`, `device.scan_wifi_safe`, `device.scan_wifi_unsafe`, `device.start_scan_wifi`, `device.stop_sound`, `device.vpn_off`, `device.vpn_on`, `device.wifi_off`, `device.wifi_on`
- **ethconf** (1): `ethconf.set_config`
- **pasteboard** (1): `pasteboard.dump`
- **profile** (3): `profile.filter`, `profile.install`, `profile.remove`
- **screen** (1): `screen.set_dev_size`
- **string** (1): `string.fromgbk`
- **sys** (3): `sys.set_location_services`, `sys.set_personalized_advertising`, `sys.set_user_tracking`
- **thread** (2): `thread.exit`, `thread.set_block`
- **touch** (3): `touch.init`, `touch.set_accuracy`, `touch.set_mode`
- **ui_element_builtin** (4): `ui_element_builtin.click`, `ui_element_builtin.expand`, `ui_element_builtin.set_auto_restart_call_count_threshold`, `ui_element_builtin.set_checked`
- **utils** (2): `utils.clear_contacts_start`, `utils.close_code_scanner`
- **wificonf** (1): `wificonf.set_config`
- **xpp** (2): `xpp.xui.reload`, `xpp.xui.show`
- **localization** (3): `require('localization').pin_current`, `require('localization').pin_script_current`, `require('localization').set_configured_language`
- **objc** (2): `require('objc').dispatch.async`, `require('objc').dispatch.sync`
- **posix** (2): `require('posix').abort`, `require('posix.stdlib').abort`
- **sz** (8): `require('sz').pos.dbclick`, `require('sz').pos.double_click`, `require('sz').pos.touchMoveTo`, `require('sz').system.hide_keyboard`, `require('sz').system.set_language`, `require('sz').system.set_location_services`, `require('sz').system.set_personalized_advertising`, `require('sz').system.set_user_tracking`
- **ui_element** (1): `require('ui_element').observe`
- **ui_elerthelper** (2): `require('ui_elerthelper').disable`, `require('ui_elerthelper').enable`
- **yolo_coreml** (3): `require('yolo_coreml').create`, `require('yolo_coreml').new`, `require('yolo_coreml').open`
- **đối tượng XXTNSTaskPtrMeta** (3): `XXTNSTaskPtrMeta:interrupt`, `XXTNSTaskPtrMeta:termination_reason`, `XXTNSTaskPtrMeta:termination_status`
- **đối tượng async_alert{object}** (1): `async_alert{object}:dismiss`

## TEST-SKIP: Chưa có bài kiểm nào gọi (266 / 5958)

- **(hàm toàn cục)** (10): `appRun`, `cpdistributed_messaging_center_run_server_on_current_thread`, `cpdistributed_messaging_center_send_message`, `ipaUninstall`, `luaExit`, `lua_exit`, `sign_block_copy_helper`, `sign_block_dispose_helper`, `sign_block_invoke`, `xxtouch_start_watcher`
- **clear** (3): `clear.all_keychain`, `clear.caches`, `clear.cookies`
- **debug** (1): `debug.debug`
- **dpopen** (1): `dpopen.async_run_write`
- **js** (56): `NSLog`, `ReadableByteStreamController`, `ReadableStream.prototype._cancelSteps`, `ReadableStream.prototype._close`, `ReadableStreamBYOBRequest`, `ReadableStreamDefaultController`, `TransformStreamDefaultController`, `WritableStreamDefaultController`, `__jsc_native_bun_ffi.FFI_Int64`, `__jsc_native_bun_ffi.FFI_Int64.prototype.and`, `__jsc_native_bun_ffi.FFI_Int64.prototype.cmp`, `__jsc_native_bun_ffi.FFI_Int64.prototype.gt`, `__jsc_native_bun_ffi.FFI_Int64.prototype.lt`, `__jsc_native_bun_ffi.FFI_Int64.prototype.mul`, `__jsc_native_bun_ffi.FFI_Int64.prototype.neg`, `__jsc_native_bun_ffi.FFI_Int64.prototype.shl`, `__jsc_native_bun_ffi.FFI_Int64.prototype.shr`, `__jsc_native_bun_ffi.FFI_Int64.prototype.toBigInt`, `__jsc_native_bun_ffi.FFI_Int64.prototype.toHex`, `__jsc_native_bun_ffi.FFI_Int64.prototype.xor`, `__jsc_native_dns._resolve4WithServers`, `__jsc_native_dns._resolve6WithServers`, `__jsc_native_dns._resolveWithServers`, `__jsc_native_dns._reverseWithServers`, `__jsc_native_fs.FSWatcher`, `__jsc_native_fs.FileHandle`, `__jsc_native_fs.ReadStream`, `__jsc_native_fs.WriteStream`, `__jsc_native_http.ClientRequest`, `__jsc_native_http.IncomingMessage`, `__jsc_native_http.ServerResponse`, `__jsc_native_http_server.IncomingMessage`, `__jsc_native_http_server.ServerResponse`, `assert.strict`, `assert.strict.strict`, `bun_ffi.FFI_Int64`, `confirm`, `console.record`, `console.recordEnd`, `console.screenshot`, `console.takeHeapSnapshot`, `module form-data`, `module node:form-data`, `proc_dict_run`, `process.exit`, `prompt`, `require(form-data).prototype._trackLength`, `require(internal/lookup).defaultLookup`, `require(internal/lookup).wrapSend`, `require(stream).Stream`, `require(stream/web).ReadableByteStreamController`, `require(stream/web).ReadableStreamBYOBRequest`, `require(stream/web).ReadableStreamDefaultController`, `require(stream/web).TransformStreamDefaultController`, `require(stream/web).WritableStreamDefaultController`, `require(tls).TLSSocket`
- **LuaPanda** (87): `require('LuaPanda').BP`, `require('LuaPanda').IsMeetCondition`, `require('LuaPanda').SendMsgWithStack`, `require('LuaPanda').bindServer`, `require('LuaPanda').breakpointTestInfo`, `require('LuaPanda').changeCoroutineHookState`, `require('LuaPanda').changeCoroutinesHookState`, `require('LuaPanda').changeHookState`, `require('LuaPanda').changePotToSep`, `require('LuaPanda').changeRunState`, `require('LuaPanda').checkCurrentLayerisLua`, `require('LuaPanda').checkHasBreakpoint`, `require('LuaPanda').checkRealHitBreakpoint`, `require('LuaPanda').checkSameNameVar`, `require('LuaPanda').checkfuncHasBreakpoint`, `require('LuaPanda').clearData`, `require('LuaPanda').clearEnv`, `require('LuaPanda').connectSuccess`, `require('LuaPanda').createSetValueRetTable`, `require('LuaPanda').createWatchedVariableInfo`, `require('LuaPanda').dataProcess`, `require('LuaPanda').debug_hook`, `require('LuaPanda').debugger_wait_msg`, `require('LuaPanda').disconnect`, `require('LuaPanda').doctor`, `require('LuaPanda').fakeBreakPointCache`, `require('LuaPanda').fileExists`, `require('LuaPanda').findTableVar`, `require('LuaPanda').formatOpath`, `require('LuaPanda').formatPathCache`, `require('LuaPanda').genUnifiedPath`, `require('LuaPanda').getBaseInfo`, `require('LuaPanda').getBreaks`, `require('LuaPanda').getCacheFormatPath`, `require('LuaPanda').getCallbackId`, `require('LuaPanda').getCurrentFunctionStackLevel`, `require('LuaPanda').getFilenameFromPath`, `require('LuaPanda').getGlobalVariable`, `require('LuaPanda').getInfo`, `require('LuaPanda').getMsgTable`, `require('LuaPanda').getPath`, `require('LuaPanda').getSpecificFunctionStackLevel`, `require('LuaPanda').getStackTable`, `require('LuaPanda').getTableMemberNum`, `require('LuaPanda').getUpValueVariable`, `require('LuaPanda').getVariable`, `require('LuaPanda').getVariableRef`, `require('LuaPanda').getWatchedVariable`, `require('LuaPanda').isHitBreakpoint`, `require('LuaPanda').isInMain`, `require('LuaPanda').printToConsole`, `require('LuaPanda').printToVSCode`, `require('LuaPanda').processExp`, `require('LuaPanda').processWatchedExp`, `require('LuaPanda').reConnect`, `require('LuaPanda').reGetSock`, `require('LuaPanda').real_hook_process`, `require('LuaPanda').receiveMessage`, `require('LuaPanda').replaceCoroutineFuncs`, `require('LuaPanda').revFindString`, `require('LuaPanda').revSubString`, `require('LuaPanda').sendLuaMemory`, `require('LuaPanda').sendMsg`, `require('LuaPanda').serializeTable`, `require('LuaPanda').setCacheFormatPath`, `require('LuaPanda').setCallbackId`, `require('LuaPanda').setGlobal`, `require('LuaPanda').setLocal`, `require('LuaPanda').setUpvalue`, `require('LuaPanda').setVariableValue`, `require('LuaPanda').showEnv`, `require('LuaPanda').sockConnect`, `require('LuaPanda').start`, `require('LuaPanda').startServer`, `require('LuaPanda').stopAttach`, `require('LuaPanda').stringSplit`, `require('LuaPanda').testBreakpoint`, `require('LuaPanda').tools.base64decode`, `require('LuaPanda').tools.base64encode`, `require('LuaPanda').tools.createJson`, `require('LuaPanda').tools.getFileSource`, `require('LuaPanda').tools.printTable`, `require('LuaPanda').tools.serializeTable`, `require('LuaPanda').tools.show`, `require('LuaPanda').trim`, `require('LuaPanda').truncatedPath`, `require('LuaPanda').tryRequireClib`
- **alerthelper** (1): `require('alerthelper').clearRules`
- **cURL** (1): `require('cURL.impl.cURL')`
- **copas** (3): `require('copas').debug.socket`, `require('copas.ftp').put`, `require('copas.http').open`
- **dm** (20): `require('dm').FindMatrix`, `require('dm').FindStr`, `require('dm').LoadDict`, `require('dm').Ocr`, `require('dm').SetDict`, `require('dm').SetPath`, `require('dm').UseDict`, `require('dm').findMatrix`, `require('dm').findStr`, `require('dm').find_matrix`, `require('dm').find_str`, `require('dm').loadDict`, `require('dm').load_dict`, `require('dm').ocr`, `require('dm').setDict`, `require('dm').setPath`, `require('dm').set_dict`, `require('dm').set_path`, `require('dm').useDict`, `require('dm').use_dict`
- **lcurl.safe** (1): `require('lcurl.safe').init`
- **mobdebug** (16): `require('mobdebug').basedir`, `require('mobdebug').connect`, `require('mobdebug').coro`, `require('mobdebug').done`, `require('mobdebug').handle`, `require('mobdebug').listen`, `require('mobdebug').loop`, `require('mobdebug').moai`, `require('mobdebug').off`, `require('mobdebug').on`, `require('mobdebug').output`, `require('mobdebug').pause`, `require('mobdebug').removebreakpoint`, `require('mobdebug').scratchpad`, `require('mobdebug').setbreakpoint`, `require('mobdebug').start`
- **mqtt** (2): `require('mqtt.protocol4')._parse_packet_connect_continue`, `require('mqtt.protocol5')._parse_packet_connect_continue`
- **no_os_execute** (1): `require('no_os_execute').respring`
- **objc** (4): `require('objc').throw`, `require('objc').try`, `require('objc').try_catch`, `require('objc').trycatch`
- **openssl** (1): `require('openssl').bn.__gc`
- **path** (1): `require('path.findfile').load`
- **posix** (4): `require('posix').openpty`, `require('posix._strict')`, `require('posix.sys.msg').msgget`, `require('posix.util').openpty`
- **secureview** (4): `require('secureview').add_subview`, `require('secureview').create`, `require('secureview').set_ignores_hit`, `require('secureview').set_secure`
- **slaxdom** (6): `require('slaxdom')._call.attribute`, `require('slaxdom')._call.closeElement`, `require('slaxdom')._call.comment`, `require('slaxdom')._call.pi`, `require('slaxdom')._call.startElement`, `require('slaxdom')._call.text`
- **slaxml** (6): `require('slaxml')._call.attribute`, `require('slaxml')._call.closeElement`, `require('slaxml')._call.comment`, `require('slaxml')._call.pi`, `require('slaxml')._call.startElement`, `require('slaxml')._call.text`
- **socket** (11): `require('socket').__unload`, `require('socket').sinkt.close-when-done`, `require('socket').sinkt.default`, `require('socket').sinkt.http-chunked`, `require('socket').sinkt.keep-open`, `require('socket').sourcet.by-length`, `require('socket').sourcet.default`, `require('socket').sourcet.http-chunked`, `require('socket').sourcet.until-closed`, `require('socket.core').__unload`, `require('socket.serial')`
- **ssl** (1): `require('ssl.core').setmethod`
- **sz** (2): `require('sz').ftp.try_connect`, `require('sz').system.btmac`
- **unix** (1): `require('unix').setsid`
- **websocket** (2): `require('websocket.ev_common').async_send`, `require('websocket.ev_common').message_io`
- **đối tượng SSL:Certificate** (3): `SSL:Certificate:getsignaturename`, `SSL:Certificate:serial`, `SSL:Certificate:setencode`
- **đối tượng app.xxtouch.ui_element.snapshot** (3): `app.xxtouch.ui_element.snapshot:clear_text`, `app.xxtouch.ui_element.snapshot:decrease`, `app.xxtouch.ui_element.snapshot:set_checked`
- **đối tượng cffi_cdata_handle** (2): `cffi_cdata_handle:__pairs`, `cffi_cdata_handle:__tostring`
- **đối tượng cffi_lib_handle** (1): `cffi_lib_handle:__tostring`
- **đối tượng coreml_model_request_object** (1): `coreml_model_request_object:output_features`
- **đối tượng coreml_vision_request_object** (1): `coreml_vision_request_object:output_features`
- **đối tượng cv.mat** (1): `cv.mat:__tostring`
- **đối tượng paddle_yolov3_object_detector** (2): `paddle_yolov3_object_detector:destroy`, `paddle_yolov3_object_detector:predict`
- **đối tượng regex_t** (1): `regex_t:__tostring`
- **đối tượng uimatcher** (2): `uimatcher:__len`, `uimatcher:__tostring`
- **web** (3): `POST /close_remote_access`, `POST /restart`, `UDP broadcast-to-port-46953`

## Bảng đầy đủ

- [Biến toàn cục](api/matrix-global.md): 1600 dòng
- [Mô-đun qua require](api/matrix-module.md): 2674 dòng
- [Phương thức của đối tượng](api/matrix-object.md): 1115 dòng
- [Môi trường JavaScript (jscore)](api/matrix-js.md): 1450 dòng
- [Điểm gọi qua web](api/matrix-web.md): 72 dòng
- [Hằng số, bảng, biến](api/matrix-constants.md): 4650 tên
