<!-- Tệp sinh tự động: python3 -I scripts/api_matrix.py. Không sửa tay. -->
# Bảng đối chiếu từng lệnh — bản gốc 1.3.8-20261225 và XtouchPR

Sinh bằng `scripts/api_matrix.py` từ dữ liệu trong `docs/api/`: danh sách tên lấy từ chính hai bản gốc và từ engine của ta, bằng chứng kiểm là **lượt gọi thật** ghi trong lúc chạy bài kiểm trên PC (engine gắn bộ ghi, `tests/apitrace/`), không phải tìm chữ. Riêng nhóm JavaScript và web, cột bài kiểm lấy từ mã của bài kiểm.
“iPhone đạt” là bộ kiểm `tests/device/*` của bản 0.49 (53) ngày 2026-12-28; những gì sửa sau bản đó mới chạy trên PC.

## Số đếm

Mẫu số: **5958 lệnh gọi được của bản gốc mới** (hàm, phương thức, điểm gọi web). Tên cũ và tên riêng của XtouchPR đếm riêng bên dưới.

| Trạng thái | Biến toàn cục | Mô-đun qua require | Phương thức của đối tượng | Môi trường JavaScript (jscore) | Điểm gọi qua web | Tổng / 5958 | Nghĩa |
|---|---:|---:|---:|---:|---:|---:|---|
| SOURCE-ONLY | 32 | 1 | 4 | 201 | 1 | 239 | có trong mã kiểm thử, chưa có kết quả riêng cho lệnh |
| FULL-VERIFIED | 0 | 0 | 0 | 0 | 0 | 0 | chạy đúng trên PC và trên iPhone (0.49), có mốc đối chiếu với bản gốc hoặc tài liệu |
| TEST-PASS | 1014 | 2293 | 543 | 900 | 63 | 4813 | đã được bài kiểm gọi và chạy đúng ở nơi ghi trong cột kết quả |
| UNVERIFIED | 192 | 151 | 62 | 165 | 0 | 570 | bài kiểm chạy đúng, nhưng chưa có mốc đối chiếu nào với bản gốc hay tài liệu công khai, hoặc tài liệu ghi rõ là chưa đối chiếu |
| MISMATCH | 4 | 13 | 8 | 0 | 4 | 29 | có và chạy, khác bản gốc ở chỗ đã ghi |
| INCOMPLETE | 5 | 7 | 0 | 3 | 0 | 15 | có và chạy, còn một phần chưa làm |
| SOURCE-READY | 9 | 27 | 3 | 36 | 0 | 75 | bài kiểm mới chỉ gọi với đối số sai (kiểm câu lỗi), chưa có lượt gọi đúng |
| DEVICE-TEST-PENDING | 18 | 11 | 4 | 0 | 0 | 33 | trên PC chỉ trả lời “không có iOS”; cần chạy trên máy và chưa có bài kiểm trên máy |
| ENTITLEMENT-PENDING | 0 | 0 | 0 | 0 | 0 | 0 | mã đã có, chờ quyền Apple |
| TEST-SKIP | 2 | 11 | 11 | 2 | 0 | 26 | có mã, chưa bài kiểm nào gọi tới |
| PLATFORM-UNSUPPORTED | 0 | 0 | 0 | 0 | 4 | 4 | iOS không cho làm |
| TEST-FAIL | 0 | 0 | 0 | 0 | 0 | 0 | bài kiểm thất bại |
| MISSING | 10 | 1 | 0 | 143 | 0 | 154 | bản gốc mới có, XtouchPR không có |
| **Tổng** | 1286 | 2515 | 635 | 1450 | 72 | 5958 | |

| Số | Đếm được | Mẫu số |
|---|---:|---:|
| Tên gọi được trong script (toàn cục, mô-đun, đối tượng) | 4436 | 5958 |
| — trong đó số hàm khác nhau (một hàm có thể mang nhiều tên) | 3586 | 4436 |
| — có trong XtouchPR | 4425 | 4436 |
| SOURCE-ONLY của nhóm JavaScript và web: đọc mã bài kiểm, không ghi lượt gọi | 202 | 239 |
| — được bài kiểm trên PC gọi và trả kết quả | 4282 | 4436 |
| — có trong mã bài kiểm iPhone | 445 | 4436 |
| Mới so với bản gốc cũ (NEW) | 494 | 4436 |
| Đổi hành vi so với bản gốc cũ, có ghi trong tài liệu (CHANGED) | 0 | 4436 |
| Bản gốc mới đã bỏ (REMOVED) | 11 | 3953 |
| Cần quyền Apple | 96 | 4436 |
| Tên riêng của XtouchPR (bản gốc không có) | 1006 | 1006 |
| Hằng số, bảng và biến của bản gốc mới | 4650 | 4650 |
| — có trong XtouchPR | 4342 | 4650 |
| — số có giá trị trùng bản gốc, đọc trên cùng một máy | 1820 | 1895 |

Bộ kiểm trên iPhone:

| Bộ | Đạt | Lỗi | Bỏ qua | Bản | Máy |
|---|---:|---:|---:|---|---|
| api | 43 | 0 | 0 | 0.49 (53) | cả hai máy |
| ax | 29 | 0 | 0 | 0.49 (53) | cả hai máy |
| calls | chờ | 0 | 0 | — | chưa chạy |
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
| `msgtest` | lời gọi đúng trả nil và lý do; bản gốc trả true mà không có tài liệu nói nó làm gì (tests/compat/matrix_more.lua) | Lua/compat/ffi_system.c:716 |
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

## MISMATCH: Khác bản gốc (29 / 5958)

| Lệnh | Còn thiếu gì | Mã nguồn |
|---|---|---|
| `file.insert_lines` | đối số sai: bản gốc báo lỗi sau khi đã làm hỏng tệp, ở đây báo trước (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/std.lua:181 → Lua/handbook/handbook.lua:375 |
| `file.unzip` | tên có dấu giữ dạng trong tệp zip, bản gốc ghi dạng tách NFD (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | Lua/compat/std.lua:191 → Lua/compat/std.lua:43 |
| `image.load_pixels_data` | bản gốc đọc 4 byte là điểm ảnh 10 bit mở rộng của màn hình (mỗi kênh (v - 384) / 2, kẹp 0..255); ở đây là B, G, R, A đúng như screen.surfbytes của ta trả (cố ý) (tests/compat/observed_refcv_more.lua, docs/ORIGINAL-20261225.md) | Lua/compat/image.c:31 |
| `sys.ctlbyname` | tên không có: bản gốc ném “not enough memory”, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md dòng 1385) | iOS/AutoBridge.c:7500 |
| `require('image.cv').stitch_long` | ghép khác bản gốc: hai trang 110 và 130 dòng chung 40 dòng, bản gốc ra 190 dòng, ở đây đúng 200; hai trang y hệt: 214 và 200; khác bề rộng: bản gốc vẫn ghép, ở đây nil và lý do (tests/compat/observed_stitchlong.lua) | Lua/compat/image_cv.lua:345 → Lua/compat/image_cv.c:106 |
| `require('jscore').context` | hàm Lua đưa sang JavaScript thì chạy được, bản gốc từ chối (mở rộng); thứ tự thuộc tính trong JSON lỗi khác (docs/ORIGINAL-20261225.md “Khác bản gốc trong jscore”) | Lua/compat/ffi_jscore.c:753 |
| `require('jscore').shared_context` | hàm Lua đưa sang JavaScript thì chạy được, bản gốc từ chối (mở rộng); thứ tự thuộc tính trong JSON lỗi khác (docs/ORIGINAL-20261225.md “Khác bản gốc trong jscore”) | Lua/compat/ffi_jscore.c:760 |
| `require('lcurl').version` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:218 |
| `require('lcurl').version_info` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:242 |
| `require('lcurl.safe').version` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:218 |
| `require('lcurl.safe').version_info` | libcurl 8.24.0 với mbedTLS, bản gốc 7.85.0 với OpenSSL (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/lua-curl/src/lcurl.c:242 |
| `require('objc').ivars` | tên lớp dạng chữ: ở đây nhận, bản gốc từ chối (mở rộng) (docs/ORIGINAL-20261225.md “objc”) | Lua/compat/ffi_objc.lua:195 → Lua/compat/ffi_objc.lua:44 |
| `require('objc').tolua` | đổi được cả NSDate, NSData và giữ chữ có byte 0; bản gốc từ chối NSDate, cắt chữ ở byte 0 (cố ý) (docs/ORIGINAL-20261225.md “objc”) | Lua/compat/ffi_objc.lua:233 → Lua/compat/ffi.c:32 |
| `require('onnxruntime').load_custom_op_library` | iOS chỉ nạp mã ký cùng ứng dụng: từ chối với câu lỗi khác bản gốc (docs/ORIGINAL-20261225.md dòng 911) | Lua/handbook/coreml.lua:996 → Lua/handbook/coreml.lua:998 |
| `require('socket.http').request` | Content-Length không nguyên: bản gốc đọc mãi, ở đây đọc tới khi đóng kết nối (cố ý) (docs/ORIGINAL-20261225.md “Mạng và tệp”) | third_party/copas/copas.lua:93 → third_party/copas/copas.lua:82 |
| `require('ui_element').scroll` | bộ chọn không khớp: bản gốc treo, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |
| `require('ui_element').set_value` | bộ chọn không khớp: bản gốc treo, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “ui_element 0.6.6”) | Lua/compat/input.lua:443 → Lua/compat/input.lua:40 |
| `image_object:dm_find_str` | cùng chỗ, cùng chữ; mỗi mục ở đây có thêm line và sim (mở rộng) (tests/compat/observed_refcv_more.lua) | Lua/compat/image.lua:187 → iOS/AutoBridge.c:4496 |
| `image_object:dm_ocr` | trong mảng trắng đặc lớn hơn chữ, số lần khớp khác (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:186 → iOS/AutoBridge.c:4544 |
| `image_object:draw_image` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4235 |
| `image_object:get_color` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4194 |
| `image_object:resize` | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:44 → Lua/compat/image.c:213 |
| `image_object:resize_copy` | cạnh âm: bản gốc trả ảnh hỏng hoặc dừng script, ở đây báo lỗi (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | Lua/compat/image.lua:43 → Lua/compat/image.c:213 |
| `image_object:save_to_png_file` | ghi hỏng: bản gốc không trả gì, ở đây nil và lý do (cố ý) (docs/ORIGINAL-20261225.md “Khác và để nguyên”) | iOS/AutoBridge.c:4603 |
| `image_object:set_color` | điểm nửa trong suốt: ở đây giữ màu thẳng, bản gốc giữ màu đã nhân (cố ý) (docs/ORIGINAL-20261225.md dòng 1381) | iOS/AutoBridge.c:4208 |
| `GET /download_encript` | định dạng mã hoá riêng của bản gốc: ở đây từ chối và nói rõ (cố ý) (tests/webserver/client.py) | iOS/WebControl.swift:491 |
| `POST /api/check-xxt` | định dạng mã hoá riêng của bản gốc: ở đây từ chối và nói rõ (cố ý) (tests/webserver/client.py) | iOS/WebConsoleApi.swift:20 |
| `POST /encript` | định dạng mã hoá riêng của bản gốc: ở đây từ chối và nói rõ (cố ý) (tests/webserver/client.py) | iOS/WebControl.swift:491 |
| `POST /encript_file` | định dạng mã hoá riêng của bản gốc: ở đây từ chối và nói rõ (cố ý) (tests/webserver/client.py) | iOS/WebConsoleApi.swift:20 |

## TEST-FAIL: Bài kiểm thất bại (0 / 5958)

Không có.

## ENTITLEMENT-PENDING: Chờ quyền Apple (0 / 5958)

Không có.

## PLATFORM-UNSUPPORTED: iOS không cho làm (4 / 5958)

| Lệnh | Còn thiếu gì | Mã nguồn |
|---|---|---|
| `POST /set_no_low_power_alert_on` | tuỳ chọn chỉ có trên iOS 12 trở xuống đã jailbreak; tắt thì được (tests/webserver/client.py) | iOS/WebConsoleApi.swift:17 |
| `POST /set_no_need_pushid_alert_on` | tuỳ chọn chỉ có trên iOS 12 trở xuống đã jailbreak; tắt thì được (tests/webserver/client.py) | iOS/WebConsoleApi.swift:18 |
| `POST /set_no_nosim_alert_on` | tuỳ chọn chỉ có trên iOS 12 trở xuống đã jailbreak; tắt thì được (tests/webserver/client.py) | iOS/WebConsoleApi.swift:17 |
| `POST /update_deb` | gói .deb cần jailbreak; ở đây dùng trang /upgrade với gói .tipa (tests/webserver/client.py) | iOS/WebControl.swift:1096 |

## DEVICE-TEST-PENDING: Chỉ thử được trên máy, chưa có bài kiểm trên máy (33 / 5958)

- **(hàm toàn cục)** (7): `DelAllPhoto`, `bypass_jetsam`, `clearAllPhotos`, `imageOperMerge`, `removeAllContactsFromAB`, `xxtouch_restart`, `xxtouch_start_watcher`
- **app** (1): `app.set_tcc`
- **clear** (1): `clear.all_photos`
- **device** (3): `device.auto_brightness_off`, `device.auto_brightness_on`, `device.disconnect_wifi`
- **sys** (1): `sys.set_locale`
- **touch** (2): `touch.set_show_pose`, `touch.show_pose`
- **utils** (3): `utils.clear_contacts`, `utils.remove_all_contacts`, `utils.video_to_album`
- **alerthelper** (1): `require('alerthelper').setRules`
- **objc** (3): `require('objc').throw`, `require('objc').try`, `require('objc').trycatch`
- **secureview** (3): `require('secureview').add_subview`, `require('secureview').set_ignores_hit`, `require('secureview').set_secure`
- **sz** (4): `require('sz').system.autolock_time`, `require('sz').system.ctlbyname`, `require('sz').system.dismiss_alerts`, `require('sz').system.set_locale`
- **đối tượng _LuaCFNotificationCenterCallbackHandle** (1): `_LuaCFNotificationCenterCallbackHandle:release`
- **đối tượng _LuaCPDistributedMessagingCenterCallbackHandle** (1): `_LuaCPDistributedMessagingCenterCallbackHandle:release`
- **đối tượng image_object** (2): `image_object:save_to_album`, `image_object:save_to_album_safe`

## SOURCE-READY: Mới kiểm câu lỗi (75 / 5958)

- **app** (1): `app.reinstall`
- **(hàm toàn cục)** (7): `cloudOcrInit`, `cloudOcrText`, `cloudOcrTextEx`, `localOcrText`, `root_start`, `saveImageToAlbum`, `saveVideoToAlbum`
- **package** (1): `package.loadlib`
- **js** (36): `AbortSignal`, `Canvas`, `CanvasGradient`, `CanvasPattern`, `CanvasRenderingContext2D`, `ReadableByteStreamController`, `ReadableStreamBYOBRequest`, `ReadableStreamDefaultController`, `TransformStreamDefaultController`, `URL.createObjectURL`, `URL.revokeObjectURL`, `WritableStreamDefaultController`, `__jsc_native_dns.promises.resolveAny`, `__jsc_native_screen.captureCanvasSync`, `__jsc_native_sys.ctlbyname`, `_readOnlyError`, `assert.fail`, `assert.strict.fail`, `loadCanvas`, `process.exit`, `registerFont`, `require(canvas).Canvas`, `require(canvas).CanvasGradient`, `require(canvas).CanvasPattern`, `require(canvas).CanvasRenderingContext2D`, `require(canvas).registerFont`, `require(crypto).KeyObject`, `require(image).load_file`, `require(key).press`, `require(screen).captureCanvasSync`, `require(stream/web).ReadableByteStreamController`, `require(stream/web).ReadableStreamBYOBRequest`, `require(stream/web).ReadableStreamDefaultController`, `require(stream/web).TransformStreamDefaultController`, `require(stream/web).WritableStreamDefaultController`, `require(tls).connect`
- **captcha_recognizer** (1): `require('captcha_recognizer').Slider`
- **image.cv** (5): `require('image.cv').find_shapes`, `require('image.cv').new_paddle_yolov3`, `require('image.cv').new_paddle_yolov3_object_detector`, `require('image.cv').paddle_ocr`, `require('image.cv').paddle_ocr_init`
- **lsqlite3** (1): `require('lsqlite3').__newindex`
- **ncnn** (3): `require('ncnn').net`, `require('ncnn').proto_masks`, `require('ncnn').session`
- **paddleocr_ncnn** (3): `require('paddleocr_ncnn').create`, `require('paddleocr_ncnn').new`, `require('paddleocr_ncnn').open`
- **posix** (8): `require('posix').exec`, `require('posix').execp`, `require('posix').execx`, `require('posix.deprecated').exec`, `require('posix.deprecated').execp`, `require('posix.unistd')._exit`, `require('posix.unistd').exec`, `require('posix.unistd').execp`
- **socket** (1): `require('socket.serial')`
- **sz** (1): `require('sz').sqlite3.__newindex`
- **unix** (2): `require('unix').chroot`, `require('unix').setgroups`
- **yolo_backend_common** (1): `require('yolo_backend_common').resolve_image_input`
- **yolo_ncnn** (1): `require('yolo_ncnn').new`
- **đối tượng apple_ocr_request_object** (1): `apple_ocr_request_object:results`
- **đối tượng detect_rectangles_request_object** (1): `detect_rectangles_request_object:results`
- **đối tượng struct sockaddr** (1): `struct sockaddr:__tostring`

## UNVERIFIED: Chưa có mốc đối chiếu (570 / 5958)

- **accelerometer** (5): `accelerometer.rotate_home_on_bottom`, `accelerometer.rotate_home_on_left`, `accelerometer.rotate_home_on_right`, `accelerometer.rotate_home_on_top`, `accelerometer.shake`
- **(hàm toàn cục)** (81): `addContactToAB`, `answer_call`, `appKill`, `appRun`, `clearCookies`, `clearIDFAV`, `clearKeyChain`, `clearPasteboard`, `clipText`, `closeApp`, `connectToWifi`, `copyText`, `cpdistributed_messaging_center_run_server_on_current_thread`, `cpdistributed_messaging_center_send_message`, `dialogInput`, `dialogRet`, `doublePressHomeKey`, `fix_xxt_dirs_permissions`, `getNetIP`, `getNetTime`, `hid_start_record`, `hid_stop_record`, `inputStr`, `inputText`, `ipaInstall`, `ipaUninstall`, `lockDevice`, `logDebug`, `lua_exit`, `lua_restart`, `moveTo`, `moveTowards`, `multiColTap`, `notifyMessage`, `notifyVibrate`, `notifyVoice`, `openURL`, `playAudio`, `pressHomeKey`, `randomTap`, `readPasteboard`, `register_record_notification`, `reject_call`, `resetIDLETimer`, `rotateScreen`, `runApp`, `setAirplaneMode`, `setAutoLockTime`, `setBTEnable`, `setBacklightLevel`, `setCellularDataEnable`, `setRotationLockEnable`, `setScreenResolution`, `setScreenScale`, `setVPNEnable`, `setVolumeLevel`, `setWifiEnable`, `shakeDevice`, `showFloatButton`, `sign_block_copy_helper`, `sign_block_dispose_helper`, `sign_block_invoke`, `snapAndSave`, `snapshotRegion`, `spin_lock`, `spin_trylock`, `spin_unlock`, `sysLog`, `tap`, `toast_service_start`, `touchDown`, `touchMove`, `touchUp`, `unlockDevice`, `unregister_record_notification`, `vibrator`, `wLog`, `writePasteboard`, `x509_verify`, `xui_dialog_dismiss`, `xui_dialog_show`
- **app** (1): `app.kill`
- **async_alert** (1): `async_alert.new`
- **clear** (2): `clear.memory`, `clear.pasteboard`
- **device** (26): `device.airplane_mode_off`, `device.airplane_mode_on`, `device.bluetooth_off`, `device.bluetooth_on`, `device.change_resolution`, `device.data_off`, `device.data_on`, `device.home_double_tap`, `device.home_tap`, `device.join_wifi_safe`, `device.join_wifi_unsafe`, `device.mute_off`, `device.mute_on`, `device.reduce_motion_slide_off`, `device.reduce_motion_slide_on`, `device.reset_resolution`, `device.scan_wifi`, `device.scan_wifi_safe`, `device.scan_wifi_unsafe`, `device.start_join_wifi`, `device.start_scan_wifi`, `device.stop_sound`, `device.vpn_off`, `device.vpn_on`, `device.wifi_off`, `device.wifi_on`
- **dialog** (2): `dialog.register_record_notification`, `dialog.unregister_record_notification`
- **ethconf** (1): `ethconf.set_config`
- **ffi** (1): `ffi.cdef`
- **json** (2): `json.decode_array_with_array_mt`, `json.encode_indent`
- **pasteboard** (1): `pasteboard.dump`
- **pos** (2): `pos.click`, `pos.touch_move_to`
- **profile** (5): `profile.clear`, `profile.filter`, `profile.import`, `profile.install`, `profile.remove`
- **screen** (2): `screen.set_dev_size`, `screen.set_scale`
- **sys** (10): `sys.hide_keyboard`, `sys.set_language`, `sys.set_location_services`, `sys.set_personalized_advertising`, `sys.set_user_tracking`, `sys.setegid`, `sys.seteuid`, `sys.setgid`, `sys.setpgid`, `sys.setuid`
- **thread** (1): `thread.exit`
- **touch** (13): `touch.click`, `touch.down`, `touch.hand_begin`, `touch.hand_end`, `touch.init`, `touch.move_to`, `touch.old_down`, `touch.old_move`, `touch.old_up`, `touch.send_multi`, `touch.set_accuracy`, `touch.set_mode`, `touch.up`
- **ui_element_builtin** (14): `ui_element_builtin.clear_text`, `ui_element_builtin.click`, `ui_element_builtin.decrease`, `ui_element_builtin.expand`, `ui_element_builtin.get_auto_restart_call_count`, `ui_element_builtin.increase`, `ui_element_builtin.input_text`, `ui_element_builtin.scroll`, `ui_element_builtin.set_auto_restart_call_count_threshold`, `ui_element_builtin.set_checked`, `ui_element_builtin.set_text`, `ui_element_builtin.set_value`, `ui_element_builtin.stop_service`, `ui_element_builtin.toggle`
- **utils** (4): `utils.add_contacts_start`, `utils.clear_contacts_start`, `utils.close_code_scanner`, `utils.net_ip`
- **wificonf** (1): `wificonf.set_config`
- **xpp** (17): `xpp.dismiss_ui`, `xpp.reload_ui`, `xpp.setup_ui`, `xpp.show_ui`, `xpp.ui_dismiss`, `xpp.ui_reload`, `xpp.ui_setup`, `xpp.ui_show`, `xpp.xui.clear`, `xpp.xui.dismiss`, `xpp.xui.get`, `xpp.xui.read`, `xpp.xui.reload`, `xpp.xui.set`, `xpp.xui.setup`, `xpp.xui.show`, `xpp.xui.write`
- **js** (165): `AbortError`, `BunboxStructLite.pointer`, `DOMException`, `Headers`, `Headers.prototype._toObject`, `Headers.prototype.append`, `Headers.prototype.delete`, `Headers.prototype.entries`, `Headers.prototype.forEach`, `Headers.prototype.get`, `Headers.prototype.getSetCookie`, `Headers.prototype.has`, `Headers.prototype.keys`, `Headers.prototype.set`, `Headers.prototype.values`, `ReadableStreamBYOBReader`, `Request`, `Request.prototype.clone`, `Response.error`, `Response.json`, `Response.prototype.clone`, `Response.redirect`, `TextDecoderStream`, `TextEncoderStream`, `WebSocket`, `WebSocket.Server`, `WebSocketServer`, `__jsc_native_bun_ffi.CString`, `__jsc_native_bun_ffi.allocArrayBuffer`, `__jsc_native_bun_ffi.freeArrayBuffer`, `__jsc_native_bun_ffi.read.i64`, `__jsc_native_bun_ffi.read.int64`, `__jsc_native_bun_ffi.read.u64`, `__jsc_native_bun_ffi.read.uint64`, `__jsc_native_bun_ffi.write.i64`, `__jsc_native_bun_ffi.write.u64`, `__jsc_native_dns._resolve4WithServers`, `__jsc_native_dns._resolve6WithServers`, `__jsc_native_dns._resolveWithServers`, `__jsc_native_dns._reverseWithServers`, `__jsc_native_fs.FSWatcher`, `__jsc_native_fs.FileHandle`, `__jsc_native_fs.accessSync`, `__jsc_native_fs.appendFileSync`, `__jsc_native_fs.copyFileSync`, `__jsc_native_fs.fdatasyncSync`, `__jsc_native_fs.fstatSync`, `__jsc_native_fs.fsyncSync`, `__jsc_native_fs.ftruncateSync`, `__jsc_native_fs.lutimesSync`, `__jsc_native_fs.promises.open`, `__jsc_native_fs.rm`, `__jsc_native_fs.utimesSync`, `__jsc_native_fs.watch`, `__jsc_native_http.ClientRequest`, `__jsc_native_http.IncomingMessage`, `__jsc_native_http.Server`, `__jsc_native_http.ServerResponse`, `__jsc_native_http_server.IncomingMessage`, `__jsc_native_http_server.Server`, `__jsc_native_http_server.ServerResponse`, `__jsc_native_net.Server`, `__jsc_native_net.Socket`, `__jsc_native_net.SocketAddress`, `assert.doesNotMatch`, `assert.match`, `assert.strict.doesNotMatch`, `assert.strict.match`, `bun_ffi.CString`, `bun_ffi.allocArrayBuffer`, `bun_ffi.buffer`, `bun_ffi.cast`, `bun_ffi.copy`, `bun_ffi.fill`, `bun_ffi.freeArrayBuffer`, `bun_ffi.gc`, `bun_ffi.string`, `bun_ffi.text`, `confirm`, `console.profile`, `console.profileEnd`, `console.record`, `console.recordEnd`, `console.screenshot`, `console.takeHeapSnapshot`, `fetch`, `prompt`, `require(app).bundle_path`, `require(app).data_path`, `require(app).entitlements`, `require(app).group_info`, `require(app).icon_data`, `require(app).is_running`, `require(app).localized_name`, `require(app).pid_for_bid`, `require(app).plugin_info`, `require(app).team_id`, `require(child_process).exec`, `require(child_process).execFile`, `require(child_process).execFileSync`, `require(child_process).execSync`, `require(crypto).ECDH`, `require(crypto).Hash`, `require(crypto).Hmac`, `require(crypto).Sign`, `require(crypto).Verify`, `require(crypto).createHmac`, `require(crypto).createPrivateKey`, `require(crypto).createPublicKey`, `require(crypto).createSecretKey`, `require(crypto).createSign`, `require(crypto).createVerify`, `require(crypto).diffieHellman`, `require(crypto).generateKeyPair`, `require(crypto).generateKeyPairSync`, `require(crypto).generateKeySync`, `require(crypto).getDiffieHellman`, `require(crypto).getRandomValues`, `require(crypto).hkdfSync`, `require(crypto).privateDecrypt`, `require(crypto).privateEncrypt`, `require(crypto).publicDecrypt`, `require(crypto).publicEncrypt`, `require(crypto).randomFillSync`, `require(crypto).randomUUID`, `require(crypto).scryptSync`, `require(crypto).sign`, `require(crypto).verify`, `require(device).vpnStatus`, `require(form-data).prototype.setBoundary`, `require(form-data).prototype.submit`, `require(https).request`, `require(image).load_data`, `require(internal/http_lookup).wrapRequest`, `require(internal/lookup).wrapConnect`, `require(internal/lookup).wrapSend`, `require(module).createRequire`, `require(module).isBuiltin`, `require(module).wrap`, `require(os).arch`, `require(os).getPriority`, `require(os).homedir`, `require(os).platform`, `require(os).setPriority`, `require(os).tmpdir`, `require(os).type`, `require(screen).find_color`, `require(stream).addAbortSignal`, `require(stream).destroy`, `require(stream).pipeline`, `require(stream).promises.pipeline`, `require(stream/web).ReadableStreamBYOBReader`, `require(stream/web).TextDecoderStream`, `require(stream/web).TextEncoderStream`, `require(tls).TLSSocket`, `require(tls).createSecureContext`, `require(touch).up`, `require(zlib).BrotliCompress`, `require(zlib).BrotliDecompress`, `require(zlib).crc32`, `require._setMain`, `util.debuglog`, `util.types.isAsyncFunction`, `util.types.isGeneratorFunction`, `util.types.isGeneratorObject`
- **LuaPanda** (86): `require('LuaPanda').BP`, `require('LuaPanda').IsMeetCondition`, `require('LuaPanda').SendMsgWithStack`, `require('LuaPanda').bindServer`, `require('LuaPanda').breakpointTestInfo`, `require('LuaPanda').changeCoroutineHookState`, `require('LuaPanda').changeCoroutinesHookState`, `require('LuaPanda').changeHookState`, `require('LuaPanda').changePotToSep`, `require('LuaPanda').changeRunState`, `require('LuaPanda').checkCurrentLayerisLua`, `require('LuaPanda').checkHasBreakpoint`, `require('LuaPanda').checkRealHitBreakpoint`, `require('LuaPanda').checkSameNameVar`, `require('LuaPanda').checkfuncHasBreakpoint`, `require('LuaPanda').clearData`, `require('LuaPanda').clearEnv`, `require('LuaPanda').connectSuccess`, `require('LuaPanda').createSetValueRetTable`, `require('LuaPanda').createWatchedVariableInfo`, `require('LuaPanda').dataProcess`, `require('LuaPanda').debug_hook`, `require('LuaPanda').debugger_wait_msg`, `require('LuaPanda').disconnect`, `require('LuaPanda').doctor`, `require('LuaPanda').fakeBreakPointCache`, `require('LuaPanda').fileExists`, `require('LuaPanda').findTableVar`, `require('LuaPanda').formatOpath`, `require('LuaPanda').formatPathCache`, `require('LuaPanda').genUnifiedPath`, `require('LuaPanda').getBaseInfo`, `require('LuaPanda').getBreaks`, `require('LuaPanda').getCacheFormatPath`, `require('LuaPanda').getCallbackId`, `require('LuaPanda').getCurrentFunctionStackLevel`, `require('LuaPanda').getFilenameFromPath`, `require('LuaPanda').getGlobalVariable`, `require('LuaPanda').getInfo`, `require('LuaPanda').getMsgTable`, `require('LuaPanda').getPath`, `require('LuaPanda').getSpecificFunctionStackLevel`, `require('LuaPanda').getStackTable`, `require('LuaPanda').getTableMemberNum`, `require('LuaPanda').getUpValueVariable`, `require('LuaPanda').getVariable`, `require('LuaPanda').getVariableRef`, `require('LuaPanda').getWatchedVariable`, `require('LuaPanda').isHitBreakpoint`, `require('LuaPanda').isInMain`, `require('LuaPanda').printToConsole`, `require('LuaPanda').printToVSCode`, `require('LuaPanda').processExp`, `require('LuaPanda').processWatchedExp`, `require('LuaPanda').reConnect`, `require('LuaPanda').reGetSock`, `require('LuaPanda').real_hook_process`, `require('LuaPanda').receiveMessage`, `require('LuaPanda').replaceCoroutineFuncs`, `require('LuaPanda').revFindString`, `require('LuaPanda').revSubString`, `require('LuaPanda').sendLuaMemory`, `require('LuaPanda').sendMsg`, `require('LuaPanda').serializeTable`, `require('LuaPanda').setCacheFormatPath`, `require('LuaPanda').setCallbackId`, `require('LuaPanda').setGlobal`, `require('LuaPanda').setLocal`, `require('LuaPanda').setVariableValue`, `require('LuaPanda').showEnv`, `require('LuaPanda').sockConnect`, `require('LuaPanda').start`, `require('LuaPanda').startServer`, `require('LuaPanda').stopAttach`, `require('LuaPanda').stringSplit`, `require('LuaPanda').testBreakpoint`, `require('LuaPanda').tools.base64decode`, `require('LuaPanda').tools.base64encode`, `require('LuaPanda').tools.createJson`, `require('LuaPanda').tools.getFileSource`, `require('LuaPanda').tools.printTable`, `require('LuaPanda').tools.serializeTable`, `require('LuaPanda').tools.show`, `require('LuaPanda').trim`, `require('LuaPanda').truncatedPath`, `require('LuaPanda').tryRequireClib`
- **alien** (1): `require('alien').byval`
- **captcha_recognizer** (1): `require('captcha_recognizer').new`
- **dm** (20): `require('dm').FindMatrix`, `require('dm').FindStr`, `require('dm').LoadDict`, `require('dm').Ocr`, `require('dm').SetDict`, `require('dm').SetPath`, `require('dm').UseDict`, `require('dm').findMatrix`, `require('dm').findStr`, `require('dm').find_matrix`, `require('dm').find_str`, `require('dm').loadDict`, `require('dm').load_dict`, `require('dm').ocr`, `require('dm').setDict`, `require('dm').setPath`, `require('dm').set_dict`, `require('dm').set_path`, `require('dm').useDict`, `require('dm').use_dict`
- **image.tess_ocr** (1): `require('image.tess_ocr').tess_ocr`
- **localization** (3): `require('localization').pin_current`, `require('localization').pin_script_current`, `require('localization').set_configured_language`
- **mobdebug** (1): `require('mobdebug').onexit`
- **no_os_execute** (1): `require('no_os_execute').killall`
- **paddleocr_onnx** (2): `require('paddleocr_onnx').create`, `require('paddleocr_onnx').open`
- **posix** (3): `require('posix').abort`, `require('posix.stdlib').abort`, `require('posix.unistd').fork`
- **simulated_location** (3): `require('simulated_location').append`, `require('simulated_location').new`, `require('simulated_location').reset`
- **sz** (10): `require('sz').ftp.cmd`, `require('sz').ftp.try_connect`, `require('sz').pos.dbclick`, `require('sz').pos.double_click`, `require('sz').pos.touchMoveTo`, `require('sz').system.hide_keyboard`, `require('sz').system.set_language`, `require('sz').system.set_location_services`, `require('sz').system.set_personalized_advertising`, `require('sz').system.set_user_tracking`
- **ui_element** (3): `require('ui_element').get_auto_restart_call_count`, `require('ui_element').observe`, `require('ui_element').stop_service`
- **ui_elerthelper** (7): `require('ui_elerthelper').disable`, `require('ui_elerthelper').enable`, `require('ui_elerthelper').eq`, `require('ui_elerthelper').equalPattern`, `require('ui_elerthelper').plain`, `require('ui_elerthelper').plainPattern`, `require('ui_elerthelper').setRules`
- **unix** (1): `require('unix').fork`
- **xui_dialog** (2): `require('xui_dialog').register_record_notification`, `require('xui_dialog').unregister_record_notification`
- **yolo_coreml** (4): `require('yolo_coreml').clear_compiled_model_cache`, `require('yolo_coreml').create`, `require('yolo_coreml').new`, `require('yolo_coreml').open`
- **yolo_onnx** (2): `require('yolo_onnx').create`, `require('yolo_onnx').open`
- **đối tượng XXTNSTaskPtrMeta** (3): `XXTNSTaskPtrMeta:interrupt`, `XXTNSTaskPtrMeta:termination_reason`, `XXTNSTaskPtrMeta:termination_status`
- **đối tượng XXTTask2PtrMeta** (8): `XXTTask2PtrMeta:gid`, `XXTTask2PtrMeta:kill`, `XXTTask2PtrMeta:pgid`, `XXTTask2PtrMeta:resume`, `XXTTask2PtrMeta:set_uid`, `XXTTask2PtrMeta:suspend`, `XXTTask2PtrMeta:terminate`, `XXTTask2PtrMeta:uid`
- **đối tượng app.xxtouch.ui_element.snapshot** (10): `app.xxtouch.ui_element.snapshot:clear_text`, `app.xxtouch.ui_element.snapshot:click`, `app.xxtouch.ui_element.snapshot:decrease`, `app.xxtouch.ui_element.snapshot:increase`, `app.xxtouch.ui_element.snapshot:input_text`, `app.xxtouch.ui_element.snapshot:scroll`, `app.xxtouch.ui_element.snapshot:set_checked`, `app.xxtouch.ui_element.snapshot:set_text`, `app.xxtouch.ui_element.snapshot:set_value`, `app.xxtouch.ui_element.snapshot:toggle`
- **đối tượng async_alert{object}** (2): `async_alert{object}:dismiss`, `async_alert{object}:results`
- **đối tượng cffi_cdata_handle** (5): `cffi_cdata_handle:__call`, `cffi_cdata_handle:__concat`, `cffi_cdata_handle:__len`, `cffi_cdata_handle:__lt`, `cffi_cdata_handle:__newindex`
- **đối tượng cffi_lib_handle** (1): `cffi_lib_handle:__newindex`
- **đối tượng coreml_vision_request_object** (18): `coreml_vision_request_object:class_labels`, `coreml_vision_request_object:close`, `coreml_vision_request_object:compute_units`, `coreml_vision_request_object:image_crop_and_scale_option`, `coreml_vision_request_object:input_count`, `coreml_vision_request_object:input_features`, `coreml_vision_request_object:input_info`, `coreml_vision_request_object:input_names`, `coreml_vision_request_object:is_done`, `coreml_vision_request_object:is_vision_request`, `coreml_vision_request_object:metadata`, `coreml_vision_request_object:output_count`, `coreml_vision_request_object:output_info`, `coreml_vision_request_object:output_names`, `coreml_vision_request_object:predict`, `coreml_vision_request_object:results`, `coreml_vision_request_object:run`, `coreml_vision_request_object:uses_cpu_only`
- **đối tượng image_object** (2): `image_object:apple_ocr`, `image_object:detect_rectangles`
- **đối tượng paddle_ocr_context** (2): `paddle_ocr_context:destroy`, `paddle_ocr_context:predict`
- **đối tượng xxtouch.hardware_gamepad** (5): `xxtouch.hardware_gamepad:down`, `xxtouch.hardware_gamepad:reset`, `xxtouch.hardware_gamepad:set_dpad`, `xxtouch.hardware_gamepad:set_stick`, `xxtouch.hardware_gamepad:up`
- **đối tượng xxtouch.hardware_keyboard** (2): `xxtouch.hardware_keyboard:down`, `xxtouch.hardware_keyboard:up`
- **đối tượng xxtouch.hardware_mouse** (4): `xxtouch.hardware_mouse:down`, `xxtouch.hardware_mouse:move`, `xxtouch.hardware_mouse:scroll`, `xxtouch.hardware_mouse:up`

## TEST-SKIP: Chưa có bài kiểm nào gọi (26 / 5958)

- **debug** (1): `debug.debug`
- **(hàm toàn cục)** (1): `luaExit`
- **js** (2): `module form-data`, `module node:form-data`
- **LuaPanda** (1): `require('LuaPanda').setUpvalue`
- **alerthelper** (1): `require('alerthelper').clearRules`
- **copas** (1): `require('copas.ftp').put`
- **no_os_execute** (1): `require('no_os_execute').respring`
- **objc** (3): `require('objc').dispatch.async`, `require('objc').dispatch.sync`, `require('objc').try_catch`
- **openssl** (1): `require('openssl').bn.__gc`
- **posix** (1): `require('posix._strict')`
- **secureview** (1): `require('secureview').create`
- **unix** (1): `require('unix').setsid`
- **đối tượng cffi_cdata_handle** (2): `cffi_cdata_handle:__pairs`, `cffi_cdata_handle:__tostring`
- **đối tượng cffi_lib_handle** (1): `cffi_lib_handle:__tostring`
- **đối tượng coreml_model_request_object** (1): `coreml_model_request_object:output_features`
- **đối tượng coreml_vision_request_object** (1): `coreml_vision_request_object:output_features`
- **đối tượng cv.mat** (1): `cv.mat:__tostring`
- **đối tượng paddle_yolov3_object_detector** (2): `paddle_yolov3_object_detector:destroy`, `paddle_yolov3_object_detector:predict`
- **đối tượng regex_t** (1): `regex_t:__tostring`
- **đối tượng uimatcher** (2): `uimatcher:__len`, `uimatcher:__tostring`

## Bảng đầy đủ

- [Biến toàn cục](api/matrix-global.md): 1600 dòng
- [Mô-đun qua require](api/matrix-module.md): 2674 dòng
- [Phương thức của đối tượng](api/matrix-object.md): 1179 dòng
- [Môi trường JavaScript (jscore)](api/matrix-js.md): 1450 dòng
- [Điểm gọi qua web](api/matrix-web.md): 72 dòng
- [Hằng số, bảng, biến](api/matrix-constants.md): 4650 tên
