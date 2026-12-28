<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Bảng đối chiếu từng lệnh — bản gốc 1.3.8-20261225 và XtouchPR

Sinh bằng `scripts/api_matrix.py` từ dữ liệu trong `docs/api/`: danh sách tên lấy từ chính hai bản gốc và từ engine của ta, bằng chứng kiểm là **lượt gọi thật** ghi trong lúc chạy bài kiểm trên PC (engine gắn bộ ghi, `tests/apitrace/`), không phải tìm chữ. Riêng nhóm JavaScript và web, cột bài kiểm lấy từ mã của bài kiểm.
“iPhone đạt” là bộ kiểm `tests/device/*` của bản 0.49 (53) ngày 2026-12-28; những gì sửa sau bản đó mới chạy trên PC.

## Số đếm

Mẫu số: **5958 lệnh gọi được của bản gốc mới** (hàm, phương thức, điểm gọi web). Tên cũ và tên riêng của XtouchPR đếm riêng bên dưới.

| Trạng thái | Biến toàn cục | Mô-đun qua require | Phương thức của đối tượng | Môi trường JavaScript (jscore) | Điểm gọi qua web | Tổng / 5958 | Nghĩa |
|---|---:|---:|---:|---:|---:|---:|---|
| SOURCE-ONLY | 61 | 7 | 5 | 1248 | 69 | 1390 | có trong mã kiểm thử, chưa có kết quả riêng cho lệnh |
| FULL-VERIFIED | 0 | 0 | 0 | 0 | 0 | 0 | chạy đúng trên PC và trên iPhone (0.49), có mốc đối chiếu với bản gốc hoặc tài liệu |
| TEST-PASS | 893 | 1635 | 266 | 0 | 0 | 2794 | đã được bài kiểm gọi và chạy đúng ở nơi ghi trong cột kết quả |
| UNVERIFIED | 221 | 596 | 331 | 0 | 0 | 1148 | bài kiểm chạy đúng, nhưng chưa có mốc đối chiếu nào với bản gốc hay tài liệu công khai, hoặc tài liệu ghi rõ là chưa đối chiếu |
| MISMATCH | 3 | 13 | 7 | 0 | 0 | 23 | có và chạy, khác bản gốc ở chỗ đã ghi |
| INCOMPLETE | 5 | 7 | 0 | 3 | 0 | 15 | có và chạy, còn một phần chưa làm |
| SOURCE-READY | 63 | 72 | 5 | 0 | 0 | 140 | bài kiểm mới chỉ gọi với đối số sai (kiểm câu lỗi), chưa có lượt gọi đúng |
| DEVICE-TEST-PENDING | 15 | 6 | 4 | 0 | 0 | 25 | trên PC chỉ trả lời “không có iOS”; cần chạy trên máy và chưa có bài kiểm trên máy |
| ENTITLEMENT-PENDING | 0 | 0 | 0 | 0 | 0 | 0 | mã đã có, chờ quyền Apple |
| TEST-SKIP | 15 | 178 | 17 | 56 | 3 | 269 | có mã, chưa bài kiểm nào gọi tới |
| PLATFORM-UNSUPPORTED | 0 | 0 | 0 | 0 | 0 | 0 | iOS không cho làm |
| TEST-FAIL | 0 | 0 | 0 | 0 | 0 | 0 | bài kiểm thất bại |
| MISSING | 10 | 1 | 0 | 143 | 0 | 154 | bản gốc mới có, XtouchPR không có |
| **Tổng** | 1286 | 2515 | 635 | 1450 | 72 | 5958 | |

| Số | Đếm được | Mẫu số |
|---|---:|---:|
| Tên gọi được trong script (toàn cục, mô-đun, đối tượng) | 4436 | 5958 |
| — trong đó số hàm khác nhau (một hàm có thể mang nhiều tên) | 3561 | 4436 |
| — có trong XtouchPR | 4425 | 4436 |
| SOURCE-ONLY của nhóm JavaScript và web: đọc mã bài kiểm, không ghi lượt gọi | 1317 | 1390 |
| — được bài kiểm trên PC gọi và trả kết quả | 3964 | 4436 |
| — có trong mã bài kiểm iPhone | 431 | 4436 |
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

## SOURCE-READY: Mới kiểm câu lỗi (140 / 5958)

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
- **posix** (11): `require('posix').exec`, `require('posix').execp`, `require('posix').execx`, `require('posix').tcgetpgrp`, `require('posix').tcsetpgrp`, `require('posix.deprecated').exec`, `require('posix.deprecated').execp`, `require('posix.unistd').exec`, `require('posix.unistd').execp`, `require('posix.unistd').tcgetpgrp`, `require('posix.unistd').tcsetpgrp`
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

## UNVERIFIED: Chưa có mốc đối chiếu (1148 / 5958)

- **(hàm toàn cục)** (83): `CFRunLoopRun`, `addTSOcrDictEx`, `answer_call`, `appKill`, `checkScriptAuth`, `clearCookies`, `clearPasteboard`, `clipText`, `closeApp`, `closeLog`, `copyText`, `deviceIsAuth`, `dialogInput`, `dialogRet`, `doublePressHomeKey`, `file_manager_copy`, `file_manager_unzip`, `file_manager_zip`, `findImage`, `findImageFuzzy`, `findImageInRegion`, `findImageInRegionFuzzy`, `fix_xxt_dirs_permissions`, `getNetIP`, `getNetTime`, `getScreenResolution`, `getVPNStatus`, `hid_start_record`, `hid_stop_record`, `initLog`, `inputStr`, `inputText`, `ipaInstall`, `keepScreen`, `local_pose`, `local_toast`, `lockDevice`, `logDebug`, `lua_restart`, `md5String`, `moveTo`, `moveTowards`, `multiColTap`, `notifyVibrate`, `openURL`, `path_normalize`, `playAudio`, `pressHomeKey`, `randomTap`, `readPasteboard`, `register_record_notification`, `reject_call`, `resetIDLETimer`, `rotateScreen`, `runApp`, `setAirplaneMode`, `setAutoLockTime`, `setBTEnable`, `setBacklightLevel`, `setCellularDataEnable`, `setRotationLockEnable`, `setScreenScale`, `setVPNEnable`, `setVolumeLevel`, `setWifiEnable`, `shakeDevice`, `showFloatButton`, `snapAndSave`, `snapshotRegion`, `sysLog`, `tap`, `touchDown`, `touchMove`, `touchUp`, `unlockDevice`, `unregister_record_notification`, `vibrator`, `wLog`, `writePasteboard`, `x509_verify`, `xui_dialog_dismiss`, `xui_dialog_show`, `xxtouch_ping`
- **accelerometer** (5): `accelerometer.rotate_home_on_bottom`, `accelerometer.rotate_home_on_left`, `accelerometer.rotate_home_on_right`, `accelerometer.rotate_home_on_top`, `accelerometer.shake`
- **app** (3): `app.kill`, `app.mem_base_address`, `app.views_info`
- **async_alert** (1): `async_alert.new`
- **clear** (2): `clear.memory`, `clear.pasteboard`
- **color** (2): `color.is`, `color.new`
- **coreml** (1): `coreml.is_vision_request`
- **debug** (1): `debug.gethook`
- **device** (23): `device.airplane_mode_off`, `device.airplane_mode_on`, `device.bluetooth_off`, `device.bluetooth_on`, `device.change_resolution`, `device.data_off`, `device.data_on`, `device.home_double_tap`, `device.home_tap`, `device.join_wifi_safe`, `device.mute_off`, `device.mute_on`, `device.reduce_motion_slide_off`, `device.reduce_motion_slide_on`, `device.scan_wifi`, `device.scan_wifi_safe`, `device.scan_wifi_unsafe`, `device.start_scan_wifi`, `device.stop_sound`, `device.vpn_off`, `device.vpn_on`, `device.wifi_off`, `device.wifi_on`
- **dialog** (2): `dialog.register_record_notification`, `dialog.unregister_record_notification`
- **dpopen** (3): `dpopen.getfd`, `dpopen.getpid`, `dpopen.setnonblock`
- **ethconf** (1): `ethconf.set_config`
- **ffi** (1): `ffi.cdef`
- **file** (2): `file.is_deletable`, `file.sha512`
- **ftp** (3): `ftp.list`, `ftp.rmf`, `ftp.size`
- **http** (2): `http.cookies_for_url`, `http.new_proxy_session`
- **image** (4): `image.is_two_color_in_offset`, `image.load_matrix`, `image.load_pixels_data`, `image.type`
- **json** (2): `json.decode_array_with_array_mt`, `json.encode_indent`
- **lfs** (3): `lfs.currentdir`, `lfs.link`, `lfs.touch`
- **matrix_dict** (1): `matrix_dict.load_string`
- **os** (1): `os.setenv`
- **pasteboard** (1): `pasteboard.dump`
- **pos** (3): `pos.click`, `pos.new`, `pos.touch_move_to`
- **profile** (4): `profile.clear`, `profile.filter`, `profile.install`, `profile.remove`
- **screen** (3): `screen.compile`, `screen.current_init_orien`, `screen.set_scale`
- **string** (7): `string.aes128`, `string.base64`, `string.deflate`, `string.fromhex`, `string.inflate`, `string.sha256`, `string.tohex`
- **sys** (14): `sys.getpgid`, `sys.hide_keyboard`, `sys.permstr_to_mode`, `sys.realpath`, `sys.set_language`, `sys.set_location_services`, `sys.set_personalized_advertising`, `sys.set_user_tracking`, `sys.setegid`, `sys.seteuid`, `sys.setgid`, `sys.setuid`, `sys.time`, `sys.zeversion`
- **thread** (6): `thread.disabled`, `thread.exit`, `thread.notify`, `thread.set_block`, `thread.set_daemon`, `thread.timer_stop`
- **touch** (13): `touch.click`, `touch.down`, `touch.hand_begin`, `touch.hand_end`, `touch.init`, `touch.move_to`, `touch.old_down`, `touch.old_move`, `touch.old_up`, `touch.send_multi`, `touch.set_accuracy`, `touch.set_mode`, `touch.up`
- **ui_element_builtin** (10): `ui_element_builtin.click`, `ui_element_builtin.expand`, `ui_element_builtin.get_auto_restart_call_count`, `ui_element_builtin.list_text_elements`, `ui_element_builtin.observe`, `ui_element_builtin.release`, `ui_element_builtin.set_auto_restart_call_count_threshold`, `ui_element_builtin.set_checked`, `ui_element_builtin.stop_service`, `ui_element_builtin.text_element_at_position`
- **utils** (3): `utils.clear_contacts_start`, `utils.close_code_scanner`, `utils.net_ip`
- **wificonf** (1): `wificonf.set_config`
- **xpp** (10): `xpp.dismiss_ui`, `xpp.ui_dismiss`, `xpp.xui.clear`, `xpp.xui.dismiss`, `xpp.xui.get`, `xpp.xui.read`, `xpp.xui.reload`, `xpp.xui.set`, `xpp.xui.show`, `xpp.xui.write`
- **alerthelper** (3): `require('alerthelper').equalPattern`, `require('alerthelper').getRules`, `require('alerthelper').plainPattern`
- **alien** (2): `require('alien').array`, `require('alien').defstruct`
- **captcha_recognizer** (2): `require('captcha_recognizer').providers`, `require('captcha_recognizer').version`
- **cjson** (15): `require('cjson').decode`, `require('cjson').decode_allow_comment`, `require('cjson').decode_array_with_array_mt`, `require('cjson').decode_invalid_numbers`, `require('cjson').decode_max_depth`, `require('cjson').encode`, `require('cjson').encode_empty_table_as_object`, `require('cjson').encode_escape_forward_slash`, `require('cjson').encode_indent`, `require('cjson').encode_invalid_numbers`, `require('cjson').encode_keep_buffer`, `require('cjson').encode_max_depth`, `require('cjson').encode_number_precision`, `require('cjson').encode_skip_unsupported_value_types`, `require('cjson').encode_sparse_array`
- **cjson.safe** (16): `require('cjson.safe').decode`, `require('cjson.safe').decode_allow_comment`, `require('cjson.safe').decode_array_with_array_mt`, `require('cjson.safe').decode_invalid_numbers`, `require('cjson.safe').decode_max_depth`, `require('cjson.safe').encode`, `require('cjson.safe').encode_empty_table_as_object`, `require('cjson.safe').encode_escape_forward_slash`, `require('cjson.safe').encode_indent`, `require('cjson.safe').encode_invalid_numbers`, `require('cjson.safe').encode_keep_buffer`, `require('cjson.safe').encode_max_depth`, `require('cjson.safe').encode_number_precision`, `require('cjson.safe').encode_skip_unsupported_value_types`, `require('cjson.safe').encode_sparse_array`, `require('cjson.safe').new`
- **coxpcall** (1): `require('coxpcall').xpcall`
- **ddddocr** (4): `require('ddddocr').available_colors`, `require('ddddocr').new`, `require('ddddocr').slide_comparison`, `require('ddddocr').slide_match`
- **ev** (2): `require('ev').Loop.new`, `require('ev').version`
- **image.cv** (275): `require('image.cv').absdiff`, `require('image.cv').adaptive_threshold`, `require('image.cv').add`, `require('image.cv').add_weighted`, `require('image.cv').approx_poly_dp`, `require('image.cv').arc_length`, `require('image.cv').aruco.detect_markers`, `require('image.cv').bilateral_filter`, `require('image.cv').binarization`, `require('image.cv').binarization_copy`, `require('image.cv').binarize`, `require('image.cv').binarize_copy`, `require('image.cv').binaryzation`, `require('image.cv').binaryzation_copy`, `require('image.cv').bitwise_and`, `require('image.cv').bitwise_not`, `require('image.cv').bitwise_or`, `require('image.cv').bitwise_xor`, `require('image.cv').blur`, `require('image.cv').bounding_rect`, `require('image.cv').box_points`, `require('image.cv').calc_hist`, `require('image.cv').calib3d.estimate_affine_2d`, `require('image.cv').calib3d.estimate_affine_partial_2d`, `require('image.cv').calib3d.find_homography`, `require('image.cv').canny`, `require('image.cv').cart_to_polar`, `require('image.cv').circle`, `require('image.cv').clahe`, `require('image.cv').compare`, `require('image.cv').compare_hist`, `require('image.cv').compare_image`, `require('image.cv').connected_components_with_stats`, `require('image.cv').contour_area`, `require('image.cv').convert_scale_abs`, `require('image.cv').convex_hull`, `require('image.cv').copy_make_border`, `require('image.cv').copy_to`, `require('image.cv').core.absdiff`, `require('image.cv').core.add`, `require('image.cv').core.add_weighted`, `require('image.cv').core.bitwise_and`, `require('image.cv').core.bitwise_not`, `require('image.cv').core.bitwise_or`, `require('image.cv').core.bitwise_xor`, `require('image.cv').core.cart_to_polar`, `require('image.cv').core.compare`, `require('image.cv').core.convert_scale_abs`, `require('image.cv').core.copy_make_border`, `require('image.cv').core.copy_to`, `require('image.cv').core.count_non_zero`, `require('image.cv').core.divide`, `require('image.cv').core.extract_channel`, `require('image.cv').core.find_non_zero`, `require('image.cv').core.flip`, `require('image.cv').core.hconcat`, `require('image.cv').core.in_range`, `require('image.cv').core.insert_channel`, `require('image.cv').core.magnitude`, `require('image.cv').core.mean`, `require('image.cv').core.mean_std_dev`, `require('image.cv').core.merge`, `require('image.cv').core.min_max_loc`, `require('image.cv').core.multiply`, `require('image.cv').core.norm`, `require('image.cv').core.normalize`, `require('image.cv').core.perspective_transform`, `require('image.cv').core.phase`, `require('image.cv').core.polar_to_cart`, `require('image.cv').core.reduce`, `require('image.cv').core.repeat`, `require('image.cv').core.rotate`, `require('image.cv').core.set_to`, `require('image.cv').core.split`, `require('image.cv').core.subtract`, `require('image.cv').core.sum`, `require('image.cv').core.transform`, `require('image.cv').core.transpose`, `require('image.cv').core.vconcat`, `require('image.cv').count_non_zero`, `require('image.cv').create_hanning_window`, `require('image.cv').cvt_color`, `require('image.cv').detect_templates`, `require('image.cv').dilate`, `require('image.cv').distance_transform`, `require('image.cv').divide`, `require('image.cv').draw_contours`, `require('image.cv').equalize_hist`, `require('image.cv').erode`, `require('image.cv').extract_channel`, `require('image.cv').features2d.akaze`, `require('image.cv').features2d.bf_matcher`, `require('image.cv').features2d.brisk`, `require('image.cv').features2d.flann_matcher`, `require('image.cv').features2d.orb`, `require('image.cv').features2d.sift`, `require('image.cv').features2d.simple_blob_detector`, `require('image.cv').fill_poly`, `require('image.cv').find_contours`, `require('image.cv').find_image`, `require('image.cv').find_image_old`, `require('image.cv').find_non_zero`, `require('image.cv').find_polygon`, `require('image.cv').fit_ellipse`, `require('image.cv').fit_ellipse_ams`, `require('image.cv').fit_ellipse_direct`, `require('image.cv').fit_line`, `require('image.cv').flip`, `require('image.cv').flood_fill`, `require('image.cv').from_image`, `require('image.cv').gaussian_blur`, `require('image.cv').get_affine_transform`, `require('image.cv').get_perspective_transform`, `require('image.cv').get_rect_sub_pix`, `require('image.cv').get_rotation_matrix_2d`, `require('image.cv').get_structuring_element`, `require('image.cv').get_text_size`, `require('image.cv').good_features_to_track`, `require('image.cv').hconcat`, `require('image.cv').hough_circles`, `require('image.cv').hough_lines_p`, `require('image.cv').hu_moments`, `require('image.cv').img_hash.average_hash`, `require('image.cv').img_hash.block_mean_hash`, `require('image.cv').img_hash.compare`, `require('image.cv').img_hash.p_hash`, `require('image.cv').imgcodecs.imdecode`, `require('image.cv').imgcodecs.imencode`, `require('image.cv').imgcodecs.imread`, `require('image.cv').imgcodecs.imwrite`, `require('image.cv').imgproc.adaptive_threshold`, `require('image.cv').imgproc.approx_poly_dp`, `require('image.cv').imgproc.arc_length`, `require('image.cv').imgproc.bilateral_filter`, `require('image.cv').imgproc.blur`, `require('image.cv').imgproc.bounding_rect`, `require('image.cv').imgproc.box_points`, `require('image.cv').imgproc.calc_back_project`, `require('image.cv').imgproc.calc_hist`, `require('image.cv').imgproc.canny`, `require('image.cv').imgproc.circle`, `require('image.cv').imgproc.clahe`, `require('image.cv').imgproc.compare_hist`, `require('image.cv').imgproc.connected_components_with_stats`, `require('image.cv').imgproc.contour_area`, `require('image.cv').imgproc.convex_hull`, `require('image.cv').imgproc.corner_sub_pix`, `require('image.cv').imgproc.create_hanning_window`, `require('image.cv').imgproc.cvt_color`, `require('image.cv').imgproc.dilate`, `require('image.cv').imgproc.distance_transform`, `require('image.cv').imgproc.draw_contours`, `require('image.cv').imgproc.equalize_hist`, `require('image.cv').imgproc.erode`, `require('image.cv').imgproc.fill_poly`, `require('image.cv').imgproc.filter_2d`, `require('image.cv').imgproc.find_contours`, `require('image.cv').imgproc.fit_ellipse`, `require('image.cv').imgproc.fit_ellipse_ams`, `require('image.cv').imgproc.fit_ellipse_direct`, `require('image.cv').imgproc.fit_line`, `require('image.cv').imgproc.flood_fill`, `require('image.cv').imgproc.gaussian_blur`, `require('image.cv').imgproc.get_affine_transform`, `require('image.cv').imgproc.get_perspective_transform`, `require('image.cv').imgproc.get_rect_sub_pix`, `require('image.cv').imgproc.get_rotation_matrix_2d`, `require('image.cv').imgproc.get_structuring_element`, `require('image.cv').imgproc.get_text_size`, `require('image.cv').imgproc.good_features_to_track`, `require('image.cv').imgproc.grab_cut`, `require('image.cv').imgproc.hough_circles`, `require('image.cv').imgproc.hough_lines`, `require('image.cv').imgproc.hough_lines_p`, `require('image.cv').imgproc.hu_moments`, `require('image.cv').imgproc.intersect_convex_convex`, `require('image.cv').imgproc.laplacian`, `require('image.cv').imgproc.line`, `require('image.cv').imgproc.line_segment_detector`, `require('image.cv').imgproc.match_shapes`, `require('image.cv').imgproc.match_template`, `require('image.cv').imgproc.median_blur`, `require('image.cv').imgproc.min_area_rect`, `require('image.cv').imgproc.min_enclosing_circle`, `require('image.cv').imgproc.min_enclosing_triangle`, `require('image.cv').imgproc.moments`, `require('image.cv').imgproc.morphology_ex`, `require('image.cv').imgproc.phase_correlate`, `require('image.cv').imgproc.point_polygon_test`, `require('image.cv').imgproc.polylines`, `require('image.cv').imgproc.put_text`, `require('image.cv').imgproc.pyr_down`, `require('image.cv').imgproc.pyr_up`, `require('image.cv').imgproc.rectangle`, `require('image.cv').imgproc.remap`, `require('image.cv').imgproc.resize`, `require('image.cv').imgproc.rotated_rectangle_intersection`, `require('image.cv').imgproc.scharr`, `require('image.cv').imgproc.sep_filter_2d`, `require('image.cv').imgproc.sobel`, `require('image.cv').imgproc.threshold`, `require('image.cv').imgproc.warp_affine`, `require('image.cv').imgproc.warp_perspective`, `require('image.cv').imgproc.watershed`, `require('image.cv').in_range`, `require('image.cv').insert_channel`, `require('image.cv').intersect_convex_convex`, `require('image.cv').is`, `require('image.cv').laplacian`, `require('image.cv').line`, `require('image.cv').magnitude`, `require('image.cv').mat.eye`, `require('image.cv').mat.from_bytes`, `require('image.cv').mat.from_table`, `require('image.cv').mat.is`, `require('image.cv').mat.ones`, `require('image.cv').mat.zeros`, `require('image.cv').match_shapes`, `require('image.cv').match_template`, `require('image.cv').mean`, `require('image.cv').mean_std_dev`, `require('image.cv').median_blur`, `require('image.cv').merge`, `require('image.cv').min_area_rect`, `require('image.cv').min_enclosing_circle`, `require('image.cv').min_enclosing_triangle`, `require('image.cv').min_max_loc`, `require('image.cv').moments`, `require('image.cv').morphology_ex`, `require('image.cv').multiply`, `require('image.cv').norm`, `require('image.cv').normalize`, `require('image.cv').objdetect.cascade_classifier`, `require('image.cv').objdetect.hog_descriptor`, `require('image.cv').objdetect.qr_code_detector`, `require('image.cv').perspective_transform`, `require('image.cv').phase`, `require('image.cv').phase_correlate`, `require('image.cv').point_polygon_test`, `require('image.cv').polar_to_cart`, `require('image.cv').polylines`, `require('image.cv').put_text`, `require('image.cv').pyr_down`, `require('image.cv').pyr_up`, `require('image.cv').rectangle`, `require('image.cv').reduce`, `require('image.cv').remap`, `require('image.cv').repeat`, `require('image.cv').resize`, `require('image.cv').resize_copy`, `require('image.cv').rotate`, `require('image.cv').rotated_rectangle_intersection`, `require('image.cv').scharr`, `require('image.cv').set_to`, `require('image.cv').sobel`, `require('image.cv').split`, `require('image.cv').subtract`, `require('image.cv').sum`, `require('image.cv').threshold`, `require('image.cv').to_image`, `require('image.cv').to_shapes`, `require('image.cv').transform`, `require('image.cv').transpose`, `require('image.cv').type`, `require('image.cv').vconcat`, `require('image.cv').version`, `require('image.cv').video.background_subtractor_knn`, `require('image.cv').video.background_subtractor_mog2`, `require('image.cv').video.calc_optical_flow_farneback`, `require('image.cv').video.calc_optical_flow_pyr_lk`, `require('image.cv').video.find_transform_ecc`, `require('image.cv').videoio.open_file`, `require('image.cv').warp_affine`, `require('image.cv').warp_perspective`, `require('image.cv').xfeatures2d.surf`
- **json2** (2): `require('json2').decode`, `require('json2').encode`
- **localization** (11): `require('localization').accept_language`, `require('localization').configured_language`, `require('localization').current`, `require('localization').from_accept_language`, `require('localization').localizer`, `require('localization').normalize`, `require('localization').pin_current`, `require('localization').pin_script_current`, `require('localization').request_scope`, `require('localization').set_configured_language`, `require('localization').text`
- **lyaml** (1): `require('lyaml.functional').iscallable`
- **ncnn** (34): `require('ncnn').box_points`, `require('ncnn').clamp`, `require('ncnn').clip_boxes`, `require('ncnn').clip_keypoints`, `require('ncnn').crop_masks_by_boxes`, `require('ncnn').ctc_greedy_decode`, `require('ncnn').db_postprocess`, `require('ncnn').decode_dense_detection`, `require('ncnn').decode_matrix_candidates`, `require('ncnn').decode_yolo`, `require('ncnn').decode_yolo_obb`, `require('ncnn').exp`, `require('ncnn').gpu_count`, `require('ncnn').has_vulkan`, `require('ncnn').mask_to_polygon`, `require('ncnn').mat_from_images`, `require('ncnn').mat_from_quad`, `require('ncnn').mat_from_quads`, `require('ncnn').matmul`, `require('ncnn').obb_records_from_rows`, `require('ncnn').points_to_records`, `require('ncnn').records_from_boxes`, `require('ncnn').reshape_keypoints`, `require('ncnn').resize_masks`, `require('ncnn').rotated_nms`, `require('ncnn').scale_keypoints`, `require('ncnn').scale_points`, `require('ncnn').tensor_from_bytes`, `require('ncnn').tensor_from_image`, `require('ncnn').tensor_from_quad`, `require('ncnn').tensor_from_quads`, `require('ncnn').threshold_masks`, `require('ncnn').xywh_to_xyxy`, `require('ncnn').xyxy_to_xywh`
- **no_os_execute** (8): `require('no_os_execute').clear_dirs`, `require('no_os_execute').cp_r`, `require('no_os_execute').killall`, `require('no_os_execute').lchmod_r`, `require('no_os_execute').lchown_r`, `require('no_os_execute').lchownmod_r`, `require('no_os_execute').mkdir_p`, `require('no_os_execute').rm_rf`
- **objc** (2): `require('objc').dispatch.async`, `require('objc').dispatch.sync`
- **paddleocr_ncnn** (3): `require('paddleocr_ncnn').backend_version`, `require('paddleocr_ncnn').has_vulkan`, `require('paddleocr_ncnn').version`
- **path** (18): `require('path.fs').attributes`, `require('path.fs').currentdir`, `require('path.fs').dir`, `require('path.fs').link`, `require('path.fs').mkdir`, `require('path.fs').rmdir`, `require('path.fs').setmode`, `require('path.fs').symlinkattributes`, `require('path.fs').touch`, `require('path.lfs.fs').attributes`, `require('path.lfs.fs').currentdir`, `require('path.lfs.fs').dir`, `require('path.lfs.fs').link`, `require('path.lfs.fs').mkdir`, `require('path.lfs.fs').rmdir`, `require('path.lfs.fs').setmode`, `require('path.lfs.fs').symlinkattributes`, `require('path.lfs.fs').touch`
- **posix** (6): `require('posix').chdir`, `require('posix').setenv`, `require('posix.signal').kill`, `require('posix.stdlib').setenv`, `require('posix.unistd').chdir`, `require('posix.unistd').fork`
- **simulated_location** (3): `require('simulated_location').append`, `require('simulated_location').new`, `require('simulated_location').reset`
- **ssl** (1): `require('ssl.clientparams')`
- **sz** (66): `require('sz').cjson.decode`, `require('sz').cjson.decode_allow_comment`, `require('sz').cjson.decode_array_with_array_mt`, `require('sz').cjson.decode_invalid_numbers`, `require('sz').cjson.decode_max_depth`, `require('sz').cjson.encode`, `require('sz').cjson.encode_empty_table_as_object`, `require('sz').cjson.encode_escape_forward_slash`, `require('sz').cjson.encode_indent`, `require('sz').cjson.encode_invalid_numbers`, `require('sz').cjson.encode_keep_buffer`, `require('sz').cjson.encode_max_depth`, `require('sz').cjson.encode_number_precision`, `require('sz').cjson.encode_skip_unsupported_value_types`, `require('sz').cjson.encode_sparse_array`, `require('sz').cjson.new`, `require('sz').cjson_safe.decode`, `require('sz').cjson_safe.decode_allow_comment`, `require('sz').cjson_safe.decode_array_with_array_mt`, `require('sz').cjson_safe.decode_invalid_numbers`, `require('sz').cjson_safe.decode_max_depth`, `require('sz').cjson_safe.encode`, `require('sz').cjson_safe.encode_empty_table_as_object`, `require('sz').cjson_safe.encode_escape_forward_slash`, `require('sz').cjson_safe.encode_indent`, `require('sz').cjson_safe.encode_invalid_numbers`, `require('sz').cjson_safe.encode_keep_buffer`, `require('sz').cjson_safe.encode_max_depth`, `require('sz').cjson_safe.encode_number_precision`, `require('sz').cjson_safe.encode_skip_unsupported_value_types`, `require('sz').cjson_safe.encode_sparse_array`, `require('sz').cjson_safe.new`, `require('sz').color.is`, `require('sz').color.new`, `require('sz').ftp.download`, `require('sz').ftp.upload`, `require('sz').http.get`, `require('sz').http.post`, `require('sz').json.decode`, `require('sz').json.decode_allow_comment`, `require('sz').json.decode_array_with_array_mt`, `require('sz').json.decode_invalid_numbers`, `require('sz').json.decode_max_depth`, `require('sz').json.encode_empty_table_as_object`, `require('sz').json.encode_escape_forward_slash`, `require('sz').json.encode_indent`, `require('sz').json.encode_invalid_numbers`, `require('sz').json.encode_keep_buffer`, `require('sz').json.encode_max_depth`, `require('sz').json.encode_number_precision`, `require('sz').json.encode_skip_unsupported_value_types`, `require('sz').json.encode_sparse_array`, `require('sz').json.new`, `require('sz').plist.data_convert`, `require('sz').plist.dump`, `require('sz').plist.load`, `require('sz').plist.read`, `require('sz').plist.write`, `require('sz').pos.dbclick`, `require('sz').pos.double_click`, `require('sz').pos.touchMoveTo`, `require('sz').system.hide_keyboard`, `require('sz').system.set_language`, `require('sz').system.set_location_services`, `require('sz').system.set_personalized_advertising`, `require('sz').system.set_user_tracking`
- **table_deep** (3): `require('table_deep').deep_copy`, `require('table_deep').deep_dump`, `require('table_deep').load_string`
- **ui_element** (8): `require('ui_element').get_auto_restart_call_count`, `require('ui_element').get_ui_snapshot_once`, `require('ui_element').hit_test`, `require('ui_element').observe`, `require('ui_element').release`, `require('ui_element').release_handle`, `require('ui_element').springboard_state`, `require('ui_element').stop_service`
- **ui_elerthelper** (12): `require('ui_elerthelper').clearRules`, `require('ui_elerthelper').disable`, `require('ui_elerthelper').enable`, `require('ui_elerthelper').eq`, `require('ui_elerthelper').equalPattern`, `require('ui_elerthelper').getRules`, `require('ui_elerthelper').isEnabled`, `require('ui_elerthelper').plain`, `require('ui_elerthelper').plainPattern`, `require('ui_elerthelper').reload`, `require('ui_elerthelper').setRules`, `require('ui_elerthelper').stop`
- **unix** (1): `require('unix').fork`
- **websocket** (16): `require('websocket.bit').arshift`, `require('websocket.bit').band`, `require('websocket.bit').bnot`, `require('websocket.bit').bor`, `require('websocket.bit').btest`, `require('websocket.bit').bxor`, `require('websocket.bit').extract`, `require('websocket.bit').lrotate`, `require('websocket.bit').lshift`, `require('websocket.bit').replace`, `require('websocket.bit').rol`, `require('websocket.bit').ror`, `require('websocket.bit').rrotate`, `require('websocket.bit').rshift`, `require('websocket.client_gcd')`, `require('websocket.tools').create_tcp_for_family`
- **xui_dialog** (2): `require('xui_dialog').register_record_notification`, `require('xui_dialog').unregister_record_notification`
- **yolo_backend_common** (32): `require('yolo_backend_common').available_provider_names_contains`, `require('yolo_backend_common').bounds_from_points`, `require('yolo_backend_common').build_decoder_schema`, `require('yolo_backend_common').build_label_search_roots`, `require('yolo_backend_common').build_ort_model_info`, `require('yolo_backend_common').build_ort_session_options`, `require('yolo_backend_common').build_search_roots`, `require('yolo_backend_common').clamp`, `require('yolo_backend_common').clip_box`, `require('yolo_backend_common').clone_array`, `require('yolo_backend_common').contains_null_byte`, `require('yolo_backend_common').copy_decoder_schema_overrides`, `require('yolo_backend_common').ends_with`, `require('yolo_backend_common').enrich_detection`, `require('yolo_backend_common').enrich_obb_detection`, `require('yolo_backend_common').file_exists`, `require('yolo_backend_common').flatten_tensor_to_vector`, `require('yolo_backend_common').normalize_class_names`, `require('yolo_backend_common').normalize_provider_list`, `require('yolo_backend_common').normalize_task`, `require('yolo_backend_common').obb_points_from_xywhr`, `require('yolo_backend_common').parent_dir`, `require('yolo_backend_common').parse_classify_options`, `require('yolo_backend_common').parse_detect_options`, `require('yolo_backend_common').provider_list_contains`, `require('yolo_backend_common').push_unique`, `require('yolo_backend_common').resolve_class_names`, `require('yolo_backend_common').resolve_image_object`, `require('yolo_backend_common').resolve_named_resource`, `require('yolo_backend_common').scale_box_to_original`, `require('yolo_backend_common').shallow_copy_table`, `require('yolo_backend_common').split_lines`
- **yolo_coreml** (7): `require('yolo_coreml').clear_compiled_model_cache`, `require('yolo_coreml').compile_model_cached`, `require('yolo_coreml').create`, `require('yolo_coreml').new`, `require('yolo_coreml').open`, `require('yolo_coreml').supported_tasks`, `require('yolo_coreml').tracker`
- **yolo_ncnn** (4): `require('yolo_ncnn').backend_version`, `require('yolo_ncnn').has_vulkan`, `require('yolo_ncnn').supported_tasks`, `require('yolo_ncnn').version`
- **yolo_onnx** (1): `require('yolo_onnx').supported_tasks`
- **yolo_profile_runtime** (30): `require('yolo_profile_runtime').attach_pose_keypoints`, `require('yolo_profile_runtime').attach_segmentation_masks`, `require('yolo_profile_runtime').base_task_for_profile_task`, `require('yolo_profile_runtime').build_public_model_info`, `require('yolo_profile_runtime').build_runtime_decoder_schema`, `require('yolo_profile_runtime').build_transform_options`, `require('yolo_profile_runtime').close_instance`, `require('yolo_profile_runtime').decode_anchor_grid_profile`, `require('yolo_profile_runtime').decode_classify_tensor`, `require('yolo_profile_runtime').decode_with_decoder`, `require('yolo_profile_runtime').deep_copy`, `require('yolo_profile_runtime').deep_merge`, `require('yolo_profile_runtime').enrich_detections`, `require('yolo_profile_runtime').filter_detections`, `require('yolo_profile_runtime').materialize_detect_detections`, `require('yolo_profile_runtime').materialize_obb_detections`, `require('yolo_profile_runtime').normalize_profile_task`, `require('yolo_profile_runtime').parse_task_call_options`, `require('yolo_profile_runtime').pick_first_output`, `require('yolo_profile_runtime').resolve_output_spec`, `require('yolo_profile_runtime').resolve_profile`, `require('yolo_profile_runtime').resolve_runtime_task`, `require('yolo_profile_runtime').run_backend_profile_task`, `require('yolo_profile_runtime').run_classify_entry`, `require('yolo_profile_runtime').run_detect_entry`, `require('yolo_profile_runtime').run_obb_entry`, `require('yolo_profile_runtime').run_profiled_entry`, `require('yolo_profile_runtime').run_unprofiled_entry`, `require('yolo_profile_runtime').select_feature_columns`, `require('yolo_profile_runtime').supported_tasks`
- **zlib** (5): `require('zlib').adler32`, `require('zlib').crc32`, `require('zlib').deflate`, `require('zlib').inflate`, `require('zlib').version`
- **đối tượng FILE*** (4): `FILE*:getfd`, `FILE*:getpid`, `FILE*:setnonblock`, `FILE*:wclose`
- **đối tượng XXTNSPipePtrMeta** (4): `XXTNSPipePtrMeta:close`, `XXTNSPipePtrMeta:read`, `XXTNSPipePtrMeta:wclose`, `XXTNSPipePtrMeta:write`
- **đối tượng XXTNSTaskPtrMeta** (25): `XXTNSTaskPtrMeta:args`, `XXTNSTaskPtrMeta:env`, `XXTNSTaskPtrMeta:exe_path`, `XXTNSTaskPtrMeta:getpid`, `XXTNSTaskPtrMeta:interrupt`, `XXTNSTaskPtrMeta:is_running`, `XXTNSTaskPtrMeta:kill`, `XXTNSTaskPtrMeta:launch`, `XXTNSTaskPtrMeta:pid`, `XXTNSTaskPtrMeta:qos`, `XXTNSTaskPtrMeta:release`, `XXTNSTaskPtrMeta:resume`, `XXTNSTaskPtrMeta:set_args`, `XXTNSTaskPtrMeta:set_env`, `XXTNSTaskPtrMeta:set_exe_path`, `XXTNSTaskPtrMeta:set_work_dir`, `XXTNSTaskPtrMeta:stderr`, `XXTNSTaskPtrMeta:stdin`, `XXTNSTaskPtrMeta:stdout`, `XXTNSTaskPtrMeta:suspend`, `XXTNSTaskPtrMeta:terminate`, `XXTNSTaskPtrMeta:termination_reason`, `XXTNSTaskPtrMeta:termination_status`, `XXTNSTaskPtrMeta:wait_until_exit`, `XXTNSTaskPtrMeta:work_dir`
- **đối tượng XXTTask2PtrMeta** (26): `XXTTask2PtrMeta:args`, `XXTTask2PtrMeta:env`, `XXTTask2PtrMeta:exe_path`, `XXTTask2PtrMeta:getpid`, `XXTTask2PtrMeta:gid`, `XXTTask2PtrMeta:is_running`, `XXTTask2PtrMeta:kill`, `XXTTask2PtrMeta:launch`, `XXTTask2PtrMeta:pgid`, `XXTTask2PtrMeta:pid`, `XXTTask2PtrMeta:qos`, `XXTTask2PtrMeta:release`, `XXTTask2PtrMeta:resume`, `XXTTask2PtrMeta:set_args`, `XXTTask2PtrMeta:set_env`, `XXTTask2PtrMeta:set_exe_path`, `XXTTask2PtrMeta:set_uid`, `XXTTask2PtrMeta:set_work_dir`, `XXTTask2PtrMeta:stderr`, `XXTTask2PtrMeta:stdin`, `XXTTask2PtrMeta:stdout`, `XXTTask2PtrMeta:suspend`, `XXTTask2PtrMeta:terminate`, `XXTTask2PtrMeta:uid`, `XXTTask2PtrMeta:wait_until_exit`, `XXTTask2PtrMeta:work_dir`
- **đối tượng _LuaDispatchSourceCallback** (7): `_LuaDispatchSourceCallback:get_data`, `_LuaDispatchSourceCallback:get_handle`, `_LuaDispatchSourceCallback:get_mask`, `_LuaDispatchSourceCallback:merge_data`, `_LuaDispatchSourceCallback:release`, `_LuaDispatchSourceCallback:resume`, `_LuaDispatchSourceCallback:suspend`
- **đối tượng _LuaHIDEventCallbackHandle** (1): `_LuaHIDEventCallbackHandle:release`
- **đối tượng app.xxtouch.ui_element.observer** (5): `app.xxtouch.ui_element.observer:add`, `app.xxtouch.ui_element.observer:close`, `app.xxtouch.ui_element.observer:is_running`, `app.xxtouch.ui_element.observer:last_error`, `app.xxtouch.ui_element.observer:remove`
- **đối tượng app.xxtouch.ui_element.snapshot** (8): `app.xxtouch.ui_element.snapshot:click`, `app.xxtouch.ui_element.snapshot:find`, `app.xxtouch.ui_element.snapshot:find_all`, `app.xxtouch.ui_element.snapshot:increase`, `app.xxtouch.ui_element.snapshot:scroll`, `app.xxtouch.ui_element.snapshot:set_text`, `app.xxtouch.ui_element.snapshot:set_value`, `app.xxtouch.ui_element.snapshot:toggle`
- **đối tượng apple_ocr_request_object** (3): `apple_ocr_request_object:destroy`, `apple_ocr_request_object:is`, `apple_ocr_request_object:is_done`
- **đối tượng async_alert{object}** (2): `async_alert{object}:dismiss`, `async_alert{object}:results`
- **đối tượng async_http_request_object** (7): `async_http_request_object:cancel`, `async_http_request_object:is_completion`, `async_http_request_object:is_response_ready`, `async_http_request_object:progress`, `async_http_request_object:read_chunk`, `async_http_request_object:response_head`, `async_http_request_object:results`
- **đối tượng cffi_cdata_handle** (5): `cffi_cdata_handle:__add`, `cffi_cdata_handle:__call`, `cffi_cdata_handle:__len`, `cffi_cdata_handle:__lt`, `cffi_cdata_handle:__newindex`
- **đối tượng cffi_lib_handle** (1): `cffi_lib_handle:__newindex`
- **đối tượng colorcall{class}** (1): `colorcall{class}:__call`
- **đối tượng color{method}** (18): `color{method}:__add`, `color{method}:__band`, `color{method}:__bnot`, `color{method}:__bor`, `color{method}:__bxor`, `color{method}:__call`, `color{method}:__div`, `color{method}:__eq`, `color{method}:__idiv`, `color{method}:__len`, `color{method}:__mul`, `color{method}:__newindex`, `color{method}:__pow`, `color{method}:__shl`, `color{method}:__shr`, `color{method}:__sub`, `color{method}:__tostring`, `color{method}:__unm`
- **đối tượng coreml.decoder** (3): `coreml.decoder:decode`, `coreml.decoder:schema`, `coreml.decoder:task`
- **đối tượng coreml.tracker** (4): `coreml.tracker:close`, `coreml.tracker:reset`, `coreml.tracker:state`, `coreml.tracker:update`
- **đối tượng coreml_multi_array_object** (1): `coreml_multi_array_object:is_text_tokenizer`
- **đối tượng coreml_vision_request_object** (9): `coreml_vision_request_object:close`, `coreml_vision_request_object:input_count`, `coreml_vision_request_object:input_features`, `coreml_vision_request_object:input_info`, `coreml_vision_request_object:input_names`, `coreml_vision_request_object:output_count`, `coreml_vision_request_object:output_info`, `coreml_vision_request_object:output_names`, `coreml_vision_request_object:uses_cpu_only`
- **đối tượng cv.mat** (92): `cv.mat:absdiff`, `cv.mat:adaptive_threshold`, `cv.mat:add`, `cv.mat:add_weighted`, `cv.mat:astype`, `cv.mat:bilateral_filter`, `cv.mat:bitwise_and`, `cv.mat:bitwise_not`, `cv.mat:bitwise_or`, `cv.mat:bitwise_xor`, `cv.mat:blur`, `cv.mat:bytes`, `cv.mat:calc_hist`, `cv.mat:canny`, `cv.mat:cart_to_polar`, `cv.mat:channels`, `cv.mat:circle`, `cv.mat:clahe`, `cv.mat:clone`, `cv.mat:compare`, `cv.mat:compare_hist`, `cv.mat:connected_components_with_stats`, `cv.mat:convert_scale_abs`, `cv.mat:copy_make_border`, `cv.mat:copy_to`, `cv.mat:count_non_zero`, `cv.mat:cvt_color`, `cv.mat:depth`, `cv.mat:dilate`, `cv.mat:distance_transform`, `cv.mat:divide`, `cv.mat:draw_contours`, `cv.mat:equalize_hist`, `cv.mat:erode`, `cv.mat:extract_channel`, `cv.mat:fill_poly`, `cv.mat:find_contours`, `cv.mat:find_non_zero`, `cv.mat:flip`, `cv.mat:flood_fill`, `cv.mat:gaussian_blur`, `cv.mat:get`, `cv.mat:get_rect_sub_pix`, `cv.mat:good_features_to_track`, `cv.mat:hough_circles`, `cv.mat:hough_lines_p`, `cv.mat:hu_moments`, `cv.mat:in_range`, `cv.mat:insert_channel`, `cv.mat:laplacian`, `cv.mat:line`, `cv.mat:magnitude`, `cv.mat:match_template`, `cv.mat:mean`, `cv.mat:mean_std_dev`, `cv.mat:median_blur`, `cv.mat:min_max_loc`, `cv.mat:moments`, `cv.mat:morphology_ex`, `cv.mat:multiply`, `cv.mat:norm`, `cv.mat:normalize`, `cv.mat:phase`, `cv.mat:phase_correlate`, `cv.mat:polar_to_cart`, `cv.mat:polylines`, `cv.mat:put_text`, `cv.mat:pyr_down`, `cv.mat:pyr_up`, `cv.mat:rectangle`, `cv.mat:reduce`, `cv.mat:remap`, `cv.mat:repeat`, `cv.mat:reshape`, `cv.mat:resize`, `cv.mat:roi`, `cv.mat:rotate`, `cv.mat:scharr`, `cv.mat:set`, `cv.mat:set_to`, `cv.mat:shape`, `cv.mat:size`, `cv.mat:sobel`, `cv.mat:split`, `cv.mat:subtract`, `cv.mat:sum`, `cv.mat:threshold`, `cv.mat:to_image`, `cv.mat:transpose`, `cv.mat:type`, `cv.mat:warp_affine`, `cv.mat:warp_perspective`
- **đối tượng cv.vision.background** (3): `cv.vision.background:apply`, `cv.vision.background:get_background_image`, `cv.vision.background:release`
- **đối tượng cv.vision.capture** (4): `cv.vision.capture:get`, `cv.vision.capture:read`, `cv.vision.capture:release`, `cv.vision.capture:set`
- **đối tượng cv.vision.cascade** (2): `cv.vision.cascade:detect_multi_scale`, `cv.vision.cascade:release`
- **đối tượng cv.vision.detector** (2): `cv.vision.detector:detect`, `cv.vision.detector:release`
- **đối tượng cv.vision.feature** (4): `cv.vision.feature:compute`, `cv.vision.feature:detect`, `cv.vision.feature:detect_and_compute`, `cv.vision.feature:release`
- **đối tượng cv.vision.hog** (3): `cv.vision.hog:compute`, `cv.vision.hog:detect_multi_scale`, `cv.vision.hog:release`
- **đối tượng cv.vision.matcher** (3): `cv.vision.matcher:knn_match`, `cv.vision.matcher:match`, `cv.vision.matcher:release`
- **đối tượng cv.vision.qr** (4): `cv.vision.qr:decode`, `cv.vision.qr:detect`, `cv.vision.qr:detect_and_decode`, `cv.vision.qr:release`
- **đối tượng cv.vision.writer** (2): `cv.vision.writer:release`, `cv.vision.writer:write`
- **đối tượng detect_rectangles_request_object** (3): `detect_rectangles_request_object:destroy`, `detect_rectangles_request_object:is`, `detect_rectangles_request_object:is_done`
- **đối tượng directory metatable** (2): `directory metatable:close`, `directory metatable:next`
- **đối tượng image_object** (24): `image_object:__tostring`, `image_object:apple_ocr`, `image_object:binarization`, `image_object:binarize`, `image_object:color_of_point`, `image_object:cv_binarization`, `image_object:cv_binarization_copy`, `image_object:cv_binarize`, `image_object:cv_binarize_copy`, `image_object:cv_binaryzation_copy`, `image_object:cv_find_image_old`, `image_object:cv_find_polygon`, `image_object:cv_resize_copy`, `image_object:cv_to_mat`, `image_object:detect_rectangles`, `image_object:dm_find_str`, `image_object:height`, `image_object:is_color`, `image_object:is_destroyed`, `image_object:qr_scan`, `image_object:to_matrix`, `image_object:turn_upondown`, `image_object:turn_upsidedown`, `image_object:width`
- **đối tượng lock metatable** (1): `lock metatable:free`
- **đối tượng matrix_dict_object** (6): `matrix_dict_object:add_with_dict`, `matrix_dict_object:add_with_string`, `matrix_dict_object:copy`, `matrix_dict_object:dump`, `matrix_dict_object:remove`, `matrix_dict_object:size`
- **đối tượng paddle_ocr_context** (2): `paddle_ocr_context:destroy`, `paddle_ocr_context:predict`
- **đối tượng poscall{class}** (1): `poscall{class}:__call`
- **đối tượng pos{method}** (3): `pos{method}:__lt`, `pos{method}:__newindex`, `pos{method}:__tostring`
- **đối tượng proxy_session_object** (13): `proxy_session_object:cookies_for_url`, `proxy_session_object:copy`, `proxy_session_object:delete`, `proxy_session_object:delete_cookies_for_url`, `proxy_session_object:get`, `proxy_session_object:get_stream`, `proxy_session_object:head`, `proxy_session_object:move`, `proxy_session_object:options`, `proxy_session_object:post`, `proxy_session_object:put`, `proxy_session_object:request`, `proxy_session_object:trace`
- **đối tượng uimatcher** (3): `uimatcher:destroy`, `uimatcher:is_destroyed`, `uimatcher:match`
- **đối tượng xxtouch.hardware_gamepad** (8): `xxtouch.hardware_gamepad:disconnect`, `xxtouch.hardware_gamepad:down`, `xxtouch.hardware_gamepad:get_properties`, `xxtouch.hardware_gamepad:is_connected`, `xxtouch.hardware_gamepad:reset`, `xxtouch.hardware_gamepad:set_dpad`, `xxtouch.hardware_gamepad:set_stick`, `xxtouch.hardware_gamepad:up`
- **đối tượng xxtouch.hardware_keyboard** (5): `xxtouch.hardware_keyboard:disconnect`, `xxtouch.hardware_keyboard:down`, `xxtouch.hardware_keyboard:get_properties`, `xxtouch.hardware_keyboard:is_connected`, `xxtouch.hardware_keyboard:up`
- **đối tượng xxtouch.hardware_mouse** (7): `xxtouch.hardware_mouse:disconnect`, `xxtouch.hardware_mouse:down`, `xxtouch.hardware_mouse:get_properties`, `xxtouch.hardware_mouse:is_connected`, `xxtouch.hardware_mouse:move`, `xxtouch.hardware_mouse:scroll`, `xxtouch.hardware_mouse:up`

## TEST-SKIP: Chưa có bài kiểm nào gọi (269 / 5958)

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
- **posix** (7): `require('posix').abort`, `require('posix').openpty`, `require('posix._strict')`, `require('posix.stdlib').abort`, `require('posix.sys.msg').msgget`, `require('posix.unistd')._exit`, `require('posix.util').openpty`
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
