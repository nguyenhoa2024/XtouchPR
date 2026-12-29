# minizip-ng — nguồn gốc & hồ sơ bảo mật (vendored)

## Nguồn
- **Dự án:** minizip-ng (zlib-ng/minizip-ng)
- **Phiên bản:** 4.0.7 (tag `4.0.7`)
- **URL tarball:** https://github.com/zlib-ng/minizip-ng/archive/refs/tags/4.0.7.tar.gz
- **SHA-256 tarball:** `a87f1f734f97095fe1ef0018217c149d53d0f78438bcb77af38adc21dff2dfbc`
- **Giấy phép:** zlib (permissive, tương thích phát hành App Store) — xem `LICENSE`.
- **Ngày nhúng:** 2026-12-20

## Vì sao chọn
- Chuẩn mực, bảo trì tích cực, hỗ trợ **AES-256 WinZip** + ZipCrypto cổ điển, deflate, CRC, tên tệp UTF-8, zip64.
- Không tự viết thuật toán mã hoá (tuân thủ yêu cầu chủ dự án: "Không tự viết thuật toán mã hoá nếu đã có thư viện chuẩn").
- Nền mã hoá tách lớp: **iOS dùng CommonCrypto** (`mz_crypt_apple.c`, không cần OpenSSL), **Linux test dùng OpenSSL** (`mz_crypt_openssl.c`).
- Build **không cần CMake**: biên dịch thẳng tập .c (xem công thức bên dưới).

## Tập tệp đã nhúng (29)
15 `.c` + 13 `.h` + `LICENSE`. Lõi: `mz_zip`, `mz_zip_rw` (API cấp cao writer/reader), `mz_strm*` (os_posix/zlib/buf/mem/split/wzaes/pkcrypt), `mz_crypt` + 2 nền (`_openssl`, `_apple`), `mz_os` + `mz_os_posix`.
**KHÔNG** nhúng: CLI `minigzip`/`minizip`, bzip2/lzma/zstd stream, WinCNG/Win32 os/crypt (không dùng).

## Công thức biên dịch
### Linux (test — OpenSSL):
```
cc -std=c11 -O1 -D_GNU_SOURCE -DZLIB_COMPAT -DHAVE_ZLIB -DHAVE_WZAES -DHAVE_PKCRYPT \
   -I third_party/minizip-ng \
   <14 .c, DÙNG mz_crypt_openssl.c, BỎ mz_crypt_apple.c> \
   -lz -lcrypto
```
### iOS (phát hành — CommonCrypto):
Thay `mz_crypt_openssl.c` → `mz_crypt_apple.c`; **bỏ** `-lcrypto`; chỉ cần `-lz`; liên kết framework `Security`.
(Cấu hình Xcode: xem `project.native.yml` / `docs/BUILD-READINESS.md`. KHÔNG build được trên Linux — chỉ swiftparse/validate.)

Cờ: `ZLIB_COMPAT` = dùng zlib hệ thống (không cần zlib-ng). `HAVE_WZAES` = bật AES. `HAVE_PKCRYPT` = bật ZipCrypto cổ điển. `_GNU_SOURCE` = `strdup`/`ftello`/`localtime_r`.

## Bảo mật
- Chỉ gọi hàm thư viện tiêu chuẩn: file I/O POSIX (`mz_os_posix`/`mz_strm_os_posix`), zlib, OpenSSL/CommonCrypto. Không `system`/`exec`/`popen`/socket.
- Phòng vệ **zip-slip / zip-bomb / ghi file** nằm Ở ENGINE (`iOS/AutoBridge.c`): lọc thành phần `..`, `/`, `\`; trần `ZIP_MAX_ENTRY_BYTES` (64 MiB) / `ZIP_MAX_TOTAL_BYTES` (256 MiB) / `ZIP_MAX_ENTRIES` (20000). Backend thêm trần 1 entry 256 MiB khi đọc.
- **Rò bộ nhớ đã vá (phía ta):** `mz_zip_reader_close` của minizip KHÔNG đóng entry đang mở → SHA của entry cuối (vd. khi đọc sai mật khẩu) rò. `iOS/ZipBackend.c:moc_host_zip_close` chủ động gọi `mz_zip_reader_entry_close` trước khi đóng reader. Đã xác minh **ASan+UBSan sạch** (`tests/zipaes.c`).

## Kiểm thử
`tests/zipaes.c` (nhóm 3m trong `tests/run-automation.sh`): tạo/giải nén ZIP mật khẩu, AES-256, mật khẩu SAI → lỗi CRC, thiếu mật khẩu → lỗi, archive tiêu chuẩn, tên tệp Unicode, CRC, chống zip-slip (engine), entry lớn (~2.3 MiB round-trip). PASS + ASan/UBSan sạch + strict `-Wall -Wextra -Werror` sạch.


## Local changes to the vendored sources (marked `XtouchPR` where a line was added)
| File | SHA-256 of the file as published in 4.0.7 | Change |
|---|---|---|
| `mz_zip.c` | `9bc7bd14a426d5f03249617a3b3b8d9b8019e6c9876e44bb710982ca912b0b9a` | `mz_zip_extrafield_find` counts the 4-byte header of a skipped field, so the search always ends inside the extra field |
| `mz_zip_rw.c` | `246435279c1716417dab6186cfe4a3258e4d9e89c65b103b6d61ca0c2616f780` | checksum records are read with the size of the chosen algorithm (at most `MZ_HASH_MAX_SIZE`); a packed central directory has a limit (`MZ_ZIP_CD_MAX_SIZE`, 64 MiB) and is unpacked into one buffer of its stated size; an archive over that limit is not opened |
| `mz_strm_buf.c` | `1bccec528d293cc9535e1c040afddadf587ad646154740c483448d4b4088aa04` | the read buffer always starts empty at a refill |

Keep these when the library is updated; `tests/zipfuzz.c` fails without them.
