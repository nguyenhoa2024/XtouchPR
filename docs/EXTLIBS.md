# Thư viện nguồn mở của handbook: sqlite3, iconv, LuaSocket, openssl, lcurl, unix

Trang gốc: https://xxtouch.app/docs/handbook/ (mục thư viện mở rộng tích hợp sẵn). `cjson`, `lfs`, `lpeg`, `lpeglabel`, `re`, `posix` ghi ở tài liệu khác.

Tất cả nạp bằng `require` từ `package.preload`, chỉ chạy khi script gọi tới. Kiểm trên Linux; **chưa** dựng bằng Xcode, **chưa** chạy trên iPhone.

## 1. Kết quả theo thư viện

| Thư viện | Trạng thái | Phần chưa có |
|---|---|---|
| `sqlite3`, `lsqlite3` | XONG (LuaSQLite3 0.9.6 đủ API) | `db:load_extension(tên)` trả `false, lý do` (iOS không cho) |
| `iconv` | XONG (lua-iconv 7.1.0 nguyên bản) | `iconv.list` (bản gốc cũng chỉ có khi dịch với `HAS_ICONVLIST`) |
| `socket`, `socket.core/url/headers/tp/http/smtp/ftp`, `mime`, `ltn12` | XONG, có công tắc | `https` qua LuaSocket (cần LuaSec), `socket.unix`, `socket.serial`, `mbox` |
| `openssl` | MỘT PHẦN: cipher, digest, hmac, bn, pkey, rsa, x509 (đọc, kiểm) | mục 3.4 |
| `lcurl`, `curl`, `cURL` và bản `.safe` | XONG (Lua-cURLv3 0.3.13 trên libcurl) | SFTP/SCP, SMB, NTLM: mục 3.5 |
| `unix` | XONG (lunix rel-20230807, đủ tên của bản gốc) | `fork` (iOS từ chối); mục 3.6 |

## 2. Cách ghép

- `Lua/extlibs/extlibs.c` (tự viết): đăng ký module, cổng socket, băm theo luồng, chế độ AES. `Lua/extlibs/lunix.c`: thư viện của `unix`. Engine cho mượn phần của nó qua `MocExtHost`
  (`extlibs.h`), nên `iOS/AutoBridge.c` chỉ thêm một khối ~10 dòng, một lời gọi đăng ký và một lời gọi dọn.
- `Lua/extlibs/{openssl,unix}.lua` (tự viết) và 9 tệp Lua nguyên bản của LuaSocket được nhúng bằng `tests/gen_lua_pack.py` (hai lệnh sinh lại nằm trong
  `tests/run-automation.sh`, mục 3y1b; regression sinh lại rồi `cmp`).
- Ký hiệu weak: bản dựng/test không liên kết SQLite, iconv hay LuaSocket vẫn liên kết được; `require` khi đó báo "bản dựng này không có …".
- Kết thúc lần chạy: `moc_extlibs_end()` gỡ móc Dừng của LuaSocket/lsqlite3/libcurl, trả nhật ký hệ thống và `sqlite3_temp_directory`; umask, môi trường, tín hiệu, giới hạn: `moc_std_leave` (`Lua/compat/std_proc.c`). Thư mục làm việc do engine trả như trước.
- Phiên gỡ lỗi: mã `=ext/…` là hộp đen như mã nội bộ khác.
- Sửa kèm: lỗi không bắt là đối tượng có `__tostring` (vd. lỗi lcurl) nay hiện nội dung thay cho "lỗi không rõ".

### Công tắc socket (cổng an toàn)
Cài đặt > Tự động hóa > **"Cho script dùng socket mạng (LuaSocket)"**, `UserDefaults` `scriptSockets`, mặc định TẮT, có trong "Khôi phục cài đặt mặc định".
Mục này nằm ở `iOS/Explorer.swift` (nhóm Tự động hóa ở đó, không ở `Moc.swift`). Engine hỏi `moc_host_app_str("script_sockets")` ở mỗi lần nạp module.
Tắt: `socket`, `socket.core`, `socket.http/smtp/ftp/tp/headers` ném lỗi nêu tên mục cài đặt; `ltn12`, `mime`, `socket.url` luôn dùng được.
Web Control không bật được công tắc. Phiên gỡ lỗi: `socket.core` như cũ, không phụ thuộc công tắc.

## 3. API công khai (cho tài liệu)

### 3.1 sqlite3
API đầy đủ của LuaSQLite3: http://lua.sqlite.org/home/doc/tip/doc/lsqlite3.wiki. Khác bản gốc:

| Hàm | Khác biệt |
|---|---|
| mọi truy vấn, `backup:step` | bấm Dừng -> ném "Đã dừng" |
| `db:progress_handler(n, f, ud)` | vẫn dùng được cùng nút Dừng; n > 1000 làm tròn lên bội 1000; n <= 0 -> lỗi |
| `db:busy_timeout(ms)`, `PRAGMA busy_timeout = ms` | chờ theo lát 10 ms; câu PRAGMA không trả dòng, `PRAGMA busy_timeout` đọc ra 0 |
| `close`, `close_vm`, `finalize`, `reset`, `step` gọi trong callback của câu lệnh đang chạy | lỗi "statement is running" thay vì sập |
| `sqlite3.open_ptr(ptr)` | chỉ nhận con trỏ của CSDL đang mở, trả đúng đối tượng đó |
| chuỗi/BLOB | trần 128 MiB (`TOOBIG`) |

### 3.2 iconv
`iconv.new(đích, nguồn)` = `iconv.open` -> bộ chuyển | `nil, mã`. `cd:iconv(s)` -> `chuỗi, nil` | `phần đã đổi, mã`. Mã: `ERROR_INVALID`, `ERROR_INCOMPLETE`,
`ERROR_NO_MEMORY`, `ERROR_UNKNOWN`, `ERROR_FINALIZED`. Bảng mã có sẵn do iconv của iOS quyết định: tên `gbk`, `utf-16le`, `utf-16be` trên iOS cần kiểm máy thật.

### 3.3 LuaSocket
API như https://lunarmodules.github.io/luasocket/. Mọi lời gọi chờ (kể cả phân giải tên) kết thúc trong khoảng 100 ms sau khi bấm Dừng và ném "Đã dừng".
Lời gọi socket chặn cả máy ảo Lua (như bản gốc): `thread.dispatch` không chạy xen kẽ. Hằng `_VERSION` là "LuaSocket 3.0.0" do upstream 3.1.0 quên đổi.

### 3.4 openssl
| Hàm | Trả về | Ghi chú |
|---|---|---|
| `openssl.random(n)` | chuỗi n byte | 0..64 MiB, bộ sinh số của iOS |
| `openssl.hex(s[, mã_hoá=true])` | chuỗi | hex sai -> `nil, lỗi` |
| `openssl.base64(s[, mã_hoá=true[, không_xuống_dòng=true]])` | chuỗi | `false` ở đối số 3 -> dòng 64 ký tự |
| `openssl.version([số])` | `"XtouchPR-subset", "Lua 5.4", mô tả, bảng` hoặc `0, 504, 0` | số phiên bản OpenSSL là 0 vì không có OpenSSL; `version_ge` luôn sai |
| `openssl.list('digests'|'ciphers')`, `error()`, `errors()`, `clear_error()`, `rand_status()`, `features()` | | `rand_add` gọi được nhưng không đổi gì |
| `cipher.list([kèm_bí_danh=true])`, `cipher.get(tên|NID)` | mảng; đối tượng | không có: `nil, lỗi, "unknown"` |
| `cipher.encrypt/decrypt(alg, dữ_liệu, khoá[, iv[, đệm]])`, `cipher.cipher(alg, mã_hoá, …)` | chuỗi | lỗi: `nil, lý do, mã`; GCM một lần không trả thẻ nên không giải lại được bằng `decrypt` |
| `cipher.new(alg, mã_hoá[, khoá[, iv[, đệm]]])`, `encrypt_new/decrypt_new(alg[, khoá[, iv[, engine[, đệm]]]])` | ngữ cảnh | cùng tên ở dạng phương thức của `cipher.get(…)` |
| `ctx:init(khoá[, iv[, mã_hoá]])`, `:update(s[, là_AAD])`, `:final()`, `:padding(b)`, `:info()`, `:close()` | | |
| `ctx:ctrl(EVP_CTRL_GCM_SET_IVLEN, n)`, `(EVP_CTRL_GCM_SET_TAG, thẻ)`, `(EVP_CTRL_GCM_GET_TAG, n)` | `true`; `true`; thẻ | thẻ sai -> `final()` trả `nil, lỗi` |
| `evp:BytesToKey(dữ_liệu[, muối[, md]])` | khoá, iv | md mặc định `sha256` — **UNVERIFIED** (trang tài liệu ghi sha1, mã hiện tại dùng sha256) |
| `digest.list/get/new/digest(alg, s[, thô])`, `md:digest(s)`, `ctx:update/final/reset/info/close` | hex; `md:digest` trả byte | |
| `hmac.hmac(alg, s, khoá[, thô])`, `hmac.new(alg, khoá)` -> `update/final/size/close` | hex | |

Thuật toán: `aes-128|192|256` × `ecb cbc ctr cfb ofb gcm`; `md5 sha1 sha224 sha256 sha384 sha512`.
Khoá/IV ngắn được đệm byte 0, dài bị cắt (như lua-openssl). Bỏ trống `đệm` = có đệm; `nil` tường minh = không đệm (như bản gốc).
**bn, pkey, rsa, x509** (`Lua/extlibs/openssl_pk.c` trên mbedTLS 3.6.8 có sẵn trong bản dựng; tên, đối số, mặc định theo lua-openssl 0.10; kiểm bằng tệp do chương trình `openssl` tạo: `tests/compat_net/keys.lua`):

| Hàm | Ghi chú |
|---|---|
| `pkey.read(văn_bản[, riêng=false[, "auto"|"pem"|"der"[, mật_khẩu]]])` | PKCS#1, PKCS#8, SEC1, SubjectPublicKeyInfo; khoá có mật khẩu: AES (không có DES). Lỗi: `nil, lý do, mã` |
| `pkey.new("rsa"[, 2048[, 65537]])`, `pkey.new("ec", đường_cong)`, `pkey.new{alg="rsa", n=, e=, d=, p=, q=}` | số là `bn` hoặc chuỗi byte; bấm Dừng ngắt được lúc sinh khoá |
| `k:export(["pem"|"der"[, thô]])`, `:get_public()`, `:is_private()`, `:bits()`, `:parse()` | ra đúng từng byte như OpenSSL; xuất kèm mật khẩu chưa có |
| `k:encrypt(s[, đệm])`, `k:decrypt(s[, đệm])` | đệm `pkcs1` (mặc định), `oaep` (SHA-1), `no` |
| `k:sign(s[, băm])`, `k:verify(s, chữ_ký[, băm])` | RSA PKCS#1 v1.5, ECDSA; băm mặc định `sha256` (bản cũ của lua-openssl dùng `sha1`: phiên bản đi kèm XXTouch **UNVERIFIED**) |
| `rsa.read(DER[, riêng=true])`, `rsa.generate_key`, `r:parse/export/encrypt/decrypt/sign/verify/size/isprivate` | `sign` nhận chính giá trị băm; `encrypt` bằng khoá riêng là mặc định khi có khoá riêng |
| `bn.number/text/random/aprime`, phép tính, `powmod invmod gcd divmod rmod cmp isprime tohex totext tostring` | số thập phân, hoặc hex sau chữ `X` |
| `x509.read`, `c:subject/issuer/serial/notbefore/notafter/validat/pubkey/digest/export/parse/check/check_host/check_ip_asc/check_email`, `x509.store.new{…}` | chỉ đọc và kiểm; không cấp chứng chỉ |

Chưa có, ném `openssl.<x>: chưa hỗ trợ trong XtouchPR`: `asn1 bio cms dh dsa ec engine kdf mac ocsp param pkcs7 pkcs12 provider srp ssl ts`, `pkey` với đệm `pss`, `sslv23`, `x931`, `pkey.seal/open/derive/ctx`,
`cipher.fetch`, `digest.fetch/signInit/verifyInit`, `ctx:data/sign*/verify*`, `rand_load/rand_write`, `lhash_*`. Thuật toán khác (des, rc4, sm4, chacha20, ccm, xts, cfb8…) không có.
Đối tượng là bảng Lua (`type()` = `"table"`), `info().flags` chỉ là số chế độ. Phiên bản lua-openssl đi kèm XXTouch không rõ: **UNVERIFIED**.

### 3.5 lcurl, curl, cURL
Lua-cURLv3 0.3.13 (đúng phiên bản của bản gốc) trên libcurl 8.24.0 với mbedTLS 3.6.8 và zlib của iOS: `third_party/lua-curl`, `third_party/curl`, thư viện tĩnh `MocCurl` trong `project.yml`.
`lcurl`, `curl`, `cURL` ném đối tượng lỗi; thêm `.safe` thì trả `nil, lỗi`. Có thêm `cURL.utils`, `cURL.impl.cURL`. Đủ hàm và hằng của bản gốc: `easy`, `multi`, `share`, `form`, `mime`, `url`, `error`, `version_info`…
Tài liệu: https://github.com/Lua-cURL/Lua-cURLv3 (README, `doc/`) và trang `curl_easy_setopt` của curl.

- Giao thức: HTTP(S), FTP(S), FILE, SMTP(S), IMAP(S), POP3(S), RTSP, TELNET, TFTP, MQTT, DICT, GOPHER(S). **Không có**: SFTP/SCP (cần libssh2), SMB và xác thực NTLM (libcurl đã bỏ hẳn từ 8.23/8.24), HTTP/2 (bản gốc cũng không có).
- Chứng chỉ: script không đặt gì thì kho tin cậy của iOS quyết định (bản gốc không có kho nên từ chối mọi máy chủ); chứng chỉ xấu báo `PEER_FAILED_VERIFICATION` như bản gốc. `ssl_verifypeer = false`, `ssl_verifyhost`, `cainfo`,
  `sslcert`… như curl. TLS 1.2 và 1.3; không có TLS 1.0/1.1 (mbedTLS 3).
- Tệp (`cookiejar`, `cainfo`, `filedata`, `file://`…) đi qua ánh xạ đường dẫn `1ferver` và root helper như các hàm tệp khác.
- `perform` và `multi:wait` chặn script (tác vụ khác không chạy trong lúc đó, như bản gốc); bấm Dừng thì kết thúc trong khoảng 0,1 giây, kể cả khi đang phân giải tên, đang nối hay đang bắt tay TLS.
- Không đặt `writefunction` thì nội dung in ra bằng `io.write`.
- Đã so 354 trường hợp với curl 7.85.0 + OpenSSL dựng trên máy tính (`tests/compat_net/lcurl.lua`, `lcurl.expected`) và 141 kết quả với bản gốc trên máy. Còn khác: xem `docs/ORIGINAL-COMPARISON.md`.

### 3.6 unix
lunix `rel-20230807`, cùng thư viện với bản gốc (bản gốc dùng phiên bản nào thì chưa rõ): `third_party/lunix` (gần như nguyên bản, `moc.patch`), dựng qua `Lua/extlibs/lunix.c`; `Lua/extlibs/unix.lua` chỉ thay vài hàm. Tài liệu: https://github.com/wahern/lunix (README, `doc/lunix.pdf`).
Đủ 548 tên của bản gốc (hàm và hằng; danh sách ở `tests/extlibs/unix_names.lua`; kiểm bằng header Darwin ở `tests/darwin-headers.sh`, trên Linux thiếu 13 hằng chỉ Darwin có), thêm `openat fopenat fstatat mkdirat renameat unlinkat symlinkat readlinkat` và hằng `S_IF*`, `S_IR*`…, `RLIMIT_AS`, `SIGWINCH`….
Không có trên iOS nên là `nil`, như bản gốc: `dup3 fdatasync posix_fallocate posix_fadvise mkfifoat`. `unix.unsafe` (đọc ghi bộ nhớ trực tiếp) không đăng ký.

Lỗi: hàm trả giá trị -> `nil, thông báo, errno`; hàm chỉ báo xong -> `false, thông báo, errno`; mã gần nhất: `unix.errno`.

Script chạy trong một luồng của tiến trình sống lâu, không có tiến trình riêng, nên:

| Việc | Cách làm |
|---|---|
| `sleep` | qua `sys.msleep`: Dừng được, tác vụ khác vẫn chạy |
| `read write send* recv* accept connect poll wait* lockf fcntl(F_SETLKW) fgetc sigwait sigtimedwait getaddrinfo getnameinfo`, `open`/`fopen` một tệp FIFO | Dừng được trong khoảng 0,1 giây; tác vụ khác đứng chờ, như `posix.*` |
| `exit _exit raise kill` (chính mình) `alarm`, `exec*` | kết thúc script, không kết thúc ứng dụng. `exec*` chạy chương trình thay chỗ script, `execve` với đúng môi trường được đưa |
| `sigaction sigprocmask` | tín hiệu của script: script đọc lại đúng cái nó đặt, bộ xử lý của ứng dụng không bị lộ và được trả lại; mặt nạ của các luồng không đổi |
| mô tả tệp của `open socket pipe dup opendir posix_openpt`… | script không đóng thì đóng khi nó kết thúc; 0, 1, 2 bị `dup2` hay `close` thì được trả lại |
| `chdir umask setenv unsetenv environ setlocale setrlimit setlogmask openlog`, khoá `stdout` của `flockfile` | trả lại khi script kết thúc; trong lúc chạy có tác dụng với cả tiến trình |
| `chroot` | luôn `EPERM` (không quay lại được) |
| `fork` | iOS từ chối: `nil, thông báo, 1` |
| đường dẫn | ánh xạ `1ferver`, việc bị từ chối thì nhờ root helper, như các hàm tệp khác |

Khác lunix, có chủ ý:
- Ký hiệu quyền (`"u+rw,go-w"`) tính từ quyền hiện tại như chmod(1) và như tài liệu của lunix. lunix nguyên bản bắt đầu từ 0: ở đó `chmod(f, "u+x")` để lại đúng một quyền, `"u=rw,go=r"` thành 0044. Chuỗi vô nghĩa là lỗi, lunix đặt quyền 0. `420.0` là 420 (lunix: 0). Số lớn hơn 07777 lấy 12 bit cuối, như lunix.
- `open(f, "a")` tạo tệp nếu chưa có, `"a+"` đọc được. Đường dẫn chứa byte 0 là lỗi. Tệp đã đóng là lỗi. `getprogname()` là `"XtouchPR"`; `getuid`… là 0 khi có root helper, như `sys.getuid`.
- Công tắc socket ở mục 2 chỉ nói về LuaSocket; `unix.socket` như `posix.sys.socket`, không theo công tắc.

Giới hạn: `h:read()` trên tệp mở từ ống hay ổ cắm (`fpipe`, `fdopen`) chờ trong hệ thống, Dừng chỉ có tác dụng khi có dữ liệu; dùng `unix.read` hoặc `unix.fgetc`.

## 4. Nguồn

| Thành phần | Nguồn | SHA-256 |
|---|---|---|
| lsqlite3 0.9.6 (MIT) | http://lua.sqlite.org/home/zip/lsqlite3_v096.zip?uuid=v0.9.6 | `ecc6e7636a54f021bca5b4a01b35af06fd7a6fc8b21c4b3eccd4fdb5dd32ad82` |
| lua-iconv 7.1.0, commit a94fdb1 (MIT) | https://github.com/lunarmodules/lua-iconv | `4923d38a4e3ba54138df59649f80a91aa9d9740c5b861b1451b4652332441879` |
| LuaSocket 3.1.0 (MIT) | https://github.com/lunarmodules/luasocket/archive/refs/tags/v3.1.0.tar.gz | `bf033aeb9e62bcaa8d007df68c119c966418e8c9ef7e4f2d7e96bddeca9cca6e` |
| curl 8.24.0 (curl) | https://curl.se/download/curl-8.24.0.tar.xz | `fc2186817a3966cc99567da5d7284bcd5ed0538d654a634f666ebeeeebe4b174` |
| Lua-cURLv3 0.3.13 (MIT) | https://github.com/Lua-cURL/Lua-cURLv3 | `aba40511a7cac4422c0238d1db42b2124ea5a727b0745f7f434f3dc119cbb2db` |
| lunix rel-20230807, commit e868d18 (MIT) | https://github.com/wahern/lunix | `769874aa5a282ac12174125024b00d632ad3c68781d073c135ef9f539d791ee2` |

Bản vá: `third_party/lsqlite3/moc.patch`, `third_party/lunix/moc.patch` (gỡ ra đúng bản gốc, regression kiểm), `usocket.c`/`timeout.c`/`inet.c` của LuaSocket (+ `moc_resolve.c` tự viết). `luaiconv.c`, `mime.c` và các tệp Lua: nguyên bản.
Bản vá của curl và Lua-cURLv3: `xtouchpr.patch` trong thư mục của chúng.
Giao diện của `openssl` tra ở: tài liệu + README + thư mục test của zhaozg/lua-openssl; khi tài liệu mâu thuẫn thì xem thêm
chữ ký hàm trong mã nguồn (giấy phép MIT). Không chép mã. Số hằng lấy từ `evp.h`/`obj_mac.h` công khai.

## 5. Kiểm thử

Bước 3y1b của `tests/run-automation.sh`: `tests/extlibs.c` + `tests/extlibs/*.lua` (ví dụ nguyên văn của tài liệu, vectơ NIST SP 800-38A, GCM, FIPS 180-4, RFC 4231/2202, các ca bấm Dừng) và 300 ca ngẫu nhiên đối chiếu Python (`tests/extlibs_diff.py`). ASan/UBSan và TSan sạch. AES khối và HTTP trên Linux do libcrypto và một máy khách TCP nhỏ làm thay: phần CommonCrypto và URLSession **chưa** chạy thật.

## 6. Giới hạn và việc còn lại

- Chưa dựng Xcode: cần xác nhận `libiconv.tbd` và các ký hiệu `sqlite3_trace`, `sqlite3_aggregate_count`, `sqlite3_temp_directory`, `sqlite3_close_v2` trong SDK iOS.
- Chưa chạy trên iPhone: AES qua CommonCrypto (có `testAESBlocks` theo FIPS-197 trong `tests/device/CryptoHostTests.swift`), tên bảng mã iconv, mã NSURLError, hộp thoại Mạng cục bộ khi mở socket.
- Nút Dừng không cắt được giữa chừng: một lệnh máy ảo SQLite rất dài (vd. sắp xếp lớn khi tạo chỉ mục) và một lần `cd:iconv` trên chuỗi rất lớn.
- Bấm Dừng khi DNS treo: luồng phân giải bị bỏ lại và tự kết thúc khi iOS trả lời.
- `unix.umask`, `chdir`, `setenv`, `setlocale`, `setrlimit` có tác dụng với cả ứng dụng trong lúc script chạy.
- `unix` chưa chạy trên iPhone: tín hiệu và `alarm`, `unix.open` một FIFO, `poll` trên ống, `getifaddrs`, `readdir`, mở lại mô tả tệp qua `/dev/fd` và `/.vol` (`unix.opendir(fd)`, `unix.open(fd)`).
